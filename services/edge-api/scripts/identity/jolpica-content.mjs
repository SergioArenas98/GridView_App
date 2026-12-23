// Applies the Jolpica-first content rule (ADR 0033 amendment A1) to the
// published files of every pinned season (`pinnedSeasons` in
// jolpica-content-files.mjs). Offline: it sends nothing.
//
//   node scripts/identity/jolpica-content.mjs --extract <capture root>
//     writes the pinned values.json of the season the capture is of, from a
//     complete custody capture (capture/ and circuit-history/).
//   node scripts/identity/jolpica-content.mjs [--write]
//     applies the pinned values to the published files. Without --write it
//     checks: exit 0 when every file already equals the rule's output, 1 (with
//     the differing files listed) otherwise.
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import {
  derivedFiles,
  extractPinnedValues,
  loadPublished,
  pinnedSeasons,
  repoRoot,
} from './jolpica-content-files.mjs';
import { capturedSeason } from './season-content-rules.mjs';

const usage =
  'Usage: node scripts/identity/jolpica-content.mjs [--write] | --extract <capture root>';
const args = process.argv.slice(2);
if (args[0] === '--extract') {
  if (args.length !== 2) throw Error(usage);
  const values = extractPinnedValues(args[1]);
  const season = capturedSeason(values);
  const pinned = pinnedSeasons.find((p) => p.season === season);
  if (!pinned)
    throw Error(`The capture is of ${season}: add it to pinnedSeasons first`);
  const file = join(repoRoot, pinned.values);
  writeFileSync(file, JSON.stringify(values, null, 2) + '\n');
  console.log(`wrote ${file}`);
  process.exit(0);
}
if (args.some((a) => a !== '--write')) throw Error(usage);
const write = args.includes('--write');
const differing = derivedFiles(loadPublished()).filter(
  ({ path, text }) => text !== readFileSync(join(repoRoot, path), 'utf8'),
);
const names = differing.map(({ path }) => path).join(', ');
if (write) {
  for (const { path, text } of differing)
    writeFileSync(join(repoRoot, path), text);
  console.log(differing.length ? `wrote ${names}` : 'already current');
} else if (differing.length) {
  console.error(`not current: ${names}`);
  process.exitCode = 1;
} else {
  const seasons = pinnedSeasons.map((p) => p.season).join(', ');
  console.log(
    `all published Jolpica fields equal the pinned values: ${seasons}`,
  );
}
