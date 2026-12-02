import '../support/runtime_breakdown.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gridview/app/environment/app_environment.dart';
import 'package:gridview/core/api/errors/api_failure.dart';
import 'package:gridview/core/preferences/preference_values.dart';
import 'package:gridview/core/widgets/widgets.dart';
import 'package:gridview/features/shared/domain/entities/calendar_entry.dart';
import 'package:gridview/features/shared/domain/entities/circuit.dart';
import 'package:gridview/features/shared/domain/entities/enums.dart';
import 'package:gridview/features/shared/domain/entities/grand_prix.dart';
import 'package:gridview/features/shared/domain/entities/grand_prix_view.dart';
import 'package:gridview/features/shared/domain/entities/home_dashboard.dart';
import 'package:gridview/features/shared/domain/entities/race_result.dart';
import 'package:gridview/features/shared/domain/entities/season_card.dart';
import 'package:gridview/features/shared/domain/entities/session.dart';
import 'package:gridview/features/shared/domain/entities/standing_entry.dart';
import 'package:gridview/features/shared/domain/entities/sync_state.dart';
import 'package:gridview/features/shared/domain/refresh_result.dart';
import 'package:gridview/features/shared/presentation/not_found_screen.dart';
import 'package:gridview/features/shared/presentation/widgets/primer_detail_app_bar.dart';

import '../support/domain_fixtures.dart';
import '../support/entity_fixtures.dart';
import '../support/fake_entity_repository.dart';
import '../support/fake_repository.dart';
import '../support/router_harness.dart';

// A small set of full-screen goldens for the primary shell and three
// representative skeletons. Animations are disabled and the surface size is
// fixed so the images are deterministic. Cross-platform font antialiasing is
// absorbed by the 2% tolerant comparator in test/flutter_test_config.dart.
const Size _device = Size(390, 844);

Future<void> _pump(WidgetTester tester, String location) async {
  await pumpApp(
    tester,
    initialLocation: location,
    surfaceSize: _device,
    disableAnimations: true,
  );
}

