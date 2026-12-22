/**
 * ADR 0031, amendment 2026-12-22: runs read the verified current revision and
 * never its history; activation and exports still rebuild the whole lineage.
 */
import { beforeAll, describe, expect, it, vi } from 'vitest';

import * as baseImport from '../../../src/identity/catalog/base-import';
import type { SeedArtifact } from '../../../src/identity/catalog/model';
import { CatalogRunPins } from '../../../src/identity/catalog/pin';
import * as revision from '../../../src/identity/catalog/revision';
import { contextFromPin } from '../../../src/identity/catalog/run-context';
import { prepareSeed } from '../../../src/identity/catalog/seed';
import { hashIdentityProjection } from '../../../src/identity/discovery/keys';
import { canonicalJson } from '../../../src/ingest/canonical-json';
import { publishedCorpus } from './published-corpus';
import { sqliteHost } from './sqlite-support';
import { installation, setup, validateAndActivate } from './u4-support';
import { profileProposal } from './u6-support';

let seed: SeedArtifact;
beforeAll(async () => {
  seed = await prepareSeed(publishedCorpus());
});

const request = () => ({
  schemaVersion: 1 as const,
  runId: crypto.randomUUID(),
  installationId: installation,
  season: 2026,
  purpose: 'manual' as const,
  leaseFence: null,
});

/** A catalog whose active revision has one ancestor. */
async function twoRevisions() {
  const h = sqliteHost();
  const f = await setup(h.storage, seed);
  const next = await profileProposal(f);
  await validateAndActivate(f, next.revisionId);
  // Synthetic evidence is readable only by an isolated local authority.
  const pins = () => new CatalogRunPins(h.storage, installation, f.authority);
  const checkpoints = () =>
    h.db
      .prepare('SELECT revision FROM identity_revision_checkpoints')
      .all()
      .map((r) => (r as { revision: string }).revision);
  return { h, f, next, pins, checkpoints };
}

type Catalog = Awaited<ReturnType<typeof twoRevisions>>;
/** Damages the stored ancestor while keeping its own hash columns valid. */
async function damageAncestor({ h, f }: Catalog) {
  const bad = structuredClone(f.root);
  bad.snapshot.drivers[0]!.profile.fullName = 'Forged';
  bad.contentHash = await hashIdentityProjection(bad.snapshot);
  h.db
    .prepare('UPDATE identity_catalog_revisions SET body=?,hash=? WHERE id=?')
    .run(canonicalJson(bad), bad.contentHash, bad.revisionId);
}

describe('verified revision checkpoints', () => {
  it('pins the active revision without rebuilding any history', async () => {
    const c = await twoRevisions();
    expect(c.checkpoints()).toContain(c.next.revisionId);
    const decision = vi.spyOn(revision, 'applyDecision');
    const base = vi.spyOn(baseImport, 'applyReviewedBase');
    // Damaged history is outside a run's read ...
    await damageAncestor(c);
    const r = request();
    const wire = await c.pins().pinRun(r);
    const context = await contextFromPin(wire, r);
    expect(context.revisionId).toBe(c.next.revisionId);
    expect(decision).not.toHaveBeenCalled();
    expect(base).not.toHaveBeenCalled();
    // ... and is found by the next export or full read.
    await expect(
      c.f.workflow.exportRevision(c.next.revisionId),
    ).rejects.toThrow();
    await expect(
      c.f.workflow.readRevision(c.next.revisionId),
    ).rejects.toThrow();
    vi.restoreAllMocks();
  });

  it('refuses to activate a valid proposal over damaged history', async () => {
    const c = await twoRevisions();
    const third = await profileProposal(c.f, 'Another Reviewed Name');
    await damageAncestor(c);
    // Validation starts at the checkpointed parent, so it passes: the refusal
    // comes from activation's own rebuild of the complete lineage.
    await expect(
      validateAndActivate(c.f, third.revisionId),
    ).rejects.toMatchObject({ code: 'revision-content-integrity' });
    expect(c.f.workflow.head().activeRevisionId).toBe(c.next.revisionId);
    await expect(c.pins().pinRun(request())).resolves.toBeDefined();
  });

  it('gives a revision activated before checkpoints existed one, at its first pin', async () => {
    const c = await twoRevisions();
    c.h.db.exec('DROP TABLE identity_revision_checkpoints');
    const first = await c.pins().pinRun(request());
    expect(c.checkpoints()).toEqual([c.next.revisionId]);
    const second = await c.pins().pinRun(request());
    expect(second.revision).toBe(first.revision);
  });

  it('rebuilds, and refuses damaged history, when there is no checkpoint', async () => {
    const c = await twoRevisions();
    c.h.db.exec('DELETE FROM identity_revision_checkpoints');
    await damageAncestor(c);
    await expect(c.pins().pinRun(request())).rejects.toThrow();
    expect(c.checkpoints()).toEqual([]);
  });

  it('ignores a checkpoint for other bytes', async () => {
    const c = await twoRevisions();
    c.h.db.exec(
      `UPDATE identity_revision_checkpoints SET hash='sha256:${'0'.repeat(64)}'`,
    );
    const decision = vi.spyOn(revision, 'applyDecision');
    await c.pins().pinRun(request());
    expect(decision).toHaveBeenCalled();
    vi.restoreAllMocks();
  });

  it('refuses a current revision whose own bytes changed', async () => {
    const c = await twoRevisions();
    const stored = structuredClone(
      await c.f.workflow.readRevision(c.next.revisionId),
    );
    stored.snapshot.drivers[0]!.profile.fullName = 'Forged';
    stored.contentHash = await hashIdentityProjection(stored.snapshot);
    c.h.db
      .prepare('UPDATE identity_catalog_revisions SET body=?,hash=? WHERE id=?')
      .run(canonicalJson(stored), stored.contentHash, stored.revisionId);
    await expect(c.pins().pinRun(request())).rejects.toThrow();
  });

  it('refuses a pin response whose revision is not the pinned one', async () => {
    const c = await twoRevisions();
    const r = request();
    const wire = await c.pins().pinRun(r);
    const forged = JSON.parse(wire.revision) as typeof c.f.root;
    forged.snapshot.drivers[0]!.profile.fullName = 'Forged';
    await expect(
      contextFromPin({ ...wire, revision: canonicalJson(forged) }, r),
    ).rejects.toThrow('pin-revision-integrity');
    forged.contentHash = await hashIdentityProjection(forged.snapshot);
    await expect(
      contextFromPin({ ...wire, revision: canonicalJson(forged) }, r),
    ).rejects.toThrow();
  });
});
