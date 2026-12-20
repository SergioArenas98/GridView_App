// The curated base import (ADR 0033 step 5): builds the reviewed import-base
// request for one environment from the published files at one commit, and
// rehearses it offline on the environment's active revision. Sends nothing.
//
//   node scripts/identity/curated-base-import.mjs --environment staging|production \
//     --parent-export <custody export of the active revision> --out <new directory> \
//     [--commit <full commit ID, default HEAD>] [--operation-id <uuid>]
//
// Writes, never overwriting: import-base-request.json (submit it with
// `cli.mjs import-base --file`), rehearsal.json (sizes, admission and the
// field-level change of every driver, team and circuit) and
// rehearsal-export.json (the child revision as an export, for a local
// season-batch dry run only; never imported anywhere).
import { build } from 'esbuild';
import { execFileSync } from 'node:child_process';
import { randomUUID } from 'node:crypto';
import { mkdtemp, mkdir, readFile, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { pathToFileURL } from 'node:url';
import { loadPublishedCorpus } from './corpus.mjs';

const usage =
  'Usage: node scripts/identity/curated-base-import.mjs --environment staging|production --parent-export <file> --out <new directory> [--commit <sha>] [--operation-id <uuid>]';
const args = process.argv.slice(2);
const options = {};
for (let i = 0; i < args.length; i += 2) {
  const name = args[i]?.replace(/^--/, '');
  if (
    !['environment', 'parent-export', 'out', 'commit', 'operation-id'].includes(
      name,
    ) ||
    args[i + 1] === undefined ||
    name in options
  )
    throw Error(usage);
  options[name] = args[i + 1];
}
if (
  !['staging', 'production'].includes(options.environment) ||
  !options['parent-export'] ||
  !options.out
)
  throw Error(usage);
const operationId = options['operation-id'] ?? randomUUID();
if (
  !/^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/.test(
    operationId,
  )
)
  throw Error('--operation-id must be a v4 UUID');
globalThis.fetch = () => {
  throw Error('The curated base-import builder never sends a request');
};

const edgeApi = resolve(import.meta.dirname, '../..');
const commit = execFileSync(
  'git',
  ['rev-parse', '--verify', (options.commit ?? 'HEAD') + '^{commit}'],
  { cwd: edgeApi, encoding: 'utf8' },
).trim();
const sources = loadPublishedCorpus(commit);
const out = resolve(options.out);
await mkdir(out, { recursive: false });

const temp = await mkdtemp(join(tmpdir(), 'gridview-curated-import-'));
try {
  const module = join(temp, 'curated-base-import.mjs');
  await build({
    absWorkingDir: edgeApi,
    entryPoints: ['scripts/identity/curated-base-import.ts'],
    bundle: true,
    platform: 'node',
    format: 'esm',
    outfile: module,
    logLevel: 'silent',
  });
  const { buildCuratedBaseImport } = await import(pathToFileURL(module).href);
  const result = await buildCuratedBaseImport({
    environment: options.environment,
    parentExport: new Uint8Array(await readFile(options['parent-export'])),
    sources,
    operationId,
    decidedAt: new Date().toISOString().slice(0, 19) + 'Z',
  });
  const write = (name, text) =>
    writeFile(join(out, name), text, { flag: 'wx' });
  await write('import-base-request.json', result.requestText);
  await write(
    'rehearsal.json',
    JSON.stringify(result.rehearsal, null, 2) + '\n',
  );
  await write('rehearsal-export.json', result.childExportText);
  const { changes, ...summary } = result.rehearsal;
  console.log(
    JSON.stringify({
      ...summary,
      changed: Object.fromEntries(
        Object.entries(changes).map(([k, v]) => [k, Object.keys(v).length]),
      ),
      out,
    }),
  );
} finally {
  await rm(temp, { recursive: true, force: true });
}
