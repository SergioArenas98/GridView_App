import schemas from './content-schemas.cjs';
import { seasonOfPath, sourceLayoutFor } from './source-layouts';
import {
  validateRegistryDocumentSet,
  validateSeasonalDocumentSet,
  validateMappingDocument,
  validateEvidenceCoverage,
} from './rules/provider-mapping-rules.mjs';
import { validateDriverSeasonEntries } from './rules/driver-entry-rules.mjs';
import { canonicalJson, sha256Hex, utf8 } from '../../ingest/canonical-json';
import { hashIdentityProjection } from '../discovery/keys';
import { buildProviderMappingRegistry } from '../../providers/mappings/mapping-registry';
import { isIanaTimezone } from '../../contract/event-presentation';
import {
  requireCatalog,
  catalogLimits,
  type Json,
  type Document,
  type RepositorySource,
} from './model';

export function boundedJson(
  input: unknown,
  maxBytes: number = catalogLimits.exportBytes,
): Json {
  let nodes = 0,
    size = 0;
  const visit = (v: unknown, depth: number): Json => {
    requireCatalog(++nodes <= 200000 && depth <= 32, 'structure-limit');
    if (typeof v === 'string') {
      size += utf8(v).length;
      requireCatalog(size <= maxBytes, 'byte-limit');
      return v;
    }
    if (v === null || typeof v === 'boolean') return v;
    if (typeof v === 'number') {
      requireCatalog(Number.isFinite(v), 'number');
      return v;
    }
    requireCatalog(typeof v === 'object' && v !== null, 'json-type');
    requireCatalog(
      Array.isArray(v) ||
        Object.getPrototypeOf(v) === Object.prototype ||
        Object.getPrototypeOf(v) === null,
      'prototype',
    );
    requireCatalog(Object.getOwnPropertySymbols(v).length === 0, 'symbol');
    const descriptors = Object.getOwnPropertyDescriptors(v);
    if (Array.isArray(v)) {
      requireCatalog(
        v.length <= 100000 && Object.keys(descriptors).length === v.length + 1,
        'array',
      );
      return Array.from({ length: v.length }, (_, i) => {
        const d = descriptors[String(i)];
        requireCatalog(d && 'value' in d, 'accessor');
        return visit(d.value, depth + 1);
      });
    }
    const out: Document = {};
    for (const [k, d] of Object.entries(descriptors)) {
      requireCatalog(
        !['__proto__', 'constructor', 'prototype'].includes(k) &&
          d.enumerable &&
          'value' in d,
        'property',
      );
      size += utf8(k).length;
      out[k] = visit(d.value, depth + 1);
    }
    return out;
  };
  const result = visit(input, 0);
  requireCatalog(utf8(canonicalJson(result)).length <= maxBytes, 'byte-limit');
  return result;
}
export function object(v: unknown): asserts v is Document {
  requireCatalog(
    v !== null && typeof v === 'object' && !Array.isArray(v),
    'object',
  );
}
export function records(v: unknown): Document[] {
  requireCatalog(Array.isArray(v), 'records');
  v.forEach(object);
  return v;
}
export function exact(v: unknown, keys: string[]): asserts v is Document {
  object(v);
  requireCatalog(
    Object.keys(v).sort().join('\0') === keys.sort().join('\0'),
    'closed-shape',
  );
}
export function freeze<T>(v: T): T {
  if (v && typeof v === 'object') {
    Object.values(v).forEach(freeze);
    Object.freeze(v);
  }
  return v;
}
/**
 * The closed set of reviewed seed corpora, identified by their dataset
 * version. R0 is the historical U3 corpus. P0 (U11 P4, the initial production
 * seed) is R0 plus exactly the reviewed Rafael Câmara identity and binding
 * from the activated staging catalog R1 (U11 Addendum O). C1 (ADR 0033 step
 * 5) is the first curated published corpus: P0's identities, bindings and
 * unresolved keys unchanged, with curated facts, venue zones and season
 * display names; it was never imported anywhere. C2 (ADR 0033 amendment A1)
 * replaces it as the published corpus: the same identities and bindings, with
 * every field Jolpica F1 provides copied from one pinned capture. It reaches
 * staging and production only as one reviewed base import. Any other corpus
 * is refused; there is no general driver curation through a seed.
 */