void main() {
  _phase7cGoldens();
  _phase7dHomeGoldens();
  _notFoundGoldens();

  // The app-shell navigation over Home (Step 55C.15: the Primer V2
  // GvPrimerBottomNav replaced the legacy pill). The baseline is re-recorded
  // only in the canonical validation pass after owner approval. Material
  // icons render as hollow squares in the test font; that is a
  // test-rendering limitation, not the production design.
  testWidgets('golden: primary shell pill navigation', (
    WidgetTester tester,
  ) async {
    await _pump(tester, '/');
    await expectLater(
      find.byType(GvPrimerBottomNav),
      matchesGoldenFile('goldens/primary_shell_nav.png'),
    );
  });

  // The Phase 4 `home_loaded` golden is intentionally superseded by the Phase 7D
  // dashboard set below: Home is no longer a single cached-event card.

  // The deliberate Standings loading frame: the final screen with the selected
  // table not yet materialized (this supersedes the Phase 3 skeleton golden).
  testWidgets('golden: standings loading', (WidgetTester tester) async {
    await pumpApp(
      tester,
      initialLocation: '/standings',
      surfaceSize: _device,
      disableAnimations: true,
      syncMetadata: (String key) => null,
      standings: FakeStandingsRepository(
        drivers: (int season) => const <DriverStandingEntry>[],
        constructors: (int season) => const <ConstructorStandingEntry>[],
      ),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/standings_loading.png'),
    );
  });

  testWidgets('golden: grand prix detail loaded', (WidgetTester tester) async {
    await _pump(tester, '/calendar/2026/13');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/grand_prix_detail_loaded.png'),
    );
  });

  // The STAGING badge in its own strip above the Grand Prix title, in Spanish
  // on a compact phone at 130% text with a status-bar inset.
  testWidgets('golden: grand prix detail with the staging badge, compact', (
    WidgetTester tester,
  ) async {
    await pumpApp(
      tester,
      initialLocation: '/calendar/2026/13',
      surfaceSize: const Size(320, 568),
      locale: const Locale('es'),
      textScale: 1.3,
      environment: AppEnvironment.staging,
      environmentBadge: true,
      padding: const EdgeInsets.only(top: 24),
      disableAnimations: true,
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/grand_prix_detail_staging_badge_es.png'),
    );
  });

  // --- Phase 7A: Calendar and Grand Prix real-data screens ----------------

  testWidgets('golden: calendar populated', (WidgetTester tester) async {
    await _pump(tester, '/calendar');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/calendar_populated.png'),
    );
  });

  testWidgets('golden: calendar empty', (WidgetTester tester) async {
    await pumpApp(
      tester,
      initialLocation: '/calendar',
      surfaceSize: _device,
      disableAnimations: true,
      repository: FakeRaceWeekendRepository(
        home: homeViewFixture(),
        calendar: (int season) => const <CalendarEntry>[],
      ),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/calendar_empty.png'),
    );
  });

  testWidgets('golden: calendar stale (cached data notice)', (
    WidgetTester tester,
  ) async {
    await pumpApp(
      tester,
      initialLocation: '/calendar',
      surfaceSize: _device,
      disableAnimations: true,
      syncMetadata: (String key) =>
          syncedMetadata(key, staleAfter: DateTime.utc(2026, 7, 18, 11)),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/calendar_stale.png'),
    );
  });

  testWidgets('golden: upcoming standard grand prix', (
    WidgetTester tester,
  ) async {
    await pumpApp(
      tester,
      initialLocation: '/calendar/2026/14',
      surfaceSize: _device,
      disableAnimations: true,
      repository: FakeRaceWeekendRepository(
        home: homeViewFixture(),
        calendar: (int season) => calendarFixture(season: season),
        grandPrix: (int s, int r) => _standardWeekend(),
      ),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/grand_prix_standard_upcoming.png'),
    );
  });

  testWidgets('golden: completed grand prix with results', (
    WidgetTester tester,
  ) async {
    await pumpApp(
      tester,
      initialLocation: '/calendar/2026/12',
      surfaceSize: _device,
      disableAnimations: true,
      repository: FakeRaceWeekendRepository(
        home: homeViewFixture(),
        calendar: (int season) => calendarFixture(season: season),
        grandPrix: (int s, int r) => _completedWeekend(),
        results: (int s, int r) => <RaceResult>[_raceDocument()],
      ),
    );
    // The classification sits below the fold; scroll it into view so the
    // golden captures what this screen is really about.
    await tester.drag(find.byType(ListView), const Offset(0, -700));
    await profileAsync('scenario-settle', tester.pumpAndSettle);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/grand_prix_completed_results.png'),
    );
  });

  // --- Phase 7B: the Standings real-data screen -----------------------------

  testWidgets('golden: drivers standings populated', (
    WidgetTester tester,
  ) async {
    await _pump(tester, '/standings');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/standings_drivers_populated.png'),
    );
  });

  testWidgets('golden: constructors standings populated', (
    WidgetTester tester,
  ) async {
    await _pump(tester, '/standings/constructors/2026');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/standings_constructors_populated.png'),
    );
  });

  // Fractional points, tied confirmed leaders, a duplicated position, an
  // unranked row and a provisional table in one frame.
  testWidgets('golden: fractional and tied standings', (
    WidgetTester tester,
  ) async {
    await pumpApp(
      tester,
      initialLocation: '/standings',
      surfaceSize: _device,
      disableAnimations: true,
      standings: FakeStandingsRepository(
        drivers: (int season) => <DriverStandingEntry>[
          driverStandingEntry(
            order: 0,
            position: 1,
            driverId: 'tied-a',
            driverName: 'Ada Tied',
            constructorId: 'team-one',
            constructorName: 'Team One',
            teamColor: '#1E41FF',
            points: 200.5,
            wins: 4,
            provisional: true,
          ),
          driverStandingEntry(
            order: 1,
            position: 1,
            driverId: 'tied-b',
            driverName: 'Bo Tied',
            constructorId: 'team-two',
            constructorName: 'Team Two',
            teamColor: '#FF8000',
            points: 200.5,
            wins: 4,
            provisional: true,
          ),
          driverStandingEntry(
            order: 2,
            position: 3,
            driverId: 'zero-points',
            driverName: 'Cal Zero',
            constructorId: 'team-three',
            constructorName: 'Team Three',
            points: 0,
            wins: 0,
            provisional: true,
          ),
          driverStandingEntry(
            order: 3,
            driverId: 'unranked',
            driverName: 'Dee Unranked',
            points: 0,
            provisional: true,
          ),
        ],
      ),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/standings_fractional_tied.png'),
    );
  });

  testWidgets('golden: standings empty', (WidgetTester tester) async {
    await pumpApp(
      tester,
      initialLocation: '/standings',
      surfaceSize: _device,
      disableAnimations: true,
      standings: FakeStandingsRepository(
        drivers: (int season) => const <DriverStandingEntry>[],
        constructors: (int season) => const <ConstructorStandingEntry>[],
      ),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/standings_empty.png'),
    );
  });

  testWidgets('golden: standings stale (cached data notice)', (
    WidgetTester tester,
  ) async {
    await pumpApp(
      tester,
      initialLocation: '/standings',
      surfaceSize: _device,
      disableAnimations: true,
      syncMetadata: (String key) =>
          syncedMetadata(key, staleAfter: DateTime.utc(2026, 7, 18, 11)),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/standings_stale.png'),
    );
  });

  testWidgets('golden: standings non-blocking refresh failure', (
    WidgetTester tester,
  ) async {
    await pumpApp(
      tester,
      initialLocation: '/standings/drivers/2024',
      surfaceSize: _device,
      disableAnimations: true,
      standings: FakeStandingsRepository(
        drivers: (int season) => driverStandingsFixture(season: season),
        constructors: (int season) =>
            constructorStandingsFixture(season: season),
        onRefreshDrivers: (int season) async => const RefreshFailure(
          ApiFailure(kind: ApiFailureKind.networkUnavailable),
        ),
      ),
    );
    await tester.drag(find.byType(ListView).first, const Offset(0, 900));
    await profileAsync('scenario-settle', tester.pumpAndSettle);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/standings_refresh_failure.png'),
    );
  });

  testWidgets('golden: grand prix with a failed result section', (
    WidgetTester tester,
  ) async {
    await pumpApp(
      tester,
      initialLocation: '/calendar/2026/12',
      surfaceSize: _device,
      disableAnimations: true,
      repository: FakeRaceWeekendRepository(
        home: homeViewFixture(),
        calendar: (int season) => calendarFixture(season: season),
        grandPrix: (int s, int r) => _completedWeekend(),
        onRefreshResults: (int s, int r) async => const RefreshFailure(
          ApiFailure(kind: ApiFailureKind.serverUnavailable),
        ),
      ),
    );
    await tester.drag(find.byType(ListView), const Offset(0, -700));
    await profileAsync('scenario-settle', tester.pumpAndSettle);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/grand_prix_result_error.png'),
    );
  });
}

