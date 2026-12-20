import { beforeAll, describe, expect, it } from 'vitest';
import { loadCorpus } from '../../../scripts/identity/corpus.mjs';
import {
  SourceNotCuratedError,
  validateLocalProposal,
} from '../../../scripts/identity/validation';
import type { Mutation } from '../../../src/admin/identity/guards.mjs';
import type { SeedArtifact } from '../../../src/identity/catalog/model';
import {
  artifactSourceStatuses,
  resolveIdentityContentPolicy,
  uncuratedArtifactSources,
} from '../../../src/identity/catalog/published-content';
import { prepareSeed } from '../../../src/identity/catalog/seed';
import { publishedSourceSpec } from '../../../src/identity/catalog/source-layouts';
import { hashIdentityProjection } from '../../../src/identity/discovery/keys';
import { publishedCorpus } from './published-corpus';

/**
 * The statuses the published files carried before the curated dataset (ADR
 * 0033 step 5): a published set relabelled with them must be refused.
 */
const preCurationStatus: Readonly<Record<string, string>> = {
  'content/registries/drivers.json': 'mock',
  'content/registries/constructors.json': 'mock',
  'content/registries/circuits.json': 'mock',
  'content/seasons/2026/driver-entries.json': 'mock',
  'content/seasons/2026/constructor-entries.json': 'mock',
  'content/registries/events.json': 'development',
  'content/seasons/2026/provider-mappings.json': 'development',
  'content/seasons/2026/provider-evidence.json': 'development',
  'content/seasons/2026/season-metadata.json': 'development',
  'content/seasons/2026/event-display-names.json': 'development',
};
const uncurate = (path: string, document: Record<string, unknown>) => {
  document.status = preCurationStatus[path];
};
let p0: SeedArtifact, published: SeedArtifact, curated: SeedArtifact;
beforeAll(async () => {
  [p0, published, curated] = await Promise.all([
    prepareSeed(loadCorpus('p0')),
    prepareSeed(publishedCorpus(uncurate)),
    prepareSeed(publishedCorpus()),
  ]);
});

describe('ADR 0033 D2 seed and base-import refusal rules', () => {
  it('reads the policy strictly: absent is curated-only and nothing else is permissive', () => {
    expect(resolveIdentityContentPolicy(undefined)).toBe('curated-only');
    expect(resolveIdentityContentPolicy('curated-only')).toBe('curated-only');
    expect(resolveIdentityContentPolicy('mock-allowed')).toBe('mock-allowed');
    for (const value of ['', 'mock', 'Mock-Allowed', 'curated', 'off'])
      expect(() => resolveIdentityContentPolicy(value)).toThrow();
  });

  it('accepts only the published layout with every source curated', () => {
    // The committed published files themselves (ADR 0033 step 5).
    expect(uncuratedArtifactSources(curated.sources)).toEqual([]);
  });

  it('names each non-curated source by path and status, never content', () => {
    // The published files relabelled with their pre-curation statuses.
    const problems = uncuratedArtifactSources(published.sources);
    expect(problems).toHaveLength(10);
    expect(problems).toContain('content/registries/drivers.json: mock');
    expect(problems).toContain(
      'content/seasons/2026/provider-mappings.json: development',
    );
    for (const problem of problems)
      expect(problem).toMatch(/^content\/[a-z0-9/-]+\.json: [a-z]+$/);
    const one = curated.sources.map((s) =>
      s.path === 'content/registries/circuits.json'
        ? { ...s, sourceStatus: 'development' }
        : s,
    );
    expect(uncuratedArtifactSources(one)).toEqual([
      'content/registries/circuits.json: development',
    ]);
  });

  it('refuses the historical layout even if every status claimed curated', () => {
    const relabelled = p0.sources.map((s) => ({
      ...s,
      sourceStatus: 'curated',
    }));
    expect(uncuratedArtifactSources(relabelled)).toEqual([
      'source set is not the published layout',
    ]);
    expect(uncuratedArtifactSources(p0.sources)).toContain(
      'content/seasons/2026/overrides.mock.json: mock',
    );
    // A curated set missing one published source is incomplete.
    expect(uncuratedArtifactSources(curated.sources.slice(1))).toEqual([
      'source set is not the published layout',
    ]);
    expect(Object.keys(publishedSourceSpec)).toHaveLength(
      curated.sources.length,
    );
  });

  it('reads the statuses of an untrusted artifact or nothing', () => {
    expect(artifactSourceStatuses(curated)).toHaveLength(10);
    for (const bad of [
      null,
      {},
      { sources: [] },
      { sources: 'x' },
      { sources: [{ path: 1, sourceStatus: 'curated' }] },
      { sources: [{ path: 'a' }] },
    ])
      expect(artifactSourceStatuses(bad)).toBeNull();
  });

  it('refuses a mock base import in the local CLI check before anything is sent', async () => {
    const request = async (artifact: SeedArtifact) =>
      ({
        payload: {
          baseArtifact: artifact,
          baseArtifactHash: await hashIdentityProjection(artifact),
        },
      }) as unknown as Mutation;
    const refusal = await validateLocalProposal(
      await request(published),
      'import-base',
    ).catch((error: unknown) => error);
    expect(refusal).toBeInstanceOf(SourceNotCuratedError);
    expect((refusal as SourceNotCuratedError).problems).toContain(
      'content/registries/drivers.json: mock',
    );
    await expect(
      validateLocalProposal(await request(curated), 'import-base'),
    ).resolves.toBeUndefined();
    // A local test installation says it may take mock content.
    await expect(
      validateLocalProposal(await request(p0), 'import-base', 'mock-allowed'),
    ).resolves.toBeUndefined();
    await expect(
      validateLocalProposal(await request(p0), 'import-base', 'mock'),
    ).rejects.toThrow();
  });
});
