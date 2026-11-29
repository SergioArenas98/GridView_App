// GridView media publication CLI.
//
//   node --experimental-strip-types scripts/media/cli.ts dry-run \
//     --base-url https://media.example.test --out .media-out \
//     [--register <file>] [--masters <workspace>/masters]
//
//   node --experimental-strip-types scripts/media/cli.ts publish \
//     --target staging --bucket <name> --base-url https://... \
//     [--masters <dir>] [--upload] [--production-authorised]
//
// `dry-run` needs no Cloudflare credential, no bucket and no network, and is what
// CI runs. `publish` without `--upload` only plans: it reads the bucket (HEAD)
// and reports which objects are new, already present or in conflict. Only
// `--upload` writes. Production additionally needs `--production-authorised`.
// R2 credentials come from R2_ACCOUNT_ID, R2_ACCESS_KEY_ID and
// R2_SECRET_ACCESS_KEY and are never printed.

import { mkdir, writeFile } from 'node:fs/promises';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

import { MEDIA_INPUT_POLICY } from './input-policy.ts';
import {
  publishMedia,
  type MediaObjectStore,
  type PublicationReport,
} from './publish.ts';
import { R2ObjectStore, r2CredentialsFromEnv } from './r2-store.ts';
import { loadRightsRegister } from './register.ts';
import { sourceMasterAccess } from './source-files.ts';

const here = dirname(fileURLToPath(import.meta.url));
const repoRoot = resolve(here, '..', '..', '..', '..');
const defaultRegisterPath = join(
  repoRoot,
  'content',
  'media',
  'media-rights.json',
);

interface Options {
  readonly command: string;
  readonly baseUrl: string;
  readonly registerPath: string;
  readonly mastersRoot: string | undefined;
  readonly outDir: string;
  readonly target: 'staging' | 'production';
  readonly territory: string;
  readonly bucket: string;
  readonly upload: boolean;
  readonly productionAuthorised: boolean;
}

function parseArgs(argv: readonly string[]): Options {
  const command = argv[0] ?? 'dry-run';
  const flag = (name: string, fallback: string): string => {
    const index = argv.indexOf(`--${name}`);
    return index >= 0 && argv[index + 1] ? argv[index + 1]! : fallback;
  };
  const target = flag('target', 'staging');
  if (target !== 'staging' && target !== 'production') {
    throw new Error(
      `Unknown --target "${target}"; expected staging or production.`,
    );
  }
  const masters = flag('masters', '');
  return {
    command,
    baseUrl: flag('base-url', ''),
    registerPath: resolve(flag('register', defaultRegisterPath)),
    mastersRoot: masters ? resolve(masters) : undefined,
    outDir: resolve(flag('out', join(repoRoot, '.media-out'))),
    target,
    territory: flag('territory', 'WORLDWIDE'),
    bucket: flag('bucket', ''),
    upload: argv.includes('--upload'),
    productionAuthorised: argv.includes('--production-authorised'),
  };
}

function report(result: PublicationReport): number {
  console.log(`target        : ${result.target}`);
  console.log(`outcome       : ${result.outcome}`);
  console.log(`uploaded      : ${result.uploaded}`);
  console.log(`assets        : ${result.assets.length}`);
  console.log(`objects       : ${result.objects.length}`);
  for (const object of result.objects) {
    console.log(
      `  ${object.objectKey}  ${object.contentHash.slice(0, 16)}  ${object.bytes}B`,
    );
  }
  for (const descriptor of result.descriptors) {
    console.log(
      `  ${descriptor.objectKey}  ${descriptor.contentHash.slice(0, 16)}`,
    );
  }
  for (const refusal of result.refusals) {
    console.error(
      `REFUSED ${refusal.assetId}: ${refusal.code} - ${refusal.detail}`,
    );
  }
  for (const collision of result.keyCollisions) {
    console.error(
      `KEY COLLISION ${collision.objectKey}: ${collision.assetIds.join(', ')}`,
    );
  }
  if (result.reason) console.error(result.reason);
  return result.outcome === 'dry-run' || result.outcome === 'uploaded' ? 0 : 1;
}

