/**
 * The curated base import (ADR 0033 step 5, executed in steps 7 and 8): the
 * one reviewed `import-base` request per environment that carries the
 * curated published files, and its offline rehearsal on the real parent.
 *
 * Pure and offline. It sends nothing; the operator reviews its output and
 * submits the request with `scripts/identity/cli.mjs import-base`. Run it
 * through `curated-base-import.mjs`.
 */
import { canonicalJson, utf8 } from '../../src/ingest/canonical-json';
import { hashIdentityProjection } from '../../src/identity/discovery/keys';
import { prepareSeed } from '../../src/identity/catalog/seed';
import { exportSeed } from '../../src/identity/catalog/export';
import { validateSeed } from '../../src/identity/catalog/validate';
import {
  applyReviewedBase,
  type BaseImportDecision,
} from '../../src/identity/catalog/base-import';
import { verifyRevisionExport } from '../../src/identity/catalog/revision-export';
import { exportEvidence } from '../../src/identity/catalog/admin-export';
import {
  catalogLimits,
  type RepositorySource,
} from '../../src/identity/catalog/model';
import type {
  CatalogRevision,
  ReviewedSnapshot,
} from '../../src/identity/catalog/revision';
import type { ReviewEvidence } from '../../src/identity/catalog/review';
import { bundledIdentityContent } from '../../src/identity/catalog/bundled-context';
import { validateMutation } from '../../src/admin/identity/guards.mjs';
import type { Mutation } from '../../src/admin/identity/guards.mjs';
import { verifyCatalogFile } from './catalog-file';
import { validateLocalProposal } from './validation';

type Sources = Omit<RepositorySource, 'semanticHash'>[];

/** The active revision each environment imports onto, and its support. */
export const curatedImportTargets = Object.freeze({
  staging: Object.freeze({
    installationId: 'c45d60b8-a723-4b6e-8530-750592af2b94',
    parent: Object.freeze({
      revisionId: '9d82a6e1-2c05-4b74-bf30-a30f267b772a',
      sequence: 3,
      contentHash:
        'sha256:36b781c85fffd9d7df078b2bfa2f4f43f52a91033500f3a840b4d6e30c3845c6',
    }),
    // The staging reviewer dossier (U11 Addendum O, B1), the support R2 used.
    supportDossier:
      'sha256:67ef0399ed707d5ef4a17d3117f34b4978332fa127e0939a2c2b4c07beef8a62',
  }),
  production: Object.freeze({
    installationId: '98f14de8-d974-423a-bb78-dafe6251164a',
    parent: Object.freeze({
      revisionId: '75c87f54-aa21-48ea-bef0-1248c0f6815a',
      sequence: 1,
      contentHash:
        'sha256:0a1b093a150605221606bb7dd65d7204d074ec4fef031537af100f5c0ab7de91',
    }),
    // Production's only reviewer dossier (U11 P4). A new dossier needs a
    // discovery candidate, which production does not have; see the
    // production reviewer dossier draft in docs/operations.
    supportDossier:
      'sha256:78e0ee40f1e96fdb0b646ab8c51cfeb9ca3077c5c05552666e98ea1b70ef481f',
  }),
});
export type CuratedImportEnvironment = keyof typeof curatedImportTargets;

export interface CuratedImportInput {
  readonly environment: CuratedImportEnvironment;
  /** The custody export of the environment's active revision. */
  readonly parentExport: Uint8Array;
  /** `loadPublishedCorpus(commit)`. */
  readonly sources: Sources;
  readonly operationId: string;
  /** The rehearsal's decision instant; the real one is the Worker's clock. */
  readonly decidedAt: string;
}

const rationale = (
  environment: CuratedImportEnvironment,
  commit: string,
  dataset: string,
) =>
  `ADR 0033 step ${environment === 'staging' ? 7 : 8}: import the curated published files at ` +
  `${commit.slice(0, 12)} (dataset ${dataset}) as one reviewed base import: driver, ` +
  'constructor and circuit facts (Jolpica-first, amendment A1), venue zones, 2026 display ' +
  'names and labels; no binding target or runtime-approved profile changes. Review record: ' +
  'docs/operations/curated-content-2026-12/.';

/** The dataset version the published season metadata names. */
function datasetOf(sources: Sources): string {
  const metadata = sources.find((s) =>
    s.path.endsWith('/season-metadata.json'),
  );
  const version = metadata
    ? (JSON.parse(metadata.text) as { datasetVersion?: unknown }).datasetVersion
    : undefined;
  if (typeof version !== 'string')
    throw new Error('The sources carry no season-metadata dataset version');
  return version;
}

