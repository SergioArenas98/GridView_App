/**
 * The Worker-side pieces of season media publication (ADR 0032 D4, D5; M4):
 * the bundled content, the rights check at the publication boundary, the
 * generated `media` document and its revision isolation, the purge mapping
 * and the operator route's input handling.
 */

import { existsSync, readdirSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

import { describe, expect, it } from 'vitest';

import { handleMediaRequest } from '../../src/admin/media-routes';
import { invalidationUrlsForDocuments } from '../../src/cache/purge';
import {
  assembleSeasonMediaCatalog,
  catalogVersionIsCurrent,
} from '../../src/contract/media-catalog/catalog.mjs';
import type {
  BootstrapData,
  ContentManifest,
  SeasonMediaCatalog,
} from '../../src/contract/types';
import {
  bundledCatalogSeasons,
  bundledMedia,
  knownCatalogVersions,
  seasonMediaCatalogFor,
} from '../../src/media/bundle';
import { MockFormulaOneProvider } from '../../src/providers/mock/mock-provider';
import {
  CutoverPausedCuratedMediaCommands,
  type CuratedMediaCommands,
} from '../../src/publication/sequenced/curated-media';
import { snapshotRevision } from '../../src/publication/snapshot-revision';
import { FixedClock } from '../../src/runtime/clock';
import { generateSnapshotSet } from '../../src/snapshots/generator';
import { curatedSeasonMetadata } from '../../src/sync/coordinated/outcome/metadata';
import populated from '../fixtures/api/v1/media/season-populated.json';

const here = dirname(fileURLToPath(import.meta.url));
const catalogDirectory = join(here, '../../../../content/media/catalogs');
const NOW = '2026-07-20T12:00:00.000Z';

const fixture = populated.data as unknown as SeasonMediaCatalog;
describe('the bundled curated media content', () => {
  it('imports every curated catalog file, each at its derived version', async () => {
    const files = existsSync(catalogDirectory)
      ? readdirSync(catalogDirectory).filter((name) => name.endsWith('.json'))
      : [];
    expect(bundledCatalogSeasons().map((season) => `${season}.json`)).toEqual(
      files.sort(),
    );
    for (const season of bundledCatalogSeasons()) {
      expect(
        await catalogVersionIsCurrent(seasonMediaCatalogFor(season)),
        `season ${season}`,
      ).toBe(true);
    }
  });

  it('keeps production media empty: 2026 publishes the uncurated empty catalog', () => {
    expect(bundledMedia.descriptors.size).toBe(0);
    expect(seasonMediaCatalogFor(2026)).toEqual({
      season: 2026,
      catalogVersion: null,
      assets: [],
      driverPortraits: [],
      constructorCars: [],
      constructorLogos: [],
      grandPrixLayouts: [],
    });
    expect(knownCatalogVersions(2026).size).toBe(0);
    expect(curatedSeasonMetadata(2026)?.mediaVersion).toBeNull();
  });
});

describe('the generated media document', () => {
  async function source(contentVersion = '2026.07.20.1') {
    const clock = new FixedClock(new Date(NOW));
    return new MockFormulaOneProvider({
      clock,
      contentVersion,
    }).fetchSeasonSource(2026, [
      'season-calendar',
      'event-schedule',
      'profiles',
      'standings',
      'results',
    ]);
  }

  const catalog = assembleSeasonMediaCatalog(
    { ...fixture, season: 2026 },
    new Map(fixture.assets.map((item) => [item.id, item])),
    fixture.catalogVersion!,
  );

  it('is generated deterministically, outside the base set, echoed by bootstrap and the manifest', async () => {
    const input = await source();
    const first = generateSnapshotSet(input, NOW, 'v1', catalog);
    const second = generateSnapshotSet(input, NOW, 'v1', catalog);
    expect(first).toEqual(second);
    const media = first.documents.find((d) => d.documentName === 'media')!;
    expect(media.data).toEqual(catalog);
    expect(media.resourceIdentity).toBe('v1:2026:media');
    expect(
      Date.parse(media.meta.staleAfter) - Date.parse(media.meta.generatedAt),
    ).toBe(86_400_000);
    const bootstrap = first.documents.find(
      (d) => d.documentName === 'bootstrap',
    )!.data as BootstrapData;
    const manifest = first.documents.find(
      (d) => d.documentName === 'content:manifest',
    )!.data as ContentManifest;
    expect([bootstrap.mediaVersion, manifest.mediaVersion]).toEqual([
      catalog.catalogVersion,
      catalog.catalogVersion,
    ]);
  });

  it('defaults to the bundled catalog, ignoring a provider-side media label', async () => {
    const set = generateSnapshotSet(await source(), NOW, 'v1');
    const media = set.documents.find((d) => d.documentName === 'media')!;
    expect(media.data).toEqual(seasonMediaCatalogFor(2026));
    const manifest = set.documents.find(
      (d) => d.documentName === 'content:manifest',
    )!.data as ContentManifest;
    expect(manifest.mediaVersion).toBeNull();
  });

  it('changes only media, bootstrap and the manifest revisions on a media-only change', async () => {
    const input = await source();
    const without = generateSnapshotSet(input, NOW, 'v1');
    const withCatalog = generateSnapshotSet(input, NOW, 'v1', catalog);
    const changed: string[] = [];
    for (const document of withCatalog.documents) {
      const prior = without.documents.find(
        (item) => item.documentName === document.documentName,
      )!;
      const [a, b] = await Promise.all([
        snapshotRevision({
          documentName: document.documentName,
          schemaVersion: 1,
          data: document.data,
        }),
        snapshotRevision({
          documentName: prior.documentName,
          schemaVersion: 1,
          data: prior.data,
        }),
      ]);
      if (a !== b) changed.push(document.documentName);
    }
    expect(changed.sort()).toEqual(['bootstrap', 'content:manifest', 'media']);
  });
});

describe('the media cache-purge mapping', () => {
  it('invalidates the season media route with the release', () => {
    expect(
      invalidationUrlsForDocuments(
        'https://api.gridview.local',
        2026,
        ['media'],
        'season-is-current',
      ),
    ).toContain('https://api.gridview.local/v1/seasons/2026/media');
  });
});

describe('the media operator routes', () => {
  const calls: string[] = [];
  const commands: CuratedMediaCommands = {
    republishCuratedMedia: async (season) => {
      calls.push(`republish:${season}`);
      return {
        status: 'skipped',
        season,
        version: 'v',
        previousVersion: 'v',
        reason: 'idempotent',
        cachePurgeOk: true,
        cachePurge: 'not-required',
        pointerMaintenance: 'not-required',
        purgedUrls: [],
      };
    },
    mediaDrift: async (seasons) => {
      calls.push(`drift:${seasons?.join(',') ?? 'all'}`);
      return { entries: [] };
    },
  };
  const send = (method: string, path: string, with_ = commands) =>
    handleMediaRequest(
      new Request(`https://api.gridview.local${path}`, { method }),
      new URL(`https://api.gridview.local${path}`),
      with_,
      'req',
    );

  it('requires an explicit, valid season to republish', async () => {
    expect((await send('POST', '/internal/admin/media/republish')).status).toBe(
      400,
    );
    expect(
      (await send('POST', '/internal/admin/media/republish?season=26')).status,
    ).toBe(400);
    expect(
      (await send('POST', '/internal/admin/media/republish?season=2026&x=1'))
        .status,
    ).toBe(400);
    expect(
      (await send('POST', '/internal/admin/media/republish?season=2026'))
        .status,
    ).toBe(200);
    expect(calls).toEqual(['republish:2026']);
  });

  it('serves the drift report read-only, and refuses other methods', async () => {
    expect((await send('GET', '/internal/admin/media/drift')).status).toBe(200);
    expect(
      (await send('GET', '/internal/admin/media/drift?season=2026')).status,
    ).toBe(200);
    expect((await send('POST', '/internal/admin/media/drift')).status).toBe(
      405,
    );
    expect(calls.slice(-2)).toEqual(['drift:all', 'drift:2026']);
  });

  it('closes republication for the season a cutover pauses, and only it', async () => {
    const paused = new CutoverPausedCuratedMediaCommands(commands, 2026);
    expect(await paused.republishCuratedMedia(2026)).toMatchObject({
      status: 'rejected',
      reason: 'season-paused-for-cutover',
    });
    expect((await paused.republishCuratedMedia(2025)).status).toBe('skipped');
    expect(await paused.mediaDrift([2026])).toEqual({ entries: [] });
  });

  it('answers 409 without the sequencer authority', async () => {
    const response = await send(
      'POST',
      '/internal/admin/media/republish?season=2026',
      null as unknown as CuratedMediaCommands,
    );
    expect(response.status).toBe(409);
    expect(await response.json()).toMatchObject({
      error: { code: 'MEDIA_COMMANDS_UNAVAILABLE' },
    });
  });
});
