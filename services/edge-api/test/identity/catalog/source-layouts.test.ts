import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { describe, expect, it } from 'vitest';
import { bundledIdentityContent } from '../../../src/identity/catalog/bundled-context';
import type {
  Document,
  SeedArtifact,
} from '../../../src/identity/catalog/model';
import { prepareSeed } from '../../../src/identity/catalog/seed';
import {
  legacyBaseDigest,
  legacyOverridesSemanticHash,
  legacySourceSpec,
  publishedSourceSpec,
  sourceKinds,
  sourceLayoutFor,
} from '../../../src/identity/catalog/source-layouts';
import { validateSeed } from '../../../src/identity/catalog/validate';
import { hashIdentityProjection } from '../../../src/identity/discovery/keys';
import { publishedCorpus } from './published-corpus';

const repoRoot = join(__dirname, '..', '..', '..', '..', '..');
const committedSeed = (name: 'r0' | 'p0') =>
  JSON.parse(
    readFileSync(
      join(
        repoRoot,
        'docs',
        'operations',
        `identity-seed-${name}`,
        'seed.json',
      ),
      'utf8',
    ),
  ) as SeedArtifact;
const published = () => bundledIdentityContent().sourceDocuments;

describe('ADR 0033 D1 catalog source layouts', () => {
  it('seals the published identity files and no mock, development or overrides source', () => {
    expect(Object.keys(publishedSourceSpec)).toHaveLength(10);
    for (const [path, kind] of Object.entries(publishedSourceSpec)) {
      expect(path).not.toMatch(/\.(mock|development)\.json$/);
      expect(kind).not.toBe('overrides');
    }
    expect(published().map((d) => d.path)).toEqual(
      Object.keys(publishedSourceSpec).sort((a, b) => (a < b ? -1 : 1)),
    );
  });

  it('keeps the exact pre-split layout every committed seed was sealed in', () => {
    for (const name of ['r0', 'p0'] as const)
      expect(
        committedSeed(name)
          .sources.map((s) => s.path)
          .sort(),
      ).toEqual(Object.keys(legacySourceSpec).sort());
    expect(Object.values(legacySourceSpec)).toContain('overrides');
    // Each legacy kind but the overrides has a published path; the season
    // display names (ADR 0033 D6) are the only kind no legacy revision sealed.
    expect(new Set(Object.values(publishedSourceSpec))).toEqual(
      new Set([
        ...Object.values(legacySourceSpec).filter((k) => k !== 'overrides'),
        'event-display-names',
      ]),
    );
    expect(sourceKinds()).toEqual([
      ...Object.values(legacySourceSpec),
      'event-display-names',
    ]);
  });

  it('recognizes exactly one complete layout and nothing partial, mixed or repeated', () => {
    const p = Object.keys(publishedSourceSpec),
      l = Object.keys(legacySourceSpec);
    expect(sourceLayoutFor(p)).toBe(publishedSourceSpec);
    expect(sourceLayoutFor([...p].reverse())).toBe(publishedSourceSpec);
    expect(sourceLayoutFor(l)).toBe(legacySourceSpec);
    expect(sourceLayoutFor(p.slice(1))).toBeNull();
    expect(sourceLayoutFor([...p.slice(1), l[0]!])).toBeNull();
    expect(sourceLayoutFor([...p.slice(1), p[1]!])).toBeNull();
    expect(
      sourceLayoutFor([...p, 'content/seasons/2026/overrides.mock.json']),
    ).toBeNull();
    expect(sourceLayoutFor([])).toBeNull();
  });

  it('pins the fixture overrides document R0 and P0 sealed', async () => {
    const file = JSON.parse(
      readFileSync(
        join(repoRoot, 'content', 'seasons', '2026', 'overrides.mock.json'),
        'utf8',
      ),
    ) as Document;
    delete file.$schema;
    expect(await hashIdentityProjection(file)).toBe(
      legacyOverridesSemanticHash,
    );
    for (const name of ['r0', 'p0'] as const) {
      const sealed = committedSeed(name).snapshot.sourceDocuments.find(
        (d) => d.document.kind === 'overrides',
      )!;
      expect(await hashIdentityProjection(sealed.document)).toBe(
        legacyOverridesSemanticHash,
      );
    }
  });

  it('still supports the production P0 base while the published documents are unchanged', async () => {
    const p0 = committedSeed('p0');
    const digest = p0.snapshot.seasonContent[0]!.baseContentDigest;
    // Non-vacuous: the published set really carries the presentation content
    // P0 cannot (ADR 0033 D4, D6), and P0 stays supported regardless.
    const circuits = published().find(
      (d) => d.document.kind === 'circuit-registry',
    )!.document.circuits as { timezone?: string }[];
    expect(circuits.every((c) => typeof c.timezone === 'string')).toBe(true);
    expect(
      published().some((d) => d.document.kind === 'event-display-names'),
    ).toBe(true);
    expect(await hashIdentityProjection(published())).not.toBe(digest);
    expect(
      await legacyBaseDigest(p0.snapshot.sourceDocuments, published()),
    ).toBe(digest);
    // The committed artifact itself remains valid history.
    await expect(validateSeed(p0)).resolves.toBeDefined();
  });

  it('supports no legacy base it did not support before the split', async () => {
    // R0 predates P0's reviewed addition, so it was already unsupported.
    const r0 = committedSeed('r0');
    expect(
      await legacyBaseDigest(r0.snapshot.sourceDocuments, published()),
    ).not.toBe(r0.snapshot.seasonContent[0]!.baseContentDigest);
    const p0 = committedSeed('p0'),
      digest = p0.snapshot.seasonContent[0]!.baseContentDigest;
    // Any other overrides document is refused outright.
    const otherOverrides = p0.snapshot.sourceDocuments.map((d) =>
      d.document.kind === 'overrides'
        ? { ...d, document: { ...d.document, drivers: [] } }
        : d,
    );
    expect(await legacyBaseDigest(otherOverrides, published())).toBeNull();
    // A changed published document no longer matches the sealed base.
    const changed = published().map((d) =>
      d.document.kind === 'circuit-registry'
        ? { ...d, document: { ...d.document, note: 'changed' } }
        : d,
    );
    expect(
      await legacyBaseDigest(p0.snapshot.sourceDocuments, changed),
    ).not.toBe(digest);
    // Only the venue zone is set aside: any other circuit fact still counts.
    const changedFact = published().map((d) =>
      d.document.kind === 'circuit-registry'
        ? {
            ...d,
            document: {
              ...d.document,
              circuits: (d.document.circuits as Document[]).map((c) =>
                c.id === 'sepang' ? { ...c, locality: 'Sepang' } : c,
              ),
            },
          }
        : d,
    );
    expect(
      await legacyBaseDigest(p0.snapshot.sourceDocuments, changedFact),
    ).not.toBe(digest);
    // A published-layout or incomplete revision is not a legacy base.
    expect(await legacyBaseDigest(published(), published())).toBeNull();
    expect(
      await legacyBaseDigest(p0.snapshot.sourceDocuments.slice(1), published()),
    ).toBeNull();
  });

  it('seals a seed from the published files under the published layout with the bundled base', async () => {
    const seed = await prepareSeed(publishedCorpus());
    expect(seed.sources.map((s) => s.path)).toEqual(
      Object.keys(publishedSourceSpec).sort((a, b) => (a < b ? -1 : 1)),
    );
    expect(seed.snapshot.seasonContent[0]!.baseContentDigest).toBe(
      await hashIdentityProjection(published()),
    );
  });

  it('refuses a source set that mixes the two layouts', async () => {
    const corpus = publishedCorpus();
    corpus[0] = {
      ...corpus[0]!,
      path: Object.keys(legacySourceSpec).find(
        (p) => legacySourceSpec[p] === publishedSourceSpec[corpus[0]!.path],
      )!,
    };
    await expect(prepareSeed(corpus)).rejects.toMatchObject({
      code: 'complete-source-set',
    });
  });
});
