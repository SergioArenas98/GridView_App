import { describe, expect, it } from 'vitest';

import {
  canonicalJsonText,
  deriveCatalogVersion,
  emptySeasonMediaCatalog,
  mediaCatalogDigestText,
  resolveSeasonMediaCatalog,
} from '../../src/contract/media-catalog/catalog.mjs';
import {
  seasonMediaCatalogVersionIsCurrent,
  validateSeasonMediaCatalog,
} from '../../src/contract/normalized/season-media';
import type { MediaAsset, SeasonMediaCatalog } from '../../src/contract/types';
import { canonicalJson } from '../../src/ingest/canonical-json';
import curatedEmpty from '../fixtures/api/v1/media/season-curated-empty.json';
import noCuratedCatalog from '../fixtures/api/v1/media/season-no-curated-catalog.json';
import populatedFixture from '../fixtures/api/v1/media/season-populated.json';

// Synthetic identities and a non-routable host: no real media is described.
const host = 'https://media.gridview.invalid';

function asset(
  id: string,
  entityType: 'driver' | 'constructor' | 'circuit',
  entityId: string,
  category: 'portrait' | 'car' | 'logo' | 'circuit_layout',
  version = 'v1',
): MediaAsset {
  return {
    id,
    entityType,
    entityId,
    category,
    format: 'webp',
    variants: {
      thumbnail: {
        url: `${host}/media/x/${entityId}/${id}/${version}/thumbnail.webp`,
        width: 160,
        height: 160,
      },
      card: {
        url: `${host}/media/x/${entityId}/${id}/${version}/card.webp`,
        width: 480,
        height: 480,
      },
    },
    aspectRatio: 1,
    version,
    attribution: 'Synthetic test asset',
    license: 'synthetic-test-only',
    fallbackCategory: category,
  };
}

const portraitRed = asset(
  'test-driver-a-team-red-portrait',
  'driver',
  'test-driver-a',
  'portrait',
);
const portraitBlue = asset(
  'test-driver-a-team-blue-portrait',
  'driver',
  'test-driver-a',
  'portrait',
);
const carRed = asset(
  'test-team-red-car-2026',
  'constructor',
  'test-team-red',
  'car',
);
const logoRed = asset(
  'test-team-red-logo',
  'constructor',
  'test-team-red',
  'logo',
);
const layoutNorth = asset(
  'test-circuit-north-layout-2000',
  'circuit',
  'test-circuit-north',
  'circuit_layout',
);

function content(): Omit<SeasonMediaCatalog, 'catalogVersion'> {
  return {
    season: 2026,
    assets: [portraitRed, portraitBlue, carRed, logoRed, layoutNorth],
    // A mid-season transfer: one driver, two constructors, two portraits.
    driverPortraits: [
      {
        driverId: 'test-driver-a',
        constructorId: 'test-team-red',
        mediaId: portraitRed.id,
      },
      {
        driverId: 'test-driver-a',
        constructorId: 'test-team-blue',
        mediaId: portraitBlue.id,
      },
    ],
    constructorCars: [{ constructorId: 'test-team-red', mediaId: carRed.id }],
    constructorLogos: [{ constructorId: 'test-team-red', mediaId: logoRed.id }],
    // One shared layout asset backing two rounds at the same circuit.
    grandPrixLayouts: [
      { round: 3, circuitId: 'test-circuit-north', mediaId: layoutNorth.id },
      { round: 9, circuitId: 'test-circuit-north', mediaId: layoutNorth.id },
    ],
  };
}

async function populated(): Promise<SeasonMediaCatalog> {
  const value = content();
  return { ...value, catalogVersion: await deriveCatalogVersion(value) };
}

function codes(value: unknown, season = 2026): string[] {
  const result = validateSeasonMediaCatalog(value, { season });
  return [...result.issues, ...result.problems].map(
    (problem) => `${problem.path} ${problem.code}`,
  );
}

