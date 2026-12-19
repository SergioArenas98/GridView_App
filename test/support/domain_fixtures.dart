import 'package:gridview/features/shared/domain/entities/calendar_entry.dart';
import 'package:gridview/features/shared/domain/entities/circuit.dart';
import 'package:gridview/features/shared/domain/entities/enums.dart';
import 'package:gridview/features/shared/domain/entities/freshness.dart';
import 'package:gridview/features/shared/domain/entities/grand_prix.dart';
import 'package:gridview/features/shared/domain/entities/grand_prix_view.dart';
import 'package:gridview/features/shared/domain/entities/home_dashboard.dart';
import 'package:gridview/features/shared/domain/entities/home_view.dart';
import 'package:gridview/features/shared/domain/entities/race_result.dart';
import 'package:gridview/features/shared/domain/entities/resource_key.dart';
import 'package:gridview/features/shared/domain/entities/season.dart';
import 'package:gridview/features/shared/domain/entities/session.dart';
import 'package:gridview/features/shared/domain/entities/standing.dart';
import 'package:gridview/features/shared/domain/entities/standing_entry.dart';
import 'package:gridview/features/shared/domain/entities/sync_state.dart';

/// Deterministic domain fixtures for the vertical-slice tests. These mirror the
/// shared edge-API fixtures (Belgian GP round 13, sprint; Italian GP round 12,
/// standard) but are expressed as domain entities.

Season season2026({
  SeasonStatus status = SeasonStatus.active,
  int currentRound = 13,
  bool isCurrent = true,
}) => Season(
  year: 2026,
  label: '2026 FIA Formula One World Championship',
  status: status,
  startDate: '2026-03-08',
  endDate: '2026-11-22',
  roundCount: 24,
  currentRound: currentRound,
  isCurrent: isCurrent,
);

Circuit circuitSpa() => const Circuit(
  id: 'spa-francorchamps',
  name: 'Circuit de Spa-Francorchamps',
  locality: 'Spa',
  country: 'Belgium',
  countryCode: 'BE',
);

Session raceSessionBelgian({SessionStatus status = SessionStatus.scheduled}) =>
    Session(
      id: '2026-belgian-grand-prix-race',
      type: SessionType.race,
      name: 'Race',
      startTime: DateTime.utc(2026, 7, 26, 13),
      status: status,
    );

/// The Belgian GP (round 13, sprint). [sessions] defaults to the featured race
/// session only, matching what the Home snapshot supplies.
GrandPrix belgianGrandPrix({
  List<Session>? sessions,
  EventStatus status = EventStatus.upcoming,
  bool hasResults = false,
  String? officialName,
  int season = 2026,
  int round = 13,
  String? startDate = '2026-07-24',
  String? endDate = '2026-07-26',
}) => GrandPrix(
  id: '$season-belgian-grand-prix',
  season: season,
  round: round,
  eventSlug: 'belgian-grand-prix',
  name: 'Belgian Grand Prix',
  officialName: officialName,
  circuitId: 'spa-francorchamps',
  status: status,
  format: WeekendFormat.sprint,
  startDate: startDate,
  endDate: endDate,
  timezone: 'Europe/Brussels',
  sessions: sessions ?? <Session>[raceSessionBelgian()],
  hasResults: hasResults,
);

/// The full ordered sprint-weekend session list for the Belgian GP.
List<Session> belgianSprintSessions() => <Session>[
  Session(
    id: '2026-belgian-grand-prix-practice-1',
    type: SessionType.practice1,
    name: 'Practice 1',
    startTime: DateTime.utc(2026, 7, 24, 10, 30),
    status: SessionStatus.scheduled,
  ),
  Session(
    id: '2026-belgian-grand-prix-sprint-qualifying',
    type: SessionType.sprintQualifying,
    name: 'Sprint Qualifying',
    startTime: DateTime.utc(2026, 7, 24, 14, 30),
    status: SessionStatus.scheduled,
  ),
  Session(
    id: '2026-belgian-grand-prix-sprint',
    type: SessionType.sprint,
    name: 'Sprint',
    startTime: DateTime.utc(2026, 7, 25, 10),
    status: SessionStatus.scheduled,
  ),
  Session(
    id: '2026-belgian-grand-prix-qualifying',
    type: SessionType.qualifying,
    name: 'Qualifying',
    startTime: DateTime.utc(2026, 7, 25, 14),
    status: SessionStatus.scheduled,
  ),
  raceSessionBelgian(),
];

