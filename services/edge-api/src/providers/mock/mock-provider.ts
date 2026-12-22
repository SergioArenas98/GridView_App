import {
  canonicalRaceResultId,
  canonicalSessionId,
} from '../../contract/identity';
import type {
  Circuit,
  Constructor,
  ConstructorSeasonEntry,
  ConstructorStanding,
  Driver,
  DriverSeasonEntry,
  DriverStanding,
  GrandPrix,
  MediaAsset,
  RaceResult,
  Session,
} from '../../contract/types';
import type { Clock } from '../../runtime/clock';
import { addSeconds } from '../../runtime/clock';
import type { SyncJobCategory } from '../../storage/types';
import {
  ProviderRequestLedger,
  type ProviderRequestMetrics,
} from '../provider-metrics';
import {
  quotaPolicyFor,
  type ProviderQuotaPolicy,
  type ProviderSourceId,
} from '../provider-source';
import {
  ProviderError,
  ProviderRateLimitedError,
  type FormulaOneProvider,
  type ProviderSeasonSource,
  type ProviderStatus,
} from '../formula-one-provider';

import driversRegistry from '../../../../../content/registries/drivers.mock.json';
import constructorsRegistry from '../../../../../content/registries/constructors.mock.json';
import circuitsRegistry from '../../../../../content/registries/circuits.mock.json';
import driverEntriesContent from '../../../../../content/seasons/2026/driver-entries.mock.json';
import constructorEntriesContent from '../../../../../content/seasons/2026/constructor-entries.mock.json';
import mediaContent from '../../../../../content/media/media-assets.mock.json';

export type MockFailureMode = 'none' | 'failure' | 'rate_limited';

export interface MockProviderOptions {
  clock: Clock;
  failureMode?: MockFailureMode;
  invalidData?: boolean;
  sourceUpdatedAt?: string;
  contentVersion?: string;
}

/**
 * A curated driver registry row.
 *
 * Only `id` and `fullName` are curated for every driver. The descriptive facts
 * are optional, because a curated identity may exist for a driver whose name
 * parts, code, number, nationality, birth details or biography GridView does
 * not own; the 2026 drivers curated for provider mapping include identity-only
 * rows of exactly that kind. The normalized contract still requires each of
 * those keys to be *present* as an explicit `null`, so `withDriverMedia`
 * supplies them on the way out.
 */
type RegistryDriver = Pick<Driver, 'id' | 'fullName'> &
  Partial<Omit<Driver, 'id' | 'fullName' | 'media'>>;

/**
 * A curated constructor registry row.
 *
 * Only `id` and `name` are curated for every constructor. The descriptive
 * facts are optional, because a curated identity may exist for a team whose
 * short name, nationality, country, colour or biography GridView does not own;
 * the 2026 constructors curated for provider mapping include identity-only rows
 * of exactly that kind. The normalized contract still requires each of those
 * keys to be *present* as an explicit `null`, so `withConstructorMedia`
 * supplies them on the way out.
 */
type RegistryConstructor = Pick<Constructor, 'id' | 'name'> &
  Partial<Omit<Constructor, 'id' | 'name' | 'media'>>;

/**
 * The seasons the mock answers. 2026 is the authored fixture; 2027 is the same
 * fixture moved one year on (see {@link shiftedToSeason}), so development and
 * tests can exercise a second season with no real 2027 data.
 */
export const mockSeasons: readonly number[] = Object.freeze([2026, 2027]);

const authoredSeason = 2026;

/**
 * The authored 2026 season-scoped data, returned unchanged for 2026 (so its
 * output stays byte-identical) and otherwise moved to `season`: every
 * `season` number and every string that starts with the authored year - the
 * `{season}-` ids, the dates and the instants - is rewritten to the target
 * year. Registry identities are season-independent and are not touched.
 */
export function shiftedToSeason<T>(value: T, season: number): T {
  if (season === authoredSeason) return value;
  const prefix = `${authoredSeason}-`;
  const shift = (node: unknown, key?: string): unknown => {
    if (Array.isArray(node)) return node.map((item) => shift(item));
    if (typeof node === 'object' && node !== null) {
      return Object.fromEntries(
        Object.entries(node).map(([k, v]) => [k, shift(v, k)]),
      );
    }
    if (key === 'season' && node === authoredSeason) return season;
    if (typeof node === 'string' && node.startsWith(prefix)) {
      return `${season}-${node.slice(prefix.length)}`;
    }
    return node;
  };
  return shift(value) as T;
}