GrandPrixDetailView _standardWeekend() => GrandPrixDetailView(
  grandPrix: GrandPrix(
    id: '2026-hungarian-grand-prix',
    season: 2026,
    round: 14,
    eventSlug: 'hungarian-grand-prix',
    name: 'Hungarian Grand Prix',
    officialName: 'Formula 1 Mock Hungarian Grand Prix 2026',
    circuitId: 'hungaroring',
    status: EventStatus.upcoming,
    format: WeekendFormat.standard,
    startDate: '2026-08-07',
    endDate: '2026-08-09',
    timezone: 'Europe/Budapest',
    sessions: <Session>[
      Session(
        id: 'h-fp1',
        type: SessionType.practice1,
        name: 'Practice 1',
        startTime: DateTime.utc(2026, 8, 7, 11, 30),
        status: SessionStatus.scheduled,
      ),
      Session(
        id: 'h-fp2',
        type: SessionType.practice2,
        name: 'Practice 2',
        startTime: DateTime.utc(2026, 8, 7, 15),
        status: SessionStatus.scheduled,
      ),
      Session(
        id: 'h-qualifying',
        type: SessionType.qualifying,
        name: 'Qualifying',
        startTime: DateTime.utc(2026, 8, 8, 14),
        status: SessionStatus.scheduled,
      ),
      Session(
        id: 'h-race',
        type: SessionType.race,
        name: 'Race',
        startTime: DateTime.utc(2026, 8, 9, 13),
        status: SessionStatus.scheduled,
      ),
    ],
    hasResults: false,
  ),
  circuit: const Circuit(
    id: 'hungaroring',
    name: 'Hungaroring',
    locality: 'Mogyoród',
    country: 'Hungary',
  ),
  freshness: freshness(
    generatedAt: DateTime.utc(2026, 7, 18, 12),
    staleAfter: DateTime.utc(2026, 7, 18, 12, 15),
  ),
);