/// Builds a domain [DataFreshness]. A real snapshot always carries a source
/// revision, so [sourceUpdatedAt] defaults to [generatedAt] when not given.
/// Tests that need the contract-invalid "no source" case build [DataFreshness]
/// directly instead of calling this helper.
DataFreshness freshness({
  required DateTime generatedAt,
  DateTime? staleAfter,
  DateTime? sourceUpdatedAt,
  String? contentVersion = '2026.07.18.1',
  bool? stale = false,
}) => DataFreshness(
  generatedAt: generatedAt,
  sourceUpdatedAt: sourceUpdatedAt ?? generatedAt,
  staleAfter: staleAfter,
  contentVersion: contentVersion,
  stale: stale,
);

/// A fresh-by-default Home view aggregate for widget tests.
HomeView homeViewFixture({
  DataFreshness? withFreshness,
  int seasonYear = 2026,
}) => HomeView(
  seasonYear: seasonYear,
  featured: belgianGrandPrix(sessions: <Session>[raceSessionBelgian()]),
  circuit: circuitSpa(),
  freshness:
      withFreshness ??
      freshness(
        generatedAt: DateTime.utc(2026, 7, 18, 12),
        staleAfter: DateTime.utc(2026, 7, 18, 12, 15),
      ),
);

/// The composed Home dashboard the Home screen renders.
///
/// Defaults describe a healthy pre-event dashboard for the Belgian GP: a
/// contract-defined Home focus with the full sprint-weekend schedule, the
/// calendar-derived latest completed event and upcoming rounds, and one
/// confirmed leader in each championship. Every part is overridable so a test
/// can isolate exactly one module.
HomeDashboardView homeDashboardFixture({
  int seasonYear = 2026,
  Season? season,
  HomeFocus? focus,
  bool withFocus = true,
  CalendarEntry? latestCompleted,
  bool withLatestCompleted = true,
  RaceResult? latestRaceResult,
  List<CalendarEntry>? upcoming,
  List<DriverStandingEntry>? driverLeaders,
  List<ConstructorStandingEntry>? constructorLeaders,
}) {
  final List<CalendarEntry> calendar = calendarFixture(season: seasonYear);
  CalendarEntry entryForRound(int round) =>
      calendar.firstWhere((CalendarEntry e) => e.round == round);

  return HomeDashboardView(
    seasonYear: seasonYear,
    season: season ?? season2026(),
    focus: withFocus ? (focus ?? homeFocusFixture(season: seasonYear)) : null,
    latestCompleted: withLatestCompleted
        ? (latestCompleted ?? entryForRound(12))
        : null,
    latestRaceResult: latestRaceResult,
    driverStandings:
        driverLeaders ?? driverStandingsFixture(season: seasonYear),
    constructorStandings:
        constructorLeaders ?? constructorStandingsFixture(season: seasonYear),
    upcoming: upcoming ?? <CalendarEntry>[entryForRound(14), entryForRound(15)],
    driverLeaders:
        driverLeaders ??
        <DriverStandingEntry>[driverStandingsFixture(season: seasonYear).first],
    constructorLeaders:
        constructorLeaders ??
        <ConstructorStandingEntry>[
          constructorStandingsFixture(season: seasonYear).first,
        ],
  );
}

/// The Home focus for the Belgian GP, with the full sprint-weekend schedule.
HomeFocus homeFocusFixture({
  int season = 2026,
  int round = 13,
  EventStatus status = EventStatus.upcoming,
  List<Session>? sessions,
  Circuit? circuit = const Circuit(
    id: 'spa-francorchamps',
    name: 'Circuit de Spa-Francorchamps',
    locality: 'Stavelot',
    country: 'Belgium',
    countryCode: 'BE',
  ),
  HomeFocusSource source = HomeFocusSource.homeSnapshot,
}) => HomeFocus(
  grandPrix: belgianGrandPrix(
    season: season,
    round: round,
    status: status,
    sessions: sessions ?? belgianSprintSessions(),
  ),
  circuit: circuit,
  source: source,
);

/// A calendar entry for a season/round with explicit dates and status, so a
/// test can pin exactly which event the relevant-event rule should select.
CalendarEntry calendarEntry({
  required int round,
  required String name,
  int season = 2026,
  String? startDate,
  String? endDate,
  EventStatus status = EventStatus.scheduled,
  WeekendFormat format = WeekendFormat.standard,
  Circuit? circuit,
  String circuitId = 'spa-francorchamps',
  bool hasResults = false,
  List<Session> sessions = const <Session>[],
}) => CalendarEntry(
  grandPrix: GrandPrix(
    id: '$season-${name.toLowerCase().replaceAll(' ', '-')}',
    season: season,
    round: round,
    eventSlug: name.toLowerCase().replaceAll(' ', '-'),
    name: name,
    circuitId: circuit?.id ?? circuitId,
    status: status,
    format: format,
    startDate: startDate,
    endDate: endDate,
    timezone: 'Europe/Brussels',
    sessions: sessions,
    hasResults: hasResults,
  ),
  circuit: circuit,
);

