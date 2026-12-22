import type {
  BootstrapData,
  Circuit,
  CircuitDetail,
  CircuitSummary,
  Constructor,
  ConstructorDetail,
  ConstructorSummary,
  ContentManifest,
  DataFreshness,
  Driver,
  DriverDetail,
  DriverSummary,
  GrandPrix,
  GrandPrixSummary,
  HomeData,
  Season,
  SeasonConstructorSummary,
  SeasonDriverSummary,
  SeasonMediaCatalog,
} from '../contract/types';
import { seasonMediaCatalogFor } from '../media/bundle';
import {
  orderSeasonDriverEntries,
  selectCurrentDriverEntry,
} from '../contract/participation';
import { addSeconds } from '../runtime/clock';
import { canonicalInstant } from '../publication/canonical/instant';
import type { ProviderSeasonSource } from '../providers/formula-one-provider';
import {
  resolveSeasonChronology,
  type SeasonChronology,
} from './season-chronology';
import type {
  SnapshotDocumentName,
  StoredMeta,
  StoredSnapshot,
} from '../storage/types';

/**
 * The generator's fixed `staleAfter` interval: every document but the content
 * manifest. A sequenced release under the `calendar-horizon` policy replaces it
 * with a horizon when one applies (`publication/sequenced/freshness-horizon.ts`).
 */
export const SNAPSHOT_STALE_SECONDS = 15 * 60;

/** The content manifest's fixed `staleAfter` interval, under every policy. */
export const MANIFEST_STALE_SECONDS = 60 * 60;

/**
 * The `media` document's fixed `staleAfter` interval under every policy
 * (ADR 0032 D3, decided in M4). Curated media changes only through a deployed
 * catalog and a publication, and every release already makes the document
 * "behind the release" once, so a daily revalidation is a backstop, not the
 * convergence path. It never derives from the sporting calendar.
 */
export const MEDIA_STALE_SECONDS = 24 * 60 * 60;

export interface GeneratedSnapshotSet {
  season: number;
  version: string;
  sourceUpdatedAt: string;
  contentVersion: string;
  documents: StoredSnapshot[];
}

/**
 * Generates one season's complete document set.
 *
 * `media` is the season's bundled catalog (ADR 0032 D5) unless a caller
 * supplies one; it is never filtered against the sporting data. Bootstrap and
 * the content manifest echo its `catalogVersion` as `mediaVersion`, so the
 * echo can never contradict the document it describes.
 */