GrandPrixDetailView _completedWeekend() => GrandPrixDetailView(
  grandPrix: GrandPrix(
    id: '2026-italian-grand-prix',
    season: 2026,
    round: 12,
    eventSlug: 'italian-grand-prix',
    name: 'Italian Grand Prix',
    circuitId: 'monza',
    status: EventStatus.completed,
    format: WeekendFormat.standard,
    startDate: '2026-07-10',
    endDate: '2026-07-12',
    timezone: 'Europe/Rome',
    sessions: <Session>[
      Session(
        id: 'i-qualifying',
        type: SessionType.qualifying,
        name: 'Qualifying',
        startTime: DateTime.utc(2026, 7, 11, 14),
        status: SessionStatus.completed,
      ),
      Session(
        id: 'i-race',
        type: SessionType.race,
        name: 'Race',
        startTime: DateTime.utc(2026, 7, 12, 13),
        status: SessionStatus.completed,
      ),
    ],
    hasResults: true,
  ),
  circuit: const Circuit(
    id: 'monza',
    name: 'Autodromo Nazionale Monza',
    locality: 'Monza',
    country: 'Italy',
  ),
  freshness: freshness(
    generatedAt: DateTime.utc(2026, 7, 18, 12),
    staleAfter: DateTime.utc(2026, 7, 18, 12, 15),
  ),
);

RaceResult _raceDocument() => raceResultFixture(
  round: 12,
  sessionType: SessionType.race,
  entries: const <RaceResultEntry>[
    RaceResultEntry(
      driverId: 'max-verstappen',
      constructorId: 'red-bull',
      driverName: 'Max Verstappen',
      constructorName: 'Red Bull Racing',
      position: 1,
      points: 25,
      status: FinishStatus.finished,
      elapsedTime: Duration(
        hours: 1,
        minutes: 15,
        seconds: 12,
        milliseconds: 345,
      ),
    ),
    RaceResultEntry(
      driverId: 'lando-norris',
      constructorId: 'mclaren',
      driverName: 'Lando Norris',
      constructorName: 'McLaren',
      position: 2,
      points: 18,
      status: FinishStatus.finished,
      gapToLeader: Duration(seconds: 3, milliseconds: 210),
    ),
    RaceResultEntry(
      driverId: 'charles-leclerc',
      constructorId: 'ferrari',
      driverName: 'Charles Leclerc',
      constructorName: 'Ferrari',
      status: FinishStatus.dnf,
      dnfReason: 'Power unit',
    ),
  ],
);

// --- Phase 7C: Explore collections and entity details ---------------------

