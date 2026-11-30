// GridView media importer: operator-run, one stage per command (ADR 0032 D10).
//
//   node --experimental-strip-types scripts/media/import-cli.ts <command> \
//     --workspace <dir outside the repo> --season 2026 [options]
//
//   discover   read the source's public pages; write discovery.json
//   map        map candidates to GridView identities; write mapping.json
//                [--identity-api https://<gridview api>] refreshes the snapshot
//   download   fetch originals (incremental, bounded) into masters/
//                [--kind <kind>] [--limit <n>] [--include-unmapped]
//   review     validate masters and detect fallbacks; write review.json
//   draft      pending rights records + catalog associations for accepted,
//              ready candidates; write drafts/
//
// Each stage reads the previous stage's file, so any stage can be re-run on
// its own. There is no scheduler and no background service. Nothing here
// approves rights or touches content/: approval is a human edit of the
// authoritative register, and publication is `scripts/media/cli.ts`.

import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

import {
  downloadAll,
  masterPath,
  type DownloadJob,
  type Provenance,
} from './acquire/download.ts';
import {
  FORMULA1_POLICY,
  FORMULA1_SOURCE,
  discoverFormula1,
  type Discovery,
} from './acquire/formula1.ts';
import {
  mapCandidates,
  type IdentitySnapshot,
  type MappingEntry,
} from './acquire/mapping.ts';
import { safeGet } from './acquire/net.ts';
import {
  draftCatalogAssociations,
  draftRightsRecord,
  readIfPresent,
  reviewOne,
  type FallbackPrint,
  type ReviewEntry,
} from './acquire/review.ts';
import { Workspace, readJson, writeJson } from './acquire/workspace.ts';
import { inspectMasterInput } from './input-policy.ts';

const repoRoot = resolve(
  dirname(fileURLToPath(import.meta.url)),
  '..',
  '..',
  '..',
  '..',
);
const SOURCE = FORMULA1_SOURCE;

interface Args {
  readonly command: string;
  readonly workspace: Workspace;
  readonly season: number;
  flag(name: string): string | undefined;
  has(name: string): boolean;
}

function parseArgs(argv: readonly string[]): Args {
  const flag = (name: string) => {
    const i = argv.indexOf(`--${name}`);
    return i >= 0 && argv[i + 1] && !argv[i + 1]!.startsWith('--')
      ? argv[i + 1]
      : undefined;
  };
  const workspace = flag('workspace') ?? process.env.GRIDVIEW_MEDIA_WORKSPACE;
  if (!workspace)
    throw new Error('--workspace (or GRIDVIEW_MEDIA_WORKSPACE) is required.');
  const season = Number(flag('season') ?? '');
  if (!Number.isInteger(season) || season < 1950 || season > 2100) {
    throw new Error('--season must be a year between 1950 and 2100.');
  }
  return {
    command: argv[0] ?? '',
    workspace: new Workspace(workspace, repoRoot),
    season,
    flag,
    has: (name) => argv.includes(`--${name}`),
  };
}

async function discover(args: Args): Promise<number> {
  const discovery = await discoverFormula1(args.season);
  await writeJson(
    args.workspace.stage(SOURCE, args.season, 'discovery'),
    discovery,
  );
  for (const page of discovery.pages)
    console.log(`  ${page.status}  ${page.url}`);
  console.log(`candidates : ${discovery.candidates.length}`);
  console.log(`fallbacks  : ${discovery.fallbacks.length}`);
  printCounts(discovery.candidates.map((c) => [c.kind, 'found']));
  return 0;
}

async function identityFromApi(
  base: string,
  season: number,
): Promise<IdentitySnapshot> {
  const host = new URL(base).hostname;
  const policy = {
    ...FORMULA1_POLICY,
    allowedHosts: [host],
    maxBytes: 5 * 1024 * 1024,
  };
  const read = async <T>(path: string): Promise<T> => {
    const response = await safeGet(
      new URL(`/v1/seasons/${season}/${path}`, base).toString(),
      policy,
    );
    if (response.status !== 200 || response.body === null) {
      throw new Error(`GridView API ${path} answered ${response.status}.`);
    }
    return (JSON.parse(response.body.toString('utf8')) as { data: T }).data;
  };
  const drivers = await read<IdentitySnapshot['drivers']>('drivers');
  const constructors =
    await read<IdentitySnapshot['constructors']>('constructors');
  const calendar = await read<IdentitySnapshot['calendar']>('calendar');
  return {
    season,
    drivers: drivers.map(({ driverId, fullName, constructorId }) => ({
      driverId,
      fullName,
      constructorId,
    })),
    constructors: constructors.map(({ constructorId, name, shortName }) => ({
      constructorId,
      name,
      shortName,
    })),
    calendar: calendar.map(({ round, name, circuitId, eventSlug }) => ({
      round,
      name,
      circuitId,
      eventSlug,
    })),
  };
}