export interface CorpusProfile {
  readonly name: 'R0' | 'P0' | 'C1' | 'C2';
  /** The season whose reviewed corpus this is. */
  readonly season: number;
  readonly datasetVersion: string;
  readonly drivers: number;
  readonly mappings: number;
  readonly acknowledged: number;
  /** November 2026 Jolpica driver keys that stay unresolved in this corpus. */
  readonly pendingKeys: readonly string[];
  /** The one reviewed identity and Jolpica binding P0 adds to R0; C1 keeps it. */
  readonly reviewedAddition: {
    readonly driver: { readonly id: string; readonly fullName: string };
    readonly providerValue: string;
  } | null;
}
export const corpusProfiles: readonly CorpusProfile[] = Object.freeze([
  Object.freeze({
    name: 'R0',
    season: 2026,
    datasetVersion: '2026.10.07.1',
    drivers: 33,
    mappings: 94,
    acknowledged: 7,
    pendingKeys: Object.freeze([
      'rafael_camara',
      'gabriele_mini',
      'freddie_slater',
      'nikola_tsolov',
    ]),
    reviewedAddition: null,
  }),
  Object.freeze({
    name: 'P0',
    season: 2026,
    datasetVersion: '2026.11.22.1',
    drivers: 34,
    mappings: 95,
    acknowledged: 6,
    pendingKeys: Object.freeze([
      'gabriele_mini',
      'freddie_slater',
      'nikola_tsolov',
    ]),
    reviewedAddition: Object.freeze({
      driver: Object.freeze({
        id: 'rafael-camara',
        fullName: 'Rafael Câmara',
      }),
      providerValue: 'rafael_camara',
    }),
  }),
  Object.freeze({
    name: 'C1',
    season: 2026,
    datasetVersion: '2026.12.20.1',
    drivers: 34,
    mappings: 95,
    acknowledged: 6,
    pendingKeys: Object.freeze([
      'gabriele_mini',
      'freddie_slater',
      'nikola_tsolov',
    ]),
    reviewedAddition: Object.freeze({
      driver: Object.freeze({
        id: 'rafael-camara',
        fullName: 'Rafael Câmara',
      }),
      providerValue: 'rafael_camara',
    }),
  }),
  // C2 (ADR 0033 amendment A1): the Jolpica-first dataset. The same
  // identities, mappings and acknowledgements as C1; the reviewed addition
  // now carries its full name exactly as Jolpica F1 writes it.
  Object.freeze({
    name: 'C2',
    season: 2026,
    datasetVersion: '2026.12.20.2',
    drivers: 34,
    mappings: 95,
    acknowledged: 6,
    pendingKeys: Object.freeze([
      'gabriele_mini',
      'freddie_slater',
      'nikola_tsolov',
    ]),
    reviewedAddition: Object.freeze({
      driver: Object.freeze({
        id: 'rafael-camara',
        fullName: 'Rafael Camara',
      }),
      providerValue: 'rafael_camara',
    }),
  }),
]);
/** The documents of one season of a validated source set, by kind. */
export interface SeasonDocuments {
  readonly season: number;
  readonly documents: Map<string, Document>;
}
/**
 * The reviewed corpus profile of one season's documents. A season or dataset
 * version with no reviewed profile is refused: no season enters the catalog
 * without one.
 */
