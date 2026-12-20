/**
 * Production's case (step 6, 2026-12-20): the seed's import dossier is cited
 * as the support of a later base import. The reviewed snapshot then holds the
 * dossier and the lineage still names it as the seed's import dossier, so the
 * administrative export listed it twice and the offline catalog file check
 * refused it (`catalog-file-evidence`). The export lists each evidence ID once,
 * and the runtime batch admission commits to that same export.
 */
import { afterEach, beforeAll, describe, expect, it } from 'vitest';
import { credential, installation, syntheticSeed } from './support';
import { hashIdentityProjection } from '../../../src/identity/discovery/keys';
import { catalogValidatorVersion } from '../../../src/identity/catalog/activation';
import { serveIdentityAdmin } from '../../../src/admin/identity/service';
import { IdentityCatalog } from '../../../src/identity/durable-object';
import { verifyCatalogFile } from '../../../scripts/identity/catalog-file';
import { sqliteHost } from '../../identity/catalog/sqlite-support';
import { forbidProviderNetwork } from '../../support/provider-network';
import { prepareSeed } from '../../../src/identity/catalog/seed';
import { publishedCorpus } from '../../identity/catalog/published-corpus';

forbidProviderNetwork('export evidence: external network forbidden');

type Wrapper = {
  revision: {
    revisionId: string;
    snapshot: { reviewEvidence?: { evidenceId: string }[] };
  };
  evidence: { evidenceId: string }[];
  exportHash: string;
};

const owner = credential();
const reader = credential(['reader'], 'synthetic-reader');
const config = {
  IDENTITY_ADMIN_MODE: 'review',
  IDENTITY_CONTENT_POLICY: 'mock-allowed',
  IDENTITY_INSTALLATION_ID: installation,
  IDENTITY_REVIEWER_CREDENTIALS: JSON.stringify([owner.entry, reader.entry]),
};
const dossier = {
  claims: [
    { field: 'fullName', value: 'Synthetic Seed Review', sourceField: null },
  ],
  references: [
    {
      kind: 'citation',
      httpsUrl: 'https://example.invalid/synthetic-seed',
      claimSummary: 'Synthetic isolated bootstrap.',
    },
  ],
  rationale: 'Reviewed synthetic source closure.',
  synthetic: true,
};

type Seed = Awaited<ReturnType<typeof syntheticSeed>>;
let seed: Seed, published: Seed;
let h: ReturnType<typeof sqliteHost> | undefined;
beforeAll(async () => {
  // The published files are a supported runtime base for the catalog file check.
  [seed, published] = await Promise.all([
    syntheticSeed(),
    prepareSeed(publishedCorpus()) as Promise<Seed>,
  ]);
}, 60000);
afterEach(() => {
  h?.db.close();
  h = undefined;
});

async function data<T = Record<string, unknown>>(response: Response) {
  expect(
    response.status,
    response.status === 200 ? undefined : await response.clone().text(),
  ).toBe(200);
  return ((await response.json()) as { data: T }).data;
}

function admin(storage: ReturnType<typeof sqliteHost>['storage']) {
  const post = (path: string, body: { operationId: string }) =>
    serveIdentityAdmin(
      new Request('https://local.test/internal/admin/identity' + path, {
        method: 'POST',
        headers: {
          Authorization: 'Bearer ' + owner.token,
          'Content-Type': 'application/json',
          'Idempotency-Key': body.operationId,
        },
        body: JSON.stringify(body),
      }),
      config as never,
      storage,
      true,
    ).then((r) => data(r));
  const exported = (revisionId: string) =>
    serveIdentityAdmin(
      new Request(
        'https://local.test/internal/admin/identity/revisions/' +
          revisionId +
          '/export',
        { headers: { Authorization: 'Bearer ' + reader.token } },
      ),
      config as never,
      storage,
      true,
    ).then((r) => data<Wrapper>(r));
  const envelope = (
    head: { id: string | null; sequence: number },
    payload: unknown,
  ) => ({
    schemaVersion: 1,
    installationId: installation,
    operationId: crypto.randomUUID(),
    expectedActiveRevisionId: head.id,
    expectedActivationSequence: head.sequence,
    reason: 'Explicit synthetic local export evidence review.',
    payload,
  });
  /** Validate and activate one proposal; returns the new head. */
  const activate = async (
    head: { id: string | null; sequence: number },
    proposed: Record<string, unknown>,
  ) => {
    const id = proposed.proposedRevisionId as string;
    const certificate = await post(
      '/revisions/' + id + '/validate',
      envelope(head, {
        catalogHash: proposed.catalogHash,
        expectedValidatorVersion: catalogValidatorVersion,
      }),
    );
    expect(certificate.valid).toBe(true);
    await post(
      '/revisions/' + id + '/activate',
      envelope(head, {
        catalogHash: proposed.catalogHash,
        validationReportHash: certificate.reportHash,
      }),
    );
    return { id, sequence: head.sequence + 1 };
  };
  return { post, exported, envelope, activate };
}

