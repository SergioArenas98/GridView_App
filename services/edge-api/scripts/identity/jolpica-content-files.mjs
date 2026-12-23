// File access for the Jolpica-first content rule: extraction of the pinned
// values from a custody capture, the committed values file, the published
// files and their repository formatting. Shared by the CLI and its test.
import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { join, resolve } from 'node:path';
import tzlookup from 'tz-lookup';
import { checkedZone, deriveJolpicaContent } from './jolpica-content-rules.mjs';
import { capturedSeason } from './season-content-rules.mjs';

export const repoRoot = resolve(import.meta.dirname, '../../../..');
/**
 * Every published season's pinned Jolpica values, ascending. A new season adds
 * one entry here, with the values.json of its own capture.
 */
export const pinnedSeasons = Object.freeze([
  Object.freeze({
    season: 2026,
    values:
      'docs/operations/curated-content-2026-12/jolpica-2026-12-20/values.json',
  }),
]);
export const registryFiles = Object.freeze({
  'driver-registry': 'content/registries/drivers.json',
  'constructor-registry': 'content/registries/constructors.json',
  'circuit-registry': 'content/registries/circuits.json',
});
/** One season's own files that hold Jolpica values. */
export const seasonFiles = (season) => ({
  'event-display-names': `content/seasons/${season}/event-display-names.json`,
  'provider-mappings': `content/seasons/${season}/provider-mappings.json`,
  'provider-evidence': `content/seasons/${season}/provider-evidence.json`,
});

/** The 2026 pinned values. */
export const valuesFile = join(repoRoot, pinnedSeasons[0].values);

const sha256 = (bytes) => createHash('sha256').update(bytes).digest('hex');

/** A capture folder's manifest and a reader that checks each body against it. */
function captureFolder(root, folder, manifestName) {
  const manifestBytes = readFileSync(join(root, folder, manifestName));
  const manifest = JSON.parse(manifestBytes.toString('utf8'));
  const body = (file) => {
    const entry = manifest.responses.find((r) => r.file === file);
    if (!entry || entry.status !== 200)
      throw Error(`${folder}/${file} is not a recorded 200 response`);
    const bytes = readFileSync(join(root, folder, file));
    if (sha256(bytes) !== entry.sha256 || bytes.length !== entry.byteLength)
      throw Error(`${folder}/${file} does not match its recorded digest`);
    return { entry, data: JSON.parse(bytes.toString('utf8')).MRData };
  };
  return { manifest, manifestSha256: sha256(manifestBytes), body };
}

/**
 * Extracts the values the rule reads from one complete operator capture
 * (`capture/` in the 2026-11-23 format plus `circuit-history/`), checking
 * every body against the capture's own digests. Only the fields the rule uses
 * are kept, exactly as Jolpica writes them. No response body is copied, so no
 * captured response enters the repository (test/season-batch/tracked-data).
 */