export function generateSnapshotSet(
  source: ProviderSeasonSource,
  generatedAt: string,
  version: string,
  media: SeasonMediaCatalog = seasonMediaCatalogFor(source.season),
): GeneratedSnapshotSet {
  const staleAfter = addSeconds(generatedAt, SNAPSHOT_STALE_SECONDS);
  // One reading of the season's chronology at the generation instant, shared
  // by the season document and Home so the two can never disagree.
  const chronology = resolveSeasonChronology(source.calendar, generatedAt);
  const season = seasonData(source, chronology);
  const calendar = source.calendar.map((event) =>
    summaryForEvent(event, source),
  );
  // One summary per season entry, never per driver: split spans are separate
  // rows. Identity fields come from the stable driver, participation fields
  // (entry id, constructor, bounds) from that exact entry.
  const drivers = orderSeasonDriverEntries(source.driverEntries).map(
    (entry) => {
      const driver = requireOne(source.drivers, entry.driverId, 'driver');
      return {
        entryId: entry.id,
        driverId: driver.id,
        fullName: driver.fullName,
        shortCode: entry.shortCode ?? driver.shortCode,
        permanentNumber: driver.permanentNumber,
        raceNumber: entry.raceNumber,
        countryCode: driver.countryCode,
        constructorId: entry.constructorId,
        role: entry.role,
        startRound: entry.startRound,
        endRound: entry.endRound,
      } satisfies SeasonDriverSummary;
    },
  );
  const constructors = source.constructorEntries.map((entry) => {
    const constructor = requireOne(
      source.constructors,
      entry.constructorId,
      'constructor',
    );
    return {
      constructorId: constructor.id,
      name: constructor.name,
      fullName: entry.fullName,
      shortName: entry.shortName ?? constructor.shortName,
      colorPrimary: entry.colorPrimary ?? constructor.colorPrimary,
      colorSecondary: entry.colorSecondary,
      powerUnit: entry.powerUnit,
      driverLineup: entry.driverLineup,
    } satisfies SeasonConstructorSummary;
  });
  const circuits = source.calendar.map((event) =>
    circuitSummary(requireOne(source.circuits, event.circuitId, 'circuit')),
  );
  const driverStandings = source.driverStandings;
  const constructorStandings = source.constructorStandings;
  const freshness = freshnessFor(source, generatedAt, staleAfter);
  const home = homeData(
    calendar,
    chronology,
    driverStandings,
    constructorStandings,
    freshness,
  );
  const manifest: ContentManifest = {
    contentVersion: source.contentVersion,
    mediaVersion: media.catalogVersion,
    supportedSeasons: [source.season],
    attributionVersion: source.attributionVersion,
    minimumApiSchemaVersion: 1,
  };
  const bootstrap: BootstrapData = {
    season,
    calendar,
    drivers,
    constructors,
    circuits,
    driverStandings,
    constructorStandings,
    home,
    contentVersion: source.contentVersion,
    mediaVersion: media.catalogVersion,
  };

  const documents: StoredSnapshot[] = [
    stored('season', season, source, generatedAt, staleAfter),
    stored('bootstrap', bootstrap, source, generatedAt, staleAfter),
    stored('home', home, source, generatedAt, staleAfter),
    stored('calendar', calendar, source, generatedAt, staleAfter),
    stored('drivers', drivers, source, generatedAt, staleAfter),
    stored('constructors', constructors, source, generatedAt, staleAfter),
    stored('circuits', circuits, source, generatedAt, staleAfter),
    stored(
      'standings:drivers',
      driverStandings,
      source,
      generatedAt,
      staleAfter,
    ),
    stored(
      'standings:constructors',
      constructorStandings,
      source,
      generatedAt,
      staleAfter,
    ),
    stored(
      'content:manifest',
      manifest,
      source,
      generatedAt,
      addSeconds(generatedAt, MANIFEST_STALE_SECONDS),
    ),
    seasonMediaDocument(
      media,
      source.contentVersion,
      generatedAt,
      source.sourceUpdatedAt,
    ),
  ];

  for (const event of source.calendar) {
    documents.push(
      stored(
        `grand-prix:${event.round}`,
        event,
        source,
        generatedAt,
        staleAfter,
      ),
    );
    const result = source.results.find((item) => item.round === event.round);
    if (result) {
      documents.push(
        stored(
          `grand-prix:${event.round}:results`,
          result,
          source,
          generatedAt,
          staleAfter,
        ),
      );
    }
    const sprint = source.sprintResults?.find(
      (item) => item.round === event.round,
    );
    if (sprint) {
      documents.push(
        stored(
          `grand-prix:${event.round}:sprint-results`,
          sprint,
          source,
          generatedAt,
          staleAfter,
        ),
      );
    }
  }

  for (const driver of source.drivers) {
    documents.push(
      stored(
        `driver:${driver.id}`,
        driverDetail(driver, source),
        source,
        generatedAt,
        staleAfter,
      ),
    );
  }
  for (const constructor of source.constructors) {
    documents.push(
      stored(
        `constructor:${constructor.id}`,
        constructorDetail(constructor, source),
        source,
        generatedAt,
        staleAfter,
      ),
    );
  }
  for (const circuit of source.circuits) {
    documents.push(
      stored(
        `circuit:${circuit.id}`,
        circuitDetail(circuit, source),
        source,
        generatedAt,
        staleAfter,
      ),
    );
  }

  return {
    season: source.season,
    version,
    sourceUpdatedAt: source.sourceUpdatedAt,
    contentVersion: source.contentVersion,
    documents,
  };
}

/**
 * The `media` document for one catalog: the one function generation, curated
 * republication and the tests share (ADR 0032 D12), so all of them produce
 * byte-identical `data` for the same catalog.
 */
export function seasonMediaDocument(
  catalog: SeasonMediaCatalog,
  contentVersion: string,
  generatedAt: string,
  sourceUpdatedAt: string = generatedAt,
): StoredSnapshot<SeasonMediaCatalog> {
  return {
    data: catalog,
    meta: {
      apiVersion: '1',
      schemaVersion: 1,
      generatedAt,
      sourceUpdatedAt,
      staleAfter: addSeconds(generatedAt, MEDIA_STALE_SECONDS),
      contentVersion,
      season: catalog.season,
    },
    documentName: 'media',
    resourceIdentity: `v1:${catalog.season}:media`,
  };
}

function seasonData(
  source: ProviderSeasonSource,
  chronology: SeasonChronology,
): Season {
  const rounds = source.calendar.map((event) => event.round);
  const dates = source.calendar
    .flatMap((event) => [event.startDate, event.endDate])
    .filter((date): date is string => date !== null);
  return {
    year: source.season,
    label: source.seasonLabel,
    status: 'active',
    startDate: dates[0] ?? null,
    endDate: dates.at(-1) ?? null,
    roundCount: rounds.length,
    currentRound: chronology.ahead[0]?.round ?? null,
    isCurrent: true,
  };
}