/// A small but realistic season calendar: two completed rounds, the Belgian GP
/// (round 13, sprint) upcoming, then two later rounds.
List<CalendarEntry> calendarFixture({int season = 2026}) => <CalendarEntry>[
  calendarEntry(
    season: season,
    round: 11,
    name: 'British Grand Prix',
    startDate: '2026-07-03',
    endDate: '2026-07-05',
    status: EventStatus.completed,
    circuit: const Circuit(
      id: 'silverstone',
      name: 'Silverstone Circuit',
      locality: 'Silverstone',
      country: 'United Kingdom',
    ),
    hasResults: true,
  ),
  calendarEntry(
    season: season,
    round: 12,
    name: 'Italian Grand Prix',
    startDate: '2026-07-10',
    endDate: '2026-07-12',
    status: EventStatus.completed,
    circuit: const Circuit(id: 'monza', name: 'Monza', country: 'Italy'),
    hasResults: true,
  ),
  calendarEntry(
    season: season,
    round: 13,
    name: 'Belgian Grand Prix',
    startDate: '2026-07-24',
    endDate: '2026-07-26',
    status: EventStatus.upcoming,
    format: WeekendFormat.sprint,
    circuit: circuitSpa(),
  ),
  calendarEntry(
    season: season,
    round: 14,
    name: 'Hungarian Grand Prix',
    startDate: '2026-08-07',
    endDate: '2026-08-09',
    circuit: const Circuit(
      id: 'hungaroring',
      name: 'Hungaroring',
      locality: 'Mogyoród',
      country: 'Hungary',
    ),
  ),
  calendarEntry(
    season: season,
    round: 15,
    name: 'Dutch Grand Prix',
    startDate: '2026-08-21',
    endDate: '2026-08-23',
    circuit: const Circuit(id: 'zandvoort', name: 'Zandvoort'),
  ),
];

/// A `syncMetadata` override describing an app in which [keys] have **no**
/// materialized local representation at all.
///
/// The bootstrap record is dropped alongside them: an accepted bootstrap for
/// the same season materializes every collection it applies, so leaving it in
/// place would keep those resources available and the premise would be wrong.
/// Every other resource stays synchronised normally.
ResourceSyncState? Function(String key) unmaterialized(Set<String> keys) =>
    (String key) => keys.contains(key) || key == ResourceKey.bootstrap()
    ? null
    : syncedMetadata(key);

/// Synchronization metadata for a resource that synchronised successfully.
ResourceSyncState syncedMetadata(
  String key, {
  DateTime? lastSuccessAt,
  DateTime? staleAfter,
  bool? serverStale = false,
  int? season = 2026,
}) => ResourceSyncState(
  resourceKey: key,
  season: season,
  etag: 'W/"$key"',
  generatedAt: lastSuccessAt ?? DateTime.utc(2026, 7, 18, 12),
  sourceUpdatedAt: lastSuccessAt ?? DateTime.utc(2026, 7, 18, 12),
  staleAfter: staleAfter,
  lastAttemptAt: lastSuccessAt ?? DateTime.utc(2026, 7, 18, 12),
  lastSuccessAt: lastSuccessAt ?? DateTime.utc(2026, 7, 18, 12),
  serverStale: serverStale,
);

// --- Standings ------------------------------------------------------------

/// One drivers' standing read model. [order] is the delivered order index, which
/// is deliberately independent of [position] so a test can prove the delivered
/// order wins.
DriverStandingEntry driverStandingEntry({
  required String driverId,
  String? driverName,
  required int order,
  required double points,
  int? position,
  int season = 2026,
  String? constructorId,
  String? constructorName,
  String? shortCode,
  String? teamColor,
  int? wins,
  int? podiums,
  bool? provisional,
}) => DriverStandingEntry(
  standing: DriverStanding(
    season: season,
    driverId: driverId,
    constructorId: constructorId,
    position: position,
    points: points,
    wins: wins,
    podiums: podiums,
    provisional: provisional,
  ),
  orderIndex: order,
  driverName: driverName,
  driverShortCode: shortCode,
  constructorName: constructorName,
  teamColor: teamColor,
);

/// One constructors' standing read model.
ConstructorStandingEntry constructorStandingEntry({
  required String constructorId,
  required int order,
  required double points,
  String? seasonName,
  String? seasonShortName,
  String? stableName,
  int? position,
  int season = 2026,
  String? teamColor,
  int? wins,
  bool? provisional,
}) => ConstructorStandingEntry(
  standing: ConstructorStanding(
    season: season,
    constructorId: constructorId,
    position: position,
    points: points,
    wins: wins,
    provisional: provisional,
  ),
  orderIndex: order,
  seasonName: seasonName,
  seasonShortName: seasonShortName,
  stableName: stableName,
  teamColor: teamColor,
);