/** A seed with its import dossier, then a base import citing that dossier. */
async function productionShape(base: Seed = seed) {
  h = sqliteHost();
  const a = admin(h.storage);
  const artifact = { format: 'gridview-reviewed-seed/1', seed: base, dossier };
  const seeded = await a.post(
    '/seed',
    a.envelope(
      { id: null, sequence: 0 },
      {
        seedArtifact: artifact,
        seedArtifactHash: await hashIdentityProjection(artifact),
        approvedImportDossierId: await hashIdentityProjection(dossier),
      },
    ),
  );
  const p0 = await a.activate({ id: null, sequence: 0 }, seeded);
  const parent = await a.exported(p0.id);
  const imported = await a.post(
    '/base-imports',
    a.envelope(p0, {
      baseArtifact: base,
      baseArtifactHash: await hashIdentityProjection(base),
      support: {
        evidenceIds: parent.evidence.map((e) => e.evidenceId),
        dossierId: parent.evidence[0]!.evidenceId,
        rationale: 'Reviewer dossier of this installation, cited as support.',
      },
    }),
  );
  return { a, p0, parent, imported, h };
}

describe('administrative export evidence (production step 6 case)', () => {
  it('lists the seed dossier once when a base import cites it, and the catalog file check accepts it', async () => {
    const { a, parent, imported } = await productionShape(published);
    // P0's shape: no reviewed evidence, the seed's import dossier only.
    expect(parent.revision.snapshot.reviewEvidence ?? []).toEqual([]);
    expect(parent.evidence).toHaveLength(1);
    const dossierId = parent.evidence[0]!.evidenceId;

    const child = await a.exported(imported.proposedRevisionId as string);
    // The duplicate condition holds: the reviewed snapshot carries the dossier
    // and the lineage still names it as the seed's import dossier.
    expect(
      (child.revision.snapshot.reviewEvidence ?? []).map((e) => e.evidenceId),
    ).toEqual([dossierId]);
    expect(child.evidence.map((e) => e.evidenceId)).toEqual([dossierId]);
    expect(child.evidence[0]).toEqual(parent.evidence[0]);
    const { exportHash, ...body } = child;
    expect(exportHash).toBe(await hashIdentityProjection(body));

    await expect(
      verifyCatalogFile(new TextEncoder().encode(JSON.stringify(child)), {
        installationId: installation,
        season: 2026,
      }),
    ).resolves.toBeDefined();
  }, 120000);

  it('admits a runtime batch against the same export hash the route returns', async () => {
    const { a, p0, imported, h } = await productionShape();
    const head = await a.activate(p0, imported);
    const child = await a.exported(head.id);
    expect(child.evidence).toHaveLength(1);
    const object = new IdentityCatalog(
      { storage: h.storage } as never,
      { IDENTITY_INSTALLATION_ID: installation } as never,
      true,
    );
    const response = await object.fetch(
      new Request('https://identity.local/batch-admit', {
        method: 'POST',
        body: JSON.stringify({
          schemaVersion: 1,
          operationId: crypto.randomUUID(),
          installationId: installation,
          season: 2026,
          submissionHash: 'sha256:' + 'b'.repeat(64),
          leaseFence: 1,
          legacy: false,
          compatibilityInstallation: null,
        }),
      }),
    );
    expect(response.status, await response.clone().text()).toBe(200);
    const admitted = (await response.json()) as {
      receipt: { exportSha256: string };
    };
    expect(admitted.receipt.exportSha256).toBe(child.exportHash);
  }, 120000);
});
