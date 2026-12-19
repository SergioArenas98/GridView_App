import 'package:drift/drift.dart';

import '../../../features/shared/domain/entities/calendar_entry.dart';
import '../../../features/shared/domain/entities/circuit.dart';
import '../../../features/shared/domain/entities/enums.dart';
import '../../../features/shared/domain/entities/grand_prix.dart';
import '../../../features/shared/domain/entities/home_dashboard.dart';
import '../../../features/shared/domain/entities/media.dart';
import '../../../features/shared/domain/entities/race_result.dart';
import '../../../features/shared/domain/entities/season.dart';
import '../../../features/shared/domain/entities/standing_entry.dart';
import '../../../features/shared/domain/relevant_event.dart';
import '../gridview_database.dart';
import '../result_tables.dart';
import '../standing_tables.dart';
import '../tables.dart';

part 'home_dashboard_dao.g.dart';

/// How many upcoming events the Home dashboard carries.
///
/// One documented presentation rule, applied in the composition rather than in a
/// widget, so the module is bounded for every caller and no screen has to
/// re-slice a longer list while building.
const int kHomeUpcomingEventLimit = 3;

/// Composes the Home dashboard from the normalized local data.
///
/// This is a **read-only composition** over resources other DAOs already own: it
/// creates no table, writes nothing and caches nothing. Each module is read
/// straight from the resource that owns it —
///
/// - the featured event, its circuit and its sessions: the persisted Home
///   snapshot's `focusSeason` / `focusRound`, resolved against the same calendar
///   rows the Calendar screen reads;
/// - the latest completed event and the upcoming events: the season calendar,
///   through the shared chronology rules;
/// - the two championship leaders: the two standings tables, through the same
///   read models the Standings screen renders;
/// - the optional race-result enrichment: a classification already cached by
///   the result repository.
///
/// so the contract's `HomeData.latestCompletedEvent`, `driverLeader`,
/// `constructorLeader` and `upcomingEvents` are reconstructed rather than
/// persisted a second time. Nothing Drift-shaped escapes.
@DriftAccessor(
  tables: <Type>[
    Snapshots,
    Seasons,
    GrandPrixEvents,
    Sessions,
    Circuits,
    DriverStandings,
    ConstructorStandings,
    RaceResults,
  ],
)
class HomeDashboardDao extends DatabaseAccessor<GridViewDatabase>
    with _$HomeDashboardDaoMixin {
  HomeDashboardDao(super.db);

  static const String _homeSnapshotKey = 'home';

  /// Streams the Home dashboard, re-emitting whenever any resource it composes
  /// from commits.
  ///
  /// Emits `null` until a Home representation has been materialized for a
  /// season. [now] is the injected clock: the chronology rules are evaluated
  /// once per emission rather than inside a widget build.
  Stream<HomeDashboardView?> watchDashboard(DateTime Function() now) =>
      _watch(<ResultSetImplementation<dynamic, dynamic>>[
        snapshots,
        seasons,
        grandPrixEvents,
        sessions,
        circuits,
        driverStandings,
        constructorStandings,
        raceResults,
        attachedDatabase.raceResultEntries,
        attachedDatabase.drivers,
        attachedDatabase.constructors,
        attachedDatabase.constructorSeasonEntries,
        attachedDatabase.grandPrixMedia,
        attachedDatabase.circuitMedia,
        attachedDatabase.mediaAssets,
        attachedDatabase.mediaAssetVariants,
      ], () => readDashboard(now()));

  /// Reads the Home dashboard once at [now].
  Future<HomeDashboardView?> readDashboard(DateTime now) async {
    final SnapshotRow? snapshot =
        await (select(snapshots)
              ..where((Snapshots s) => s.key.equals(_homeSnapshotKey)))
            .getSingleOrNull();
    if (snapshot == null) return null;

    // `focusSeason` is the materialization signal: a Home representation always
    // knows which season it describes, and a snapshot that does not is not a
    // usable representation.
    final int? season = snapshot.focusSeason;
    if (season == null) return null;

    final Season? seasonRow = await attachedDatabase.seasonDao.readSeason(
      season,
    );
    // The season's events exactly as the Calendar screen reads them: same rows,
    // same circuit-resolution rule, same order. Home therefore cannot disagree
    // with the Calendar about a name, a status or a host circuit.
    final List<CalendarEntry> entries = await attachedDatabase.calendarDao
        .calendarEntries(season);

    final int? currentRound = seasonRow?.currentRound;
    final CalendarEntry? latest = _entryFor(
      entries,
      resolveLatestCompletedEvent(
        entries.map((CalendarEntry e) => e.grandPrix),
        now,
        confirmedOnly: true,
      )?.round,
    );
    final HomeFocus? focus = await _withHeroMedia(
      _resolveFocus(entries, snapshot.focusRound, now, currentRound, latest),
    );

    final published = _entryFor(
      entries,
      resolveLatestCompletedEvent(
        entries
            .where((entry) => entry.grandPrix.hasResults)
            .map((e) => e.grandPrix),
        now,
        confirmedOnly: true,
      )?.round,
    );
    // Keep an earlier classification visible while the latest published
    // document loads or if the network is unavailable.
    final cached =
        await (select(raceResults)..where(
              (row) =>
                  row.season.equals(season) &
                  row.sessionType.equals(SessionType.race.wire) &
                  row.status.isIn([
                    ResultStatus.finalResult.wire,
                    ResultStatus.provisional.wire,
                  ]),
            ))
            .get();
    final cachedIds = cached.map((row) => row.grandPrixId).toSet();
    final cachedRound = entries
        .where(
          (entry) =>
              isEventSettled(entry.grandPrix) &&
              cachedIds.contains(entry.grandPrix.id),
        )
        .map((entry) => entry.round)
        .fold<int>(0, (a, b) => a > b ? a : b);
    final resultEvent = _entryFor(entries, cachedRound) ?? published ?? latest;

    final List<DriverStandingEntry> drivers = await attachedDatabase
        .standingsDao
        .driverStandingEntries(season);
    final List<ConstructorStandingEntry> constructors = await attachedDatabase
        .standingsDao
        .constructorStandingEntries(season);
    return HomeDashboardView(
      seasonYear: season,
      season: seasonRow,
      focus: focus,
      latestCompleted: latest,
      latestPublishedRaceEvent: published,
      latestRaceResultEvent: resultEvent,
      latestRaceResult: resultEvent == null
          ? null
          : await _cachedRaceResult(season, resultEvent.round),
      calendar: entries,
      upcoming:
          resolveUpcomingEvents(
                entries.map((CalendarEntry e) => e.grandPrix),
                now,
                excludeRound: focus?.round,
                limit: entries.length,
                seasonCurrentRound: currentRound,
              )
              .where((event) => !hasElapsedRaceSchedule(event, now))
              .take(kHomeUpcomingEventLimit)
              .map((GrandPrix e) => _entryFor(entries, e.round)!)
              .toList(growable: false),
      driverLeaders: drivers.where((row) => row.position == 1).toList(),
      constructorLeaders: constructors
          .where((row) => row.position == 1)
          .toList(),
      driverStandings: drivers,
      constructorStandings: constructors,
    );
  }

  /// Attaches the locally stored media of the **focused event only** — the one
  /// slot on Home that has an approved image.
  ///
  /// Scoped to the focus deliberately. Reading media for the whole calendar would
  /// cost a query per event to feed rows that have no image slot, and Calendar
  /// rows are information-led by design.
  ///
  /// Purely additive: it reads what is already persisted and never fetches,
  /// downloads or refreshes anything. A focus with no imagery is returned
  /// unchanged, which is a complete Home — media availability is not domain
  /// availability, so nothing here can make Home partial.
  Future<HomeFocus?> _withHeroMedia(HomeFocus? focus) async {
    if (focus == null) return null;
    final GrandPrix event = focus.grandPrix;
    final List<MediaAsset> eventMedia = await attachedDatabase.mediaDao
        .mediaForOwner(MediaEntityType.grandPrix, event.id);
    final Circuit? circuit = focus.circuit;
    final List<MediaAsset> circuitMedia = circuit == null
        ? const <MediaAsset>[]
        : await attachedDatabase.mediaDao.mediaForOwner(
            MediaEntityType.circuit,
            circuit.id,
          );
    if (eventMedia.isEmpty && circuitMedia.isEmpty) return focus;

    return HomeFocus(
      grandPrix: event.copyWithMedia(eventMedia),
      circuit: circuit?.copyWithMedia(circuitMedia),
      source: focus.source,
    );
  }

  /// The featured event.
  ///
  /// The persisted Home focus normally takes precedence. For a missing or
  /// elapsed focus, use the relevant calendar round. When there is no
  /// successor, show the latest elapsed or settled round with its own status.
  HomeFocus? _resolveFocus(
    List<CalendarEntry> entries,
    int? focusRound,
    DateTime now,
    int? seasonCurrentRound,
    CalendarEntry? latest,
  ) {
    final Iterable<GrandPrix> events = entries.map(
      (CalendarEntry e) => e.grandPrix,
    );
    if (focusRound != null) {
      final CalendarEntry? entry = _entryFor(entries, focusRound);
      if (entry != null) {
        if (!hasElapsedRaceSchedule(entry.grandPrix, now)) {
          return HomeFocus(
            grandPrix: entry.grandPrix,
            circuit: entry.circuit,
            source: HomeFocusSource.homeSnapshot,
          );
        }
      }
      // A focus round whose event row is gone is an inconsistent cache; fall
      // through to the calendar rather than render a fabricated event.
    }
    final GrandPrix? fallback = resolveRelevantEvent(
      events,
      now,
      seasonCurrentRound: seasonCurrentRound,
      excludeElapsedSchedule: true,
    )?.event;
    final CalendarEntry? lastElapsed = entries.reversed
        .where((entry) => hasElapsedRaceSchedule(entry.grandPrix, now))
        .firstOrNull;
    final CalendarEntry? endOfSchedule =
        lastElapsed != null && lastElapsed.round > (latest?.round ?? 0)
        ? lastElapsed
        : latest;
    final CalendarEntry? entry =
        _entryFor(entries, fallback?.round) ?? endOfSchedule;
    if (entry == null) return null;
    return HomeFocus(
      grandPrix: entry.grandPrix,
      circuit: entry.circuit,
      source: entry.round == focusRound
          ? HomeFocusSource.homeSnapshot
          : HomeFocusSource.calendarFallback,
    );
  }

  CalendarEntry? _entryFor(List<CalendarEntry> entries, int? round) {
    if (round == null) return null;
    for (final CalendarEntry entry in entries) {
      if (entry.round == round) return entry;
    }
    return null;
  }

  /// The already-cached **race** classification for a round, or `null`.
  ///
  /// Strictly the race document: a sprint classification is a different session
  /// with its own winner and is never substituted. Nothing here triggers a
  /// request — an absent document simply means the result resource has not been
  /// synchronised, which is not an error for Home.
  Future<RaceResult?> _cachedRaceResult(int season, int round) async {
    final List<RaceResult> results = await attachedDatabase.resultsDao
        .resultsForSeasonRound(season, round);
    for (final RaceResult result in results) {
      if (result.sessionType == SessionType.race) return result;
    }
    return null;
  }

  Stream<T> _watch<T>(
    List<ResultSetImplementation<dynamic, dynamic>> tables,
    Future<T> Function() read,
  ) async* {
    yield await read();
    yield* attachedDatabase
        .tableUpdates(TableUpdateQuery.onAllTables(tables))
        .asyncMap((_) => read());
  }
}
