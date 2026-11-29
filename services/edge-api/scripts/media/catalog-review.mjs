// The reviewer report for curated season media (ADR 0032 D2): every media
// descriptor added, changed or removed since a base Git revision, and every
// season whose curated catalog references it. A new version of a shared
// descriptor changes the image for all of those seasons, so a reviewer
// confirms the change is valid for each one; if any must keep the old image,
// the change needs a new asset id instead.
//
// Usage (from services/edge-api):
//   npm run media:catalog-review                  # base: origin/master
//   npm run media:catalog-review -- --base <ref>
//
// Read-only: it runs `git show` / `git ls-tree` and reads files. It writes
// nothing and contacts no network service.

import { execFileSync } from 'node:child_process';
import { readFileSync, readdirSync, existsSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

import {
  CATALOG_DIRECTORY,
  DESCRIPTOR_SOURCE_PATH,
  affectedSeasonsReport,
  formatAffectedSeasonsReport,
} from '../lib/media-content-rules.mjs';

const here = dirname(fileURLToPath(import.meta.url));
const repoRoot = join(here, '..', '..', '..', '..');
const SAFE_REF = /^[A-Za-z0-9][A-Za-z0-9._/-]{0,199}$/;

function parseBase(argv) {
  const index = argv.indexOf('--base');
  const ref = index === -1 ? 'origin/master' : argv[index + 1];
  if (typeof ref !== 'string' || !SAFE_REF.test(ref) || ref.includes('..')) {
    throw new Error(
      '--base must name a Git revision, for example origin/master',
    );
  }
  return ref;
}

function git(args) {
  return execFileSync('git', args, {
    cwd: repoRoot,
    encoding: 'utf8',
    stdio: ['ignore', 'pipe', 'pipe'],
  });
}

/** A JSON file at `ref`, or `null` when it does not exist there. */
function jsonAt(ref, path) {
  let listed;
  try {
    listed = git(['ls-tree', '--name-only', ref, '--', path]).trim();
  } catch {
    throw new Error(`Cannot read Git revision ${ref}`);
  }
  if (listed === '') return null;
  return JSON.parse(git(['show', `${ref}:${path}`]));
}

function catalogsAt(ref) {
  const names = git([
    'ls-tree',
    '--name-only',
    ref,
    '--',
    `${CATALOG_DIRECTORY}/`,
  ])
    .split('\n')
    .filter((name) => name.endsWith('.json'));
  return names.map((name) => JSON.parse(git(['show', `${ref}:${name}`])));
}

function headCatalogs() {
  const dir = join(repoRoot, CATALOG_DIRECTORY);
  if (!existsSync(dir)) return [];
  return readdirSync(dir)
    .filter((name) => name.endsWith('.json'))
    .sort()
    .map((name) => JSON.parse(readFileSync(join(dir, name), 'utf8')));
}

function headDescriptors() {
  const file = join(repoRoot, DESCRIPTOR_SOURCE_PATH);
  if (!existsSync(file)) return [];
  return JSON.parse(readFileSync(file, 'utf8')).assets;
}

try {
  const ref = parseBase(process.argv.slice(2));
  const entries = affectedSeasonsReport({
    base: jsonAt(ref, DESCRIPTOR_SOURCE_PATH)?.assets ?? [],
    head: headDescriptors(),
    catalogs: [...catalogsAt(ref), ...headCatalogs()],
  });
  process.stdout.write(`Media descriptor review against ${ref}\n`);
  process.stdout.write(formatAffectedSeasonsReport(entries));
} catch (error) {
  process.stderr.write(
    `media:catalog-review failed: ${error instanceof Error ? error.message : 'unknown error'}\n`,
  );
  process.exit(1);
}
