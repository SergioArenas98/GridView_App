// Applies the Jolpica-first content rule (ADR 0033 amendment A1) to the
// published files, from the pinned Jolpica F1 values. Offline: it sends
// nothing.
//
//   node scripts/identity/jolpica-content.mjs --extract <capture root>
//     writes docs/operations/curated-content-2026-12/jolpica-2026-12-20/values.json
//     from a complete custody capture (capture/ and circuit-history/).
//   node scripts/identity/jolpica-content.mjs [--write]
//     applies values.json to the published files. Without --write it checks:
//     exit 0 when every file already equals the rule's output, 1 (with the
//     differing files listed) otherwise.
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { deriveJolpicaContent } from './jolpica-content-rules.mjs';
import {
  extractPinnedValues,
  formatPublished,
  loadPinnedJolpica,
  publishedFiles,
  repoRoot,
  valuesFile,
  zoneOf,
} from './jolpica-content-files.mjs';

const usage =
  'Usage: node scripts/identity/jolpica-content.mjs [--write] | --extract <capture root>';
const args = process.argv.slice(2);
if (args[0] === '--extract') {
  if (args.length !== 2) throw Error(usage);
  const values = extractPinnedValues(args[1]);
  writeFileSync(valuesFile, JSON.stringify(values, null, 2) + '\n');
  console.log(`wrote ${valuesFile}`);
  process.exit(0);
}
if (args.some((a) => a !== '--write')) throw Error(usage);
const write = args.includes('--write');
const documents = Object.fromEntries(
  Object.entries(publishedFiles).map(([kind, path]) => [
    kind,
    JSON.parse(readFileSync(join(repoRoot, path), 'utf8')),
  ]),
);
const next = deriveJolpicaContent(documents, loadPinnedJolpica(), zoneOf);
const differing = [];
for (const [kind, path] of Object.entries(publishedFiles)) {
  const text = formatPublished(kind, next[kind]);
  if (text === readFileSync(join(repoRoot, path), 'utf8')) continue;
  differing.push(path);
  if (write) writeFileSync(join(repoRoot, path), text);
}
if (write)
  console.log(
    differing.length ? `wrote ${differing.join(', ')}` : 'already current',
  );
else if (differing.length) {
  console.error(`not current: ${differing.join(', ')}`);
  process.exitCode = 1;
} else console.log('all published Jolpica fields equal the pinned values');
