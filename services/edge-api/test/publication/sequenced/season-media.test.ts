/**
 * The season `media` document through the sequenced publication service
 * (ADR 0032 D5, D6, D12; M4).
 *
 * Catalogs here are synthetic (the M3 contract fixture's identities); the
 * repository's curated media content stays empty.
 */

import { describe, expect, it } from 'vitest';

import {
  assembleSeasonMediaCatalog,
  deriveCatalogVersion,
} from '../../../src/contract/media-catalog/catalog.mjs';
import type {
  BootstrapData,
  ContentManifest,
  MediaAsset,
  Season,
  SeasonMediaCatalog,
  SeasonMediaDriverPortrait,
  SeasonMediaGrandPrixLayout,
} from '../../../src/contract/types';
import {
  mediaBundleFrom,
  type CuratedCatalogFile,
  type MediaBundle,
} from '../../../src/media/bundle';
import type { MediaRightsRecord } from '../../../src/media/rights';
import { handlePublicRequest } from '../../../src/public/router';
import type { GeneratedSnapshotSet } from '../../../src/snapshots/generator';
import { seasonMediaDocument } from '../../../src/snapshots/generator';
import {
  mediaDocumentOf,
  withMediaDocument,
} from '../../../src/publication/sequenced/media-policy';
import { SequencedPublicationService } from '../../../src/publication/sequenced/service';
import type { FreshnessPolicy } from '../../../src/publication/sequenced/freshness-horizon';
import { readStoredInventory } from '../../../src/publication/version-inventory';
import { FixedClock } from '../../../src/runtime/clock';
import type {
  SnapshotDocumentName,
  StoredSnapshot,
} from '../../../src/storage/types';
import { runtimeSnapshotValidator } from '../../../src/validation/snapshot-validator';
import populated from '../../fixtures/api/v1/media/season-populated.json';
import {
  SEASON,
  generatedSet,
  portWith,
  sequencedContext,
  type SequencedContext,
} from './support';

// --- synthetic curated content ------------------------------------------------

const assets = populated.data.assets as unknown as MediaAsset[];
const descriptors = new Map(assets.map((asset) => [asset.id, asset]));

interface Lists {
  driverPortraits: SeasonMediaDriverPortrait[];
  constructorCars: SeasonMediaCatalog['constructorCars'];
  constructorLogos: SeasonMediaCatalog['constructorLogos'];
  grandPrixLayouts: SeasonMediaGrandPrixLayout[];
}

const fullLists: Lists = {
  driverPortraits: populated.data.driverPortraits,
  constructorCars: populated.data.constructorCars,
  constructorLogos: populated.data.constructorLogos,
  grandPrixLayouts: populated.data.grandPrixLayouts,
};

/** c1 minus the red portrait: a withdrawal. */
const withdrawnLists: Lists = {
  ...fullLists,
  driverPortraits: fullLists.driverPortraits.filter(
    (link) => link.constructorId !== 'test-team-red',
  ),
};

/** c2 minus round 9's layout: a later edit. */
const editedLists: Lists = {
  ...withdrawnLists,
  grandPrixLayouts: withdrawnLists.grandPrixLayouts.filter(
    (link) => link.round !== 9,
  ),
};

async function catalogFile(
  lists: Lists,
  previousCatalogVersions: string[] = [],
): Promise<CuratedCatalogFile> {
  const base = { season: SEASON, ...lists };
  const catalogVersion = await deriveCatalogVersion(
    assembleSeasonMediaCatalog(base, descriptors, 'pending'),
  );
  return { ...base, catalogVersion, previousCatalogVersions };
}

function rightsFor(expiresAt: string | null = null): MediaRightsRecord[] {
  return assets.map((asset) => ({
    assetId: asset.id,
    entityType: asset.entityType,
    entityId: asset.entityId!,
    category: asset.category,
    version: asset.version,
    attribution: asset.attribution,
    attributionPlacement: asset.attribution === null ? 'none' : 'central',
    territories: ['WORLDWIDE'],
    expiresAt,
    approvedForCommercialUse: true,
    derivativesAllowed: true,
    approvalStatus: 'approved',
  }));
}

function bundleOf(
  files: CuratedCatalogFile[],
  records: MediaRightsRecord[] = rightsFor(),
): MediaBundle {
  return mediaBundleFrom({
    descriptors: assets,
    catalogs: files,
    register: {
      kind: 'media-rights',
      status: 'authoritative',
      assets: records,
    },
  });
}

const emptyBundle = bundleOf([], []);

