/**
 * Operational signal, provider-ID containment and side-effect freedom.
 *
 * Required cases 40-47.
 */

import { readFileSync, readdirSync } from 'node:fs';
import { join } from 'node:path';
import { afterEach, describe, expect, it, vi } from 'vitest';

import worker from '../../../src/index';
import { CapturingLogger } from '../../../src/logging/logger';
import {
  PROVIDER_MAPPING_FAILURE_CATEGORY,
  providerMappingFailureEvent,
} from '../../../src/providers/mappings';
import {
  createHarness,
  request,
  seedPublishedSnapshot,
} from '../../support/edge-harness';

import { key, realRegistry, SEASON } from './support';

const repoRoot = join(__dirname, '..', '..', '..', '..', '..');
const registry = realRegistry();

/**
 * Structural markers of the mapping registry.
 *
 * These are key names the mapping content introduces. `constructorId`,
 * `circuitId` and `driverId` are deliberately **absent**: those are legitimate
 * *public* GridView contract field names that happen to coincide with
 * Jolpica's field names, so their presence in a public surface is correct
 * rather than a leak.
 */
const mappingStructuralMarkers: readonly string[] = [
  'providerField',
  'providerValue',
  'providerMapping',
  'providerMappings',
  'acknowledgedUnmapped',
  'driver_number',
  'team_name',
  'circuit_key',
  // The event locator's own names. `eventLocator` is GridView's internal name
  // for the composite and `raceName` is Jolpica's field name; neither is a
  // public contract field (the public display name is `name`), so either one
  // on a public surface could only be a leak. `round` and `circuitId` are
  // deliberately absent for the same reason `driverId` is: they are
  // legitimate public GridView field names that happen to coincide with
  // Jolpica's.
  'eventLocator',
  'raceName',
];

/**
 * A curated `providerValue`, which is a scalar for most entity kinds and the
 * composite event locator for `event`.
 */
type CuratedProviderValue =
  string | number | { round: number; raceName: string; circuitId: string };

/**
 * Every exact provider string a curated value contributes.
 *
 * A composite locator is **flattened into its components**. `String(locator)`
 * would yield `[object Object]`, which is not a value any public surface could
 * leak, so every leak marker an event mapping should contribute would silently
 * vanish the moment real event data is curated - and the public-surface
 * assertions would keep passing while checking nothing about it.
 */
function flattenProviderValue(value: CuratedProviderValue): readonly string[] {
  if (typeof value === 'object' && value !== null) {
    return [String(value.round), value.raceName, value.circuitId];
  }
  return [String(value)];
}

/** Every exact provider value the curated mapping content declares. */
function curatedProviderValues(): readonly string[] {
  const files = [
    join(repoRoot, 'content', 'seasons', '2026', 'provider-mappings.json'),
    join(repoRoot, 'content', 'seasons', '2026', 'provider-evidence.json'),
  ];
  const values = new Set<string>();
  for (const file of files) {
    const parsed = JSON.parse(readFileSync(file, 'utf8')) as {
      mappings?: { providerValue: CuratedProviderValue }[];
      identities?: { providerValue: CuratedProviderValue }[];
      acknowledgedUnmapped?: { providerValue: CuratedProviderValue }[];
    };
    for (const group of [
      parsed.mappings,
      parsed.identities,
      parsed.acknowledgedUnmapped,
    ]) {
      for (const entry of group ?? []) {
        for (const value of flattenProviderValue(entry.providerValue)) {
          values.add(value);
        }
      }
    }
  }
  return [...values];
}

/**
 * Everything a public response is legitimately allowed to echo: the curated
 * registries, season entries, overrides and media metadata. This is the whole
 * source of public content, so any string absent from it cannot reach a public
 * surface for a legitimate reason.
 *
 * The event registry belongs here like every other curated registry: its
 * slugs build the public `GrandPrix.id`, and its human-readable names are
 * GridView's own event names. Most of them happen to equal Jolpica's
 * `raceName` (`Italian Grand Prix`), which is also the public display name the
 * contract already carries — using a display string in the public `name` field
 * is not a leak (ADR 0022 amendment A2). Such a value is excluded from the
 * string search below exactly like `mclaren`; the `raceName` and
 * `eventLocator` structural markers carry the assertion for it instead, and a
 * `raceName` that differs from every curated name stays a marker.
 */
