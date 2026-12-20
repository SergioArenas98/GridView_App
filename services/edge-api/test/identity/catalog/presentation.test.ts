/**
 * ADR 0033 D4 and D6 in the published 2026 content and the catalog:
 *
 * - every published 2026 event's venue carries a known IANA zone;
 * - the season display names name exactly the mapped events, with round 16
 *   renamed and every permanent id unchanged;
 * - seed validation refuses an unknown zone and incomplete names;
 * - a revision sealed before these fields keeps its projection hash, and one
 *   sealing them gets a new one, so the catalog issues a new dataset version;
 * - the ingest check expects the derived zone, dates and name.
 */
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { beforeAll, describe, expect, it } from 'vitest';
import circuitsRegistry from '../../../../../content/registries/circuits.json';
import eventsRegistry from '../../../../../content/registries/events.json';
import displayNames from '../../../../../content/seasons/2026/event-display-names.json';
import mappings from '../../../../../content/seasons/2026/provider-mappings.json';
import { bundledRunContext } from '../../../src/identity/catalog/run-context';
import { hashSeasonProjection } from '../../../src/identity/catalog/projection';
import { prepareSeed } from '../../../src/identity/catalog/seed';
import { validateSeed } from '../../../src/identity/catalog/validate';
import type {
  Document,
  SeedArtifact,
} from '../../../src/identity/catalog/model';
import { catalogProfilesMatch } from '../../../src/ingest/catalog-reference';
import { decodeSeasonCalendar } from '../../../src/providers/jolpica/calendar-payload';
import { normalizeSeasonCalendar } from '../../../src/providers/jolpica/calendar-normalizer';
import { isIanaTimezone } from '../../../src/providers/jolpica/venue-timezones';
import type { ProviderSeasonSource } from '../../../src/providers/formula-one-provider';
import type { GrandPrix } from '../../../src/contract/types';
import {
  envelope,
  LIMIT,
  race,
  sprintWeekend,
} from '../../providers/jolpica/support';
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

type Mapping = (typeof mappings.mappings)[number];
const eventMappings = mappings.mappings.filter(
  (m): m is Mapping & { providerValue: { round: number; circuitId: string } } =>
    m.entity === 'event',
);
const circuitOf = (providerCircuitId: string) =>
  mappings.mappings.find(
    (m) =>
      m.entity === 'circuit' &&
      m.providerField === 'circuitId' &&
      m.providerValue === providerCircuitId,
  )?.gridviewId;
const zones = new Map(
  (circuitsRegistry.circuits as { id: string; timezone?: string }[]).map(
    (c) => [c.id, c.timezone],
  ),
);

describe('published 2026 venue zones (ADR 0033 D4)', () => {
  it('gives every published 2026 event a valid IANA zone through its venue', () => {
    expect(eventMappings).toHaveLength(23);
    for (const event of eventMappings) {
      const circuitId = circuitOf(event.providerValue.circuitId);
      expect(circuitId, event.gridviewId).toBeDefined();
      const zone = zones.get(circuitId!);
      expect(isIanaTimezone(zone), `${event.gridviewId} at ${circuitId}`).toBe(
        true,
      );
    }
  });

  it('gives every circuit in the published registry a valid IANA zone', () => {
    expect(zones.size).toBe(24);
    for (const [id, zone] of zones) expect(isIanaTimezone(zone), id).toBe(true);
    expect(zones.get('sepang')).toBe('Asia/Kuala_Lumpur');
    expect(zones.get('las-vegas-strip')).toBe('America/Los_Angeles');
  });
});

describe('published 2026 display names (ADR 0033 D6)', () => {
  const named = new Map(displayNames.events.map((e) => [e.eventSlug, e.name]));

  it('names exactly the mapped events, once each', () => {
    expect(displayNames.season).toBe(2026);
    expect(displayNames.events).toHaveLength(named.size);
    expect([...named.keys()].sort()).toEqual(
      eventMappings.map((m) => m.gridviewId).sort(),
    );
  });

  it('renames round 16 and keeps its permanent identity', () => {
    const round16 = eventMappings.find((m) => m.providerValue.round === 16)!;
    expect(round16.gridviewId).toBe('bahrain-grand-prix');
    expect(round16.providerValue.circuitId).toBe('sepang');
    expect(named.get('bahrain-grand-prix')).toBe(
      'Bahrain Grand Prix in Malaysia',
    );
    // The registry keeps its reviewer label: a name is never an identity.
    expect(
      eventsRegistry.events.find((e) => e.id === 'bahrain-grand-prix')?.name,
    ).toBe('Bahrain Grand Prix');
  });

  it('differs from the registry label only where Jolpica names the race differently (amendment A1)', () => {
    const labels = new Map(eventsRegistry.events.map((e) => [e.id, e.name]));
    expect(
      [...named].filter(([slug, name]) => labels.get(slug) !== name),
    ).toEqual([
      ['barcelona-grand-prix', 'Barcelona Grand Prix'],
      ['bahrain-grand-prix', 'Bahrain Grand Prix in Malaysia'],
      ['sao-paulo-grand-prix', 'Brazilian Grand Prix'],
    ]);
  });
});

