/**
 * A 2027 base import carries its own new circuits and events in the shared
 * registries, in one import, and leaves 2026 alone: same dataset version,
 * same projection, no new 2026 corpus profile (ADR 0033 amendment A2).
 */
import { createHash } from 'node:crypto';

import { afterEach, beforeAll, describe, expect, it, vi } from 'vitest';

import { catalogValidatorVersion } from '../../src/identity/catalog/activation';
import { reviewedRegistry } from '../../src/identity/catalog/indexes';
import type { SeedArtifact } from '../../src/identity/catalog/model';
import { seasonProjection } from '../../src/identity/catalog/projection';
import { verifyRevisionExport } from '../../src/identity/catalog/revision-export';
import { prepareSeed } from '../../src/identity/catalog/seed';
import { hashIdentityProjection } from '../../src/identity/discovery/keys';
import { canonicalJson } from '../../src/ingest/canonical-json';
import { harness } from '../admin/identity/support';
import { publishedCorpus } from '../identity/catalog/published-corpus';
import { prepareActiveCatalogFixture } from '../identity/catalog/u4-support';
import { forbidProviderNetwork } from '../support/provider-network';
import {
  corpusWith2027,
  newCircuits,
  newEvents,
  type Sources,
} from './synthetic-2027';

// Only the 2027 profiles are added; every 2026 profile is the real one.
vi.mock('../../src/identity/catalog/corpus-profiles', async (original) => {
  const real =
    await original<
      typeof import('../../src/identity/catalog/corpus-profiles')
    >();
  const { profiles2027 } = await import('./synthetic-2027');
  return {
    ...real,
    corpusProfiles: [
      ...real.corpusProfiles,
      ...profiles2027(real.corpusProfiles.at(-1)!),
    ],
  };
});
forbidProviderNetwork('no provider in this test');

/** `sources` with one row appended to a list of one document. */
function append(sources: Sources, path: string, key: string, row: object) {
  return sources.map((s) => {
    if (s.path !== path) return s;
    const document = JSON.parse(s.text) as Record<string, unknown[]>;
    document[key]!.push(row);
    const text = JSON.stringify(document);
    const hash = createHash('sha256').update(text, 'utf8').digest('hex');
    return { ...s, text, fileHash: `sha256:${hash}` as const };
  });
}

describe('season-scoped corpus counts', () => {
  it('admits rows only 2027 maps, with the unchanged 2026 profile', async () => {
    const [before, after] = await Promise.all([
      prepareSeed(publishedCorpus()),
      prepareSeed(corpusWith2027()),
    ]);
    for (const [id] of newCircuits)
      expect(after.snapshot.circuits.some((c) => c.id === id)).toBe(true);
    for (const [id] of newEvents)
      expect(after.snapshot.events.some((e) => e.id === id)).toBe(true);
    expect(canonicalJson(seasonProjection(after.snapshot, 2026))).toBe(
      canonicalJson(seasonProjection(before.snapshot, 2026)),
    );
  });

  it.each([
    ['content/registries/circuits.json', 'circuits'],
    ['content/registries/events.json', 'events'],
  ])('refuses a row of %s that no season maps', async (path, key) => {
    const orphan = { id: 'orphan', name: 'Orphan' };
    await expect(
      prepareSeed(append(publishedCorpus(), path, key, orphan)),
    ).rejects.toMatchObject({ code: 'registry-unmapped-identity' });
  });

  it('still refuses a 2026 corpus that maps an extra circuit', async () => {
    const key = {
      source: 'jolpica',
      entity: 'circuit',
      providerField: 'circuitId',
      providerValue: 'portimao',
      evidence: 'Capture record',
    };
    const mapped = append(
      corpusWith2027(),
      'content/seasons/2026/provider-mappings.json',
      'mappings',
      { ...key, gridviewId: 'portimao' },
    );
    const sources = append(
      mapped,
      'content/seasons/2026/provider-evidence.json',
      'identities',
      key,
    );
    await expect(prepareSeed(sources)).rejects.toMatchObject({
      code: 'R0-corpus-counts',
    });
  });
});