/** Every changed field of one entity, by ID. */
function fieldChanges(
  before: readonly Record<string, unknown>[],
  after: readonly Record<string, unknown>[],
) {
  const changes: Record<string, Record<string, [unknown, unknown]>> = {};
  for (const next of after) {
    const old = before.find((x) => x.id === next.id) ?? {};
    for (const key of new Set([...Object.keys(old), ...Object.keys(next)])) {
      if (canonicalJson(old[key] ?? null) === canonicalJson(next[key] ?? null))
        continue;
      (changes[String(next.id)] ??= {})[key] = [
        old[key] ?? null,
        next[key] ?? null,
      ];
    }
  }
  return changes;
}

async function childExport(
  wrapper: Record<string, unknown> & { lineage: Record<string, unknown> },
  parent: CatalogRevision,
  decision: BaseImportDecision,
  snapshot: ReviewedSnapshot,
) {
  const lineage = wrapper.lineage as {
    format: unknown;
    seed: unknown;
    history: unknown[];
    decisions: unknown[];
  };
  const revision: CatalogRevision = {
    revisionId: '00000000-0000-4000-8000-0000000000c3',
    sequence: parent.sequence + 1,
    parentRevisionId: parent.revisionId,
    parentContentHash: parent.contentHash,
    catalogSchemaVersion: 1,
    contentHash: await hashIdentityProjection(snapshot),
    createdAt: decision.decidedAt,
    createdByPrincipal: decision.principalId,
    decisionIds: [decision.decisionId],
    baseContentDigest: snapshot.seasonContent[0]!.baseContentDigest,
    snapshotByteLength: utf8(canonicalJson(snapshot)).length,
    snapshot,
    candidateHeads: [],
  };
  const { snapshot: _snapshot, ...header } = revision;
  void _snapshot;
  const child = {
    format: lineage.format,
    seed: lineage.seed,
    revision,
    history: [
      ...lineage.history,
      { ...header, seasonContent: snapshot.seasonContent },
    ],
    decisions: [...lineage.decisions, decision],
  };
  const lineageText = canonicalJson(child);
  await verifyRevisionExport(lineageText);
  const body = {
    schemaVersion: 1,
    format: 'gridview-identity-admin-export/1',
    installationId: wrapper.installationId,
    revision,
    decisions: child.decisions,
    // The Worker's rule: the child's reviewed evidence, then the lineage's
    // import dossiers, each ID once. The parent's list holds the parent's
    // reviewed evidence (contained in the child's) and those import dossiers.
    evidence: exportEvidence(
      snapshot.reviewEvidence ?? [],
      wrapper.evidence as unknown[],
    ),
    lineage: child,
  };
  const text = JSON.stringify({
    ...body,
    exportHash: await hashIdentityProjection(body),
  });
  return { revision, text, lineageBytes: utf8(lineageText).length };
}