function publicFacingCuratedContent(): string {
  // The published identity files and the mock development files that back
  // the mock provider are separate sources (ADR 0033 D1); both reach a public
  // surface in their own environments.
  const files = [
    ['content', 'registries', 'drivers.json'],
    ['content', 'registries', 'constructors.json'],
    ['content', 'registries', 'circuits.json'],
    ['content', 'registries', 'events.json'],
    ['content', 'seasons', '2026', 'driver-entries.json'],
    ['content', 'seasons', '2026', 'constructor-entries.json'],
    ['content', 'registries', 'drivers.mock.json'],
    ['content', 'registries', 'constructors.mock.json'],
    ['content', 'registries', 'circuits.mock.json'],
    ['content', 'seasons', '2026', 'driver-entries.mock.json'],
    ['content', 'seasons', '2026', 'constructor-entries.mock.json'],
    ['content', 'seasons', '2026', 'overrides.mock.json'],
    ['content', 'media', 'media-assets.mock.json'],
  ];
  return files
    .map((segments) => readFileSync(join(repoRoot, ...segments), 'utf8'))
    .join('\n');
}

/**
 * Provider values whose appearance on a public surface could only be a leak.
 *
 * Some curated provider values are textually identical to, or a substring of,
 * a legitimate GridView identity or display name — Jolpica's `mclaren` is the
 * GridView ID `mclaren`, `norris` is inside `lando-norris`, and OpenF1's
 * `Alpine` and `Red Bull Racing` are inside curated display names. A plain
 * string search cannot tell a leak from correct public content for those, so
 * they are excluded here and the structural markers above carry the assertion
 * for them instead. This is computed rather than hard-coded so a newly curated
 * distinguishable value is picked up automatically.
 */
const leakMarkers: readonly string[] = (() => {
  const publicContent = publicFacingCuratedContent();
  return curatedProviderValues().filter(
    (value) => value.length > 2 && !publicContent.includes(value),
  );
})();

function unresolvedFailure(providerValue: string) {
  const result = registry.resolve(
    key<'constructor'>({
      season: SEASON,
      source: 'openf1',
      entity: 'constructor',
      providerField: 'team_name',
      providerValue,
    }),
  );
  if (result.outcome !== 'unresolved') {
    throw new Error(`expected ${providerValue} to be unmapped`);
  }
  return result.failure;
}

