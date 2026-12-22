import { compareUtf8 } from '../../publication/canonical/ordering';
/** Deterministic U5 adapter for the existing reviewed, sealed-base import.
 * Driver identities and all existing exact binding targets survive; a new
 * driver binding only continues an earlier season's (`driver-links.ts`); driver
 * profiles survive too unless every artifact source is curated
 * (`refreshCuratedProfiles`, ADR 0033 step 5). */
import { canonicalJson } from '../../ingest/canonical-json';
import { canonicalKey, hashIdentityProjection } from '../discovery/keys';
import type { IdentityHash } from '../discovery/model';
import { requireCatalog, type RepositorySource } from './model';
import type { CatalogPrincipal, ReviewEvidence } from './review';
import { instant, textBound, uuid } from './review';
import type { ReviewedSnapshot } from './revision';
import { checkSnapshotCapacity } from './revision';
import { projectSeasons } from './dataset-version';
import { prepareSeed } from './seed';
import { exact } from './sources';
import { reviewedRegistry } from './indexes';
import { curatedStatus } from './published-content';
import { registryDriverProfiles } from './snapshot';
import { requireContinuedDriver } from './driver-links';

export interface BaseImportDecision {
  decisionId: string;
  action: 'import-base';
  operationId: string;
  baseRevisionId: string;
  principalId: string;
  credentialId: string;
  authMethod: CatalogPrincipal['authMethod'];
  decidedAt: string;
  artifactSources: RepositorySource[];
  artifactHash: IdentityHash;
  evidenceIds: IdentityHash[];
  rationale: string;
  candidateId: null;
  expectedCandidateVersion: null;
  evidenceHead: IdentityHash;
}
/** Each parent driver profile exactly as the parent's sealed registry states it. */
function sealedProfiles(
  snapshot: ReviewedSnapshot,
): ReadonlyMap<string, string> {
  const registry = snapshot.sourceDocuments.find(
    (d) => d.document.kind === 'driver-registry',
  );
  requireCatalog(registry, 'base-import-sealed-registry');
  return registryDriverProfiles(registry.document);
}

/**
 * ADR 0033 step 5: a reviewed base import whose every source is `curated`
 * also carries the curated driver profiles. Driver identities are never
 * created, merged or removed here, and no runtime review is discarded:
 *
 * - a profile still exactly as the parent's sealed registry states it was
 *   never changed by a runtime approval, so the curated profile replaces it,
 *   as a new profile version under this decision and its support evidence;
 * - a profile already equal to the curated one is left as it is;
 * - any other profile was approved at run time after the parent's base was
 *   sealed, and the import is refused rather than overwrite that approval.
 *
 * Artifacts with any non-curated source (R0, P0, R2 and every replay of their
 * lineage) keep every parent profile, exactly as before.
 */
async function refreshCuratedProfiles(
  s: ReviewedSnapshot,
  donor: ReviewedSnapshot,
  d: BaseImportDecision,
): Promise<void> {
  const sealed = sealedProfiles(s);
  for (const member of s.drivers) {
    const next = donor.drivers.find(
      (v) => v.anchor.driverId === member.anchor.driverId,
    );
    if (!next || canonicalJson(next.profile) === canonicalJson(member.profile))
      continue;
    requireCatalog(
      sealed.get(member.anchor.driverId) === canonicalJson(member.profile),
      'base-import-profile-conflict',
    );
    member.profile = structuredClone(next.profile);
    member.profileVersion++;
    member.profileHash = await hashIdentityProjection(member.profile);
    member.decisionId = d.decisionId;
    member.evidenceIds = [...d.evidenceIds];
  }
}