describe('catalog validation and projection', () => {
  let published: SeedArtifact;
  beforeAll(async () => {
    published = await prepareSeed(publishedCorpus());
  });

  it('seals both and projects them for the season', async () => {
    const base = published.snapshot.seasonContent[0]!;
    const projection = (await bundledRunContext({ runId: 'r', season: 2026 }))
      .effectiveSeasonProjection.baseContent as unknown as {
      venueTimezones: { circuitId: string; timezone: string }[];
      eventDisplayNames: { eventSlug: string; name: string }[];
    };
    expect(projection.venueTimezones).toContainEqual({
      circuitId: 'sepang',
      timezone: 'Asia/Kuala_Lumpur',
    });
    expect(projection.eventDisplayNames).toContainEqual({
      eventSlug: 'bahrain-grand-prix',
      name: 'Bahrain Grand Prix in Malaysia',
    });
    // Without the presentation content the same sources project differently,
    // so a revision that seals it gets a new dataset version.
    const without = {
      ...published.snapshot,
      sourceDocuments: published.snapshot.sourceDocuments
        .filter((d) => d.document.kind !== 'event-display-names')
        .map((d) =>
          d.document.kind === 'circuit-registry'
            ? {
                ...d,
                document: {
                  ...d.document,
                  circuits: (d.document.circuits as Document[]).map((c) =>
                    Object.fromEntries(
                      Object.entries(c).filter(([key]) => key !== 'timezone'),
                    ),
                  ),
                },
              }
            : d,
        ),
    };
    expect(await hashSeasonProjection(without, 2026)).not.toBe(
      base.seasonProjectionHash,
    );
  });

  it('keeps every committed seed valid with its sealed projection hash', async () => {
    for (const name of ['r0', 'p0'] as const) {
      const seed = committedSeed(name);
      await expect(validateSeed(seed)).resolves.toBeDefined();
      expect(await hashSeasonProjection(seed.snapshot, 2026)).toBe(
        seed.snapshot.seasonContent[0]!.seasonProjectionHash,
      );
    }
  });

  it('refuses an unknown venue zone', async () => {
    await expect(
      prepareSeed(
        publishedCorpus((path, document) => {
          if (path.endsWith('circuits.json'))
            (document.circuits as { timezone?: string }[])[0]!.timezone =
              'Europe/Atlantis';
        }),
      ),
    ).rejects.toThrow();
  });

  it('refuses display names that miss, repeat or invent an event', async () => {
    const edit =
      (change: (events: { eventSlug: string; name: string }[]) => void) =>
      (path: string, document: Record<string, unknown>) => {
        if (path.endsWith('event-display-names.json'))
          change(document.events as { eventSlug: string; name: string }[]);
      };
    for (const change of [
      (events: { eventSlug: string }[]) => events.pop(),
      (events: { eventSlug: string; name: string }[]) =>
        events.push({ ...events[0]! }),
      (events: { eventSlug: string }[]) => {
        events[0]!.eventSlug = 'portuguese-grand-prix';
      },
    ])
      await expect(
        prepareSeed(publishedCorpus(edit(change))),
      ).rejects.toThrow();
  });
});

describe('ingest check (catalog-reference)', () => {
  async function source(): Promise<{
    context: Awaited<ReturnType<typeof bundledRunContext>>;
    event: GrandPrix;
    of: (event: GrandPrix) => ProviderSeasonSource;
  }> {
    const context = await bundledRunContext({ runId: 'r', season: 2026 });
    const decoded = decodeSeasonCalendar(
      envelope([race(sprintWeekend)]),
      2026,
      LIMIT,
    );
    if (!decoded.ok) throw new Error('fixture did not decode');
    const normalized = normalizeSeasonCalendar(
      decoded.races,
      2026,
      context.registry,
      context.events,
      context.venueTimezones,
    );
    if (!normalized.ok) throw new Error('fixture did not normalize');
    const of = (event: GrandPrix) =>
      ({
        season: 2026,
        calendar: [event],
        drivers: [],
        constructors: [],
        circuits: [],
      }) as unknown as ProviderSeasonSource;
    return { context, event: normalized.events[0]!, of };
  }

  it('expects the derived zone, dates and display name', async () => {
    const { context, event, of } = await source();
    expect(event.timezone).toBe('Asia/Shanghai');
    expect(catalogProfilesMatch(of(event), context)).toBe(true);
    for (const changed of [
      { ...event, timezone: null },
      { ...event, startDate: null, endDate: null },
      { ...event, endDate: '2026-03-14' },
      { ...event, timezone: 'Asia/Tokyo' },
      { ...event, name: 'Chinese GP' },
      {
        ...event,
        sessions: event.sessions.map((s, i) =>
          i === 0 ? { ...s, startTime: 'not-an-instant' } : s,
        ),
      },
    ])
      expect(catalogProfilesMatch(of(changed), context)).toBe(false);
  });
});