/// Read-only comparison of the plan with the bucket.
async function planAgainstStore(
  result: PublicationReport,
  store: MediaObjectStore,
): Promise<number> {
  let conflicts = 0;
  const planned = [...result.objects, ...result.descriptors];
  for (const { objectKey, contentHash } of planned) {
    const existing = await store.head(objectKey);
    const state =
      existing === null
        ? 'new'
        : existing.contentHash === contentHash
          ? 'present'
          : 'CONFLICT';
    if (state === 'CONFLICT') conflicts++;
    console.log(`  ${state.padEnd(8)} ${objectKey}`);
  }
  console.log(
    conflicts === 0
      ? 'plan          : no conflicts; re-run with --upload to write'
      : `plan          : ${conflicts} conflict(s); nothing can be uploaded`,
  );
  return conflicts === 0 ? 0 : 1;
}

function r2Store(options: Options): R2ObjectStore | string {
  if (!options.bucket) return '--bucket is required for publish.';
  const credentials = r2CredentialsFromEnv(process.env);
  if ('missing' in credentials) {
    return `Missing environment variable(s): ${credentials.missing.join(', ')}.`;
  }
  return new R2ObjectStore({ ...credentials, bucket: options.bucket });
}

async function main(): Promise<number> {
  const options = parseArgs(process.argv.slice(2));
  if (options.command !== 'dry-run' && options.command !== 'publish') {
    console.error(
      `Unknown command "${options.command}"; expected dry-run or publish.`,
    );
    return 2;
  }
  if (!options.baseUrl) {
    console.error('--base-url is required (an absolute https URL).');
    return 2;
  }
  const publishing = options.command === 'publish';
  const store = publishing ? r2Store(options) : undefined;
  if (typeof store === 'string') {
    console.error(store);
    return 2;
  }

  // Schema-validated before anything is processed; a malformed register stops
  // here with every problem listed and nothing written.
  const register = await loadRightsRegister(options.registerPath);
  // `sourceFile` is relative to the masters root: the register's directory by
  // default, or the external operator workspace given with --masters, in which
  // case every record must pin its master with sourceSha256.
  const masters = sourceMasterAccess(
    options.registerPath,
    MEDIA_INPUT_POLICY,
    options.mastersRoot,
  );
  const upload = publishing && options.upload;
  const result = await publishMedia({
    register,
    use: { commercial: true, territory: options.territory, at: new Date() },
    target: options.target,
    publicBaseUrl: options.baseUrl,
    readMaster: masters.read,
    probeMaster: masters.probe,
    upload,
    store,
    productionAuthorised: options.productionAuthorised,
    requireSourceSha256: options.mastersRoot !== undefined,
  });

  await mkdir(options.outDir, { recursive: true });
  await writeJson(options.outDir, 'media-manifest.json', {
    assets: result.assets,
  });
  await writeJson(options.outDir, 'object-inventory.json', result.objects);
  if (result.uploaded) {
    // The upload record (ADR 0032 D9): what was verified in which bucket.
    await writeJson(options.outDir, 'upload-record.json', {
      target: result.target,
      bucket: options.bucket,
      verifiedAt: new Date().toISOString(),
      objects: result.objects,
      descriptors: result.descriptors,
    });
  }
  console.log(`written       : ${options.outDir}`);
  const code = report(result);
  if (code !== 0 || !publishing || upload || store === undefined) return code;
  return planAgainstStore(result, store);
}

async function writeJson(dir: string, name: string, value: unknown) {
  await writeFile(
    join(dir, name),
    `${JSON.stringify(value, null, 2)}\n`,
    'utf8',
  );
}

main().then(
  (code) => process.exit(code),
  (error: unknown) => {
    console.error(error instanceof Error ? error.message : String(error));
    process.exit(1);
  },
);