/**
 * A curated circuit registry row.
 *
 * Only `id` and `name` are curated for every circuit. The descriptive facts
 * are optional, because a curated identity may exist for a circuit whose
 * physical description GridView does not own; the 2026 circuits curated for
 * provider mapping are identity-only rows of exactly that kind. The normalized
 * contract still requires each of those keys to be *present* as an explicit
 * `null`, so `withCircuitMedia` supplies them on the way out.
 */
type RegistryCircuit = Pick<Circuit, 'id' | 'name'> &
  Partial<Omit<Circuit, 'id' | 'name' | 'media'>>;

export class MockFormulaOneProvider implements FormulaOneProvider {
  readonly name = 'mock-development-provider';
  readonly sourceId: ProviderSourceId = 'mock';
  readonly quotaPolicy: ProviderQuotaPolicy = quotaPolicyFor('mock');

  private readonly ledger = new ProviderRequestLedger();

  constructor(private readonly options: MockProviderOptions) {}

  /** Typed lifetime accounting for this provider instance (gap G6). */
  requestMetrics(): ProviderRequestMetrics {
    return this.ledger.snapshot();
  }

  async fetchSeasonSource(
    season: number,
    jobs: SyncJobCategory[],
  ): Promise<ProviderSeasonSource> {
    // The attempt is recorded before the outcome is known, so a failure and a
    // rate-limited rejection are both counted as requests that were made.
    if (this.options.failureMode === 'rate_limited') {
      this.ledger.record({
        sourceId: this.sourceId,
        outcome: 'rate-limited',
        jobCategories: jobs,
      });
      throw new ProviderRateLimitedError(
        addSeconds(this.options.clock.now(), 60),
      );
    }
    if (this.options.failureMode === 'failure') {
      this.ledger.record({
        sourceId: this.sourceId,
        outcome: 'failed',
        jobCategories: jobs,
      });
      throw new ProviderError('mock-provider-failure');
    }
    if (!mockSeasons.includes(season)) {
      this.ledger.record({
        sourceId: this.sourceId,
        outcome: 'failed',
        jobCategories: jobs,
      });
      throw new ProviderError('season-not-supported');
    }
    this.ledger.record({
      sourceId: this.sourceId,
      outcome: 'successful',
      jobCategories: jobs,
    });

    const drivers = withDriverMedia(
      clone(
        (driversRegistry as unknown as { drivers: RegistryDriver[] }).drivers,
      ),
    );
    const constructors = withConstructorMedia(
      clone(
        (
          constructorsRegistry as unknown as {
            constructors: RegistryConstructor[];
          }
        ).constructors,
      ),
    );
    const circuits = withCircuitMedia(
      clone(
        (circuitsRegistry as unknown as { circuits: RegistryCircuit[] })
          .circuits,
      ),
    );
    const seasonal = shiftedToSeason(
      {
        calendar: buildCalendar(),
        results: buildResults(),
        sprintResults: buildSprintResults(),
        driverEntries: clone(
          (driverEntriesContent as { entries: DriverSeasonEntry[] }).entries,
        ),
        constructorEntries: clone(
          (
            constructorEntriesContent as {
              entries: ConstructorSeasonEntry[];
            }
          ).entries,
        ),
        driverStandings: buildDriverStandings(),
        constructorStandings: buildConstructorStandings(),
      },
      season,
    );
    const source: ProviderSeasonSource = {
      season,
      contentVersion: this.options.contentVersion ?? '2026.07.18.1',
      mediaVersion: this.options.contentVersion ?? '2026.07.18.1',
      attributionVersion: '1',
      sourceUpdatedAt:
        this.options.sourceUpdatedAt ?? '2026-07-18T11:55:00.000Z',
      seasonLabel: `${season} FIA Formula One World Championship (mock)`,
      calendar: seasonal.calendar,
      results: seasonal.results,
      sprintResults: seasonal.sprintResults,
      drivers,
      constructors,
      circuits,
      driverEntries: seasonal.driverEntries,
      constructorEntries: seasonal.constructorEntries,
      driverStandings: seasonal.driverStandings,
      constructorStandings: seasonal.constructorStandings,
    };

    if (this.options.invalidData) {
      (source.calendar[0] as GrandPrix & { providerId: string }).providerId =
        'mock-event-invalid';
    }
    return source;
  }

