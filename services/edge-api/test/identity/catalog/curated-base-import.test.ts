/**
 * ADR 0033 step 5: a reviewed base import whose every source is `curated`
 * carries the curated driver profiles. It never creates, merges or removes a
 * driver, and it never overwrites a profile a reviewer approved at run time.
 */
import { beforeAll, describe, expect, it } from 'vitest';
import { loadCorpus } from '../../../scripts/identity/corpus.mjs';
import {
  applyReviewedBase,
  type BaseImportDecision,
} from '../../../src/identity/catalog/base-import';
import type { SeedArtifact } from '../../../src/identity/catalog/model';
import type { ReviewEvidence } from '../../../src/identity/catalog/review';
import type { ReviewedSnapshot } from '../../../src/identity/catalog/revision';
import { prepareSeed } from '../../../src/identity/catalog/seed';
import { hashIdentityProjection } from '../../../src/identity/discovery/keys';
import { canonicalJson } from '../../../src/ingest/canonical-json';
import { publishedCorpus } from './published-corpus';

const support = [
  {
    evidenceId: `sha256:${'a'.repeat(64)}`,
    kind: 'review-dossier',
  } as unknown as ReviewEvidence,
];

async function decision(artifact: SeedArtifact): Promise<BaseImportDecision> {
  return {
    decisionId: '00000000-0000-4000-8000-0000000000d1',
    action: 'import-base',
    operationId: '00000000-0000-4000-8000-0000000000d2',
    baseRevisionId: '00000000-0000-4000-8000-0000000000d3',
    principalId: 'test-reviewer',
    credentialId: 'test-credential',
    authMethod: 'test-logical-principal',
    decidedAt: '2026-12-21T12:00:00Z',
    artifactSources: artifact.sources,
    artifactHash: await hashIdentityProjection(artifact),
    evidenceIds: support.map((e) => e.evidenceId),
    rationale: 'Curated dataset 2026.12.20.1 (ADR 0033 step 5).',
    candidateId: null,
    expectedCandidateVersion: null,
    evidenceHead: await hashIdentityProjection(support),
  } as BaseImportDecision;
}

const preCuration = (path: string, document: Record<string, unknown>) => {
  if (path.startsWith('content/')) document.status = 'development';
};

let p0: ReviewedSnapshot, curated: SeedArtifact, uncurated: SeedArtifact;
beforeAll(async () => {
  [p0, curated, uncurated] = await Promise.all([
    prepareSeed(loadCorpus('p0')).then((s) => s.snapshot as ReviewedSnapshot),
    prepareSeed(publishedCorpus()),
    prepareSeed(publishedCorpus(preCuration)),
  ]);
});

const driver = (s: ReviewedSnapshot, id: string) =>
  s.drivers.find((d) => d.anchor.driverId === id)!;

describe('curated base import (ADR 0033 step 5)', () => {
  it('refreshes every sealed parent profile to the curated one, as a new reviewed version', async () => {
    const d = await decision(curated);
    const child = await applyReviewedBase(p0, d, support);
    // Identities are never created or removed.
    expect(child.drivers.map((x) => x.anchor)).toEqual(
      p0.drivers.map((x) => x.anchor),
    );
    let refreshed = 0;
    for (const member of child.drivers) {
      const next = curated.snapshot.drivers.find(
        (x) => x.anchor.driverId === member.anchor.driverId,
      )!;
      const before = driver(p0, member.anchor.driverId);
      expect(member.profile).toEqual(next.profile);
      if (canonicalJson(before.profile) === canonicalJson(next.profile)) {
        expect(member).toEqual(before);
        continue;
      }
      refreshed++;
      expect(member.profileVersion).toBe(before.profileVersion + 1);
      expect(member.profileHash).toBe(
        await hashIdentityProjection(next.profile),
      );
      expect(member.decisionId).toBe(d.decisionId);
      expect(member.evidenceIds).toEqual(d.evidenceIds);
    }
    // Four P0 rows already held exactly the curated facts.
    expect(refreshed).toBe(30);
    for (const id of [
      'charles-leclerc',
      'lewis-hamilton',
      'oscar-piastri',
      'george-russell',
    ])
      expect(driver(child, id).profileVersion, id).toBe(1);
    // Non-vacuous: the curated facts the ADR names are what is now carried.
    expect(driver(child, 'max-verstappen').profile.permanentNumber).toBe(3);
    expect(driver(child, 'rafael-camara').profile).toMatchObject({
      fullName: 'Rafael Camara',
      familyName: 'Camara',
    });
    expect(driver(child, 'jack-doohan').profile).toMatchObject({
      fullName: 'Jack Doohan',
      permanentNumber: null,
      biography: null,
    });
    for (const member of child.drivers)
      expect(member.profile.biography).toBeNull();
    expect(child.reviewBaseImports).toEqual([d]);
  });

  it('keeps a profile a reviewer approved at run time when it already equals the curated one', async () => {
    const parent = structuredClone(p0);
    const camara = driver(parent, 'rafael-camara');
    const target = driver(
      curated.snapshot as ReviewedSnapshot,
      'rafael-camara',
    );
    camara.profile = structuredClone(target.profile);
    camara.profileVersion = 2;
    camara.profileHash = await hashIdentityProjection(camara.profile);
    const child = await applyReviewedBase(
      parent,
      await decision(curated),
      support,
    );
    expect(driver(child, 'rafael-camara')).toEqual(camara);
  });

  it('refuses to overwrite a different profile a reviewer approved at run time', async () => {
    const parent = structuredClone(p0);
    const camara = driver(parent, 'rafael-camara');
    camara.profile = {
      ...camara.profile,
      placeOfBirth: 'Reviewed at run time',
    };
    camara.profileVersion = 2;
    camara.profileHash = await hashIdentityProjection(camara.profile);
    await expect(
      applyReviewedBase(parent, await decision(curated), support),
    ).rejects.toThrow('base-import-profile-conflict');
  });

  it('keeps every parent profile when any artifact source is not curated', async () => {
    const child = await applyReviewedBase(
      p0,
      await decision(uncurated),
      support,
    );
    expect(child.drivers).toEqual(p0.drivers);
  });
});
