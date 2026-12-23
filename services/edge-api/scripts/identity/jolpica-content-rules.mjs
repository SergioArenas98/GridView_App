// The Jolpica-first content rule (owner decision 2026-12-20, ADR 0033
// amendment A1): every published identity field that Jolpica F1 provides is
// copied by software from the pinned values, never typed by hand. Manual
// values remain only where Jolpica has no such field.
//
// Pure: `deriveJolpicaContent` takes the parsed published documents, each
// season's pinned Jolpica values (extracted from its custody capture by
// `jolpica-content.mjs --extract`) and a zone lookup, and returns new
// documents. It never changes its input.
//
// The registries are shared by every season. A row's values come from the
// capture of the FIRST season whose mappings use it, so a later season adds
// rows without changing the ones already published
// (`season-content-rules.mjs` builds them the same way).
// `scripts/identity/jolpica-content.mjs` applies it to the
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

const listed = {
  driver: { field: 'driverId', table: 'drivers' },
  constructor: { field: 'constructorId', table: 'constructors' },
  circuit: { field: 'circuitId', table: 'circuits' },
};

const jolpicaMappings = (documents, entity) =>
  documents['provider-mappings'].mappings.filter(
    (m) => m.source === 'jolpica' && m.entity === entity,
  );

/**
 * GridView id -> its Jolpica id and pinned values, from the first season that
 * maps it. `seasons` is ascending.
 */
function firstSources(seasons, entity) {
  const found = new Map();
  for (const { season, documents, jolpica } of seasons)
    for (const m of jolpicaMappings(documents, entity))
      if (!found.has(m.gridviewId))
        found.set(m.gridviewId, { season, key: m.providerValue, jolpica });
  return found;
}

/** The source of one row that must have one. */
function sourceOf(sources, id, entity) {
  const source = sources.get(id);
  if (!source) throw new Error(`No pinned season maps the ${entity} ${id}`);
  return source;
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

function drivers(document, seasons) {
  const sources = firstSources(seasons, 'driver');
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
      const source = sources.get(row.id);
      if (source === undefined) {
        // No Jolpica identity in any season (Jack Doohan): identity only.
        if (
          Object.keys(row).some(
            (k) => !['id', 'fullName', 'provenance'].includes(k),
          )
        )
          throw new Error(`${row.id} has facts but no Jolpica mapping`);
        return placeProvenance(row, { fullName: 'manual' });
      }
      const { key, jolpica } = source;
      const p = one(jolpica.drivers, 'driverId', key, 'driver');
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

function constructors(document, seasons) {
  const sources = firstSources(seasons, 'constructor');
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
      const { key, jolpica } = sourceOf(sources, row.id, 'constructor');
      const p = one(jolpica.constructors, 'constructorId', key, 'constructor');
      return withValues(row, { name: p.name, nationality: p.nationality });
    }),
  };
}

function circuits(document, seasons, zoneOf) {
  const sources = firstSources(seasons, 'circuit');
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
      const { key, jolpica } = sourceOf(sources, row.id, 'circuit');
      const p = one(jolpica.circuits, 'circuitId', key, 'circuit');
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

function displayNames({ season, documents, jolpica }) {
  const document = documents['event-display-names'];
  const locators = new Map(
    jolpicaMappings(documents, 'event').map((m) => [
      m.gridviewId,
      m.providerValue,
    ]),
  );
  const races = jolpica.races;
  if (document.events.length !== races.length)
    throw new Error(
      `${season}: ${document.events.length} named events for ${races.length} captured races`,
    );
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

/** What the circuit registry's note says about the rows a later season added. */
export const laterCircuitsNote = (season) =>
  ` Circuits first used in ${season} are copied the same way from the pinned ${season} values.`;

/** Every identity a season maps must be in that season's own capture. */
function requireCaptured({ season, documents, jolpica }) {
  for (const [entity, { field, table }] of Object.entries(listed))
    for (const m of jolpicaMappings(documents, entity))
      one(jolpica[table], field, m.providerValue, `${season} ${entity}`);
}

/** One season's own documents. The first season's note is fixed above. */
function seasonDocuments(entry, isFirst) {
  const names = displayNames(entry);
  return {
    'event-display-names': isFirst
      ? { ...names, note: notes['event-display-names'] }
      : withInternalNotice(names),
    'provider-mappings': withInternalNotice(
      entry.documents['provider-mappings'],
    ),
    'provider-evidence': withInternalNotice(
      entry.documents['provider-evidence'],
    ),
  };
}

/**
 * The published documents under the Jolpica-first rule.
 * @param {{registries: Record<string, any>, seasons: {season: number,
 *   documents: Record<string, any>, jolpica: any}[]}} published
 *   `registries` by kind; each season with its own documents by kind and its
 *   own pinned values.
 * @param {(latitude: number, longitude: number) => string} zoneOf
 */
export function deriveJolpicaContent(published, zoneOf) {
  const { registries } = published;
  const seasons = [...published.seasons].sort((a, b) => a.season - b.season);
  if (seasons.length === 0) throw new Error('No season');
  if (new Set(seasons.map((s) => s.season)).size !== seasons.length)
    throw new Error('A season is listed twice');
  seasons.forEach(requireCaptured);
  const circuitRegistry = circuits(
    registries['circuit-registry'],
    seasons,
    zoneOf,
  );
  const sources = firstSources(seasons, 'circuit');
  const usedFirstIn = new Set(
    circuitRegistry.circuits.map((row) => sources.get(row.id).season),
  );
  const laterNotes = seasons
    .slice(1)
    .filter(({ season }) => usedFirstIn.has(season))
    .map(({ season }) => laterCircuitsNote(season));
  return {
    registries: {
      'driver-registry': {
        ...drivers(registries['driver-registry'], seasons),
        note: notes['driver-registry'],
      },
      'constructor-registry': {
        ...constructors(registries['constructor-registry'], seasons),
        note: notes['constructor-registry'],
      },
      'circuit-registry': {
        ...circuitRegistry,
        note: notes['circuit-registry'] + laterNotes.join(''),
      },
    },
    seasons: seasons.map((entry, i) => ({
      season: entry.season,
      documents: seasonDocuments(entry, i === 0),
    })),
  };
}

/** A valid IANA zone name the runtime knows, else an error. */
export function checkedZone(zone, where) {
  if (typeof zone !== 'string' || zone.length === 0)
    throw new Error(`${where}: no zone`);
  new Intl.DateTimeFormat('en-US', { timeZone: zone });
  return zone;
}
