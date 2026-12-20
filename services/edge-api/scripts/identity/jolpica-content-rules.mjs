// The Jolpica-first content rule (owner decision 2026-12-20, ADR 0033
// amendment A1): every published identity field that Jolpica F1 provides is
// copied by software from the pinned values, never typed by hand. Manual
// values remain only where Jolpica has no such field.
//
// Pure: `deriveJolpicaContent` takes the parsed published documents, the
// pinned Jolpica values (`jolpica-2026-12-20/values.json`, extracted from the
// custody capture by `jolpica-content.mjs --extract`) and a zone lookup, and
// returns new documents. It never
// changes its input. `scripts/identity/jolpica-content.mjs` applies it to the
// repository; `test/identity/catalog/jolpica-content.test.ts` proves the
// committed files equal its output.

/** CC BY-NC-SA 4.0 attribution and ShareAlike notice (ADR 0019 D5). */
export const jolpicaLicenceNotice =
  'Licence (ADR 0019): values with jolpica or derived provenance are adapted from Jolpica F1 ' +
  '(https://github.com/jolpica/jolpica-f1) and are available under CC BY-NC-SA 4.0 ' +
  '(https://creativecommons.org/licenses/by-nc-sa/4.0/). ShareAlike: this adapted material, and any ' +
  'dataset derived from it, stays available under the same licence, with this attribution retained; ' +
  'per-source attribution is in content/attribution/data-sources.json. GridView transforms and ' +
  'normalizes the data and is unofficial, not affiliated with Formula 1 or the FIA.';

/** ODbL 1.0 notice for the zone derivation (ODbL section 4.3, Produced Work). */
export const zoneDataNotice =
  'Time zones (derived provenance) are looked up from the Jolpica F1 coordinates in data from ' +
  'timezone-boundary-builder by Evan Siroky (https://github.com/evansiroky/timezone-boundary-builder), ' +
  'made available under the Open Database License (ODbL) 1.0 ' +
  '(https://opendatacommons.org/licenses/odbl/1-0/), through the tz-lookup package.';

const evidenceDir =
  'docs/operations/curated-content-2026-12/jolpica-2026-12-20/';

/** A Jolpica identifier to its GridView id, for one entity kind. */
function targets(mappings, entity, providerField) {
  const map = new Map();
  for (const m of mappings.mappings)
    if (
      m.source === 'jolpica' &&
      m.entity === entity &&
      m.providerField === providerField
    )
      map.set(m.gridviewId, m.providerValue);
  return map;
}

function one(rows, key, value, what) {
  const found = rows.filter((r) => r[key] === value);
  if (found.length !== 1)
    throw new Error(`Jolpica ${what} ${String(value)}: ${found.length} rows`);
  return found[0];
}

/**
 * `{...row, ...changes}`, keeping the row's key order. A new key goes right
 * after its anchor in `after` (anchors may chain), else at the end.
 */
function withValues(row, changes, after = {}) {
  const out = {};
  const place = (key) => {
    for (const [extra, anchor] of Object.entries(after))
      if (
        anchor === key &&
        !Object.hasOwn(row, extra) &&
        !Object.hasOwn(out, extra)
      ) {
        out[extra] = changes[extra];
        place(extra);
      }
  };
  for (const [key, value] of Object.entries(row)) {
    out[key] = Object.hasOwn(changes, key) ? changes[key] : value;
    place(key);
  }
  for (const [key, value] of Object.entries(changes))
    if (!Object.hasOwn(out, key)) out[key] = value;
  return out;
}

/** A row's own provenance overrides, with `fields` set to `source`; dropped when empty. */
function overrides(row, fields, source) {
  const next = { ...(row.provenance ?? {}) };
  for (const f of fields) delete next[f];
  for (const f of fields.filter((x) => source[x])) next[f] = source[f];
  return next;
}

function placeProvenance(row, provenance) {
  const { provenance: _old, ...rest } = row;
  void _old;
  if (Object.keys(provenance).length === 0) return rest;
  const out = {};
  for (const [key, value] of Object.entries(rest)) {
    out[key] = value;
    if (key === 'fullName' || (key === 'name' && !('fullName' in rest)))
      out.provenance = provenance;
  }
  if (!('provenance' in out)) out.provenance = provenance;
  return out;
}