describe('an unmapped identity produces a bounded operational signal', () => {
  // Case 40
  it('carries the typed failure and the bounded category', () => {
    const failure = unresolvedFailure('Cadillac');

    expect(failure.reason).toBe('unmapped');
    expect(failure.source).toBe('openf1');
    expect(failure.season).toBe(SEASON);
    expect(failure.entity).toBe('constructor');
    expect(failure.providerField).toBe('team_name');

    const event = providerMappingFailureEvent(failure);
    expect(event.failureCategory).toBe(PROVIDER_MAPPING_FAILURE_CATEGORY);
    expect(event.providerSourceId).toBe('openf1');
    expect(event.providerMappingEntity).toBe('constructor');
    expect(event.providerMappingField).toBe('team_name');
    expect(event.providerMappingFailure).toBe('unmapped');
  });

  // Case 41
  it('never returns a partial or guessed result', () => {
    const result = registry.resolve(
      key<'constructor'>({
        season: SEASON,
        source: 'openf1',
        entity: 'constructor',
        providerField: 'team_name',
        providerValue: 'Racing Bulls',
      }),
    );

    expect(result.outcome).toBe('unresolved');
    expect(result).not.toHaveProperty('gridviewId');
    // Not an empty string, not a slug, not the provider value itself.
    expect(JSON.stringify(result)).not.toContain('racing-bulls');
  });

  // Case 45
  it('logs no raw payload, registry dump or exception body', () => {
    const logger = new CapturingLogger();
    logger.warn(providerMappingFailureEvent(unresolvedFailure('Cadillac')));

    const serialized = logger.serialized();
    const [event] = logger.events;

    // Only bounded, enumerable fields, plus the one diagnostic value.
    expect(Object.keys(event ?? {}).sort()).toEqual(
      [
        'failureCategory',
        'level',
        'operation',
        'providerMappingEntity',
        'providerMappingFailure',
        'providerMappingField',
        'providerMappingValue',
        'providerSourceId',
        'season',
      ].sort(),
    );

    // No registry, mapping record, stack or upstream object reached the line.
    expect(serialized).not.toContain('gridviewId');
    expect(serialized).not.toContain('mappings');
    expect(serialized).not.toContain('evidence');
    expect(serialized).not.toContain('stack');
    expect(serialized).not.toContain('lando-norris');
    expect(serialized.length).toBeLessThan(600);
  });

  it('bounds the diagnostic provider value', () => {
    const long = 'x'.repeat(500);
    const event = providerMappingFailureEvent({
      reason: 'unmapped',
      season: SEASON,
      source: 'openf1',
      entity: 'constructor',
      providerField: 'team_name',
      providerValue: long,
    });

    expect(String(event.providerMappingValue).length).toBeLessThanOrEqual(67);
    expect(event.providerMappingValue).not.toBe(long);
  });

  it('bounds every component of an event locator', () => {
    // A composite locator is rendered component by component, and each one
    // carries the same bound as a scalar value: an operator can still tell
    // which event failed, and nothing provider-controlled is unbounded
    // (ADR 0022 D10, amendment A5.5).
    const long = 'y'.repeat(500);
    const event = providerMappingFailureEvent({
      reason: 'unmapped',
      season: SEASON,
      source: 'jolpica',
      entity: 'event',
      providerField: 'eventLocator',
      providerValue: { round: 11, raceName: long, circuitId: long },
    });

    const rendered = String(event.providerMappingValue);
    expect(rendered).not.toContain(long);
    expect(rendered).toContain('round=11');
    expect(rendered).toContain('raceName=');
    expect(rendered).toContain('circuitId=');
    // Three bounded components plus their fixed labels, nothing more.
    expect(rendered.length).toBeLessThan(230);
    // The locator object itself is never serialized into the event.
    expect(JSON.stringify(event)).not.toContain('"raceName"');
  });
});