function catalogOf(file: CuratedCatalogFile): SeasonMediaCatalog {
  return assembleSeasonMediaCatalog(file, descriptors, file.catalogVersion);
}

// --- harness -------------------------------------------------------------------

/** A seed that predates M4: no `media` document, a `null` echo. */
function preM4(set: GeneratedSnapshotSet): GeneratedSnapshotSet {
  return { ...set, documents: withMediaDocument(set.documents, null) };
}

function serviceWith(
  ctx: SequencedContext,
  bundle: MediaBundle,
  options: {
    port?: SequencedContext['port'];
    freshnessPolicy?: FreshnessPolicy;
    contentVersion?: string;
  } = {},
): SequencedPublicationService {
  const season = named(ctx.seedSet.documents, 'season').data as Season;
  const manifest = named(ctx.seedSet.documents, 'content:manifest')
    .data as ContentManifest;
  return new SequencedPublicationService({
    port: options.port ?? ctx.port,
    fallback: ctx.legacy,
    storage: ctx.storage,
    validator: runtimeSnapshotValidator,
    purger: ctx.purger,
    logger: ctx.logger,
    clock: ctx.clock,
    purgeOrigin: 'https://api.gridview.local',
    freshnessPolicy: options.freshnessPolicy,
    mediaBundle: bundle,
    curatedMetadata: () => ({
      contentVersion: options.contentVersion ?? manifest.contentVersion,
      mediaVersion: null,
      attributionVersion: manifest.attributionVersion!,
      seasonLabel: season.label,
    }),
  });
}

function named(
  documents: readonly StoredSnapshot[],
  name: SnapshotDocumentName,
): StoredSnapshot {
  const found = documents.find((document) => document.documentName === name);
  if (!found) throw new Error(`no ${name}`);
  return found;
}

async function activeVersion(ctx: SequencedContext): Promise<string> {
  const authority = await ctx.port.readAuthority(SEASON);
  if (!('activeVersion' in authority) || authority.activeVersion === null) {
    throw new Error('no active release');
  }
  return authority.activeVersion;
}

async function release(
  ctx: SequencedContext,
  version?: string,
): Promise<StoredSnapshot[]> {
  const at = version ?? (await activeVersion(ctx));
  const inventory = await readStoredInventory(ctx.storage, SEASON, at);
  if (inventory.kind !== 'documents') throw new Error('no inventory');
  const documents: StoredSnapshot[] = [];
  for (const name of inventory.documents) {
    documents.push(
      (await ctx.storage.readVersionedDocument(SEASON, at, name))!,
    );
  }
  return documents;
}

/** `data` without the volatile instants Home embeds (ADR 0020 D1.7). */
function stable(document: StoredSnapshot): unknown {
  if (document.documentName !== 'home') return document.data;
  const home = document.data as { freshness: Record<string, unknown> };
  return {
    ...home,
    freshness: { ...home.freshness, generatedAt: null, staleAfter: null },
  };
}

function echoes(documents: readonly StoredSnapshot[]): (string | null)[] {
  return [
    (named(documents, 'bootstrap').data as BootstrapData).mediaVersion,
    (named(documents, 'content:manifest').data as ContentManifest).mediaVersion,
  ];
}

let tick = 0;
/** A sporting candidate strictly later than the seed, with `catalog` as media. */
async function candidate(
  _ctx: SequencedContext,
  catalog: SeasonMediaCatalog | null,
): Promise<GeneratedSnapshotSet> {
  tick += 1;
  const clock = new FixedClock(
    new Date(Date.parse('2026-07-21T00:00:00.000Z') + tick * 60_000),
  );
  const set = await generatedSet(clock, 'ignored', {
    sourceUpdatedAt: new Date(
      Date.parse('2026-07-15T00:00:00.000Z') + tick * 1000,
    ).toISOString(),
    contentVersion: '2026.07.10.1',
  });
  const at = clock.now().toISOString();
  const media =
    catalog === null
      ? null
      : seasonMediaDocument(catalog, '2026.07.10.1', at, set.sourceUpdatedAt);
  return { ...set, documents: withMediaDocument(set.documents, media) };
}

function heldLines(ctx: SequencedContext): unknown[] {
  return ctx.logger.events
    .filter((event) => event.operation === 'publication.media.held')
    .map((event) => event.failureCategory);
}

// --- tests ----------------------------------------------------------------------

