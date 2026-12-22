import { canonicalJson, utf8 } from '../../ingest/canonical-json';
import { compareUtf8 } from '../../publication/canonical/ordering';
import {
  canonicalKey,
  decodeProviderMappingKey,
} from '../../providers/mappings/mapping-key';
import {
  curatedParticipantsFrom,
  type CuratedDriverRow,
  type CuratedConstructorRow,
} from '../../providers/jolpica/curated-participants';
import {
  curatedCircuitsFrom,
  type CuratedCircuitRow,
} from '../../providers/jolpica/curated-circuits';
import {
  validateDriver,
  validateConstructor,
  validateCircuit,
} from '../../contract/normalized';
import { hashIdentityProjection } from '../discovery/keys';
import {
  requireCatalog,
  catalogLimits,
  type CatalogSnapshot,
  type RepositorySource,
  type Document,
  type RepositoryReference,
  type ImportDecision,
  type CatalogEvidence,
} from './model';
import { corpusProfileFor, records, type SeasonDocuments } from './sources';
import { hashSeasonProjection } from './projection';
import { seasonOfPath } from './source-layouts';

export const novemberKeys = [
  'rafael_camara',
  'gabriele_mini',
  'freddie_slater',
  'nikola_tsolov',
] as const;
export async function deriveSnapshot(
  sources: RepositorySource[],
  documents: Map<string, Document>,
  seasons: readonly SeasonDocuments[],
): Promise<CatalogSnapshot> {
  const get = (kind: string) => documents.get(kind)!;
  // Parsed once: every decision and evidence row cites one of these.
  const described = sources.map((source) => ({
    source,
    kind: (JSON.parse(source.text) as Document).kind,
    season: seasonOfPath(source.path),
  }));
  const sourceOf = (kind: string, season: number | null) =>
    described.find(
      (d) => d.kind === kind && (season === null || d.season === season),
    )!.source;
  const reference = (
    kind: string,
    pointer: string,
    season: number | null = null,
  ): RepositoryReference => {
    const source = sourceOf(kind, season);
    return { path: source.path, fileHash: source.fileHash, pointer };
  };
  const decisions: ImportDecision[] = [];
  const decision = async (
    kind: string,
    pointer: string,
    season: number | null = null,
  ) => {
    const ref = reference(kind, pointer, season);
    const value = {
      kind: 'historical-repository-import' as const,
      reference: ref,
      historicalReviewer: null,
      historicalApprovedAt: null,
    };
    const d = {
      ...value,
      decisionId: await hashIdentityProjection(value),
      evidenceId: await hashIdentityProjection({
        kind: 'repository-record',
        reference: ref,
      }),
    };
    decisions.push(d);
    return d;
  };
  const evidence: CatalogEvidence[] = [];
  const bindings: CatalogSnapshot['bindings'] = [];
  const unresolved: CatalogSnapshot['unresolved'] = [];
  for (const season of seasons)
    await deriveSeason(
      season,
      { evidence, bindings, unresolved },
      { reference, decision },
    );
  evidence.sort((a, b) =>
    compareUtf8(canonicalKey(a.key), canonicalKey(b.key)),
  );
  bindings.sort((a, b) =>
    compareUtf8(canonicalKey(a.key), canonicalKey(b.key)),
  );
  unresolved.sort((a, b) =>
    compareUtf8(canonicalKey(a.key), canonicalKey(b.key)),
  );
  const driverRows = records(
    get('driver-registry').drivers,
  ) as unknown as CuratedDriverRow[];
  const constructorRows = records(
    get('constructor-registry').constructors,
  ) as unknown as CuratedConstructorRow[];
  const participants = curatedParticipantsFrom(driverRows, constructorRows);
  const drivers: CatalogSnapshot['drivers'] = [];
  for (const [i, row] of driverRows.entries()) {
    const profile = participants.driverById(row.id)!;
    requireCatalog(
      validateDriver({ ...profile, media: null }, 'driver').length === 0,
      'driver-contract',
    );
    for (const [field, v] of Object.entries(profile))
      if (typeof v === 'string')
        requireCatalog(
          [...v].length <=
            (field === 'biography' ? 8000 : field === 'shortCode' ? 16 : 200),
          'profile-bound',
        );
    requireCatalog(
      profile.permanentNumber === null ||
        Number.isSafeInteger(profile.permanentNumber),
      'profile-number',
    );
    const d = await decision('driver-registry', '/drivers/' + i);
    drivers.push({
      anchor: {
        driverId: row.id,
        origin: 'repository-import',
        createdDecisionId: d.decisionId,
        createdAt: null,
      },
      profileVersion: 1,
      profile,
      profileHash: await hashIdentityProjection(profile),
      decisionId: d.decisionId,
      evidenceIds: [d.evidenceId],
    });
  }
  drivers.sort((a, b) => compareUtf8(a.anchor.driverId, b.anchor.driverId));
  const constructors = constructorRows
    .map((r) => participants.constructorById(r.id)!)
    .sort((a, b) => compareUtf8(a.id, b.id));
  for (const c of constructors)
    requireCatalog(
      validateConstructor({ ...c, media: null }, 'constructor').length === 0,
      'constructor-contract',
    );
  const circuitRows = records(
    get('circuit-registry').circuits,
  ) as unknown as CuratedCircuitRow[];
  const circuitLookup = curatedCircuitsFrom(circuitRows);
  const circuits = circuitRows
    .map((r) => circuitLookup.get(r.id)!)
    .sort((a, b) => compareUtf8(a.id, b.id));
  for (const c of circuits)
    requireCatalog(
      validateCircuit({ ...c, media: null }, 'circuit').length === 0,
      'circuit-contract',
    );
  const events = records(get('event-registry').events)
    .map((r) => ({ id: r.id as string, name: r.name as string }))
    .sort((a, b) => compareUtf8(a.id, b.id));
  const sourceDocuments = sources.map((s) => {
    const d = JSON.parse(s.text) as Document;
    const kind = d.kind as string;
    const season = seasonOfPath(s.path);
    const scoped =
      season === null
        ? get(kind)
        : seasons.find((x) => x.season === season)!.documents.get(kind)!;
    return { path: s.path, document: scoped };
  });
  const baseContentDigest = await hashIdentityProjection(sourceDocuments);
  const seasonContent: CatalogSnapshot['seasonContent'] = [];
  for (const { season, documents: docs } of seasons) {
    const meta = docs.get('season-metadata')!;
    seasonContent.push({
      season,
      datasetVersion: meta.datasetVersion as string,
      seasonLabel: meta.seasonLabel as string,
      seasonProjectionHash: await hashSeasonProjection(
        {
          drivers,
          constructors,
          circuits,
          events,
          bindings,
          sourceDocuments,
        },
        season,
      ),
      baseContentDigest,
    });
  }
  const snapshot: CatalogSnapshot = {
    format: 'gridview-identity-catalog/1',
    drivers,
    constructors,
    circuits,
    events,
    bindings,
    evidence,
    importDecisions: decisions.sort((a, b) =>
      compareUtf8(a.decisionId, b.decisionId),
    ),
    unresolved,
    seasonContent,
    sourceDocuments,
  };
  requireCatalog(
    drivers.length <= catalogLimits.drivers &&
      bindings.length <= catalogLimits.bindings &&
      utf8(canonicalJson(snapshot)).length <= catalogLimits.snapshotBytes,
    'snapshot-capacity',
  );
  return snapshot;
}