function drivers(document, jolpica, mappings) {
  const ids = targets(mappings, 'driver', 'driverId');
  const rows = jolpica.drivers;
  return {
    ...document,
    fieldProvenance: {
      fullName: 'derived',
      givenName: 'jolpica',
      familyName: 'jolpica',
      shortCode: 'jolpica',
      permanentNumber: 'jolpica',
      nationality: 'jolpica',
      countryCode: 'manual',
      dateOfBirth: 'jolpica',
      placeOfBirth: 'manual',
    },
    drivers: document.drivers.map((row) => {
      const key = ids.get(row.id);
      if (key === undefined) {
        // No 2026 Jolpica identity (Jack Doohan): identity only, by hand.
        if (
          Object.keys(row).some(
            (k) => !['id', 'fullName', 'provenance'].includes(k),
          )
        )
          throw new Error(`${row.id} has facts but no Jolpica mapping`);
        return placeProvenance(row, { fullName: 'manual' });
      }
      const p = one(rows, 'driverId', key, 'driver');
      const changes = {
        fullName: `${p.givenName} ${p.familyName}`,
        givenName: p.givenName,
        familyName: p.familyName,
        shortCode: p.code,
        nationality: p.nationality,
        dateOfBirth: p.dateOfBirth,
      };
      const manual = {};
      if (p.permanentNumber === undefined) {
        // Jolpica has no number for this driver: the FIA entry-list number stays.
        if (typeof row.permanentNumber !== 'number')
          throw new Error(`${row.id}: no number anywhere`);
        manual.permanentNumber = 'manual';
      } else changes.permanentNumber = Number(p.permanentNumber);
      for (const [field, value] of Object.entries(changes))
        if (typeof value !== 'string' && typeof value !== 'number')
          throw new Error(`Jolpica ${key}.${field} is missing`);
      const next = withValues(row, changes);
      return placeProvenance(
        next,
        overrides(
          next,
          [
            'fullName',
            'givenName',
            'familyName',
            'shortCode',
            'permanentNumber',
            'nationality',
            'dateOfBirth',
          ],
          manual,
        ),
      );
    }),
  };
}

function constructors(document, jolpica, mappings) {
  const ids = targets(mappings, 'constructor', 'constructorId');
  const rows = jolpica.constructors;
  return {
    ...document,
    fieldProvenance: {
      name: 'jolpica',
      shortName: 'manual',
      nationality: 'jolpica',
      countryCode: 'manual',
      colorPrimary: 'manual',
    },
    constructors: document.constructors.map((row) => {
      const p = one(rows, 'constructorId', ids.get(row.id), 'constructor');
      return withValues(row, { name: p.name, nationality: p.nationality });
    }),
  };
}

function circuits(document, jolpica, mappings, zoneOf) {
  const ids = targets(mappings, 'circuit', 'circuitId');
  const rows = jolpica.circuits;
  return {
    ...document,
    fieldProvenance: {
      name: 'jolpica',
      timezone: 'derived',
      locality: 'jolpica',
      country: 'jolpica',
      countryCode: 'manual',
      latitude: 'jolpica',
      longitude: 'jolpica',
      lengthMeters: 'manual',
      firstGrandPrixYear: 'jolpica',
      lapRecord: 'manual',
    },
    circuits: document.circuits.map((row) => {
      const key = ids.get(row.id);
      const p = one(rows, 'circuitId', key, 'circuit');
      const latitude = Number(p.lat);
      const longitude = Number(p.long);
      if (!Number.isFinite(latitude) || !Number.isFinite(longitude))
        throw new Error(`Jolpica ${key} has no coordinates`);
      const season = jolpica.circuitFirstSeason[key];
      if (typeof season !== 'string')
        throw new Error(`Jolpica ${key} history is missing`);
      const first = Number(season);
      if (!Number.isInteger(first))
        throw new Error(`Jolpica ${key} first season is invalid`);
      return withValues(
        row,
        {
          name: p.circuitName,
          timezone: zoneOf(latitude, longitude),
          locality: p.locality,
          country: p.country,
          latitude,
          longitude,
          firstGrandPrixYear: first,
        },
        { latitude: 'countryCode', longitude: 'latitude' },
      );
    }),
  };
}

function displayNames(document, jolpica, mappings) {
  const locators = targets(mappings, 'event', 'eventLocator');
  const races = jolpica.races;
  return {
    ...document,
    events: document.events.map(({ eventSlug }) => {
      const locator = locators.get(eventSlug);
      const race = one(races, 'round', String(locator?.round), 'round');
      // The locator was confirmed against this capture: same race, same venue.
      if (
        race.raceName !== locator.raceName ||
        race.circuitId !== locator.circuitId
      )
        throw new Error(`${eventSlug}: the capture disagrees with its locator`);
      return { eventSlug, name: race.raceName };
    }),
  };
}