describe('ordinary publication carries the season media document', () => {
  it('publishes a first media document over a pre-M4 release, echoing its version', async () => {
    const ctx = await sequencedContext({ seedTransform: preM4 });
    expect(mediaDocumentOf(await release(ctx))).toBeNull();
    const c1 = await catalogFile(fullLists);
    const service = serviceWith(ctx, bundleOf([c1]));

    const result = await service.publish(await candidate(ctx, catalogOf(c1)));

    expect(result.status).toBe('applied');
    const documents = await release(ctx);
    expect(mediaDocumentOf(documents)!.data).toEqual(catalogOf(c1));
    expect(echoes(documents)).toEqual([c1.catalogVersion, c1.catalogVersion]);
    expect(result.purgedUrls).toContain(
      'https://api.gridview.local/v1/seasons/2026/media',
    );
  });

  it('refuses a candidate without media once the active release has one', async () => {
    const ctx = await sequencedContext();
    const before = await activeVersion(ctx);
    const result = await serviceWith(ctx, emptyBundle).publish(
      await candidate(ctx, null),
    );
    expect(result).toMatchObject({
      status: 'rejected',
      reason: 'media-document-required',
    });
    expect(await activeVersion(ctx)).toBe(before);
  });

  it('keeps every sporting document provenance on a media-only change', async () => {
    const ctx = await sequencedContext();
    const c1 = await catalogFile(fullLists);
    const service = serviceWith(ctx, bundleOf([c1]));
    const seeded = await release(ctx);

    const result = await service.republishCuratedMedia(SEASON);
    expect(result.status).toBe('applied');

    const after = await release(ctx);
    const changed = new Set(['media', 'bootstrap', 'content:manifest']);
    for (const document of after) {
      const prior = seeded.find(
        (item) => item.documentName === document.documentName,
      )!;
      if (changed.has(document.documentName)) {
        expect(document.meta.sourceUpdatedAt, document.documentName).not.toBe(
          prior.meta.sourceUpdatedAt,
        );
      } else {
        expect(document.meta.sourceUpdatedAt, document.documentName).toBe(
          prior.meta.sourceUpdatedAt,
        );
        expect(stable(document), document.documentName).toEqual(stable(prior));
      }
    }
  });

  it('gives the media document a fixed day of freshness under the calendar horizon', async () => {
    const ctx = await sequencedContext({ freshnessPolicy: 'calendar-horizon' });
    const c1 = await catalogFile(fullLists);
    const service = serviceWith(ctx, bundleOf([c1]), {
      freshnessPolicy: 'calendar-horizon',
    });
    expect((await service.republishCuratedMedia(SEASON)).status).toBe(
      'applied',
    );
    const after = await release(ctx);
    const media = named(after, 'media');
    expect(
      Date.parse(media.meta.staleAfter) - Date.parse(media.meta.generatedAt),
    ).toBe(86_400_000);
    // Sporting documents keep the sporting policy, never the media day.
    const calendar = named(after, 'calendar');
    expect(calendar.meta.staleAfter).not.toBe(media.meta.staleAfter);
    expect(calendar.meta.staleAfter).toBe(named(after, 'home').meta.staleAfter);
  });
});

describe('the stale-bundle safeguard', () => {
  async function publishedC2(ctx: SequencedContext) {
    const c1 = await catalogFile(fullLists);
    const c2 = await catalogFile(withdrawnLists, [c1.catalogVersion]);
    const result = await serviceWith(ctx, bundleOf([c2])).publish(
      await candidate(ctx, catalogOf(c2)),
    );
    expect(result.status).toBe('applied');
    return { c1, c2 };
  }

  it('holds the active catalog when an older bundle would restore a withdrawal', async () => {
    const ctx = await sequencedContext();
    const { c1, c2 } = await publishedC2(ctx);
    // A Worker still built from the c1 bundle: it never heard of c2.
    const stale = serviceWith(ctx, bundleOf([c1]));

    const result = await stale.publish(await candidate(ctx, catalogOf(c1)));

    expect(result.status).toBe('applied');
    const documents = await release(ctx);
    expect(mediaDocumentOf(documents)!.data).toEqual(catalogOf(c2));
    expect(echoes(documents)).toEqual([c2.catalogVersion, c2.catalogVersion]);
    expect(heldLines(ctx)).toEqual(['bundle-behind']);
    expect(await stale.republishCuratedMedia(SEASON)).toMatchObject({
      status: 'rejected',
      reason: 'media-bundle-behind',
    });
  });

  it('lets a newer bundle that records the superseded version replace it', async () => {
    const ctx = await sequencedContext();
    const { c1, c2 } = await publishedC2(ctx);
    const c3 = await catalogFile(editedLists, [
      c1.catalogVersion,
      c2.catalogVersion,
    ]);
    const result = await serviceWith(ctx, bundleOf([c3])).publish(
      await candidate(ctx, catalogOf(c3)),
    );
    expect(result.status).toBe('applied');
    expect(mediaDocumentOf(await release(ctx))!.data).toEqual(catalogOf(c3));
    expect(heldLines(ctx)).toEqual([]);
  });

  it('fails closed when the superseded version was not recorded', async () => {
    const ctx = await sequencedContext();
    const { c2 } = await publishedC2(ctx);
    const c3 = await catalogFile(editedLists); // forgot c2
    await serviceWith(ctx, bundleOf([c3])).publish(
      await candidate(ctx, catalogOf(c3)),
    );
    expect(mediaDocumentOf(await release(ctx))!.data).toEqual(catalogOf(c2));
    expect(heldLines(ctx)).toEqual(['bundle-behind']);
  });
});