describe('catalogVersion derivation', () => {
  it('is a sha256 digest, deterministic across calls', async () => {
    const first = await deriveCatalogVersion(content());
    expect(first).toMatch(/^sha256:[0-9a-f]{64}$/);
    expect(await deriveCatalogVersion(content())).toBe(first);
  });

  it('excludes catalogVersion itself from its input', async () => {
    const catalog = await populated();
    expect(mediaCatalogDigestText(catalog)).not.toContain('catalogVersion');
    expect(
      await deriveCatalogVersion({ ...catalog, catalogVersion: 'x' } as never),
    ).toBe(catalog.catalogVersion);
  });

  it('is independent of input order, key order and absent-versus-null variants', async () => {
    const base = await deriveCatalogVersion(content());
    const shuffled = content();
    shuffled.assets.reverse();
    shuffled.driverPortraits.reverse();
    shuffled.grandPrixLayouts.reverse();
    const reKeyed = {
      ...shuffled,
      assets: shuffled.assets.map((a) => {
        const entries = Object.entries(a).reverse();
        return {
          ...Object.fromEntries(entries),
          variants: { ...a.variants, detail: null, hero: undefined },
        } as MediaAsset;
      }),
    };
    expect(await deriveCatalogVersion(reKeyed)).toBe(base);
  });

  it('changes on every meaningful descriptor or association change', async () => {
    const base = await deriveCatalogVersion(content());
    const variants: Array<(c: ReturnType<typeof content>) => void> = [
      (c) => (c.assets[0] = { ...c.assets[0]!, version: 'v2' }),
      (c) => (c.assets[0] = { ...c.assets[0]!, attribution: 'Another credit' }),
      (c) =>
        (c.assets[2] = {
          ...c.assets[2]!,
          variants: {
            ...c.assets[2]!.variants,
            card: { url: `${host}/other.webp`, width: 480, height: 480 },
          },
        }),
      (c) => (c.grandPrixLayouts[1] = { ...c.grandPrixLayouts[1]!, round: 10 }),
      (c) => c.constructorLogos.pop(),
      (c) => (c.season = 2027),
    ];
    const seen = new Set([base]);
    for (const change of variants) {
      const changed = content();
      change(changed);
      const version = await deriveCatalogVersion(changed);
      expect(seen.has(version)).toBe(false);
      seen.add(version);
    }
  });

  it('gives an explicitly curated empty catalog a non-null version per season', async () => {
    const empty = emptySeasonMediaCatalog(2026);
    const v2026 = await deriveCatalogVersion(empty);
    const v2027 = await deriveCatalogVersion({ ...empty, season: 2027 });
    expect(v2026).toMatch(/^sha256:[0-9a-f]{64}$/);
    expect(v2027).not.toBe(v2026);
  });

  it('serializes byte-identically to the ingest canonical JSON', () => {
    const value = { b: [1, { z: null, a: 'é' }], a: true, é: 'x' };
    expect(canonicalJsonText(value)).toBe(canonicalJson(value));
    expect(canonicalJsonText(content())).toBe(canonicalJson(content()));
  });

  it('resolves a curated catalog to the canonical published content', async () => {
    const descriptors = new Map(content().assets.map((a) => [a.id, a]));
    const curated = { ...content(), assets: undefined };
    const resolved = await resolveSeasonMediaCatalog(
      curated as never,
      descriptors,
    );
    expect(resolved.assets.map((a) => a.id)).toEqual(
      [...descriptors.keys()].sort(),
    );
    expect(resolved.grandPrixLayouts.map((l) => l.round)).toEqual([3, 9]);
    expect(resolved.catalogVersion).toBe(await deriveCatalogVersion(content()));
    await expect(
      resolveSeasonMediaCatalog(curated as never, new Map()),
    ).rejects.toThrow(/Unknown media asset/);
  });
});