export function extractPinnedValues(captureRoot) {
  const capture = captureFolder(captureRoot, 'capture', 'capture.json');
  const history = captureFolder(
    captureRoot,
    'circuit-history',
    'circuit-history.json',
  );
  const responses = [];
  const take = (source, file) => {
    const { entry, data } = source.body(file);
    responses.push({
      url: entry.url,
      byteLength: entry.byteLength,
      sha256: entry.sha256,
    });
    return data;
  };
  // One page must hold the whole inventory: a missing driver would look like
  // one who left.
  const whole = (data, rows) => {
    if (Number(data.total) !== rows.length)
      throw Error(`incomplete inventory: ${rows.length} of ${data.total}`);
    return rows;
  };
  const inventory = (file, rowsOf) => {
    const data = take(capture, file);
    return whole(data, rowsOf(data));
  };
  const driverFields = [
    'driverId',
    'permanentNumber',
    'code',
    'givenName',
    'familyName',
    'dateOfBirth',
    'nationality',
  ];
  const drivers = inventory('drivers.json', (d) => d.DriverTable.Drivers).map(
    (row) =>
      Object.fromEntries(
        driverFields.flatMap((k) => (k in row ? [[k, row[k]]] : [])),
      ),
  );
  const constructors = inventory(
    'constructors.json',
    (d) => d.ConstructorTable.Constructors,
  ).map(({ constructorId, name, nationality }) => ({
    constructorId,
    name,
    nationality,
  }));
  const circuits = inventory(
    'circuits.json',
    (d) => d.CircuitTable.Circuits,
  ).map(({ circuitId, circuitName, Location }) => ({
    circuitId,
    circuitName,
    lat: Location.lat,
    long: Location.long,
    locality: Location.locality,
    country: Location.country,
  }));
  const races = inventory('calendar.json', (d) => d.RaceTable.Races).map(
    (r) => ({
      round: r.round,
      raceName: r.raceName,
      circuitId: r.Circuit.circuitId,
    }),
  );
  const circuitFirstSeason = {};
  for (const entry of history.manifest.responses) {
    const id = entry.file.slice(0, -'.json'.length);
    const first = take(history, entry.file).RaceTable.Races;
    if (first.length !== 1) throw Error(`${id}: no earliest race`);
    circuitFirstSeason[id] = first[0].season;
  }
  return {
    kind: 'gridview-jolpica-pinned-values',
    schemaVersion: 1,
    note:
      'The Jolpica F1 values the published identity files are generated from (ADR 0033 amendment A1), ' +
      'extracted by scripts/identity/jolpica-content.mjs --extract from the complete operator capture ' +
      `of ${capture.manifest.observedAt.slice(0, 10)}, which stays in custody. Each value is exactly as Jolpica writes it. Data from ` +
      'Jolpica F1 (https://github.com/jolpica/jolpica-f1), available under CC BY-NC-SA 4.0 ' +
      '(https://creativecommons.org/licenses/by-nc-sa/4.0/); ShareAlike: this file stays available ' +
      'under the same licence, with this attribution retained (ADR 0019).',
    source: {
      captureObservedAt: capture.manifest.observedAt,
      captureJsonSha256: capture.manifestSha256,
      circuitHistoryJsonSha256: history.manifestSha256,
      responses,
    },
    drivers,
    constructors,
    circuits,
    races,
    circuitFirstSeason,
  };
}

/** The committed pinned values. */
export function loadPinnedJolpica(file = valuesFile) {
  const values = JSON.parse(readFileSync(file, 'utf8'));
  if (
    values.kind !== 'gridview-jolpica-pinned-values' ||
    values.schemaVersion !== 1
  )
    throw Error('not a pinned Jolpica values file');
  return values;
}

const parseAll = (root, files) =>
  Object.fromEntries(
    Object.entries(files).map(([kind, path]) => [
      kind,
      JSON.parse(readFileSync(join(root, path), 'utf8')),
    ]),
  );

/** The published files of `pinned`'s seasons, each with its pinned values. */
export function loadPublished(root = repoRoot, pinned = pinnedSeasons) {
  return {
    registries: parseAll(root, registryFiles),
    seasons: pinned.map(({ season, values }) => {
      const jolpica = loadPinnedJolpica(join(root, values));
      const captured = capturedSeason(jolpica);
      if (captured !== season)
        throw new Error(`${values} is a capture of ${captured}, not ${season}`);
      return {
        season,
        documents: parseAll(root, seasonFiles(season)),
        jolpica,
      };
    }),
  };
}

/** Each published file's path and the exact text the rule gives it. */
export function derivedFiles(published) {
  const { registries, seasons } = deriveJolpicaContent(published, zoneOf);
  const files = (paths, documents) =>
    Object.entries(paths).map(([kind, path]) => ({
      path,
      text: formatPublished(kind, documents[kind]),
    }));
  return [
    ...files(registryFiles, registries),
    ...seasons.flatMap((s) => files(seasonFiles(s.season), s.documents)),
  ];
}

/** Serializes one published file the way the repository formats it. */
export function formatPublished(kind, document) {
  if (kind !== 'event-display-names')
    return JSON.stringify(document, null, 2) + '\n';
  const { events, ...head } = document;
  const top = JSON.stringify(head, null, 2).slice(0, -2);
  const rows = events.map(
    (e) =>
      `    ${JSON.stringify(e).replace(/^\{/, '{ ').replace(/\}$/, ' }').replace(/":"/g, '": "').replace(/","/g, '", "')}`,
  );
  return `${top},\n  "events": [\n${rows.join(',\n')}\n  ]\n}\n`;
}

/** The zone at a point: tz-lookup (timezone-boundary-builder data, ODbL 1.0). */
export const zoneOf = (lat, lon) =>
  checkedZone(tzlookup(lat, lon), `${lat},${lon}`);
