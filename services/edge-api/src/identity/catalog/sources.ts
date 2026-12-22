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
import { corpusProfiles, type CorpusProfile } from './corpus-profiles';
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
      // At most its UTF-8 length: this only stops early. The exact bound is
      // the canonical byte length below, which contains every string.
      size += v.length;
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
      size += k.length;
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
  // The registries are shared, so a season may add rows without touching
  // another season's profile; but no row may belong to no season at all.
  for (const entity of seasonScopedEntities) {
    const mapped = new Set(
      seasons.flatMap((s) => [...mappedIds(s.documents, entity)]),
    );
    requireCatalog(
      [...ids[entity]!].every((id) => mapped.has(id)),
      'registry-unmapped-identity',
    );
  }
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

/** Shared registry entities a season's profile counts by its own mappings. */
const seasonScopedEntities = ['constructor', 'circuit', 'event'] as const;

/** The canonical ids one season's mappings target for `entity`. */
function mappedIds(
  docs: Map<string, Document>,
  entity: string,
): ReadonlySet<string> {
  return new Set(
    records(docs.get('provider-mappings')!.mappings)
      .filter((m) => m.entity === entity)
      .map((m) => m.gridviewId as string),
  );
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
      mappedIds(docs, 'constructor').size === profile.constructors &&
      mappedIds(docs, 'circuit').size === profile.circuits &&
      mappedIds(docs, 'event').size === profile.events &&
      records(mapping.mappings).length === profile.mappings &&
      records(evidence.identities).length === profile.identities &&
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