describe('rights at the publication boundary', () => {
  it('never newly publishes an asset whose permission has expired', async () => {
    const ctx = await sequencedContext({ seedTransform: preM4 });
    const c1 = await catalogFile(fullLists);
    // Expired one millisecond before the publication clock.
    const lapsed = bundleOf([c1], rightsFor('2026-07-20T00:00:00.000Z'));
    const service = serviceWith(ctx, lapsed);

    const result = await service.publish(await candidate(ctx, catalogOf(c1)));

    expect(result.status).toBe('applied');
    // Nothing was ever published, so nothing is carried and the echo is null.
    const documents = await release(ctx);
    expect(mediaDocumentOf(documents)).toBeNull();
    expect(echoes(documents)).toEqual([null, null]);
    expect(heldLines(ctx)).toEqual(['rights-not-current']);
    expect(await service.republishCuratedMedia(SEASON)).toMatchObject({
      status: 'rejected',
      reason: 'media-rights-not-current',
    });
  });

  it('publishes while every permission is still current', async () => {
    const ctx = await sequencedContext({ seedTransform: preM4 });
    const c1 = await catalogFile(fullLists);
    const current = bundleOf([c1], rightsFor('2027-01-01T00:00:00.000Z'));
    expect(
      (await serviceWith(ctx, current).republishCuratedMedia(SEASON)).status,
    ).toBe('applied');
    expect(mediaDocumentOf(await release(ctx))!.data).toEqual(catalogOf(c1));
  });
});

describe('rollback carries the active media document forward', () => {
  it('copies the active catalog verbatim, whatever the target carried', async () => {
    const ctx = await sequencedContext({ seedTransform: preM4 });
    const pre = await activeVersion(ctx);
    const c1 = await catalogFile(fullLists);
    const c2 = await catalogFile(withdrawnLists, [c1.catalogVersion]);
    await serviceWith(ctx, bundleOf([c1])).publish(
      await candidate(ctx, catalogOf(c1)),
    );
    const withC1 = await activeVersion(ctx);
    const service = serviceWith(ctx, bundleOf([c2]));
    await service.publish(await candidate(ctx, catalogOf(c2)));
    const activeMedia = named(await release(ctx), 'media');

    // To a target that carried c1: c1 is not resurrected.
    expect((await service.rollback(SEASON, withC1)).status).toBe('applied');
    let documents = await release(ctx);
    expect(named(documents, 'media').data).toEqual(activeMedia.data);
    expect(echoes(documents)).toEqual([c2.catalogVersion, c2.catalogVersion]);

    // To a target from before media existed: still c2, never a 404.
    expect((await service.rollback(SEASON, pre)).status).toBe('applied');
    documents = await release(ctx);
    expect(named(documents, 'media').data).toEqual(activeMedia.data);
    // The target's sporting data, verbatim.
    expect(named(documents, 'calendar').data).toEqual(
      named(await release(ctx, pre), 'calendar').data,
    );
  });

  it('carries none when the active release has none, even if the target had one', async () => {
    // An older version with media, then a pre-M4 seed as the active release.
    const ctx = await sequencedContext({ seedTransform: preM4 });
    const c1 = await catalogFile(fullLists);
    const withMedia = await candidate(ctx, catalogOf(c1));
    // Written through the legacy store as a retained, inventoried version.
    for (const document of withMedia.documents) {
      await ctx.storage.writeVersionedDocument(SEASON, 'v-older', document);
    }
    await ctx.storage.writeVersionInventory(
      SEASON,
      'v-older',
      withMedia.documents.map((document) => document.documentName),
    );
    await ctx.storage.writePublicationMetadata(SEASON, 'v-older', {
      schemaVersion: 1,
      sourceOrderingInput: '2026-07-01T00:00:00.000Z',
    });

    const result = await ctx.service.rollback(SEASON, 'v-older');

    expect(result.status).toBe('applied');
    const documents = await release(ctx);
    expect(mediaDocumentOf(documents)).toBeNull();
    expect(echoes(documents)).toEqual([null, null]);
  });
});