export function corpusProfileFor(season: SeasonDocuments): CorpusProfile {
  const version = season.documents.get('season-metadata')?.datasetVersion;
  const profile = corpusProfiles.find(
    (p) => p.season === season.season && p.datasetVersion === version,
  );
  requireCatalog(profile !== undefined, 'seed-dataset-version');
  return profile;
}
export async function validateSources(input: unknown): Promise<{
  sources: RepositorySource[];
  /** The season-independent documents (the registries), by kind. */
  documents: Map<string, Document>;
  /** Each season's documents, ascending by season, each season once. */
  seasons: SeasonDocuments[];
}> {
  const values = boundedJson(input);
  requireCatalog(Array.isArray(values), 'complete-source-set');
  // ADR 0033 D1: a complete set in exactly one layout. New artifacts name the
  // published files; sealed history keeps its pre-split layout.
  const spec = sourceLayoutFor(
    values.map((v) =>
      v !== null && typeof v === 'object' && !Array.isArray(v)
        ? (v as Document).path
        : undefined,
    ) as string[],
  );
  requireCatalog(spec !== null, 'complete-source-set');
  const sources: RepositorySource[] = [],
    documents = new Map<string, Document>(),
    bySeason = new Map<number, Map<string, Document>>();
  for (const v of values) {
    exact(v, [
      'path',
      'text',
      'fileHash',
      'semanticHash',
      'documentVersion',
      'sourceStatus',
      'exactCommit',
      'baseCommit',
    ]);
    requireCatalog(
      typeof v.path === 'string' &&
        Object.hasOwn(spec, v.path) &&
        !sources.some((s) => s.path === v.path),
      'source-path',
    );
    requireCatalog(
      typeof v.text === 'string' &&
        typeof v.baseCommit === 'string' &&
        /^[a-f0-9]{40}$/.test(v.baseCommit),
      'source-provenance',
    );
    requireCatalog(
      v.exactCommit === null || v.exactCommit === v.baseCommit,
      'source-commit',
    );
    requireCatalog(
      v.fileHash === 'sha256:' + (await sha256Hex(utf8(v.text))),
      'source-byte-hash',
    );
    const document: unknown = JSON.parse(v.text);
    object(document);
    requireCatalog(
      v.semanticHash === (await hashIdentityProjection(document)),
      'source-semantic-hash',
    );
    requireCatalog(
      v.documentVersion ===
        (document.schemaVersion ?? document.datasetVersion ?? null) &&
        v.sourceStatus === document.status,
      'source-version',
    );
    const kind = spec[v.path as string]!;
    const { $schema: hint, ...domain } = document;
    requireCatalog(
      hint === undefined || typeof hint === 'string',
      'schema-hint',
    );
    requireCatalog(
      schemas[kind.replaceAll('-', '_')]!(domain),
      'source-schema',
    );
    const season = seasonOfPath(v.path);
    if (season !== null && !bySeason.has(season))
      bySeason.set(season, new Map());
    const target = season === null ? documents : bySeason.get(season)!;
    requireCatalog(document.kind === kind && !target.has(kind), 'source-kind');
    if (season !== null)
      requireCatalog(document.season === season, 'source-season');
    sources.push(v as unknown as RepositorySource);
    target.set(kind, domain);
  }
  const seasons: SeasonDocuments[] = [...bySeason.entries()]
    .sort(([a], [b]) => a - b)
    .map(([season, docs]) => ({ season, documents: docs }));
  requireCatalog(seasons.length > 0, 'complete-source-set');
  const ids: Record<string, ReadonlySet<string>> = {};
  for (const entity of ['driver', 'constructor', 'circuit', 'event']) {
    const kind = entity + '-registry',
      d = documents.get(kind)!;
    const result = validateRegistryDocumentSet(
      kind,
      entity === 'driver' ? 'drivers' : entity + 's',
      [{ label: kind, data: d }],
    );
    requireCatalog(result.problems.length === 0, 'registry-completeness');
    ids[entity] = result.ids;
  }
  // ADR 0033 D4: a curated venue zone is a known IANA name, never a guess.
  for (const row of records(documents.get('circuit-registry')!.circuits))
    requireCatalog(
      row.timezone === undefined ||
        row.timezone === null ||
        isIanaTimezone(row.timezone),
      'venue-timezone',
    );
  // Each season is checked on its own, against its own reviewed profile.
  for (const { season, documents: docs } of seasons)
    validateSeason(season, docs, documents, ids);
  requireCatalog(
    buildProviderMappingRegistry(
      seasons.map((s) => s.documents.get('provider-mappings')!),
      ids as unknown as Parameters<typeof buildProviderMappingRegistry>[1],
    ).isValid,
    'resolver',
  );
  sources.sort((a, b) => (a.path < b.path ? -1 : 1));
  return { sources, documents, seasons };
}