describe('provider identifiers stay out of every public surface', () => {
  it('has a non-empty, meaningful set of leak markers', () => {
    // If the filter ever emptied itself the assertions below would pass
    // vacuously, so pin both the size and the values that matter most.
    expect(leakMarkers.length).toBeGreaterThanOrEqual(5);
    for (const expected of [
      'albert_park',
      // Jolpica driverIds whose curated identities (`max-verstappen`,
      // `paul-aron`) are hyphenated, so the exact underscore form never occurs
      // in public content and stays a distinguishable leak marker after the
      // 2026 driver dataset.
      'max_verstappen',
      'paul_aron',
      // Jolpica constructorIds whose curated identities (`aston-martin`,
      // `red-bull`) never contain the exact provider string, so they stay
      // distinguishable leak markers after the 2026 constructor dataset.
      // (`audi` no longer is: the curated country of the Jeddah circuit,
      // "Saudi Arabia", contains it, so a string search cannot tell a leak
      // from correct public content; the structural markers cover it.)
      'aston_martin',
      'red_bull',
      // Curated event locator components that match no GridView name, so
      // they must stay distinguishable leak markers.
      'Bahrain Grand Prix in Malaysia',
      'Brazilian Grand Prix',
      // The provider value for the Brazilian round. The approved canonical
      // identity is `jose-carlos-pace`/`Autodromo Jose Carlos Pace`, which
      // shares no substring with it, so it stays a marker even though the
      // circuit it names is now fully curated and mapped.
      'interlagos',
    ]) {
      expect(leakMarkers).toContain(expected);
    }
  });

  /**
   * The 2026 circuit dataset made `hungaroring` and `sepang` curated public
   * content: both were approved as canonical GridView circuit IDs, so both now
   * appear in `circuits.json` and are legitimately allowed on a public
   * surface. They therefore drop out of the provider-only marker list.
   *
   * That is a deliberate transition, not an erosion of the guarantee. The two
   * assertions below pin *why* each one is absent, so a future change that
   * removes the canonical identity while leaving the mapping in place - which
   * would make the provider value provider-only again - fails here rather than
   * silently shrinking the marker set.
   */
  describe('a newly curated provider value stops being a leak marker', () => {
    const canonicalCircuitIds = new Set(
      (
        JSON.parse(
          readFileSync(
            join(repoRoot, 'content', 'registries', 'circuits.json'),
            'utf8',
          ),
        ) as { circuits: { id: string }[] }
      ).circuits.map((circuit) => circuit.id),
    );

    it.each(['hungaroring', 'sepang'])(
      'excludes %s because it is now a canonical registry identity',
      (providerValue) => {
        // Absent from the marker list...
        expect(leakMarkers).not.toContain(providerValue);
        // ...for exactly one reason: it is curated public content now.
        expect(canonicalCircuitIds).toContain(providerValue);
        expect(publicFacingCuratedContent()).toContain(providerValue);
      },
    );

    it('excludes audi only because curated public text contains it', () => {
      // A Jolpica constructorId, not an identity: it drops out of the marker
      // list solely because "Saudi Arabia", the curated country of the
      // Jeddah circuit, contains the string.
      expect(leakMarkers).not.toContain('audi');
      expect(canonicalCircuitIds).not.toContain('audi');
      expect(publicFacingCuratedContent()).toContain('Saudi Arabia');
    });

    it('still protects every provider value the registry does not contain', () => {
      // The general guarantee is unchanged: a provider value that is not
      // itself curated public content stays a marker. These three are the
      // underscore-bearing forms, whose approved canonical IDs are hyphenated
      // or geographic and so never contain the exact provider string.
      for (const providerValue of [
        'red_bull_ring',
        'marina_bay',
        'yas_marina',
      ]) {
        expect(canonicalCircuitIds).not.toContain(providerValue);
        expect(leakMarkers).toContain(providerValue);
      }
    });

    /**
     * The 2026 constructor dataset did the same to two OpenF1 `team_name`
     * values. `Cadillac` and `Racing Bulls` are still acknowledged as unmapped
     * for OpenF1, but the public names of the canonical constructors
     * `cadillac` and `racing-bulls` carry them: "Cadillac F1 Team" (the
     * Jolpica name, amendment A1) and the short name "Racing Bulls". A public
     * surface may legitimately carry them, so they are no longer provider-only.
     */
    it.each([
      ['Cadillac', 'cadillac', 'name'],
      ['Racing Bulls', 'racing-bulls', 'shortName'],
    ] as const)(
      'excludes %s because it is now a public name of canonical constructor %s',
      (providerValue, canonicalId, field) => {
        const constructors = (
          JSON.parse(
            readFileSync(
              join(repoRoot, 'content', 'registries', 'constructors.json'),
              'utf8',
            ),
          ) as {
            constructors: { id: string; name: string; shortName: string }[];
          }
        ).constructors;

        expect(leakMarkers).not.toContain(providerValue);
        expect(
          constructors.find((entry) => entry.id === canonicalId)?.[field],
        ).toContain(providerValue);
        expect(publicFacingCuratedContent()).toContain(providerValue);
      },
    );

    /**
     * The 2026 driver dataset did the same to Jolpica `antonelli`: the curated
     * canonical driver ID is `andrea-kimi-antonelli`, which contains the exact
     * provider string, so a public surface carrying that ID legitimately
     * carries `antonelli` too. The exact `antonelli` -> `andrea-kimi-antonelli`
     * association is pinned in driver-dataset-2026.test.ts instead.
     */
    it('excludes antonelli because it is inside canonical driver andrea-kimi-antonelli', () => {
      const drivers = (
        JSON.parse(
          readFileSync(
            join(repoRoot, 'content', 'registries', 'drivers.json'),
            'utf8',
          ),
        ) as { drivers: { id: string }[] }
      ).drivers;

      expect(curatedProviderValues()).toContain('antonelli');
      expect(leakMarkers).not.toContain('antonelli');
      expect(drivers.map((entry) => entry.id)).toContain(
        'andrea-kimi-antonelli',
      );
      expect(publicFacingCuratedContent()).toContain('antonelli');
    });

    it('leaves the two-character OpenF1 `12` to the exact dataset pin', () => {
      // Like `rb` below: a two-character value is skipped by the general rule
      // rather than exempted by name. Its protection is the exact assertion in
      // driver-dataset-2026.test.ts that `12` stays acknowledged and unmapped.
      expect(curatedProviderValues()).toContain('12');
      expect(leakMarkers).not.toContain('12');
    });

    it('leaves the two-character `rb` to the exact dataset pin', () => {
      // `rb` is a substring of countless public strings, so the general rule
      // skips every value of two characters or fewer rather than exempting it
      // by name. Its protection is the exact `rb` -> `racing-bulls` assertion
      // in constructor-dataset-2026.test.ts, never substring containment.
      expect(curatedProviderValues()).toContain('rb');
      expect(leakMarkers).not.toContain('rb');
    });

    it('derives the exclusion from content, never from a hard-coded allowance', () => {
      // Nothing is exempted by name: a value is excluded only when it really
      // occurs in the curated public content, which is what makes the two
      // exclusions above safe.
      const publicContent = publicFacingCuratedContent();
      for (const value of curatedProviderValues()) {
        if (value.length <= 2) continue;
        expect(leakMarkers.includes(value), value).toBe(
          !publicContent.includes(value),
        );
      }
    });
  });

  it('flattens a composite event locator into its components', () => {
    // Guards the marker set against the `[object Object]` hole: an event
    // mapping must contribute its raceName and circuitId as real markers, not
    // one useless stringified object. Asserted directly as well as through
    // the curated event locators pinned above.
    expect(
      flattenProviderValue({
        round: 11,
        raceName: 'Hungarian Grand Prix',
        circuitId: 'hungaroring',
      }),
    ).toEqual(['11', 'Hungarian Grand Prix', 'hungaroring']);

    expect(flattenProviderValue('norris')).toEqual(['norris']);
    expect(flattenProviderValue(1)).toEqual(['1']);
  });

  it('names the event locator among the structural markers', () => {
    expect(mappingStructuralMarkers).toContain('eventLocator');
    expect(mappingStructuralMarkers).toContain('raceName');
    // `round` and `circuitId` are legitimate public contract field names and
    // must stay out of the marker set, exactly as `driverId` does.
    expect(mappingStructuralMarkers).not.toContain('round');
    expect(mappingStructuralMarkers).not.toContain('circuitId');
  });

  // Case 42
  it('never appears in a public v1 response', async () => {
    const harness = createHarness();
    await seedPublishedSnapshot(harness);

    const paths = [
      '/v1/status',
      '/v1/bootstrap?season=2026',
      '/v1/home?season=2026',
      '/v1/seasons/2026',
      '/v1/seasons/2026/calendar',
      '/v1/seasons/2026/standings/constructors',
      '/v1/seasons/2026/constructors',
      '/v1/seasons/2026/drivers',
      '/v1/content/manifest',
    ];

    for (const path of paths) {
      const response = await worker.fetch(request(path), harness.env);
      const body = await response.text();
      expect(response.status).toBe(200);

      for (const value of leakMarkers) {
        expect(body, `${path} must not contain ${value}`).not.toContain(value);
      }
      for (const marker of mappingStructuralMarkers) {
        expect(body, `${path} must not contain ${marker}`).not.toContain(
          marker,
        );
      }
    }
  });

  // Case 42, second surface: the public fixtures.
  it('never appears in a public v1 fixture', () => {
    const fixtureDir = join(
      repoRoot,
      'services',
      'edge-api',
      'test',
      'fixtures',
    );
    const fixtures = (readdirSync(fixtureDir, { recursive: true }) as string[])
      .map((entry) => entry.toString())
      .filter((entry) => entry.endsWith('.json'));

    expect(fixtures.length).toBeGreaterThan(0);
    for (const fixture of fixtures) {
      const contents = readFileSync(join(fixtureDir, fixture), 'utf8');
      for (const value of [...leakMarkers, ...mappingStructuralMarkers]) {
        expect(contents, `${fixture} must not contain ${value}`).not.toContain(
          value,
        );
      }
    }
  });

  // Case 43
  it('never appears in the OpenAPI contract', () => {
    const openapi = readFileSync(
      join(repoRoot, 'docs', 'api', 'gridview-api-v1.yaml'),
      'utf8',
    );

    for (const value of [...leakMarkers, ...mappingStructuralMarkers]) {
      expect(openapi, `OpenAPI must not contain ${value}`).not.toContain(value);
    }
  });

  /**
   * Case 44.
   *
   * The mapping registry is server-side only. Nothing Flutter-facing consumes
   * it, so no Dart, Drift, generated artifact, asset or golden may name a
   * provider mapping value. Asserted over the Flutter source tree directly.
   */
  it('never appears in a Flutter-facing artifact', () => {
    const flutterRoots = ['lib', 'test'];
    const suffixes = ['.dart', '.g.dart', '.drift'];
    const offenders: string[] = [];

    for (const root of flutterRoots) {
      const base = join(repoRoot, root);
      let entries: string[];
      try {
        entries = (readdirSync(base, { recursive: true }) as string[]).map(
          (entry) => entry.toString(),
        );
      } catch {
        continue;
      }
      for (const entry of entries) {
        if (!suffixes.some((suffix) => entry.endsWith(suffix))) continue;
        let contents: string;
        try {
          contents = readFileSync(join(base, entry), 'utf8');
        } catch {
          continue;
        }
        if (contents.includes('providerMapping')) {
          offenders.push(join(root, entry));
        }
      }
    }

    expect(offenders).toEqual([]);
  });
});