describe('republish-curated-media', () => {
  it('publishes the first null-version document over a pre-M4 release instead of skipping', async () => {
    const ctx = await sequencedContext({ seedTransform: preM4 });
    const result = await serviceWith(ctx, emptyBundle).republishCuratedMedia(
      SEASON,
    );
    expect(result.status).toBe('applied');
    const documents = await release(ctx);
    expect(mediaDocumentOf(documents)!.data).toMatchObject({
      season: SEASON,
      catalogVersion: null,
      assets: [],
    });
    expect(echoes(documents)).toEqual([null, null]);
  });

  it('skips idempotently only for an equal present document, writing nothing', async () => {
    const ctx = await sequencedContext();
    const before = await activeVersion(ctx);
    const result = await serviceWith(ctx, emptyBundle).republishCuratedMedia(
      SEASON,
    );
    expect(result).toMatchObject({ status: 'skipped', reason: 'idempotent' });
    expect(await activeVersion(ctx)).toBe(before);
  });

  it('is byte-stable: the next ordinary publication regenerates the same media document', async () => {
    const ctx = await sequencedContext();
    const c1 = await catalogFile(fullLists);
    const service = serviceWith(ctx, bundleOf([c1]));
    await service.republishCuratedMedia(SEASON);
    const republished = named(await release(ctx), 'media');
    await service.publish(await candidate(ctx, catalogOf(c1)));
    const next = named(await release(ctx), 'media');
    expect(next.data).toEqual(republished.data);
    // Same revision, so the sequencer kept its observation time.
    expect(next.meta.sourceUpdatedAt).toBe(republished.meta.sourceUpdatedAt);
  });

  it('refuses a season the sequencer does not serve', async () => {
    const ctx = await sequencedContext({ cutover: 'none' });
    expect(
      await serviceWith(ctx, emptyBundle).republishCuratedMedia(SEASON),
    ).toMatchObject({ status: 'rejected', reason: 'no-active-version' });
  });

  it('refuses when the curated labels moved on', async () => {
    const ctx = await sequencedContext({ seedTransform: preM4 });
    const service = serviceWith(ctx, emptyBundle, {
      contentVersion: '2026.08.01.1',
    });
    expect(await service.republishCuratedMedia(SEASON)).toMatchObject({
      status: 'rejected',
      reason: 'curated-metadata-mismatch',
    });
  });

  it('loses a predecessor race cleanly, with no effect', async () => {
    const ctx = await sequencedContext();
    const c1 = await catalogFile(fullLists);
    let raced = false;
    const port = portWith(ctx.port, {
      prepare: async (request) => {
        if (!raced) {
          raced = true;
          const tick = await serviceWith(ctx, emptyBundle).publish(
            await candidate(ctx, catalogOf(await catalogFile(fullLists))),
          );
          expect(tick.status).not.toBe('failed');
        }
        return ctx.port.prepare(request);
      },
    });
    const winner = await (async () => {
      const result = await serviceWith(ctx, bundleOf([c1]), {
        port,
      }).republishCuratedMedia(SEASON);
      return result;
    })();
    expect(winner.status).not.toBe('applied');
    expect(winner.reason).toBe('guard-predecessor-stale');
  });
});