  async getProviderStatus(): Promise<ProviderStatus> {
    if (this.options.failureMode === 'rate_limited') {
      return { sourceId: this.sourceId, status: 'rate_limited' };
    }
    if (this.options.failureMode === 'failure') {
      return { sourceId: this.sourceId, status: 'unavailable' };
    }
    return { sourceId: this.sourceId, status: 'ok' };
  }
}

function sessions(grandPrixId: string, sprint: boolean): Session[] {
  const standard: Session[] = [
    session(grandPrixId, 'practice_1', 'Practice 1', '2026-07-10T11:30:00Z'),
    session(grandPrixId, 'practice_2', 'Practice 2', '2026-07-10T15:00:00Z'),
    session(grandPrixId, 'practice_3', 'Practice 3', '2026-07-11T10:30:00Z'),
    session(grandPrixId, 'qualifying', 'Qualifying', '2026-07-11T14:00:00Z'),
    session(grandPrixId, 'race', 'Race', '2026-07-12T13:00:00Z'),
  ];
  if (!sprint) return standard;
  return [
    session(grandPrixId, 'practice_1', 'Practice 1', '2026-07-24T11:30:00Z'),
    session(
      grandPrixId,
      'sprint_qualifying',
      'Sprint Qualifying',
      '2026-07-24T15:30:00Z',
    ),
    session(grandPrixId, 'sprint', 'Sprint', '2026-07-25T10:00:00Z'),
    session(grandPrixId, 'qualifying', 'Qualifying', '2026-07-25T14:00:00Z'),
    session(grandPrixId, 'race', 'Race', '2026-07-26T13:00:00Z'),
  ];
}

function session(
  grandPrixId: string,
  type: Session['type'],
  name: string,
  startTime: string,
): Session {
  return {
    id: canonicalSessionId(grandPrixId, type),
    type,
    name,
    startTime,
    endTime: null,
    status: 'scheduled',
  };
}

function buildCalendar(): GrandPrix[] {
  const italianId = '2026-italian-grand-prix';
  const belgianId = '2026-belgian-grand-prix';
  return [
    {
      id: italianId,
      season: 2026,
      round: 12,
      eventSlug: 'italian-grand-prix',
      name: 'Italian Grand Prix',
      officialName: 'Mock Italian Grand Prix',
      circuitId: 'monza',
      status: 'completed',
      format: 'standard',
      startDate: '2026-07-10',
      endDate: '2026-07-12',
      timezone: 'Europe/Rome',
      sessions: sessions(italianId, false).map((item) => ({
        ...item,
        status: 'completed',
      })),
      hasResults: true,
      media: null,
    },
    {
      id: belgianId,
      season: 2026,
      round: 13,
      eventSlug: 'belgian-grand-prix',
      name: 'Belgian Grand Prix',
      officialName: 'Mock Belgian Grand Prix',
      circuitId: 'spa-francorchamps',
      status: 'upcoming',
      format: 'sprint',
      startDate: '2026-07-24',
      endDate: '2026-07-26',
      timezone: 'Europe/Brussels',
      sessions: sessions(belgianId, true),
      hasResults: false,
      media: null,
    },
    {
      id: '2026-british-grand-prix',
      season: 2026,
      round: 14,
      eventSlug: 'british-grand-prix',
      name: 'British Grand Prix',
      officialName: 'Mock British Grand Prix',
      circuitId: 'silverstone',
      status: 'upcoming',
      format: 'standard',
      startDate: '2026-08-07',
      endDate: '2026-08-09',
      timezone: 'Europe/London',
      sessions: sessions('2026-british-grand-prix', false),
      hasResults: false,
      media: null,
    },
    {
      id: '2026-japanese-grand-prix',
      season: 2026,
      round: 15,
      eventSlug: 'japanese-grand-prix',
      name: 'Japanese Grand Prix',
      officialName: 'Mock Japanese Grand Prix',
      circuitId: 'suzuka',
      status: 'postponed',
      format: 'standard',
      startDate: null,
      endDate: null,
      timezone: 'Asia/Tokyo',
      sessions: [],
      hasResults: false,
      media: null,
    },
    {
      id: '2026-australian-grand-prix',
      season: 2026,
      round: 16,
      eventSlug: 'australian-grand-prix',
      name: 'Australian Grand Prix',
      officialName: 'Mock Australian Grand Prix',
      circuitId: 'albert-park',
      status: 'cancelled',
      format: 'standard',
      startDate: null,
      endDate: null,
      timezone: 'Australia/Melbourne',
      sessions: [],
      hasResults: false,
      media: null,
    },
  ];
}