describe('the 2027 base import through the admin API', () => {
  let openCatalog: Awaited<ReturnType<typeof prepareActiveCatalogFixture>>;
  let f: ReturnType<typeof harness>;
  beforeAll(async () => {
    openCatalog = await prepareActiveCatalogFixture(
      await prepareSeed(publishedCorpus()),
    );
  }, 30000);
  afterEach(() => f?.dispose());

  async function data(response: Response) {
    const text = await response.text();
    expect(response.status, text.slice(0, 500)).toBe(200);
    return (JSON.parse(text) as { data: Record<string, unknown> }).data;
  }

  async function dossier() {
    const c = (await f.addCandidate('synthetic_2027')).candidate;
    const evidence = await data(
      await f.call(
        '/evidence',
        f.envelope({
          candidate: {
            candidateId: c.candidateId,
            expectedCandidateVersion: c.recordVersion,
            expectedEvidenceHead: c.evidenceHead,
          },
          kind: 'review-dossier',
          claims: [
            { field: 'fullName', value: 'Synthetic', sourceField: null },
          ],
          references: [
            {
              kind: 'citation',
              httpsUrl: 'https://example.invalid/synthetic-2027',
              claimSummary: 'Synthetic local mechanism fixture.',
            },
          ],
          duplicateReview: null,
        }),
      ),
    );
    return {
      evidenceIds: [evidence.evidenceId],
      dossierId: evidence.evidenceId,
      rationale: 'Synthetic support for a local 2027 import.',
    };
  }

  async function importBase(artifact: SeedArtifact, support: unknown) {
    const proposed = await data(
      await f.call(
        '/base-imports',
        f.envelope({
          baseArtifact: artifact,
          baseArtifactHash: await hashIdentityProjection(artifact),
          support,
        }),
      ),
    );
    return f.workflow.readRevision(proposed.proposedRevisionId as string);
  }

  async function activate(revision: Awaited<ReturnType<typeof importBase>>) {
    const id = revision.revisionId;
    const report = await data(
      await f.call(
        `/revisions/${id}/validate`,
        f.envelope({
          catalogHash: revision.contentHash,
          expectedValidatorVersion: catalogValidatorVersion,
        }),
      ),
    );
    await data(
      await f.call(
        `/revisions/${id}/activate`,
        f.envelope({
          catalogHash: revision.contentHash,
          validationReportHash: report.reportHash,
        }),
      ),
    );
    expect(f.workflow.head().activeRevisionId).toBe(id);
  }

  it('adds the season, then a correction, and never re-issues 2026', async () => {
    f = harness(openCatalog);
    const support = await dossier();
    const root = f.root;
    const first = await importBase(
      await prepareSeed(corpusWith2027()),
      support,
    );
    await activate(first);
    // Reading the correction back re-validates the whole lineage.
    const second = await importBase(
      await prepareSeed(corpusWith2027({ correction: true })),
      support,
    );
    const season = (r: typeof first, year: number) =>
      r.snapshot.seasonContent.find((s) => s.season === year);
    const bindings2026 = (r: typeof first) =>
      r.snapshot.bindings
        .filter((b) => b.key.season === 2026)
        .map((b) => [b.key, b.targetId]);
    for (const child of [first, second]) {
      expect(season(child, 2026)!.datasetVersion).toBe(
        season(root, 2026)!.datasetVersion,
      );
      expect(season(child, 2026)!.seasonProjectionHash).toBe(
        season(root, 2026)!.seasonProjectionHash,
      );
      expect(canonicalJson(seasonProjection(child.snapshot, 2026))).toBe(
        canonicalJson(seasonProjection(root.snapshot, 2026)),
      );
      expect(bindings2026(child)).toEqual(bindings2026(root));
      expect(reviewedRegistry(child.snapshot).isValid).toBe(true);
    }
    // The export of a lineage that adds a season verifies again offline.
    const verified = await verifyRevisionExport(
      await f.workflow.exportRevision(second.revisionId),
    );
    expect(verified.contentHash).toBe(second.contentHash);
    // The audit event carries the two-season artifact, over 256 KiB, and is
    // still readable: alone on its page.
    const path = `/history?revisionId=${second.revisionId}`;
    const page = await data(await f.call(path));
    const imported = (page.items as { decision: { action: string } }[])[0]!;
    expect(imported.decision.action).toBe('import-base');
    expect(JSON.stringify(imported).length).toBeGreaterThan(256 * 1024);
    expect(season(root, 2027)).toBeUndefined();
    // The correction changes 2027 only, so only 2027 gets a new version.
    expect(season(second, 2027)!.datasetVersion).not.toBe(
      season(first, 2027)!.datasetVersion,
    );
    // Every returning driver is linked by the import, to the same person.
    const drivers = (year: number) =>
      second.snapshot.bindings
        .filter(
          (b) =>
            b.key.season === year &&
            b.key.source === 'jolpica' &&
            b.key.entity === 'driver',
        )
        .map((b) => [b.key.providerValue, b.targetId]);
    expect(drivers(2027).length).toBeGreaterThan(30);
    expect(drivers(2027)).toEqual(drivers(2026));
    const circuits = seasonProjection(second.snapshot, 2027).circuits;
    for (const [id] of newCircuits)
      expect(circuits.some((c) => c.id === id)).toBe(true);
  }, 120000);
});
