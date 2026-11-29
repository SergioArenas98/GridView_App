import { describe, expect, it } from 'vitest';

import { deriveCatalogVersion } from '../../src/contract/media-catalog/catalog.mjs';
import {
  affectedSeasonsReport,
  formatAffectedSeasonsReport,
  locateDescriptorSource,
  validateCatalogFiles,
  validateDescriptorSource,
} from '../../scripts/lib/media-content-rules.mjs';

// Synthetic only: invented identities, a non-routable host, no real rights.
const host = 'https://media.gridview.invalid';

function descriptor(id, entityType, entityId, category, version = 'v1') {
  return {
    id,
    entityType,
    entityId,
    category,
    format: 'webp',
    variants: {
      card: {
        url: `${host}/${entityId}/${id}/${version}/card.webp`,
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

function record(asset, overrides = {}) {
  return {
    assetId: asset.id,
    entityType: asset.entityType,
    entityId: asset.entityId,
    category: asset.category,
    version: asset.version,
    sourceFile: `masters/${asset.id}.png`,
    sourceReference: 'synthetic',
    rightsHolder: 'Synthetic',
    licenceBasis: asset.license,
    attribution: asset.attribution,
    attributionPlacement: 'central',
    territories: ['WORLDWIDE'],
    expiresAt: null,
    approvedForCommercialUse: true,
    derivativesAllowed: true,
    approvalStatus: 'approved',
    provenanceNote: 'synthetic test record',
    ...overrides,
  };
}

const portrait = descriptor(
  'test-driver-a-team-red-portrait',
  'driver',
  'test-driver-a',
  'portrait',
);
const car = descriptor(
  'test-team-red-car-2026',
  'constructor',
  'test-team-red',
  'car',
);
const logo = descriptor(
  'test-team-red-logo',
  'constructor',
  'test-team-red',
  'logo',
);
const layout = descriptor(
  'test-circuit-north-layout-2000',
  'circuit',
  'test-circuit-north',
  'circuit_layout',
);
const all = [portrait, car, logo, layout];

const register = (assets = all, overrides = {}) => ({
  kind: 'media-rights',
  status: 'authoritative',
  assets: assets.map((asset) => record(asset, overrides[asset.id] ?? {})),
});

const registryIds = {
  driver: new Set(['test-driver-a']),
  constructor: new Set(['test-team-red', 'test-team-blue']),
  circuit: new Set(['test-circuit-north']),
};

function catalogFile(season = 2026, overrides = {}) {
  return {
    kind: 'media-catalog',
    status: 'authoritative',
    season,
    catalogVersion: 'sha256:' + '0'.repeat(64),
    driverPortraits: [
      {
        driverId: 'test-driver-a',
        constructorId: 'test-team-red',
        mediaId: portrait.id,
      },
    ],
    constructorCars: [{ constructorId: 'test-team-red', mediaId: car.id }],
    constructorLogos: [{ constructorId: 'test-team-red', mediaId: logo.id }],
    grandPrixLayouts: [
      { round: 1, circuitId: 'test-circuit-north', mediaId: layout.id },
    ],
    ...overrides,
  };
}

async function withCurrentVersion(file) {
  const descriptors = new Map(all.map((a) => [a.id, a]));
  const { resolveSeasonMediaCatalog } =
    await import('../../src/contract/media-catalog/catalog.mjs');
  const resolved = await resolveSeasonMediaCatalog(file, descriptors);
  return { ...file, catalogVersion: resolved.catalogVersion };
}

const descriptors = new Map(all.map((a) => [a.id, a]));

describe('locateDescriptorSource', () => {
  it('accepts one authoritative source at its fixed path beside mock registries', () => {
    const result = locateDescriptorSource([
      {
        label: 'content/media/media-assets.mock.json',
        data: { status: 'mock' },
      },
      {
        label: 'content\\media\\media-assets.json',
        data: { status: 'authoritative' },
      },
    ]);
    expect(result.problems).toEqual([]);
    expect(result.source.label).toContain('media-assets.json');
  });

  it('refuses an authoritative source elsewhere, a second one, or a mock at the path', () => {
    expect(
      locateDescriptorSource([
        {
          label: 'content/media/other.json',
          data: { status: 'authoritative' },
        },
      ]).problems,
    ).toHaveLength(1);
    expect(
      locateDescriptorSource([
        { label: 'content/media/media-assets.json', data: { status: 'mock' } },
      ]).problems,
    ).toHaveLength(1);
    const twice = locateDescriptorSource([
      {
        label: 'content/media/media-assets.json',
        data: { status: 'authoritative' },
      },
      { label: 'content/media/x.json', data: { status: 'authoritative' } },
    ]);
    expect(twice.source).toBeNull();
  });

  it('reports no source when only non-authoritative registries exist', () => {
    expect(
      locateDescriptorSource([
        {
          label: 'content/media/media-assets.mock.json',
          data: { status: 'mock' },
        },
      ]),
    ).toEqual({ problems: [], source: null });
  });
});

describe('validateDescriptorSource', () => {
  it('accepts the empty authoritative inventory', () => {
    expect(
      validateDescriptorSource({ assets: [] }, register([])).problems,
    ).toEqual([]);
  });

  it('accepts descriptors matching approved records', () => {
    const result = validateDescriptorSource({ assets: all }, register());
    expect(result.problems).toEqual([]);
    expect([...result.descriptors.keys()]).toEqual(all.map((a) => a.id));
  });

  it('refuses duplicate descriptors', () => {
    expect(
      validateDescriptorSource({ assets: [car, car] }, register([car]))
        .problems,
    ).toEqual(['/assets/1 duplicate media asset id "test-team-red-car-2026"']);
  });

  it('refuses a descriptor without exactly one approved, matching record', () => {
    expect(
      validateDescriptorSource({ assets: [car] }, register([])).problems,
    ).toEqual([
      '/assets/0 needs exactly one rights record for "test-team-red-car-2026", found 0',
    ]);
    expect(
      validateDescriptorSource({ assets: [car] }, register([car, car]))
        .problems,
    ).toHaveLength(1);
    expect(
      validateDescriptorSource(
        { assets: [car] },
        register([car], { [car.id]: { approvalStatus: 'pending' } }),
      ).problems,
    ).toEqual(['/assets/0 rights record is not approved']);
    expect(
      validateDescriptorSource(
        { assets: [car] },
        { ...register([car]), status: 'mock' },
      ).problems,
    ).toEqual(['/assets/0 no authoritative media rights register']);
    expect(validateDescriptorSource({ assets: [car] }, null).problems).toEqual([
      '/assets/0 no authoritative media rights register',
    ]);
  });

  it('refuses identity, category, version, credit and licence mismatches', () => {
    const problems = validateDescriptorSource(
      { assets: [car] },
      register([car], {
        [car.id]: {
          entityId: 'test-team-blue',
          category: 'logo',
          version: 'v2',
          attribution: 'Other',
          licenceBasis: 'other',
        },
      }),
    ).problems;
    expect(problems).toEqual([
      '/assets/0/entityId disagrees with its rights record',
      '/assets/0/category disagrees with its rights record',
      '/assets/0/version disagrees with its rights record',
      '/assets/0/attribution disagrees with its rights record',
      '/assets/0/license disagrees with its rights record',
    ]);
  });

  it('refuses descriptors that cannot appear in a catalog', () => {
    const bad = {
      ...car,
      version: 'latest',
      format: 'jpeg',
      entityType: 'placeholder',
    };
    const problems = validateDescriptorSource(
      { assets: [bad] },
      register([car]),
    ).problems;
    expect(problems).toEqual(
      expect.arrayContaining([
        '/assets/0/version asset-version',
        '/assets/0/format asset-format',
        '/assets/0/entityType asset-entity-type',
      ]),
    );
  });
});

describe('validateCatalogFiles', () => {
  it('accepts a current catalog at its fixed path and resolves it', async () => {
    const file = await withCurrentVersion(catalogFile());
    const result = await validateCatalogFiles(
      [{ label: 'content/media/catalogs/2026.json', data: file }],
      { descriptors, registryIds },
    );
    expect(result.problems).toEqual([]);
    expect(result.resolved.get(2026).catalogVersion).toBe(file.catalogVersion);
  });

  it('accepts an explicitly curated empty catalog with its derived version', async () => {
    const empty = catalogFile(2026, {
      driverPortraits: [],
      constructorCars: [],
      constructorLogos: [],
      grandPrixLayouts: [],
    });
    const file = await withCurrentVersion(empty);
    expect(file.catalogVersion).toBe(
      await deriveCatalogVersion({ ...empty, assets: [] }),
    );
    const result = await validateCatalogFiles(
      [{ label: 'content/media/catalogs/2026.json', data: file }],
      { descriptors, registryIds },
    );
    expect(result.problems).toEqual([]);
  });

  it('reports a stale version with the expected value', async () => {
    const result = await validateCatalogFiles(
      [{ label: 'content/media/catalogs/2026.json', data: catalogFile() }],
      { descriptors, registryIds },
    );
    expect(result.problems).toHaveLength(1);
    expect(result.problems[0].message).toMatch(
      /^\/catalogVersion is stale: expected sha256:[0-9a-f]{64}$/,
    );
  });

  it('refuses a superseded-version list that names the current version', async () => {
    const file = await withCurrentVersion(catalogFile());
    const listed = await validateCatalogFiles(
      [
        {
          label: 'content/media/catalogs/2026.json',
          data: { ...file, previousCatalogVersions: [file.catalogVersion] },
        },
      ],
      { descriptors, registryIds },
    );
    expect(listed.problems.map((p) => p.message)).toEqual([
      '/previousCatalogVersions lists the current catalogVersion',
    ]);
    const older = `sha256:${'a'.repeat(64)}`;
    const accepted = await validateCatalogFiles(
      [
        {
          label: 'content/media/catalogs/2026.json',
          data: { ...file, previousCatalogVersions: [older] },
        },
      ],
      { descriptors, registryIds },
    );
    expect(accepted.problems).toEqual([]);
  });

  it('refuses misplaced files and a second catalog for one season', async () => {
    const file = await withCurrentVersion(catalogFile());
    const result = await validateCatalogFiles(
      [
        { label: 'content/media/catalogs/2026.json', data: file },
        { label: 'content/media/catalogs/2026-copy.json', data: file },
      ],
      { descriptors, registryIds },
    );
    expect(result.problems.map((p) => p.message)).toEqual([
      'season 2026 must be stored as content/media/catalogs/2026.json',
      'a second media catalog for season 2026',
    ]);
  });

  it('refuses duplicate keys, missing references, mismatches and unknown identities', async () => {
    const file = catalogFile(2026, {
      driverPortraits: [
        {
          driverId: 'test-driver-a',
          constructorId: 'test-team-red',
          mediaId: portrait.id,
        },
        {
          driverId: 'test-driver-a',
          constructorId: 'test-team-red',
          mediaId: portrait.id,
        },
        {
          driverId: 'test-driver-z',
          constructorId: 'test-team-red',
          mediaId: portrait.id,
        },
      ],
      constructorCars: [{ constructorId: 'test-team-red', mediaId: logo.id }],
      constructorLogos: [{ constructorId: 'test-team-blue', mediaId: logo.id }],
      grandPrixLayouts: [
        { round: 1, circuitId: 'test-circuit-north', mediaId: 'test-missing' },
      ],
    });
    const messages = (
      await validateCatalogFiles(
        [{ label: 'content/media/catalogs/2026.json', data: file }],
        { descriptors, registryIds },
      )
    ).problems.map((p) => p.message);
    expect(messages).toEqual([
      '/driverPortraits/1 duplicate association key',
      '/driverPortraits/2/driverId "test-driver-z" is not in the driver registry',
      '/driverPortraits/2/mediaId entity mismatch',
      '/constructorCars/0/mediaId category mismatch',
      '/constructorLogos/0/mediaId entity mismatch',
      '/grandPrixLayouts/0/mediaId "test-missing" is not a valid descriptor in content/media/media-assets.json',
    ]);
  });
});

describe('affectedSeasonsReport', () => {
  const catalogs = [
    catalogFile(2025),
    catalogFile(2026),
    catalogFile(2027, {
      grandPrixLayouts: [
        {
          round: 1,
          circuitId: 'test-circuit-north',
          mediaId: 'test-circuit-north-layout-2027',
        },
      ],
    }),
  ];

  it('lists every season referencing a changed shared descriptor', () => {
    const corrected = { ...layout, version: 'v2' };
    const entries = affectedSeasonsReport({
      base: all,
      head: [portrait, car, logo, corrected],
      catalogs,
    });
    expect(entries).toEqual([
      { assetId: layout.id, change: 'changed', seasons: [2025, 2026] },
    ]);
    expect(formatAffectedSeasonsReport(entries)).toBe(
      `changed ${layout.id}: seasons 2025, 2026\n`,
    );
  });

  it('reports additions and removals, and ignores canonical no-ops', () => {
    const reordered = Object.fromEntries(Object.entries(car).reverse());
    const added = descriptor(
      'test-circuit-north-layout-2027',
      'circuit',
      'test-circuit-north',
      'circuit_layout',
    );
    const entries = affectedSeasonsReport({
      base: all,
      head: [portrait, reordered, layout, added],
      catalogs,
    });
    expect(entries).toEqual([
      { assetId: added.id, change: 'added', seasons: [2027] },
      // Every season's catalog in this set references the logo.
      { assetId: logo.id, change: 'removed', seasons: [2025, 2026, 2027] },
    ]);
  });

  it('reports nothing when nothing changed', () => {
    expect(
      formatAffectedSeasonsReport(
        affectedSeasonsReport({ base: all, head: all, catalogs }),
      ),
    ).toBe('No media descriptor changes.\n');
  });
});