/**
 * The sprint classification of the mock sprint weekend (Belgium, round 13):
 * its sprint has run while its race is still upcoming, so the round has a
 * sprint document and an `unavailable` race document.
 */
function buildSprintResults(): RaceResult[] {
  const belgian = buildCalendar().find((event) => event.round === 13);
  if (belgian === undefined) return [];
  return [
    {
      id: canonicalRaceResultId(belgian.id, 'sprint'),
      season: belgian.season,
      round: belgian.round,
      grandPrixId: belgian.id,
      sessionType: 'sprint',
      status: 'final',
      entries: [
        resultEntry('lando-norris', 'mclaren', 1, 2, 8, 1823456, null),
        resultEntry('max-verstappen', 'red-bull', 2, 1, 7, null, 1234),
        resultEntry('charles-leclerc', 'ferrari', 3, 4, 6, null, 4567),
        resultEntry('oscar-piastri', 'mclaren', 4, 3, 5, null, 8901),
        {
          ...resultEntry('lewis-hamilton', 'ferrari', null, 5, 0, null, null),
          status: 'dnf',
        },
      ],
      // The same driver as the entry flag: `resultEntry` marks Lando Norris.
      fastestLap: { driverId: 'lando-norris', timeMillis: 106789, lap: 12 },
    },
  ];
}

function buildResults(): RaceResult[] {
  const calendar = buildCalendar();
  return calendar.map((event) => {
    if (event.hasResults) {
      return {
        id: canonicalRaceResultId(event.id, 'race'),
        season: event.season,
        round: event.round,
        grandPrixId: event.id,
        sessionType: 'race',
        status: 'final',
        entries: [
          resultEntry('max-verstappen', 'red-bull', 1, 1, 25, 4512345, null),
          resultEntry('lando-norris', 'mclaren', 2, 3, 18, null, 3456),
          resultEntry('oscar-piastri', 'mclaren', 3, 2, 15.5, null, 6789),
          {
            ...resultEntry(
              'charles-leclerc',
              'ferrari',
              4,
              4,
              null,
              null,
              null,
            ),
            status: 'lapped',
            lapsBehind: 1,
          },
          {
            ...resultEntry(
              'lewis-hamilton',
              'ferrari',
              null,
              5,
              null,
              null,
              null,
            ),
            status: 'dnf',
            dnfReason: 'Power unit (mock)',
          },
        ],
        fastestLap: { driverId: 'lando-norris', timeMillis: 91456, lap: 42 },
      };
    }
    return {
      id: canonicalRaceResultId(event.id, 'race'),
      season: event.season,
      round: event.round,
      grandPrixId: event.id,
      sessionType: 'race',
      status: 'unavailable',
      entries: [],
      fastestLap: null,
    };
  });
}

function resultEntry(
  driverId: string,
  constructorId: string,
  position: number | null,
  gridPosition: number | null,
  points: number | null,
  elapsedTimeMillis: number | null,
  gapToLeaderMillis: number | null,
): RaceResult['entries'][number] {
  return {
    driverId,
    constructorId,
    position,
    gridPosition,
    points,
    status: 'finished',
    laps: 53,
    elapsedTimeMillis,
    gapToLeaderMillis,
    lapsBehind: null,
    fastestLap: driverId === 'lando-norris',
    dnfReason: null,
    gapText: null,
  };
}

