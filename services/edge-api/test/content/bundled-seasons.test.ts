import { createHash } from 'node:crypto';

import { describe, expect, it } from 'vitest';

import {
  bootstrapSeason,
  bundledSeasonFiles,
  bundledSeasonFilesFor,
  bundledSeasons,
  seasonalPath,
} from '../../src/content/bundled-seasons';
import { prepareSeed } from '../../src/identity/catalog/seed';
import {
  isPublishedLayout,
  legacySourceSpec,
  publishedSourceSpec,
  publishedSourceSpecFor,
  seasonOfPath,
  sourceLayoutFor,
} from '../../src/identity/catalog/source-layouts';
import { publishedCorpus } from '../identity/catalog/published-corpus';

describe('bundled seasons', () => {
  it('bundles 2026, each file declaring its own season', () => {
    expect(bundledSeasons()).toEqual([2026]);
    for (const files of bundledSeasonFiles())
      for (const [kind, document] of Object.entries(files))
        if (kind !== 'season')
          expect((document as { season: number }).season).toBe(files.season);
    expect(bundledSeasonFilesFor(2027)).toBeUndefined();
  });

  it('bootstraps the latest started bundled season, never an unbundled one', () => {
    const at = (iso: string) => new Date(iso);
    expect(bootstrapSeason(at('2026-12-22T00:00:00Z'))).toBe(2026);
    // Only 2026 is bundled: 2027 is never named before its content exists.
    expect(bootstrapSeason(at('2027-03-01T00:00:00Z'))).toBe(2026);
    expect(bootstrapSeason(at('2025-06-01T00:00:00Z'))).toBe(2026);
    const two = [2026, 2027];
    expect(bootstrapSeason(at('2026-12-31T23:59:59Z'), two)).toBe(2026);
    expect(bootstrapSeason(at('2027-01-01T00:00:00Z'), two)).toBe(2027);
    expect(() => bootstrapSeason(at('2027-01-01T00:00:00Z'), [])).toThrow();
  });
});

describe('multi-season source layouts', () => {
  const twoSeasons = Object.keys(publishedSourceSpecFor([2026, 2027]));

  it('derives the published layout per season', () => {
    expect(publishedSourceSpecFor([2026])).toEqual(publishedSourceSpec);
    expect(twoSeasons).toHaveLength(16);
    expect(seasonalPath(2027, 'event-display-names')).toBe(
      'content/seasons/2027/event-display-names.json',
    );
    expect(seasonOfPath('content/seasons/2027/provider-mappings.json')).toBe(
      2027,
    );
    expect(seasonOfPath('content/registries/drivers.json')).toBeNull();
  });

  it('accepts complete season sets only, and keeps the legacy layout 2026-only', () => {
    expect(sourceLayoutFor(Object.keys(publishedSourceSpec))).toBe(
      publishedSourceSpec,
    );
    expect(isPublishedLayout(sourceLayoutFor(twoSeasons))).toBe(true);
    // A season missing one file is no layout at all.
    expect(
      sourceLayoutFor(
        twoSeasons.filter(
          (p) => p !== 'content/seasons/2027/driver-entries.json',
        ),
      ),
    ).toBeNull();
    // Registries alone name no season.
    expect(
      sourceLayoutFor(twoSeasons.filter((p) => seasonOfPath(p) === null)),
    ).toBeNull();
    expect(sourceLayoutFor(Object.keys(legacySourceSpec))).toBe(
      legacySourceSpec,
    );
  });

  it('refuses a second season that has no reviewed corpus profile', async () => {
    const corpus = publishedCorpus();
    const synthetic = corpus
      .filter((s) => seasonOfPath(s.path) === 2026)
      .map((s) => {
        const text = s.text
          .replaceAll('"season": 2026', '"season": 2027')
          .replaceAll('"season":2026', '"season":2027');
        return {
          ...s,
          path: s.path.replace('/2026/', '/2027/'),
          text,
          fileHash: `sha256:${createHash('sha256')
            .update(Buffer.from(text, 'utf8'))
            .digest('hex')}` as const,
        };
      });
    expect(synthetic).toHaveLength(6);
    await expect(prepareSeed([...corpus, ...synthetic])).rejects.toThrow(
      'seed-dataset-version',
    );
  });
});