/// Explore and entity-detail goldens.
///
/// Every input is pinned — locale, clock, text scale, surface size, device time
/// zone, provider overrides and the deterministic placeholder state — so the
/// images depend on nothing outside the test. No remote image is ever
/// requested: media is always the layout-reserving placeholder.
void _phase7cGoldens() {
  Future<void> pumpExplore(
    WidgetTester tester,
    String location, {
    FakeDriverRepository? drivers,
    FakeConstructorRepository? constructors,
    FakeCircuitRepository? circuits,
    ResourceSyncState? Function(String key)? syncMetadata,
  }) => pumpApp(
    tester,
    initialLocation: location,
    surfaceSize: _device,
    disableAnimations: true,
    drivers: drivers,
    constructors: constructors,
    circuits: circuits,
    syncMetadata: syncMetadata,
  );

  testWidgets('golden: explore drivers populated', (WidgetTester tester) async {
    await pumpExplore(tester, '/explore');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/explore_drivers_populated.png'),
    );
  });

  testWidgets('golden: explore teams populated', (WidgetTester tester) async {
    await pumpExplore(tester, '/explore/teams');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/explore_teams_populated.png'),
    );
  });

  testWidgets('golden: explore circuits populated', (
    WidgetTester tester,
  ) async {
    await pumpExplore(tester, '/explore/circuits');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/explore_circuits_populated.png'),
    );
  });

  // A materialized collection that legitimately carries no entities.
  testWidgets('golden: explore empty', (WidgetTester tester) async {
    await pumpExplore(
      tester,
      '/explore',
      drivers: FakeDriverRepository(
        cards: (int season) => const <SeasonDriverCard>[],
      ),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/explore_empty.png'),
    );
  });

  testWidgets('golden: driver detail complete', (WidgetTester tester) async {
    await pumpExplore(tester, '/drivers/max-verstappen');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/driver_detail_complete.png'),
    );
  });

  // A collection-derived profile: real identity, no detail-owned sections and
  // no media — the state Phase 7C must render honestly.
  testWidgets('golden: driver detail partial', (WidgetTester tester) async {
    await pumpExplore(
      tester,
      '/drivers/max-verstappen',
      drivers: FakeDriverRepository(
        profile: (int season, String id) =>
            partialDriverProfileFixture(season: season, driverId: id),
      ),
      syncMetadata: (String key) => null,
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/driver_detail_partial.png'),
    );
  });

  testWidgets('golden: team detail complete', (WidgetTester tester) async {
    await pumpExplore(tester, '/constructors/alpine');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/team_detail_complete.png'),
    );
  });

  testWidgets('golden: team detail partial', (WidgetTester tester) async {
    await pumpExplore(
      tester,
      '/constructors/alpine',
      constructors: FakeConstructorRepository(
        profile: (int season, String id) =>
            partialTeamProfileFixture(season: season, constructorId: id),
      ),
      syncMetadata: (String key) => null,
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/team_detail_partial.png'),
    );
  });

  testWidgets('golden: circuit detail complete', (WidgetTester tester) async {
    await pumpExplore(tester, '/circuits/spa-francorchamps');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/circuit_detail_complete.png'),
    );
  });

  // No layout media, no physical facts and no related event this season: still
  // a useful, controlled screen.
  testWidgets('golden: circuit detail partial', (WidgetTester tester) async {
    await pumpExplore(
      tester,
      '/circuits/monza',
      circuits: FakeCircuitRepository(
        profile: (int season, String id) => circuitProfileFixture(
          season: season,
          circuitId: id,
          name: 'Autodromo Nazionale Monza',
          locality: 'Monza',
          country: 'Italy',
          lengthMeters: null,
          cornerCount: null,
          direction: null,
          firstGrandPrixYear: null,
          withLapRecord: false,
          withRelated: false,
        ),
      ),
      syncMetadata: (String key) => null,
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/circuit_detail_partial.png'),
    );
  });

  // Cached content with a non-blocking refresh failure: the content stays, the
  // notice is discreet and nothing claims the device is offline.
  testWidgets('golden: entity detail cached failure', (
    WidgetTester tester,
  ) async {
    await pumpExplore(
      tester,
      '/drivers/max-verstappen',
      drivers: FakeDriverRepository(
        profile: (int season, String id) =>
            driverProfileFixture(season: season, driverId: id),
        onRefreshDetail: (String id, int season) async => const RefreshFailure(
          ApiFailure(kind: ApiFailureKind.networkUnavailable),
        ),
      ),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/entity_detail_cached_failure.png'),
    );
  });
}