/** The note every Jolpica-sourced file carries, by kind. */
export const notes = Object.freeze({
  'driver-registry':
    'Driver identities and facts for the published GridView dataset (ADR 0033, Jolpica-first rule of ' +
    '2026-12-20). Stable identities only; season participation is derived from results. Fields with ' +
    'jolpica provenance are copied by scripts/identity/jolpica-content.mjs from the pinned Jolpica F1 ' +
    `values in ${evidenceDir} (drivers); fullName (derived) is givenName and familyName joined, exactly ` +
    'as Jolpica writes them. Manual values remain only where Jolpica has no such field: countryCode, ' +
    'placeOfBirth (formula1.com), the permanentNumber of a driver Jolpica gives none (the FIA 2026 entry ' +
    'list), and the identity of a driver with no 2026 Jolpica record. No biography is published. ' +
    'Evidence: docs/operations/curated-content-2026-12/. ' +
    jolpicaLicenceNotice,
  'constructor-registry':
    'Constructor identities and facts for the published GridView dataset (ADR 0033, Jolpica-first rule ' +
    'of 2026-12-20). The stable id sauber is the team Jolpica names Audi from 2026. name and nationality ' +
    `(jolpica provenance) are copied by scripts/identity/jolpica-content.mjs from the pinned Jolpica F1 values in ${evidenceDir}. ` +
    'shortName, countryCode and the 2026 team colours (the colour formula1.com publishes for each team) ' +
    'are manual: Jolpica has no such field. No biography is published. Evidence: ' +
    'docs/operations/curated-content-2026-12/. ' +
    jolpicaLicenceNotice,
  'circuit-registry':
    'Circuit identities and facts for the published GridView dataset (ADR 0033, Jolpica-first rule of ' +
    '2026-12-20). name, locality, country, latitude, longitude (circuits) and firstGrandPrixYear (the ' +
    `season of the earliest race at the circuit) carry jolpica provenance, copied by scripts/identity/jolpica-content.mjs from the pinned Jolpica F1 values in ${evidenceDir}, ` +
    'exactly as Jolpica writes them. timezone (derived) is the IANA zone at the Jolpica coordinates. ' +
    'Manual values remain only where Jolpica has no such field: countryCode, lengthMeters and lapRecord ' +
    '(formula1.com; driverId null when the holder has no GridView identity: Shanghai, Sepang, Yas ' +
    'Marina). Corner counts and direction are not published. Evidence: ' +
    'docs/operations/curated-content-2026-12/. ' +
    jolpicaLicenceNotice +
    ' ' +
    zoneDataNotice,
  'event-display-names':
    'The 2026 display names, published as GrandPrix.name (ADR 0033 D6 as amended by the Jolpica-first ' +
    'rule of 2026-12-20). Listed in calendar round order; entry order carries no meaning. Each name is ' +
    `the Jolpica F1 raceName of the round, copied by scripts/identity/jolpica-content.mjs from the pinned values in ${evidenceDir} ` +
    '(jolpica provenance). A display name never changes an identity: the eventSlug and the edition id ' +
    'keep the curator decision of 2026-09-19 (Provider Evaluation section 8.8), so round 16 at Sepang ' +
    'stays bahrain-grand-prix. ' +
    jolpicaLicenceNotice,
});

/** Notice appended to internal files that hold Jolpica identifiers. */
export const internalJolpicaNotice =
  'Jolpica F1 identifiers and race names here are data from Jolpica F1 ' +
  '(https://github.com/jolpica/jolpica-f1) under CC BY-NC-SA 4.0; ShareAlike: same licence, ' +
  'attribution retained (ADR 0019).';

function withInternalNotice(document) {
  if (document.note.includes(internalJolpicaNotice)) return document;
  return { ...document, note: `${document.note} ${internalJolpicaNotice}` };
}

/**
 * The published documents under the Jolpica-first rule.
 * @param {Record<string, any>} documents by kind: driver-registry,
 *   constructor-registry, circuit-registry, event-display-names,
 *   provider-mappings, provider-evidence.
 * @param {{drivers: any[], constructors: any[], circuits: any[], races: any[],
 *   circuitFirstSeason: Record<string, string>}} jolpica the pinned values.
 * @param {(latitude: number, longitude: number) => string} zoneOf
 */
export function deriveJolpicaContent(documents, jolpica, zoneOf) {
  const mappings = documents['provider-mappings'];
  const result = {
    'driver-registry': drivers(documents['driver-registry'], jolpica, mappings),
    'constructor-registry': constructors(
      documents['constructor-registry'],
      jolpica,
      mappings,
    ),
    'circuit-registry': circuits(
      documents['circuit-registry'],
      jolpica,
      mappings,
      zoneOf,
    ),
    'event-display-names': displayNames(
      documents['event-display-names'],
      jolpica,
      mappings,
    ),
    'provider-mappings': withInternalNotice(mappings),
    'provider-evidence': withInternalNotice(documents['provider-evidence']),
  };
  for (const kind of Object.keys(notes))
    result[kind] = { ...result[kind], note: notes[kind] };
  return result;
}

/** A valid IANA zone name the runtime knows, else an error. */
export function checkedZone(zone, where) {
  if (typeof zone !== 'string' || zone.length === 0)
    throw new Error(`${where}: no zone`);
  new Intl.DateTimeFormat('en-US', { timeZone: zone });
  return zone;
}
