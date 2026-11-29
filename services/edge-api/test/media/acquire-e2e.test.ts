import { mkdtemp, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

import { afterEach, beforeEach, describe, expect, it } from 'vitest';

import {
  downloadAll,
  masterPath,
} from '../../scripts/media/acquire/download.ts';
import {
  FORMULA1_POLICY,
  candidatesFromPage,
} from '../../scripts/media/acquire/formula1.ts';
import {
  mapCandidates,
  type IdentitySnapshot,
} from '../../scripts/media/acquire/mapping.ts';
import type { Transport } from '../../scripts/media/acquire/net.ts';
import {
  draftCatalogAssociations,
  draftRightsRecord,
  reviewOne,
} from '../../scripts/media/acquire/review.ts';
import { Workspace } from '../../scripts/media/acquire/workspace.ts';
import { MEDIA_INPUT_POLICY } from '../../scripts/media/input-policy.ts';
import { publishMedia } from '../../scripts/media/publish.ts';
import { parseRightsRegister } from '../../scripts/media/register.ts';
import { sourceMasterAccess } from '../../scripts/media/source-files.ts';
import { FakeObjectStore, syntheticMaster, testUse } from './support.ts';

// The complete operator workflow on synthetic data: acquisition -> mapping ->
// review -> draft -> (a test-only approval) -> processing -> upload planning
// and upload against a fake store, with masters in an external workspace.

const S = 2026;
const CDN = 'https://media.formula1.com/image/upload';
const PAGE = `
  <img src="${CDN}/v1/common/f1/${S}/teamred/alpbet01/${S}teamredalpbet01right.webp">
  <img src="${CDN}/v1/common/f1/${S}/teamred/${S}teamredcarright.webp">`;
const RACE = `<img src="${CDN}/v1/common/f1/${S}/track/${S}tracknorthparkdetailed.webp">`;
const identity: IdentitySnapshot = {
  season: S,
  drivers: [
    {
      driverId: 'alpha-beta',
      fullName: 'Alpha Beta',
      constructorId: 'team-red',
    },
  ],
  constructors: [{ constructorId: 'team-red', name: 'Team Red' }],
  calendar: [{ round: 1, name: 'North Grand Prix', circuitId: 'north-park' }],
};

let root: string;
beforeEach(async () => {
  root = await mkdtemp(join(tmpdir(), 'gridview-media-e2e-'));
});
afterEach(async () => {
  await rm(root, { recursive: true, force: true });
});

describe('operator media workflow (synthetic)', () => {
  it('acquires, maps, reviews, drafts and publishes a portrait, a car and a layout', async () => {
    const ws = new Workspace(join(root, 'ws'), join(root, 'repo'));
    const candidates = [
      ...candidatesFromPage(PAGE, S, 'https://www.formula1.com/en/drivers'),
      ...candidatesFromPage(
        RACE,
        S,
        'https://www.formula1.com/en/racing/2026/north',
        {
          raceSlug: 'north',
          eventName: 'FORMULA 1 NORTH GRAND PRIX 2026',
        },
      ),
    ];
    const images: Record<string, Buffer> = {
      portrait: await syntheticMaster(600, 1600, { alpha: true }),
      car: await syntheticMaster(1600, 400, { alpha: true }),
      track: await syntheticMaster(1600, 900, { alpha: true }),
    };
    const transport: Transport = async (url) => {
      const name = url.pathname.includes('/track/')
        ? 'track'
        : url.pathname.includes('car')
          ? 'car'
          : 'portrait';
      return {
        status: 200,
        headers: { etag: `"${name}"` },
        body: images[name]!,
      };
    };

    // Mapping, then the operator accepts everything.
    const mapping = mapCandidates(candidates, identity).map((e) => ({
      ...e,
      decision: 'accept' as const,
    }));
    expect(mapping.every((e) => e.status === 'mapped')).toBe(true);

    // Download into the external masters root.
    const jobs = candidates.map((c) => {
      const file = ws.masterFile('formula1', S, c.kind, c.sourceKey);
      return {
        sourceKey: c.sourceKey,
        url: c.originalUrl,
        referencePage: c.referencePage,
        path: masterPath(ws.masters, file),
        file,
      };
    });
    const { results, provenance } = await downloadAll(
      jobs,
      {},
      FORMULA1_POLICY,
      { transport },
    );
    expect(results.every((r) => r.outcome === 'downloaded')).toBe(true);

    // Review and draft.
    const reviews = await Promise.all(
      mapping.map(async (e) => {
        const job = jobs.find((j) => j.sourceKey === e.sourceKey)!;
        const { readFile } = await import('node:fs/promises');
        return reviewOne(e, provenance, await readFile(job.path), []);
      }),
    );
    expect(reviews.map((r) => r.status)).toEqual(['ready', 'ready', 'ready']);
    const drafts = mapping.map((e, i) =>
      draftRightsRecord(
        e,
        candidates.find((c) => c.sourceKey === e.sourceKey)!,
        reviews[i]!,
        provenance,
      ),
    );
    expect(
      drafts.every(
        (d) => d.approvalStatus === 'pending' && d.sourceSha256 !== undefined,
      ),
    ).toBe(true);
    const draftRegister = parseRightsRegister(
      JSON.stringify({
        kind: 'media-rights',
        status: 'development',
        assets: drafts,
      }),
    );

    // The drafts are refused as they stand: the gate fails closed.
    const access = sourceMasterAccess(
      join(root, 'repo', 'content', 'media', 'media-rights.json'),
      MEDIA_INPUT_POLICY,
      ws.masters,
    );
    const base = {
      use: testUse,
      target: 'staging' as const,
      publicBaseUrl: 'https://gridview-api-staging.example.workers.dev',
      readMaster: access.read,
      probeMaster: access.probe,
      requireSourceSha256: true,
    };
    const refused = await publishMedia({ ...base, register: draftRegister });
    expect(refused.outcome).toBe('refused');
    expect(new Set(refused.refusals.map((r) => r.code))).toEqual(
      new Set([
        'not-approved',
        'commercial-use-not-approved',
        'derivatives-not-permitted',
      ]),
    );

    // A test-only approval (a human edit of the register in real use).
    const approved = parseRightsRegister(
      JSON.stringify({
        kind: 'media-rights',
        status: 'mock',
        assets: drafts.map((d) => ({
          ...d,
          approvalStatus: 'approved',
          approvedForCommercialUse: true,
          derivativesAllowed: true,
          rightsHolder: 'GridView (synthetic test asset)',
          licenceBasis: 'GridView-owned synthetic fixture',
        })),
      }),
    );
    const plan = await publishMedia({ ...base, register: approved });
    expect(plan.outcome).toBe('dry-run');
    expect(plan.assets.map((a) => a.id).sort()).toEqual([
      'alpha-beta-team-red-2026-portrait',
      'north-park-2026-layout',
      'team-red-2026-car',
    ]);
    expect(plan.descriptors).toHaveLength(3);

    const store = new FakeObjectStore();
    const uploaded = await publishMedia({
      ...base,
      register: approved,
      upload: true,
      store,
    });
    expect(uploaded.outcome).toBe('uploaded');
    expect(store.objects.size).toBe(uploaded.objects.length + 3);
    const card = uploaded.assets.find((a) => a.category === 'car')!.variants
      .card!;
    expect(card.url).toBe(
      'https://gridview-api-staging.example.workers.dev/media/constructors/team-red/team-red-2026-car/v1/card.webp',
    );

    // Catalog associations for the season.
    const catalog = draftCatalogAssociations(S, mapping);
    expect(catalog.driverPortraits).toEqual([
      {
        driverId: 'alpha-beta',
        constructorId: 'team-red',
        mediaId: 'alpha-beta-team-red-2026-portrait',
      },
    ]);
    expect(catalog.grandPrixLayouts).toEqual([
      { round: 1, circuitId: 'north-park', mediaId: 'north-park-2026-layout' },
    ]);
  });
});