// --- Phase 7D: the complete Home dashboard --------------------------------
//
// Every input is pinned: locale, clock, device time-zone label, surface size,
// text scale, provider metadata, media-placeholder state and the remote-data
// mode. Because the test font renders no glyph shapes, each golden below is
// paired with exact widget/semantics assertions in `home_widget_test.dart`.
void _phase7dHomeGoldens() {
  Future<void> pumpHomeGolden(
    WidgetTester tester, {
    HomeDashboardView? dashboard,
    ResourceSyncState? Function(String key)? syncMetadata,
    Size surfaceSize = _device,
    double textScale = 1.0,
    Locale locale = const Locale('en'),
  }) => pumpApp(
    tester,
    initialLocation: '/',
    surfaceSize: surfaceSize,
    textScale: textScale,
    locale: locale,
    disableAnimations: true,
    syncMetadata: syncMetadata,
    repository: FakeRaceWeekendRepository(
      home: homeViewFixture(),
      dashboard: dashboard ?? homeDashboardFixture(),
      calendar: (int season) => calendarFixture(season: season),
      grandPrix: (int season, int round) =>
          grandPrixDetailFixture(season, round),
    ),
  );

  testWidgets('golden: home pre-event', (WidgetTester tester) async {
    await pumpHomeGolden(tester);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/home_pre_event.png'),
    );
  });

  testWidgets('golden: home race weekend with a live session', (
    WidgetTester tester,
  ) async {
    await pumpHomeGolden(
      tester,
      dashboard: homeDashboardFixture(
        focus: homeFocusFixture(
          status: EventStatus.inProgress,
          sessions: <Session>[
            Session(
              id: '2026-belgian-grand-prix-qualifying',
              type: SessionType.qualifying,
              name: 'Qualifying',
              startTime: DateTime.utc(2026, 7, 18, 10),
              status: SessionStatus.completed,
            ),
            Session(
              id: '2026-belgian-grand-prix-race',
              type: SessionType.race,
              name: 'Race',
              startTime: DateTime.utc(2026, 7, 18, 11, 30),
              status: SessionStatus.live,
            ),
          ],
        ),
      ),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/home_race_weekend.png'),
    );
  });

  testWidgets('golden: home post-race with a cached winner', (
    WidgetTester tester,
  ) async {
    await pumpHomeGolden(
      tester,
      dashboard: homeDashboardFixture(
        focus: homeFocusFixture(status: EventStatus.completed),
        latestRaceResult: raceResultFixture(
          sessionType: SessionType.race,
          round: 12,
          entries: const <RaceResultEntry>[
            RaceResultEntry(
              driverId: 'max-verstappen',
              constructorId: 'red-bull',
              driverName: 'Max Verstappen',
              constructorName: 'Red Bull Racing',
              position: 1,
              status: FinishStatus.finished,
            ),
          ],
        ),
      ),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/home_post_race.png'),
    );
  });

  testWidgets('golden: home season empty', (WidgetTester tester) async {
    await pumpHomeGolden(
      tester,
      dashboard: homeDashboardFixture(
        withFocus: false,
        withLatestCompleted: false,
        upcoming: const <CalendarEntry>[],
      ),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/home_season_empty.png'),
    );
  });

  // Genuinely unavailable modules: neither the drivers' standings nor the
  // calendar has a materialized representation, so Home really is missing
  // information. An empty-but-available module is a different picture and is
  // covered by the season-finale golden below.
  testWidgets('golden: home partial data', (WidgetTester tester) async {
    await pumpHomeGolden(
      tester,
      dashboard: homeDashboardFixture(
        driverLeaders: const <DriverStandingEntry>[],
        upcoming: const <CalendarEntry>[],
      ),
      syncMetadata: unmaterialized(<String>{
        'standings:drivers:2026',
        'calendar:2026',
      }),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/home_partial.png'),
    );
  });

  testWidgets('golden: home season finale with no races left', (
    WidgetTester tester,
  ) async {
    await pumpHomeGolden(
      tester,
      dashboard: homeDashboardFixture(
        focus: homeFocusFixture(status: EventStatus.completed),
        upcoming: const <CalendarEntry>[],
      ),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/home_season_finale.png'),
    );
  });

  testWidgets('golden: home cached with a stale section', (
    WidgetTester tester,
  ) async {
    await pumpHomeGolden(
      tester,
      syncMetadata: (String key) => syncedMetadata(
        key,
        staleAfter: key == 'standings:drivers:2026'
            ? DateTime.utc(2026, 7, 18, 11)
            : null,
      ),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/home_cached_stale.png'),
    );
  });

  testWidgets('golden: home tied championship leaders', (
    WidgetTester tester,
  ) async {
    await pumpHomeGolden(
      tester,
      dashboard: homeDashboardFixture(
        driverLeaders: <DriverStandingEntry>[
          driverStandingEntry(
            driverId: 'max-verstappen',
            driverName: 'Max Verstappen',
            order: 0,
            position: 1,
            points: 241.5,
          ),
          driverStandingEntry(
            driverId: 'lando-norris',
            driverName: 'Lando Norris',
            order: 1,
            position: 1,
            points: 241.5,
          ),
        ],
      ),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/home_tied_leaders.png'),
    );
  });

  testWidgets('golden: home at a large text scale on a narrow phone', (
    WidgetTester tester,
  ) async {
    await pumpHomeGolden(
      tester,
      surfaceSize: const Size(320, 900),
      textScale: 1.6,
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/home_large_text_narrow.png'),
    );
  });
}