async function map(args: Args): Promise<number> {
  const api = args.flag('identity-api');
  const identityPath = args.workspace.identity(args.season);
  const identity = api
    ? await identityFromApi(api, args.season)
    : await readJson<IdentitySnapshot>(identityPath);
  if (api) await writeJson(identityPath, identity);
  const discovery = await readJson<Discovery>(
    args.workspace.stage(SOURCE, args.season, 'discovery'),
  );
  const mappingPath = args.workspace.stage(SOURCE, args.season, 'mapping');
  const previous = await readJson<MappingEntry[]>(mappingPath, []);
  const entries = mapCandidates(discovery.candidates, identity, previous);
  await writeJson(mappingPath, entries);
  for (const e of entries.filter((x) => x.status === 'unresolved')) {
    console.log(`  UNRESOLVED ${e.sourceKey}: ${e.reason}`);
  }
  printCounts(entries.map((e) => [e.kind, e.status]));
  return 0;
}

async function download(args: Args): Promise<number> {
  const ws = args.workspace;
  const discovery = await readJson<Discovery>(
    ws.stage(SOURCE, args.season, 'discovery'),
  );
  const mapping = await readJson<MappingEntry[]>(
    ws.stage(SOURCE, args.season, 'mapping'),
    [],
  );
  const byKey = new Map(mapping.map((e) => [e.sourceKey, e]));
  const kind = args.flag('kind');
  const limit = Number(args.flag('limit') ?? Infinity);
  const wanted = discovery.candidates
    .filter((c) => !kind || c.kind === kind)
    .filter((c) => {
      const entry = byKey.get(c.sourceKey);
      if (entry?.decision === 'reject') return false;
      return args.has('include-unmapped') || entry?.status === 'mapped';
    })
    .slice(0, limit);
  const jobs: DownloadJob[] = [
    ...discovery.fallbacks.map((f) => {
      const path = ws.fallbackFile(SOURCE, args.season, f.sourceKey);
      return {
        sourceKey: f.sourceKey,
        url: f.originalUrl,
        referencePage: 'fallback (Cloudinary default image)',
        path,
        file: path,
      };
    }),
    ...wanted.map((c) => {
      const file = ws.masterFile(SOURCE, args.season, c.kind, c.sourceKey);
      return {
        sourceKey: c.sourceKey,
        url: c.originalUrl,
        referencePage: c.referencePage,
        path: masterPath(ws.masters, file),
        file,
      };
    }),
  ];
  const provenance = await readJson<Provenance>(ws.provenance, {});
  const { results, provenance: updated } = await downloadAll(
    jobs,
    provenance,
    FORMULA1_POLICY,
  );
  await writeJson(ws.provenance, updated);
  for (const r of results) {
    if (r.outcome !== 'downloaded' && r.outcome !== 'unchanged')
      console.log(
        `  ${r.outcome.toUpperCase()} ${r.sourceKey} ${r.detail ?? ''}`,
      );
  }
  printCounts(results.map((r) => ['download', r.outcome]));
  return results.some(
    (r) => r.outcome === 'host-stopped' || r.outcome === 'failed',
  )
    ? 1
    : 0;
}

async function fallbackPrints(
  args: Args,
  provenance: Provenance,
): Promise<FallbackPrint[]> {
  const discovery = await readJson<Discovery>(
    args.workspace.stage(SOURCE, args.season, 'discovery'),
  );
  const prints: FallbackPrint[] = [];
  for (const f of discovery.fallbacks) {
    const record = provenance[f.sourceKey];
    const bytes = record?.sha256 ? await readIfPresent(record.file) : null;
    if (!bytes || !record?.sha256) continue;
    const input = await inspectMasterInput(bytes, record.file);
    prints.push({
      sha256: record.sha256,
      width: input.width,
      height: input.height,
    });
  }
  return prints;
}