function homeData(
  calendar: GrandPrixSummary[],
  chronology: SeasonChronology,
  driverStandings: ProviderSeasonSource['driverStandings'],
  constructorStandings: ProviderSeasonSource['constructorStandings'],
  freshness: DataFreshness,
): HomeData {
  const summaryOf = (event: GrandPrix | null): GrandPrixSummary | null =>
    event === null
      ? null
      : (calendar.find((summary) => summary.round === event.round) ?? null);
  const featured = chronology.featured;
  return {
    freshness,
    featuredEvent: summaryOf(featured),
    featuredSession:
      featured?.sessions.find((session) => session.type === 'race') ?? null,
    // The latest event with a classified race result or an authoritative
    // completion. Its summary keeps its own status: a result never turns an
    // `unknown` status into `completed`.
    latestCompletedEvent: summaryOf(chronology.latestSettled),
    driverLeader: driverStandings[0] ?? null,
    constructorLeader: constructorStandings[0] ?? null,
    upcomingEvents: chronology.ahead
      .slice(0, 3)
      .map((event) => summaryOf(event))
      .filter((summary): summary is GrandPrixSummary => summary !== null),
  };
}

function summaryForEvent(
  event: GrandPrix,
  source: ProviderSeasonSource,
): GrandPrixSummary {
  let raceStartTime: string | null = null;
  for (const session of event.sessions) {
    if (
      session.type !== 'race' ||
      session.status === 'cancelled' ||
      session.startTime === null
    )
      continue;
    raceStartTime = canonicalInstant(session.startTime);
    if (raceStartTime !== null) break;
  }
  return {
    id: event.id,
    season: event.season,
    round: event.round,
    eventSlug: event.eventSlug,
    name: event.name,
    circuitId: event.circuitId,
    circuitName:
      source.circuits.find((circuit) => circuit.id === event.circuitId)?.name ??
      null,
    status: event.status,
    format: event.format,
    startDate: event.startDate,
    endDate: event.endDate,
    timezone: event.timezone,
    raceStartTime,
    hasResults: event.hasResults,
  };
}

function driverDetail(
  driver: Driver,
  source: ProviderSeasonSource,
): DriverDetail {
  // The current span (open, else latest start), never whichever entry happens
  // to come first; the constructor is the one that exact span names.
  const seasonEntry = selectCurrentDriverEntry(source.driverEntries, driver.id);
  const constructor = seasonEntry
    ? source.constructors.find((item) => item.id === seasonEntry.constructorId)
    : null;
  return {
    driver,
    seasonEntry,
    constructor: constructor ? constructorSummary(constructor) : null,
    standing:
      source.driverStandings.find(
        (standing) => standing.driverId === driver.id,
      ) ?? null,
  };
}

function constructorDetail(
  constructor: Constructor,
  source: ProviderSeasonSource,
): ConstructorDetail {
  const seasonEntry =
    source.constructorEntries.find(
      (entry) => entry.constructorId === constructor.id,
    ) ?? null;
  const lineup = seasonEntry?.driverLineup
    ? seasonEntry.driverLineup.map((id) =>
        driverSummary(requireOne(source.drivers, id, 'driver')),
      )
    : null;
  return {
    constructor,
    seasonEntry,
    standing:
      source.constructorStandings.find(
        (standing) => standing.constructorId === constructor.id,
      ) ?? null,
    lineup,
  };
}

function circuitDetail(
  circuit: Circuit,
  source: ProviderSeasonSource,
): CircuitDetail {
  const event = source.calendar.find((item) => item.circuitId === circuit.id);
  return {
    circuit,
    grandPrix: event ? summaryForEvent(event, source) : null,
  };
}

function driverSummary(driver: Driver): DriverSummary {
  return {
    id: driver.id,
    fullName: driver.fullName,
    shortCode: driver.shortCode,
    permanentNumber: driver.permanentNumber,
    countryCode: driver.countryCode,
  };
}

function constructorSummary(constructor: Constructor): ConstructorSummary {
  return {
    id: constructor.id,
    name: constructor.name,
    shortName: constructor.shortName,
    colorPrimary: constructor.colorPrimary,
  };
}

function circuitSummary(circuit: Circuit): CircuitSummary {
  return {
    id: circuit.id,
    name: circuit.name,
    locality: circuit.locality,
    countryCode: circuit.countryCode,
  };
}

function freshnessFor(
  source: ProviderSeasonSource,
  generatedAt: string,
  staleAfter: string,
): DataFreshness {
  return {
    generatedAt,
    sourceUpdatedAt: source.sourceUpdatedAt,
    staleAfter,
    contentVersion: source.contentVersion,
    stale: false,
  };
}

function stored<T>(
  documentName: SnapshotDocumentName,
  data: T,
  source: ProviderSeasonSource,
  generatedAt: string,
  staleAfter: string,
): StoredSnapshot<T> {
  const base: StoredMeta = {
    apiVersion: '1',
    schemaVersion: 1,
    generatedAt,
    sourceUpdatedAt: source.sourceUpdatedAt,
    staleAfter,
    contentVersion: source.contentVersion,
    ...(documentName === 'content:manifest' ? {} : { season: source.season }),
  };
  return {
    data,
    meta: base,
    documentName,
    resourceIdentity: `v1:${source.season}:${documentName}`,
  };
}

function requireOne<T extends { id: string }>(
  values: T[],
  id: string,
  type: string,
): T {
  const value = values.find((item) => item.id === id);
  if (!value) throw new Error(`Missing ${type} ${id} in mock snapshot source.`);
  return value;
}