// --- Step 55C.14F: NotFoundScreen in Primer V2 (DD NF-8) --------------------
//
// The four owner-approved baselines, each through the real router, with
// theme, language, platform brightness, surface size and text scale pinned.
// The Back context is the router's own:
// - unknown route, a direct entry (`errorBuilder`): nothing to pop, no Back;
// - invalid Grand Prix season, a deep link: Calendar below, Back present;
// - invalid driver id, a direct entry: nothing to pop, no Back.
// The Ahem test font draws text as blocks and the Material icons as hollow
// squares, as in every screen golden. Copy and icons are covered by
// `not_found_primer_test.dart`.
void _notFoundGoldens() {
  Future<void> pumpNotFound(
    WidgetTester tester, {
    required String location,
    required AppThemePreference theme,
    AppLanguagePreference language = AppLanguagePreference.english,
    Size surfaceSize = _device,
    double textScale = 1.0,
  }) async {
    await pumpApp(
      tester,
      initialLocation: location,
      surfaceSize: surfaceSize,
      textScale: textScale,
      disableAnimations: true,
      preferences: AppPreferences(
        language: language,
        theme: theme,
        timeDisplay: TimeDisplayPreference.device,
      ),
      // The explicit theme preference must win over the platform.
      platformBrightness: theme == AppThemePreference.dark
          ? Brightness.light
          : Brightness.dark,
    );
    expect(find.byType(NotFoundScreen), findsOneWidget);
  }

  Finder back() => find.byType(PrimerDetailBackButton);

  testWidgets('golden: not found, unknown route, dark', (
    WidgetTester tester,
  ) async {
    await pumpNotFound(
      tester,
      location: '/totally/unknown',
      theme: AppThemePreference.dark,
    );
    expect(back(), findsNothing);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/not_found_unknown_dark.png'),
    );
  });

  testWidgets('golden: not found, unknown route, light', (
    WidgetTester tester,
  ) async {
    await pumpNotFound(
      tester,
      location: '/totally/unknown',
      theme: AppThemePreference.light,
    );
    expect(back(), findsNothing);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/not_found_unknown_light.png'),
    );
  });

  testWidgets('golden: not found, invalid parameters, dark, Back present', (
    WidgetTester tester,
  ) async {
    await pumpNotFound(
      tester,
      location: '/calendar/notyear/3',
      theme: AppThemePreference.dark,
    );
    expect(back(), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/not_found_invalid_dark.png'),
    );
  });

  testWidgets('golden: not found, invalid parameters, light, Spanish, '
      '320dp at 200%', (WidgetTester tester) async {
    await pumpNotFound(
      tester,
      location: '/drivers/BAD_ID',
      theme: AppThemePreference.light,
      language: AppLanguagePreference.spanish,
      surfaceSize: const Size(320, 693),
      textScale: 2.0,
    );
    expect(back(), findsNothing);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/not_found_invalid_light_large_text.png'),
    );
  });
}