async function review(args: Args): Promise<number> {
  const ws = args.workspace;
  const mapping = await readJson<MappingEntry[]>(
    ws.stage(SOURCE, args.season, 'mapping'),
  );
  const provenance = await readJson<Provenance>(ws.provenance, {});
  const prints = await fallbackPrints(args, provenance);
  if (prints.length === 0)
    console.log(
      '  WARNING no fallback images downloaded; fallback detection is off.',
    );
  const entries: ReviewEntry[] = [];
  for (const entry of mapping) {
    const record = provenance[entry.sourceKey];
    const bytes = record?.sha256
      ? await readIfPresent(masterPath(ws.masters, record.file))
      : null;
    entries.push(await reviewOne(entry, provenance, bytes, prints));
  }
  await writeJson(ws.stage(SOURCE, args.season, 'review'), entries);
  for (const e of entries.filter((x) => x.status !== 'ready')) {
    console.log(
      `  ${e.status.toUpperCase()} ${e.sourceKey}${e.detail ? `: ${e.detail}` : ''}`,
    );
  }
  for (const e of entries.filter((x) => x.status === 'ready')) {
    console.log(`  ready ${e.assetId}  ${e.width}x${e.height}`);
  }
  printCounts(entries.map((e) => [e.kind, e.status]));
  return 0;
}

async function draft(args: Args): Promise<number> {
  const ws = args.workspace;
  const discovery = await readJson<Discovery>(
    ws.stage(SOURCE, args.season, 'discovery'),
  );
  const mapping = await readJson<MappingEntry[]>(
    ws.stage(SOURCE, args.season, 'mapping'),
  );
  const reviews = new Map(
    (
      await readJson<ReviewEntry[]>(ws.stage(SOURCE, args.season, 'review'))
    ).map((r) => [r.sourceKey, r]),
  );
  const candidates = new Map(discovery.candidates.map((c) => [c.sourceKey, c]));
  const provenance = await readJson<Provenance>(ws.provenance, {});
  const accepted = mapping.filter(
    (e) =>
      e.decision === 'accept' && reviews.get(e.sourceKey)?.status === 'ready',
  );
  const records = accepted.map((e) =>
    draftRightsRecord(
      e,
      candidates.get(e.sourceKey)!,
      reviews.get(e.sourceKey)!,
      provenance,
    ),
  );
  await writeJson(ws.draft(`media-rights.${SOURCE}-${args.season}.json`), {
    kind: 'media-rights',
    status: 'development',
    note: 'DRAFT generated by the media importer. Every record is pending and unapproved. Rights are a human decision recorded in content/media/media-rights.json.',
    assets: records,
  });
  await writeJson(
    ws.draft(`catalog-${args.season}.${SOURCE}.json`),
    draftCatalogAssociations(args.season, accepted),
  );
  console.log(`accepted and ready : ${accepted.length}`);
  console.log(`drafts written     : ${ws.draft('')}`);
  if (accepted.length === 0)
    console.log(
      'Set "decision": "accept" in mapping.json for the candidates you confirmed, then re-run review and draft.',
    );
  return 0;
}

function printCounts(rows: readonly (readonly [string, string])[]): void {
  const counts = new Map<string, number>();
  for (const [a, b] of rows)
    counts.set(`${a} ${b}`, (counts.get(`${a} ${b}`) ?? 0) + 1);
  for (const [key, n] of [...counts].sort())
    console.log(`  ${String(n).padStart(3)}  ${key}`);
}

const COMMANDS: Record<string, (args: Args) => Promise<number>> = {
  discover,
  map,
  download,
  review,
  draft,
};

async function main(): Promise<number> {
  const argv = process.argv.slice(2);
  const run = COMMANDS[argv[0] ?? ''];
  if (!run) {
    console.error(
      `Usage: import-cli.ts <${Object.keys(COMMANDS).join('|')}> --workspace <dir> --season <year>`,
    );
    return 2;
  }
  return run(parseArgs(argv));
}

main().then(
  (code) => process.exit(code),
  (error: unknown) => {
    console.error(error instanceof Error ? error.message : String(error));
    process.exit(1);
  },
);