function buildDriverStandings(): DriverStanding[] {
  return [
    standing('max-verstappen', 'red-bull', 1, 210.5, 6, 9),
    standing('lando-norris', 'mclaren', 2, 198, 5, 8),
    standing('oscar-piastri', 'mclaren', 3, 192.5, 2, 7),
    standing('charles-leclerc', 'ferrari', 4, 165, 1, 5),
    standing('lewis-hamilton', 'ferrari', 5, 121, 0, 3),
    standing('george-russell', 'mercedes', 6, 98, 0, 2),
    standing('franco-colapinto', 'alpine', null, 0, 0, 0, true),
  ];
}

function standing(
  driverId: string,
  constructorId: string,
  position: number | null,
  points: number,
  wins: number,
  podiums: number,
  provisional = false,
): DriverStanding {
  return {
    season: 2026,
    driverId,
    constructorId,
    position,
    points,
    wins,
    podiums,
    provisional,
  };
}

function buildConstructorStandings(): ConstructorStanding[] {
  return [
    constructorStanding('mclaren', 1, 390.5, 7),
    constructorStanding('ferrari', 2, 286, 1),
    constructorStanding('red-bull', 3, 240.5, 6),
    constructorStanding('mercedes', 4, 160, 0),
    constructorStanding('alpine', 5, 12, 0, true),
  ];
}

function constructorStanding(
  constructorId: string,
  position: number,
  points: number,
  wins: number,
  provisional = false,
): ConstructorStanding {
  return { season: 2026, constructorId, position, points, wins, provisional };
}

function withDriverMedia(drivers: RegistryDriver[]): Driver[] {
  // An absent descriptive fact becomes an explicit `null`, exactly as for
  // constructors and circuits below. A row that carries the fact - including an
  // authored `null` - keeps it, because the row is spread over these defaults.
  // `id` and `fullName` lead, so a fully described row keeps its property order
  // and its normalized output is unchanged. `media` is never a registry fact:
  // it comes from the media content, and is `null` where none is recorded.
  return drivers.map(({ id, fullName, ...facts }) => ({
    id,
    fullName,
    givenName: null,
    familyName: null,
    shortCode: null,
    permanentNumber: null,
    nationality: null,
    countryCode: null,
    dateOfBirth: null,
    placeOfBirth: null,
    biography: null,
    ...facts,
    media: mediaFor('driver', id),
  }));
}

function withConstructorMedia(
  constructors: RegistryConstructor[],
): Constructor[] {
  // An absent descriptive fact becomes an explicit `null`, exactly as for
  // circuits below. A row that carries the fact - including an authored
  // `null` - keeps it, because the row is spread over these defaults. `id` and
  // `name` lead, so a fully described row keeps its property order and its
  // normalized output is unchanged.
  return constructors.map(({ id, name, ...facts }) => ({
    id,
    name,
    shortName: null,
    nationality: null,
    countryCode: null,
    colorPrimary: null,
    biography: null,
    ...facts,
    media: mediaFor('constructor', id),
  }));
}

function withCircuitMedia(circuits: RegistryCircuit[]): Circuit[] {
  // An absent descriptive fact becomes an explicit `null`: "GridView records
  // no such fact", which is what the contract asks for. A row that carries the
  // fact keeps it, because the row is spread over these defaults.
  return circuits.map((circuit) => ({
    locality: null,
    country: null,
    countryCode: null,
    latitude: null,
    longitude: null,
    lengthMeters: null,
    cornerCount: null,
    direction: null,
    firstGrandPrixYear: null,
    lapRecord: null,
    ...circuit,
    media: mediaFor('circuit', circuit.id),
  }));
}

function mediaFor(entityType: string, entityId: string): MediaAsset[] | null {
  const assets = (mediaContent as { assets: unknown[] }).assets.filter(
    (asset) =>
      typeof asset === 'object' &&
      asset !== null &&
      (asset as { entityType?: string }).entityType === entityType &&
      (asset as { entityId?: string }).entityId === entityId,
  );
  return assets.length > 0 ? (clone(assets) as MediaAsset[]) : null;
}

function clone<T>(value: T): T {
  return structuredClone(value);
}