export async function applyReviewedBase(
  parent: ReviewedSnapshot,
  d: BaseImportDecision,
  support: ReviewEvidence[],
): Promise<ReviewedSnapshot> {
  exact(d, [
    'decisionId',
    'action',
    'operationId',
    'baseRevisionId',
    'principalId',
    'credentialId',
    'authMethod',
    'decidedAt',
    'artifactSources',
    'artifactHash',
    'evidenceIds',
    'rationale',
    'candidateId',
    'expectedCandidateVersion',
    'evidenceHead',
  ]);
  uuid(d.decisionId);
  uuid(d.operationId);
  uuid(d.baseRevisionId);
  instant(d.decidedAt);
  textBound(d.principalId, 200);
  textBound(d.credentialId, 200);
  textBound(d.rationale);
  requireCatalog(
    d.action === 'import-base' &&
      ['test-logical-principal', 'individual-bearer'].includes(d.authMethod) &&
      d.candidateId === null &&
      d.expectedCandidateVersion === null,
    'base-import-decision',
  );
  const artifact = await prepareSeed(d.artifactSources);
  requireCatalog(
    d.artifactHash === (await hashIdentityProjection(artifact)) &&
      d.evidenceHead === (await hashIdentityProjection(support)) &&
      d.evidenceIds.length > 0 &&
      d.evidenceIds.length === support.length &&
      support.every((e) => d.evidenceIds.includes(e.evidenceId)),
    'base-import-evidence',
  );
  const donor = artifact.snapshot;
  const s = structuredClone(parent);
  requireCatalog(
    donor.drivers.every((v) =>
      parent.drivers.some((x) => x.anchor.driverId === v.anchor.driverId),
    ),
    'base-import-driver-creation-forbidden',
  );
  if (artifact.sources.every((source) => source.sourceStatus === curatedStatus))
    await refreshCuratedProfiles(s, donor, d);
  for (const binding of donor.bindings) {
    const previous = s.bindings.find(
      (b) => canonicalKey(b.key) === canonicalKey(binding.key),
    );
    requireCatalog(
      !previous || previous.targetId === binding.targetId,
      'base-import-binding-conflict',
    );
    if (!previous) {
      if (binding.key.entity === 'driver')
        requireContinuedDriver(parent, donor.sourceDocuments, binding);
      s.bindings.push(binding);
    }
  }
  const merge = <T>(old: T[], next: T[], id: (value: T) => string) =>
    [...new Map([...old, ...next].map((x) => [id(x), x])).values()].sort(
      (a, b) => compareUtf8(id(a), id(b)),
    );
  s.constructors = merge(s.constructors, donor.constructors, (x) => x.id);
  s.circuits = merge(s.circuits, donor.circuits, (x) => x.id);
  s.events = merge(s.events, donor.events, (x) => x.id);
  s.evidence = merge(s.evidence, donor.evidence, (x) => x.evidenceId);
  s.importDecisions = merge(
    s.importDecisions,
    donor.importDecisions,
    (x) => x.decisionId,
  );
  s.sourceDocuments = structuredClone(donor.sourceDocuments);
  requireCatalog(
    parent.seasonContent.every((old) =>
      donor.seasonContent.some((next) => next.season === old.season),
    ),
    'base-import-season-removal',
  );
  s.seasonContent = donor.seasonContent.map((v) => ({
    ...v,
    datasetVersion:
      parent.seasonContent.find((x) => x.season === v.season)?.datasetVersion ??
      v.datasetVersion,
  }));
  s.bindings.sort((a, b) =>
    compareUtf8(canonicalKey(a.key), canonicalKey(b.key)),
  );
  s.unresolved = merge(s.unresolved, donor.unresolved, (x) =>
    canonicalKey(x.key),
  ).filter(
    (u) => !s.bindings.some((b) => canonicalKey(b.key) === canonicalKey(u.key)),
  );
  s.reviewEvidence = merge(
    s.reviewEvidence ?? [],
    support,
    (x) => x.evidenceId,
  );
  s.reviewBaseImports = merge(
    s.reviewBaseImports ?? [],
    [d],
    (x) => x.decisionId,
  );
  await projectSeasons(s);
  checkSnapshotCapacity(s);
  requireCatalog(reviewedRegistry(s).isValid, 'base-import-registry');
  requireCatalog(
    canonicalJson(parent) !== canonicalJson(s),
    'no-effective-change',
  );
  return s;
}