describe('the drift report', () => {
  it('reports equality, the needed republication and a stale bundle', async () => {
    const ctx = await sequencedContext();
    const c1 = await catalogFile(fullLists);
    const c2 = await catalogFile(withdrawnLists, [c1.catalogVersion]);

    let report = await serviceWith(ctx, emptyBundle).mediaDrift([SEASON]);
    expect(report.entries).toEqual([
      expect.objectContaining({
        season: SEASON,
        authority: 'active',
        activeHasMedia: true,
        activeCatalogVersion: null,
        bundledCatalogVersion: null,
        contentEqual: true,
        bundleBehind: false,
        needsRepublication: false,
      }),
    ]);

    report = await serviceWith(ctx, bundleOf([c2])).mediaDrift([SEASON]);
    expect(report.entries[0]).toMatchObject({
      contentEqual: false,
      needsRepublication: true,
      bundledCatalogVersion: c2.catalogVersion,
    });

    await serviceWith(ctx, bundleOf([c2])).republishCuratedMedia(SEASON);
    report = await serviceWith(ctx, bundleOf([c1])).mediaDrift([SEASON]);
    expect(report.entries[0]).toMatchObject({
      activeCatalogVersion: c2.catalogVersion,
      bundleBehind: true,
    });
  });

  it('flags an active catalog that serves a lapsed permission', async () => {
    const ctx = await sequencedContext();
    const c1 = await catalogFile(fullLists);
    await serviceWith(ctx, bundleOf([c1])).republishCuratedMedia(SEASON);
    const lapsed = bundleOf([c1], rightsFor('2026-07-20T00:00:00.000Z'));
    const report = await serviceWith(ctx, lapsed).mediaDrift([SEASON]);
    expect(report.entries[0]).toMatchObject({
      contentEqual: true,
      bundleRightsCurrent: false,
      activeRightsCurrent: false,
    });
  });

  it('writes nothing and names a season the sequencer does not serve', async () => {
    const ctx = await sequencedContext({ cutover: 'none' });
    const report = await serviceWith(ctx, emptyBundle).mediaDrift([SEASON]);
    expect(report.entries[0]).toMatchObject({
      authority: 'not-sequenced',
      needsRepublication: null,
    });
  });
});

describe('GET /v1/seasons/{season}/media', () => {
  it('answers 404 RESOURCE_NOT_AVAILABLE for a release without media', async () => {
    const ctx = await sequencedContext({ seedTransform: preM4 });
    const { response } = await handlePublicRequest(
      new Request('https://api.gridview.local/v1/seasons/2026/media'),
      ctx.storage,
      'req',
      { mode: 'sequencer', port: ctx.port },
    );
    expect(response.status).toBe(404);
    expect(await response.json()).toMatchObject({
      error: { code: 'RESOURCE_NOT_AVAILABLE', retryable: false },
    });
  });

  it('serves the catalog with the snapshot envelope, ETag and 304', async () => {
    const ctx = await sequencedContext();
    const authority = { mode: 'sequencer', port: ctx.port } as const;
    const url = 'https://api.gridview.local/v1/seasons/2026/media';
    const first = await handlePublicRequest(
      new Request(url),
      ctx.storage,
      'req',
      authority,
    );
    expect(first.response.status).toBe(200);
    const body = (await first.response.json()) as {
      data: SeasonMediaCatalog;
      meta: { season: number; staleAfter: string; generatedAt: string };
    };
    expect(body.data).toEqual({
      season: SEASON,
      catalogVersion: null,
      assets: [],
      driverPortraits: [],
      constructorCars: [],
      constructorLogos: [],
      grandPrixLayouts: [],
    });
    expect(body.meta.season).toBe(SEASON);
    const etag = first.response.headers.get('ETag');
    expect(etag).toBeTruthy();
    const second = await handlePublicRequest(
      new Request(url, { headers: { 'If-None-Match': etag! } }),
      ctx.storage,
      'req',
      authority,
    );
    expect(second.response.status).toBe(304);
  });
});

describe('the media document meets the published-catalog contract', () => {
  it('refuses a catalog published under another season', async () => {
    const c1 = await catalogFile(fullLists);
    const document = seasonMediaDocument(
      { ...catalogOf(c1), season: 2025 },
      '2026.07.10.1',
      '2026-07-21T00:00:00.000Z',
    );
    const issues = runtimeSnapshotValidator.validate({
      ...document,
      meta: { ...document.meta, season: SEASON },
    });
    expect(issues.map((issue) => issue.message)).toContain('season-mismatch');
  });

  it('accepts the synthetic catalog and the empty catalog', async () => {
    const c1 = await catalogFile(fullLists);
    for (const catalog of [
      catalogOf(c1),
      catalogOf({ ...c1, ...emptyLists() }),
    ]) {
      expect(
        runtimeSnapshotValidator.validate(
          seasonMediaDocument(catalog, 'x', '2026-07-21T00:00:00.000Z'),
        ),
      ).toEqual([]);
    }
  });
});

function emptyLists(): Lists {
  return {
    driverPortraits: [],
    constructorCars: [],
    constructorLogos: [],
    grandPrixLayouts: [],
  };
}