/**
 * Each driver profile exactly as a sealed driver registry document states it,
 * by the same normalization the seed applies (keyed by driver ID, as
 * canonical JSON). Used by the curated base import to tell a profile no
 * runtime decision has changed from one a reviewer approved (ADR 0033 step 5).
 */
export function registryDriverProfiles(
  registry: Document,
): ReadonlyMap<string, string> {
  const rows = records(registry.drivers) as unknown as CuratedDriverRow[];
  const participants = curatedParticipantsFrom(rows, []);
  return new Map(
    rows.map((row) => [row.id, canonicalJson(participants.driverById(row.id))]),
  );
}

interface SeasonAccumulator {
  readonly evidence: CatalogEvidence[];
  readonly bindings: CatalogSnapshot['bindings'];
  readonly unresolved: CatalogSnapshot['unresolved'];
}
interface SeasonReferences {
  reference(
    kind: string,
    pointer: string,
    season: number | null,
  ): RepositoryReference;
  decision(
    kind: string,
    pointer: string,
    season: number | null,
  ): Promise<{ decisionId: string }>;
}

/**
 * One season's evidence, bindings and unresolved keys, each keyed by that
 * season. The order rows are added in never matters: the caller sorts.
 */
async function deriveSeason(
  { season, documents }: SeasonDocuments,
  out: SeasonAccumulator,
  { reference, decision }: SeasonReferences,
): Promise<void> {
  // R0 keeps all four November keys pending; P0 maps the reviewed one.
  const pendingKeys = corpusProfileFor({ season, documents }).pendingKeys;
  const get = (kind: string) => documents.get(kind)!;
  const key = (row: Document) => {
    const k = decodeProviderMappingKey({
      season,
      source: row.source,
      entity: row.entity,
      providerField: row.providerField,
      providerValue: row.providerValue,
    });
    requireCatalog(k.ok, 'provider-key');
    return k.key;
  };
  const mappingRows = records(get('provider-mappings').mappings);
  const mapped = new Set(mappingRows.map((r) => canonicalKey(key(r))));
  const evidence: CatalogEvidence[] = [];
  for (const [i, row] of records(
    get('provider-evidence').identities,
  ).entries()) {
    const k = key(row),
      text = row.evidence as string;
    requireCatalog(
      [...text].length <= 2000 && !/\bsynthetic\b/i.test(text),
      'historical-evidence',
    );
    const pending =
      k.source === 'jolpica' && pendingKeys.includes(k.providerValue as string);
    requireCatalog(
      !pending ||
        (!mapped.has(canonicalKey(k)) && text.includes('operator-reported')),
      'pending-identity',
    );
    const value = {
      key: k,
      reference: reference('provider-evidence', '/identities/' + i, season),
      originalProvenance: text,
      status: pending
        ? ('pending-operator-report' as const)
        : mapped.has(canonicalKey(k))
          ? ('historical-mapped' as const)
          : ('historical-unresolved' as const),
      origin: 'repository-import' as const,
    };
    evidence.push({
      ...value,
      evidenceId: await hashIdentityProjection(value),
    });
  }
  const evidenceFor = (k: ReturnType<typeof key>) =>
    evidence.find((e) => canonicalKey(e.key) === canonicalKey(k));
  for (const [i, row] of mappingRows.entries()) {
    const k = key(row),
      e = evidenceFor(k);
    requireCatalog(e?.status === 'historical-mapped', 'binding-evidence');
    const d = await decision('provider-mappings', '/mappings/' + i, season);
    const value = {
      key: k,
      targetEntity: k.entity,
      targetId: row.gridviewId as string,
      decisionId: d.decisionId,
      evidenceIds: [e.evidenceId],
      createdAt: null,
    };
    out.bindings.push({
      ...value,
      bindingId: await hashIdentityProjection(value),
    });
  }
  const unresolved = records(get('provider-evidence').acknowledgedUnmapped).map(
    (r, i) => {
      const k = key(r),
        e = evidenceFor(k);
      requireCatalog(e && !mapped.has(canonicalKey(k)), 'unresolved');
      return {
        key: k,
        reason: r.reason as string,
        detail: r.detail as string,
        evidenceId: e.evidenceId,
        reference: reference(
          'provider-evidence',
          '/acknowledgedUnmapped/' + i,
          season,
        ),
      };
    },
  );
  requireCatalog(
    pendingKeys.every((v) =>
      unresolved.some(
        (u) => u.key.source === 'jolpica' && u.key.providerValue === v,
      ),
    ),
    'november-unresolved',
  );
  out.evidence.push(...evidence);
  out.unresolved.push(...unresolved);
}