describe('SeasonMediaCatalog contract validation', () => {
  it('accepts a populated catalog with a current version', async () => {
    const catalog = await populated();
    expect(codes(catalog)).toEqual([]);
    expect(await seasonMediaCatalogVersionIsCurrent(catalog)).toBe(true);
  });

  it('accepts the null-version empty catalog and the curated empty catalog', async () => {
    const none = emptySeasonMediaCatalog(2026);
    expect(codes(none)).toEqual([]);
    expect(await seasonMediaCatalogVersionIsCurrent(none)).toBe(true);
    const curatedEmpty = {
      ...none,
      catalogVersion: await deriveCatalogVersion(none),
    };
    expect(codes(curatedEmpty)).toEqual([]);
    expect(await seasonMediaCatalogVersionIsCurrent(curatedEmpty)).toBe(true);
  });

  it('refuses a null version on a non-empty catalog', async () => {
    const catalog = { ...(await populated()), catalogVersion: null };
    expect(codes(catalog)).toContain(
      'data.catalogVersion null-version-not-empty',
    );
    expect(await seasonMediaCatalogVersionIsCurrent(catalog)).toBe(false);
  });

  it('detects a stale version', async () => {
    const catalog = await populated();
    const stale = {
      ...catalog,
      constructorLogos: [],
      assets: catalog.assets.filter((a) => a.id !== logoRed.id),
    };
    expect(codes(stale)).toEqual([]);
    expect(await seasonMediaCatalogVersionIsCurrent(stale)).toBe(false);
  });

  it('refuses unknown properties and malformed identifiers under the closed shape', async () => {
    const catalog = await populated();
    expect(codes({ ...catalog, extra: 1 })).toContain('data unknown-property');
    expect(
      codes({
        ...catalog,
        constructorCars: [{ constructorId: 'Team Red', mediaId: carRed.id }],
      }),
    ).toContain('data.constructorCars[0].constructorId identifier');
    expect(codes({ ...catalog, catalogVersion: 'v1' })).toContain(
      'data.catalogVersion pattern',
    );
    expect(
      codes({
        ...catalog,
        grandPrixLayouts: [
          {
            round: 0,
            circuitId: 'test-circuit-north',
            mediaId: layoutNorth.id,
          },
        ],
      }),
    ).toContain('data.grandPrixLayouts[0].round range');
    expect(codes({ ...catalog, season: 1900 })).toContain('data.season range');
  });

  it('refuses a season other than the requested one', async () => {
    expect(codes(await populated(), 2025)).toContain(
      'data.season season-mismatch',
    );
  });

  it('refuses duplicate asset descriptors and duplicate natural keys', async () => {
    const catalog = await populated();
    expect(
      codes({ ...catalog, assets: [...catalog.assets, carRed] }),
    ).toContain('data.assets[5] duplicate-asset');
    expect(
      codes({
        ...catalog,
        driverPortraits: [
          ...catalog.driverPortraits,
          catalog.driverPortraits[0]!,
        ],
      }),
    ).toContain('data.driverPortraits[2] duplicate-association');
    expect(
      codes({
        ...catalog,
        grandPrixLayouts: [
          ...catalog.grandPrixLayouts,
          {
            round: 3,
            circuitId: 'test-circuit-north',
            mediaId: layoutNorth.id,
          },
        ],
      }),
    ).toContain('data.grandPrixLayouts[2] duplicate-association');
  });

  it('refuses missing references and unreferenced descriptors', async () => {
    const catalog = await populated();
    expect(
      codes({
        ...catalog,
        constructorCars: [
          { constructorId: 'test-team-red', mediaId: 'test-missing' },
        ],
      }),
    ).toEqual(
      expect.arrayContaining([
        'data.constructorCars[0].mediaId missing-asset',
        'data.assets[2] unreferenced-asset',
      ]),
    );
  });

  it('refuses entity and category mismatches', async () => {
    const catalog = await populated();
    // Another team's car under this team.
    expect(
      codes({
        ...catalog,
        constructorCars: [
          { constructorId: 'test-team-blue', mediaId: carRed.id },
        ],
      }),
    ).toContain('data.constructorCars[0].mediaId entity-mismatch');
    // A logo used as a car.
    expect(
      codes({
        ...catalog,
        constructorCars: [
          { constructorId: 'test-team-red', mediaId: logoRed.id },
        ],
        constructorLogos: [
          { constructorId: 'test-team-red', mediaId: carRed.id },
        ],
      }),
    ).toEqual(
      expect.arrayContaining([
        'data.constructorCars[0].mediaId category-mismatch',
        'data.constructorLogos[0].mediaId category-mismatch',
      ]),
    );
    // A layout asserting a different circuit than its asset.
    expect(
      codes({
        ...catalog,
        grandPrixLayouts: [
          {
            round: 3,
            circuitId: 'test-circuit-south',
            mediaId: layoutNorth.id,
          },
        ],
      }),
    ).toContain('data.grandPrixLayouts[0].mediaId entity-mismatch');
  });

  it('keeps distinct historical subjects apart by id', async () => {
    const layout2027 = asset(
      'test-circuit-north-layout-2027',
      'circuit',
      'test-circuit-north',
      'circuit_layout',
    );
    const value = {
      ...emptySeasonMediaCatalog(2027),
      assets: [layout2027],
      grandPrixLayouts: [
        { round: 3, circuitId: 'test-circuit-north', mediaId: layout2027.id },
      ],
    };
    const catalog = {
      ...value,
      catalogVersion: await deriveCatalogVersion(value),
    };
    expect(codes(catalog, 2027)).toEqual([]);
    expect(catalog.assets[0]!.id).not.toBe(layoutNorth.id);
  });

  it('refuses unsupported versions, formats, owners and variants', async () => {
    const catalog = await populated();
    const broken: MediaAsset = {
      ...carRed,
      version: '1.0',
      format: 'avif',
      variants: {
        card: {
          url: 'http://media.gridview.invalid/card.webp',
          width: null,
          height: 480,
        },
      },
      aspectRatio: null,
      license: null,
    };
    expect(
      codes({
        ...catalog,
        assets: catalog.assets.map((a) => (a.id === carRed.id ? broken : a)),
      }),
    ).toEqual(
      expect.arrayContaining([
        'data.assets[2].version asset-version',
        'data.assets[2].format asset-format',
        'data.assets[2].variants.card.url asset-variant-url',
        'data.assets[2].variants.card asset-variant-dimensions',
        'data.assets[2].aspectRatio asset-aspect-ratio',
        'data.assets[2].license asset-license',
      ]),
    );
    const placeholder: MediaAsset = {
      ...carRed,
      entityType: 'placeholder',
      category: 'hero',
      variants: {},
    };
    expect(
      codes({
        ...catalog,
        assets: catalog.assets.map((a) =>
          a.id === carRed.id ? placeholder : a,
        ),
      }),
    ).toEqual(
      expect.arrayContaining([
        'data.assets[2].entityType asset-entity-type',
        'data.assets[2].category asset-category',
        'data.assets[2].variants asset-no-variant',
      ]),
    );
  });
});

describe('shared SeasonMediaCatalog API fixtures', () => {
  const fixtures = {
    'season-populated.json': populatedFixture,
    'season-no-curated-catalog.json': noCuratedCatalog,
    'season-curated-empty.json': curatedEmpty,
  };

  for (const [name, fixture] of Object.entries(fixtures)) {
    it(`${name} passes the closed contract with a current version`, async () => {
      expect(codes(fixture.data, fixture.meta.season)).toEqual([]);
      expect(
        await seasonMediaCatalogVersionIsCurrent(
          fixture.data as SeasonMediaCatalog,
        ),
      ).toBe(true);
    });
  }

  it('keeps the two empty states distinct', () => {
    expect(noCuratedCatalog.data.catalogVersion).toBeNull();
    expect(curatedEmpty.data.catalogVersion).toMatch(/^sha256:[0-9a-f]{64}$/);
  });
});