export async function buildCuratedBaseImport(input: CuratedImportInput) {
  const target = curatedImportTargets[input.environment];
  const commit = input.sources[0]!.exactCommit!;
  // The parent is exactly the environment's active revision, verified as the
  // season-batch generator verifies it (admitted as the predecessor base).
  await verifyCatalogFile(input.parentExport, {
    installationId: target.installationId,
    season: 2026,
    inventoryPolicy: 'optional-drivers/1',
  });
  const wrapper = JSON.parse(new TextDecoder().decode(input.parentExport)) as {
    installationId: string;
    revision: CatalogRevision;
    evidence: ReviewEvidence[];
    lineage: Record<string, unknown>;
  };
  const parent = await verifyRevisionExport(canonicalJson(wrapper.lineage));
  if (
    parent.revisionId !== target.parent.revisionId ||
    parent.sequence !== target.parent.sequence ||
    parent.contentHash !== target.parent.contentHash
  )
    throw new Error('The export is not the pinned active revision');
  const dossier = wrapper.evidence.find(
    (e) => e.evidenceId === target.supportDossier,
  );
  if (
    !dossier ||
    dossier.kind !== 'review-dossier' ||
    !dossier.createdBy.roles.includes('reviewer')
  )
    throw new Error('The export does not hold the reviewer support dossier');

  const prepared = await prepareSeed(input.sources);
  const baseArtifact = JSON.parse(await exportSeed(prepared)) as unknown;
  const artifact = await validateSeed(baseArtifact);
  const baseArtifactHash = await hashIdentityProjection(artifact);
  const reason = rationale(input.environment, commit, datasetOf(input.sources));
  const request = {
    schemaVersion: 1,
    installationId: target.installationId,
    operationId: input.operationId,
    expectedActiveRevisionId: target.parent.revisionId,
    expectedActivationSequence: target.parent.sequence,
    reason,
    payload: {
      baseArtifact,
      baseArtifactHash,
      support: {
        evidenceIds: [target.supportDossier],
        dossierId: target.supportDossier,
        rationale:
          'Reviewer dossier of this installation, cited as the support of the curated base ' +
          'import. The curation evidence (pinned Jolpica capture, FIA entry lists, formula1.com) is ' +
          'recorded value by value in docs/operations/curated-content-2026-12/review-record.json ' +
          `at ${commit.slice(0, 12)}.`,
      },
    },
  };
  validateMutation(request, 'import-base');
  // The same local checks the CLI applies before sending, curated-only.
  await validateLocalProposal(request as Mutation, 'import-base');
  const requestText = JSON.stringify(request, null, 2) + '\n';

  const decision: BaseImportDecision = {
    decisionId: '00000000-0000-4000-8000-0000000000c1',
    action: 'import-base',
    operationId: input.operationId,
    baseRevisionId: parent.revisionId,
    principalId: 'local-rehearsal',
    credentialId: 'local-rehearsal',
    authMethod: 'individual-bearer',
    decidedAt: input.decidedAt,
    artifactSources: artifact.sources,
    artifactHash: baseArtifactHash,
    evidenceIds: [target.supportDossier],
    rationale: reason,
    candidateId: null,
    expectedCandidateVersion: null,
    evidenceHead: await hashIdentityProjection([dossier]),
  };
  const snapshot = await applyReviewedBase(parent.snapshot, decision, [
    dossier,
  ]);
  // The Worker's label rule: a changed projection takes the decision date.
  for (const season of snapshot.seasonContent) {
    const old = parent.snapshot.seasonContent.find(
      (x) => x.season === season.season,
    );
    // No `old`: this import adds the season, so its label is new.
    season.datasetVersion =
      old && old.seasonProjectionHash === season.seasonProjectionHash
        ? old.datasetVersion
        : input.decidedAt.slice(0, 10).replaceAll('-', '.') + '.1';
  }
  const child = await childExport(wrapper, parent, decision, snapshot);
  const verified = await verifyCatalogFile(utf8(child.text), {
    installationId: target.installationId,
    season: 2026,
    inventoryPolicy: 'optional-drivers/1',
  });
  const bundledBase = await hashIdentityProjection(
    bundledIdentityContent().sourceDocuments,
  );
  const profiles = (s: ReviewedSnapshot) =>
    s.drivers.map((d) => d.profile as unknown as Record<string, unknown>);
  const rehearsal = {
    environment: input.environment,
    commit,
    request: {
      bytes: utf8(requestText).length,
      limitBytes: 2 * 1024 * 1024,
      baseArtifactHash,
      operationId: input.operationId,
    },
    parent: {
      revisionId: parent.revisionId,
      sequence: parent.sequence,
      datasetVersion: parent.snapshot.seasonContent[0]!.datasetVersion,
    },
    child: {
      sequence: child.revision.sequence,
      contentHash: child.revision.contentHash,
      baseContentDigest: child.revision.baseContentDigest,
      baseEqualsDeployedBundle:
        child.revision.baseContentDigest === bundledBase,
      datasetVersion: verified.context.datasetVersion,
      lineageBytes: child.lineageBytes,
      lineageLimitBytes: catalogLimits.exportBytes,
      exportFileBytes: utf8(child.text).length,
      zones: verified.context.venueTimezones.size,
      round16: verified.context.events.get('bahrain-grand-prix') ?? null,
      sourceStatuses: [...new Set(artifact.sources.map((s) => s.sourceStatus))],
    },
    identities: {
      drivers: [parent.snapshot.drivers.length, snapshot.drivers.length],
      bindings: [parent.snapshot.bindings.length, snapshot.bindings.length],
      // Reviewed as one list: each continues an earlier season's binding.
      driverLinksAdded: snapshot.bindings
        .filter(
          (b) =>
            b.key.entity === 'driver' &&
            !parent.snapshot.bindings.some((x) => x.bindingId === b.bindingId),
        )
        .map((b) => ({
          season: b.key.season,
          driverId: b.key.providerValue,
          targetId: b.targetId,
        })),
      bindingTargetsUnchanged: parent.snapshot.bindings.every(
        (b) =>
          snapshot.bindings.find(
            (x) => canonicalJson(x.key) === canonicalJson(b.key),
          )?.targetId === b.targetId,
      ),
    },
    changes: {
      drivers: fieldChanges(profiles(parent.snapshot), profiles(snapshot)),
      constructors: fieldChanges(
        parent.snapshot.constructors as unknown as Record<string, unknown>[],
        snapshot.constructors as unknown as Record<string, unknown>[],
      ),
      circuits: fieldChanges(
        parent.snapshot.circuits as unknown as Record<string, unknown>[],
        snapshot.circuits as unknown as Record<string, unknown>[],
      ),
      events: fieldChanges(
        parent.snapshot.events as unknown as Record<string, unknown>[],
        snapshot.events as unknown as Record<string, unknown>[],
      ),
    },
  };
  if (
    !rehearsal.child.baseEqualsDeployedBundle ||
    child.lineageBytes > catalogLimits.exportBytes ||
    rehearsal.request.bytes > rehearsal.request.limitBytes ||
    !rehearsal.identities.bindingTargetsUnchanged
  )
    throw new Error('Rehearsal failed: ' + JSON.stringify(rehearsal.child));
  return { requestText, rehearsal, childExportText: child.text };
}