/** The checks one season's documents must pass, as the 2026 set always has. */
function validateSeason(
  season: number,
  docs: Map<string, Document>,
  documents: Map<string, Document>,
  ids: Record<string, ReadonlySet<string>>,
): void {
  const mapping = docs.get('provider-mappings')!,
    evidence = docs.get('provider-evidence')!;
  requireCatalog(
    validateSeasonalDocumentSet(
      [{ label: 'mapping', data: mapping }],
      [{ label: 'evidence', data: evidence }],
    ).problems.length === 0,
    'season-pairing',
  );
  requireCatalog(validateMappingDocument(mapping, ids).length === 0, 'mapping');
  requireCatalog(
    validateEvidenceCoverage(evidence, mapping).length === 0,
    'evidence-coverage',
  );
  requireCatalog(
    buildProviderMappingRegistry(
      [mapping],
      ids as unknown as Parameters<typeof buildProviderMappingRegistry>[1],
    ).isValid,
    'resolver',
  );
  requireCatalog(
    validateDriverSeasonEntries(docs.get('driver-season-entries')).length === 0,
    'driver-season-entries',
  );
  for (const kind of ['driver-season-entries', 'constructor-season-entries'])
    for (const row of records(docs.get(kind)!.entries)) {
      requireCatalog(
        row.season === season &&
          (row.driverId === undefined ||
            ids.driver!.has(row.driverId as string)) &&
          (row.constructorId === null ||
            row.constructorId === undefined ||
            ids['constructor']!.has(row.constructorId as string)),
        'entry-reference',
      );
    }
  // ADR 0033 D6: in the published layout, the season's display names cover
  // exactly the events it maps, each once, so no published name falls back
  // to a reviewer label. The legacy layout carries no such document.
  const displayNames = docs.get('event-display-names');
  if (displayNames !== undefined) {
    const named = records(displayNames.events).map((r) => r.eventSlug);
    const mappedEvents = new Set(
      records(mapping.mappings)
        .filter((m) => m.entity === 'event')
        .map((m) => m.gridviewId as string),
    );
    requireCatalog(
      displayNames.season === mapping.season &&
        new Set(named).size === named.length &&
        named.length === mappedEvents.size &&
        named.every(
          (slug) =>
            typeof slug === 'string' &&
            mappedEvents.has(slug) &&
            ids.event!.has(slug),
        ),
      'event-display-names-coverage',
    );
  }
  const profile = corpusProfileFor({ season, documents: docs });
  requireCatalog(
    ids.driver!.size === profile.drivers &&
      ids['constructor']!.size === 11 &&
      ids.circuit!.size === 24 &&
      ids.event!.size === 23 &&
      records(mapping.mappings).length === profile.mappings &&
      records(evidence.identities).length === 101 &&
      records(evidence.acknowledgedUnmapped).length === profile.acknowledged,
    'R0-corpus-counts',
  );
  const addition = profile.reviewedAddition;
  if (addition)
    requireCatalog(
      records(documents.get('driver-registry')!.drivers).some(
        (d) =>
          d.id === addition.driver.id &&
          d.fullName === addition.driver.fullName,
      ) &&
        records(mapping.mappings).some(
          (m) =>
            m.source === 'jolpica' &&
            m.entity === 'driver' &&
            m.providerField === 'driverId' &&
            m.providerValue === addition.providerValue &&
            m.gridviewId === addition.driver.id,
        ),
      'P0-reviewed-addition',
    );
}