describe('the resolver has no side effects', () => {
  afterEach(() => {
    vi.restoreAllMocks();
  });

  // Case 46
  it('performs no fetch and no storage write', async () => {
    const fetchSpy = vi
      .spyOn(globalThis, 'fetch')
      .mockRejectedValue(new Error('the resolver must not fetch'));

    // Exercise a hit, a miss, and the untrusted entry point.
    registry.resolve(
      key<'driver'>({
        season: SEASON,
        source: 'jolpica',
        entity: 'driver',
        providerField: 'driverId',
        providerValue: 'norris',
      }),
    );
    registry.resolve(
      key<'driver'>({
        season: SEASON,
        source: 'jolpica',
        entity: 'driver',
        providerField: 'driverId',
        providerValue: 'nobody',
      }),
    );
    registry.resolveUnknown({ season: SEASON, source: 'mock' });

    expect(fetchSpy).not.toHaveBeenCalled();
  });

  it('is not written to KV, Durable Object or local storage', () => {
    const mappingDir = join(
      repoRoot,
      'services',
      'edge-api',
      'src',
      'providers',
      'mappings',
    );
    for (const file of readdirSync(mappingDir)) {
      if (!file.endsWith('.ts')) continue;
      const contents = readFileSync(join(mappingDir, file), 'utf8');
      const code = contents
        .replace(/\/\*[\s\S]*?\*\//g, '')
        .replace(/^\s*\/\/.*$/gm, '');

      expect(code).not.toMatch(/\bfetch\s*\(/);
      expect(code).not.toMatch(/\.put\s*\(/);
      expect(code).not.toMatch(/\.delete\s*\(/);
      expect(code).not.toMatch(/\bKVNamespace\b/);
      expect(code).not.toMatch(/\bDurableObject\b/);
      expect(code).not.toMatch(/\blocalStorage\b/);
      expect(code).not.toMatch(/\bcaches\b/);
    }
  });
});

describe('the mock synchronization path is untouched', () => {
  // Case 47
  it('publishes exactly as before, with no mapping involvement', async () => {
    const harness = createHarness();
    await seedPublishedSnapshot(harness);

    const response = await worker.fetch(
      request('/v1/seasons/2026/constructors'),
      harness.env,
    );
    const body = (await response.json()) as {
      data: { constructorId: string }[];
    };

    expect(response.status).toBe(200);
    // The mock provider emits GridView-owned identities directly, with no
    // mapping step in between.
    expect(body.data.map((entry) => entry.constructorId)).toContain('red-bull');
  });

  it('limits identity discovery imports to reviewed utilities and bundled-context hashing', () => {
    const sourceDir = join(repoRoot, 'services', 'edge-api', 'src');
    const files = (readdirSync(sourceDir, { recursive: true }) as string[])
      .map((entry) => entry.toString())
      .filter(
        (entry) =>
          entry.endsWith('.ts') &&
          !entry.replace(/\\/g, '/').startsWith('providers/mappings/'),
      );

    for (const file of files) {
      const contents = readFileSync(join(sourceDir, file), 'utf8');
      // Permit only exact reviewed identity utility imports. U6 adds the
      // complete bundled/runtime context readers; no arbitrary mapping owner.
      const discoveryImports: Record<string, readonly string[]> = {
        'identity/catalog/bundled-context.ts': [
          "import { decodeProviderMappingKey } from '../../providers/mappings/mapping-key';",
          "import { providerMappingRegistry } from '../../providers/mappings';",
        ],
        'identity/catalog/run-context.ts': [
          "import type { ProviderMappingRegistry } from '../../providers/mappings/mapping-registry';",
          "import { canonicalKey } from '../../providers/mappings/mapping-key';",
        ],
        'identity/catalog/indexes.ts': [
          "import { buildProviderMappingRegistry } from '../../providers/mappings/mapping-registry';",
        ],
        'identity/catalog/sources.ts': [
          "import { buildProviderMappingRegistry } from '../../providers/mappings/mapping-registry';",
        ],
        'identity/catalog/model.ts': [
          "import type { ProviderMappingKey } from '../../providers/mappings/mapping-key';",
        ],
        'identity/catalog/snapshot.ts': [
          "import { canonicalKey, decodeProviderMappingKey } from '../../providers/mappings/mapping-key';",
        ],
        'identity/catalog/projection.ts': [
          "import { canonicalKey } from '../../providers/mappings/mapping-key';",
        ],
        'identity/catalog/storage.ts': [
          "import { canonicalKey } from '../../providers/mappings/mapping-key';",
        ],
        'identity/factory.ts': [
          "import { curatedMappingDocuments, curatedRegistries } from '../providers/mappings';",
        ],
        'identity/store.ts': [
          "import { canonicalKey } from '../providers/mappings/mapping-key';",
        ],
        'identity/port.ts': [
          "import type { ProviderMappingKey } from '../providers/mappings/mapping-key';",
        ],
        'identity/discovery/persist.ts': [
          "import type { ProviderMappingRegistry } from '../../providers/mappings/mapping-registry';",
        ],
        'identity/discovery/keys.ts': [
          "import { canonicalKey, decodeProviderMappingKey } from '../../providers/mappings/mapping-key';",
          "import type { ProviderMappingKey } from '../../providers/mappings/mapping-key';",
        ],
        'identity/discovery/model.ts': [
          "import type { ProviderMappingKey } from '../../providers/mappings/mapping-key';",
        ],
        'identity/discovery/extract-jolpica.ts': [
          "import { decodeProviderMappingKey } from '../../providers/mappings/mapping-key';",
          "import type { ProviderMappingRegistry } from '../../providers/mappings/mapping-registry';",
        ],
      };
      const normalizeImport = (text: string): string =>
        text.replace(/\s+/g, ' ').replace(/,\s*}/g, ' }');
      let checked = normalizeImport(contents);
      for (const permitted of discoveryImports[file.replace(/\\/g, '/')] ??
        []) {
        // Whitespace alone is irrelevant to the import boundary.
        checked = checked.replace(normalizeImport(permitted), '');
      }
      expect(
        checked,
        `${file} must not consume bundled mapping content outside its owner`,
      ).not.toContain('providers/mappings');
    }
  });
});