/// A realistic drivers' championship table: a confirmed leader, fractional
/// points, a confirmed zero and an unranked entrant with no team.
List<DriverStandingEntry> driverStandingsFixture({int season = 2026}) =>
    <DriverStandingEntry>[
      driverStandingEntry(
        season: season,
        order: 0,
        position: 1,
        driverId: 'max-verstappen',
        driverName: 'Max Verstappen',
        shortCode: 'VER',
        constructorId: 'red-bull',
        constructorName: 'Red Bull Racing',
        teamColor: '#1E41FF',
        points: 241,
        wins: 6,
        podiums: 9,
      ),
      driverStandingEntry(
        season: season,
        order: 1,
        position: 2,
        driverId: 'lando-norris',
        driverName: 'Lando Norris',
        shortCode: 'NOR',
        constructorId: 'mclaren',
        constructorName: 'McLaren',
        teamColor: '#FF8000',
        points: 232.5,
        wins: 5,
        podiums: 10,
      ),
      driverStandingEntry(
        season: season,
        order: 2,
        position: 3,
        driverId: 'charles-leclerc',
        driverName: 'Charles Leclerc',
        shortCode: 'LEC',
        constructorId: 'ferrari',
        constructorName: 'Ferrari',
        teamColor: '#E8002D',
        points: 165,
        wins: 0,
        podiums: 4,
      ),
      driverStandingEntry(
        season: season,
        order: 3,
        position: 19,
        driverId: 'franco-colapinto',
        driverName: 'Franco Colapinto',
        shortCode: 'COL',
        constructorId: 'alpine',
        constructorName: 'Alpine',
        points: 0,
        wins: 0,
      ),
      driverStandingEntry(
        season: season,
        order: 4,
        driverId: 'reserve-entrant',
        driverName: 'Reserve Entrant',
        points: 0,
      ),
    ];

/// A realistic constructors' championship table, using season branding.
List<ConstructorStandingEntry> constructorStandingsFixture({
  int season = 2026,
}) => <ConstructorStandingEntry>[
  constructorStandingEntry(
    season: season,
    order: 0,
    position: 1,
    constructorId: 'mclaren',
    seasonName: 'McLaren Formula 1 Team',
    stableName: 'McLaren',
    teamColor: '#FF8000',
    points: 460.5,
    wins: 9,
  ),
  constructorStandingEntry(
    season: season,
    order: 1,
    position: 2,
    constructorId: 'red-bull',
    seasonName: 'Oracle Red Bull Racing',
    stableName: 'Red Bull Racing',
    teamColor: '#1E41FF',
    points: 331,
    wins: 6,
  ),
  constructorStandingEntry(
    season: season,
    order: 2,
    position: 3,
    constructorId: 'ferrari',
    stableName: 'Ferrari',
    teamColor: '#E8002D',
    points: 268,
    wins: 0,
  ),
];

/// A classification document for (season, round) with [entries] in the exact
/// order supplied.
RaceResult raceResultFixture({
  required SessionType sessionType,
  required List<RaceResultEntry> entries,
  int season = 2026,
  int round = 13,
  ResultStatus status = ResultStatus.finalResult,
  FastestLap? fastestLap,
}) => RaceResult(
  id: '$season-belgian-grand-prix-${sessionType.wire}',
  season: season,
  round: round,
  grandPrixId: '$season-belgian-grand-prix',
  sessionType: sessionType,
  status: status,
  entries: entries,
  fastestLap: fastestLap,
);

/// A fresh-by-default Grand Prix detail aggregate for (season, round), with the
/// full sprint-weekend session list.
GrandPrixDetailView grandPrixDetailFixture(
  int season,
  int round, {
  DataFreshness? withFreshness,
}) => GrandPrixDetailView(
  grandPrix: GrandPrix(
    id: '$season-belgian-grand-prix',
    season: season,
    round: round,
    eventSlug: 'belgian-grand-prix',
    name: 'Belgian Grand Prix',
    circuitId: 'spa-francorchamps',
    status: EventStatus.upcoming,
    format: WeekendFormat.sprint,
    startDate: '2026-07-24',
    endDate: '2026-07-26',
    timezone: 'Europe/Brussels',
    sessions: belgianSprintSessions(),
    hasResults: false,
  ),
  circuit: circuitSpa(),
  freshness:
      withFreshness ??
      freshness(
        generatedAt: DateTime.utc(2026, 7, 18, 12),
        staleAfter: DateTime.utc(2026, 7, 18, 12, 15),
      ),
);
