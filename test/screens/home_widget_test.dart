import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/core/api/errors/api_failure.dart';
import 'package:gridview/core/preferences/preference_values.dart';
import 'package:gridview/core/theme/red_horizon/data_state.dart';
import 'package:gridview/core/widgets/widgets.dart';
import 'package:gridview/features/home/presentation/home_screen.dart';
import 'package:gridview/features/home/presentation/widgets/red_horizon/race_ticker.dart';
import 'package:gridview/features/shared/domain/entities/calendar_entry.dart';
import 'package:gridview/features/shared/domain/entities/enums.dart';
import 'package:gridview/features/shared/domain/entities/grand_prix_view.dart';
import 'package:gridview/features/shared/domain/entities/home_dashboard.dart';
import 'package:gridview/features/shared/domain/entities/race_result.dart';
import 'package:gridview/features/shared/domain/entities/session.dart';
import 'package:gridview/features/shared/domain/entities/standing_entry.dart';
import 'package:gridview/features/shared/domain/entities/sync_state.dart';
import 'package:gridview/features/shared/presentation/widgets/mock_data_banner.dart';
import 'package:gridview/features/sync/application/sync_providers.dart';
import 'package:gridview/features/sync/domain/app_sync_state.dart';
import 'package:gridview/features/sync/domain/sync_plan.dart';

import '../support/domain_fixtures.dart';
import '../support/fake_repository.dart';
import '../support/router_harness.dart';

/// Home is a long dashboard, so most assertions use a tall surface rather than
/// scrolling step by step; nothing about the assertions is relaxed. The narrow
/// and large-text cases below use a real phone surface on purpose. (The Primer
/// V2 Home of Step 55C.1 is taller than the legacy layout, hence 3600.)
const Size _tall = Size(400, 3600);
const Size _phone = Size(390, 844);
const Size _narrow = Size(320, 900);

/// The unresolved-identity marker the database stores for a referential stub. It
/// must never reach the screen.
const String _unresolvedMarker = '__unresolved__';

Future<void> pumpHome(
  WidgetTester tester, {
  HomeDashboardView? dashboard,
  Stream<HomeDashboardView?>? dashboardStream,
  Size surfaceSize = _tall,
  Locale locale = const Locale('en'),
  double textScale = 1.0,
  bool mockData = false,
  DateTime? clock,
  int? currentSeason = 2026,
  ResourceSyncState? Function(String key)? syncMetadata,
  Stream<ResourceSyncState?> Function(String key)? syncMetadataStream,
  ManualCoreRefresh? onManualRefresh,
  AppPreferences preferences = AppPreferences.defaults,
}) => pumpApp(
  tester,
  surfaceSize: surfaceSize,
  locale: locale,
  textScale: textScale,
  mockData: mockData,
  clock: clock,
  currentSeason: currentSeason,
  syncMetadata: syncMetadata,
  syncMetadataStream: syncMetadataStream,
  onManualRefresh: onManualRefresh,
  preferences: preferences,
  disableAnimations: true,
  repository: FakeRaceWeekendRepository(
    dashboard: dashboardStream == null
        ? (dashboard ?? homeDashboardFixture())
        : null,
    dashboardStream: dashboardStream,
    home: homeViewFixture(),
    calendar: (int season) => calendarFixture(season: season),
    grandPrix: (int season, int round) => grandPrixDetailFixture(season, round),
  ),
);

/// Publishes an application-level synchronization report exactly as the real
/// coordinator does. Feature controllers mirror it; they never produce it.
void publishSync(
  WidgetTester tester, {
  List<ResourceSyncOutcome> outcomes = const <ResourceSyncOutcome>[],
  bool seasonContextUnavailable = false,
}) {
  containerOf(tester)
      .read(appSyncStateProvider.notifier)
      .publish(
        seasonContextUnavailable
            ? AppSyncSeasonContextUnavailable(
                trigger: SyncTrigger.manual,
                outcomes: outcomes,
              )
            : AppSyncCompleted(trigger: SyncTrigger.manual, outcomes: outcomes),
      );
}

ResourceSyncOutcome failed(String key, ApiFailureKind kind) =>
    ResourceSyncOutcome(
      resourceKey: key,
      kind: ResourceSyncOutcomeKind.failed,
      failure: kind,
    );

/// Every string rendered anywhere in the tree.
List<String> renderedText(WidgetTester tester) => tester
    .widgetList<Text>(find.byType(Text))
    .map((Text t) => t.data ?? t.textSpan?.toPlainText() ?? '')
    .toList(growable: false);

/// Every semantic label in the tree.
List<String> semanticLabels(WidgetTester tester) => tester
    .widgetList<Semantics>(find.byType(Semantics))
    .map((Semantics s) => s.properties.label ?? '')
    .where((String s) => s.isNotEmpty)
    .toList(growable: false);

void main() {
  group('first-load and degraded states', () {
    testWidgets('a first load with no representation shows the skeleton', (
      WidgetTester tester,
    ) async {
      await pumpHome(
        tester,
        dashboardStream: Stream<HomeDashboardView?>.fromFuture(
          Completer<HomeDashboardView?>().future,
        ),
      );

      expect(find.byKey(const ValueKey<String>('home-skeleton')), findsOne);
      expect(find.byType(HorizonSkeleton), findsWidgets);
      expect(find.bySemanticsLabel('Belgian Grand Prix'), findsNothing);
    });

    testWidgets('a first-load failure is recoverable and retry works', (
      WidgetTester tester,
    ) async {
      int refreshCalls = 0;
      await pumpHome(
        tester,
        dashboardStream: Stream<HomeDashboardView?>.value(null),
        onManualRefresh: () async => refreshCalls++,
      );
      // Building Home performs no request at all.
      expect(refreshCalls, 0);

      publishSync(
        tester,
        outcomes: <ResourceSyncOutcome>[
          failed('home:2026', ApiFailureKind.networkUnavailable),
        ],
      );
      await tester.pumpAndSettle();

      expect(find.text("Can't load Home"), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(refreshCalls, 1);
    });

    testWidgets('an unresolvable season is reported explicitly', (
      WidgetTester tester,
    ) async {
      await pumpHome(
        tester,
        currentSeason: null,
        dashboardStream: Stream<HomeDashboardView?>.value(null),
      );
      publishSync(tester, seasonContextUnavailable: true);
      await tester.pumpAndSettle();

      expect(find.text('Season not available'), findsOneWidget);
    });

    testWidgets('a valid season-empty Home renders as empty, not loading', (
      WidgetTester tester,
    ) async {
      await pumpHome(
        tester,
        dashboard: homeDashboardFixture(
          withFocus: false,
          withLatestCompleted: false,
          upcoming: const <CalendarEntry>[],
        ),
      );

      expect(find.text('Calendar not available'), findsOneWidget);
      expect(find.byType(GvSkeletonCard), findsNothing);
      expect(find.text('2026 SEASON'), findsOneWidget);
      expect(find.byTooltip('Atlas'), findsOneWidget);
    });
  });

  group('temporal states', () {
    testWidgets('pre-event leads with the next Grand Prix', (
      WidgetTester tester,
    ) async {
      await pumpHome(tester);
      expect(find.text('NEXT  ·  '), findsOneWidget);
      expect(find.bySemanticsLabel('Belgian Grand Prix'), findsWidgets);
      // Visually "Round" above "13"; announced as one phrase.
      expect(find.textContaining('ROUND 13'), findsOneWidget);
    });

    testWidgets('a race weekend leads with the current Grand Prix', (
      WidgetTester tester,
    ) async {
      await pumpHome(
        tester,
        dashboard: homeDashboardFixture(
          focus: homeFocusFixture(status: EventStatus.inProgress),
        ),
      );
      expect(find.bySemanticsLabel('Belgian Grand Prix'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('home-hero-open')),
        findsOneWidget,
      );
    });

    testWidgets('a live session is announced as live', (
      WidgetTester tester,
    ) async {
      await pumpHome(
        tester,
        dashboard: homeDashboardFixture(
          focus: homeFocusFixture(
            status: EventStatus.inProgress,
            sessions: <Session>[
              Session(
                id: 'race',
                type: SessionType.race,
                name: 'Race',
                startTime: DateTime.utc(2026, 7, 18, 11),
                status: SessionStatus.live,
              ),
            ],
          ),
        ),
      );

      expect(find.bySemanticsLabel(RegExp(r'^LIVE, Race')), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(r'Weekend programme.*live now')),
        findsOneWidget,
      );
    });

    testWidgets('post-race leads with the latest Grand Prix', (
      WidgetTester tester,
    ) async {
      await pumpHome(
        tester,
        dashboard: homeDashboardFixture(
          focus: homeFocusFixture(status: EventStatus.completed),
        ),
      );
      expect(find.bySemanticsLabel('Belgian Grand Prix'), findsOneWidget);
    });
  });

  group('hero', () {
    testWidgets('no unverified track diagram or image placeholder is shown', (
      WidgetTester tester,
    ) async {
      await pumpHome(tester);
      expect(find.byType(GvImagePlaceholder), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('home-dynamic-cover')),
          matching: find.byType(GvRemoteImage),
        ),
        findsNothing,
      );
    });

    testWidgets('stays useful without a circuit', (WidgetTester tester) async {
      await pumpHome(
        tester,
        dashboard: homeDashboardFixture(focus: homeFocusFixture(circuit: null)),
      );

      expect(find.bySemanticsLabel('Belgian Grand Prix'), findsWidgets);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('home-dynamic-cover')),
          matching: find.text('Weekend'),
        ),
        findsOneWidget,
      );
      expect(
        renderedText(tester).join(' '),
        isNot(contains('spa-francorchamps')),
      );
    });

    testWidgets('shows concise event dates and keeps the explicit session time', (
      WidgetTester tester,
    ) async {
      await pumpHome(tester);
      final Finder hero = find.byKey(
        const ValueKey<String>('home-dynamic-cover'),
      );
      expect(
        find.descendant(of: hero, matching: find.textContaining('Jul 24–26')),
        findsOneWidget,
      );
      for (final String hidden in [
        'Upcoming',
        'Starts in 5 days',
        'Sprint weekend',
      ]) {
        expect(
          find.descendant(of: hero, matching: find.text(hidden)),
          findsNothing,
        );
      }
      // The explicit localized time is always present too. The default policy is
      // the device clock, pinned to UTC by the harness, and the zone is stated.
      expect(find.textContaining('UTC'), findsWidgets);
      expect(find.textContaining('CEST'), findsNothing);
      expect(
        find.bySemanticsLabel(RegExp(r'Weekend programme.*Practice 1.*UTC')),
        findsOneWidget,
      );
    });

    testWidgets('event mode shows the event zone instead of the device zone', (
      WidgetTester tester,
    ) async {
      await pumpHome(
        tester,
        preferences: AppPreferences.defaults.copyWith(
          timeDisplay: TimeDisplayPreference.event,
        ),
      );

      // Spa-Francorchamps is Europe/Brussels: CEST in July.
      expect(find.textContaining('CEST'), findsWidgets);
    });

    testWidgets('both mode shows the event and device clocks together', (
      WidgetTester tester,
    ) async {
      await pumpHome(
        tester,
        preferences: AppPreferences.defaults.copyWith(
          timeDisplay: TimeDisplayPreference.both,
        ),
      );

      final String rendered = renderedText(tester).join(' ');
      expect(rendered, contains('CEST'));
      expect(rendered, contains('UTC'));
    });

    testWidgets('the time preference causes no synchronization request', (
      WidgetTester tester,
    ) async {
      int refreshes = 0;
      for (final TimeDisplayPreference preference
          in TimeDisplayPreference.values) {
        await pumpHome(
          tester,
          preferences: AppPreferences.defaults.copyWith(
            timeDisplay: preference,
          ),
          onManualRefresh: () async => refreshes++,
        );
      }
      expect(refreshes, 0);
    });
  });

  group('session timing', () {
    testWidgets(
      'a summary session stays unconfirmed until Home has the schedule',
      (WidgetTester tester) async {
        final dashboard = StreamController<HomeDashboardView?>();
        final detail = StreamController<GrandPrixDetailView?>();
        addTearDown(dashboard.close);
        addTearDown(detail.close);
        final HomeFocus summary = homeFocusFixture(
          sessions: [raceSessionBelgian()],
        );
        final FakeRaceWeekendRepository repo = FakeRaceWeekendRepository(
          dashboardStream: dashboard.stream,
          grandPrixStream: (season, round) {
            expect((season, round), (summary.season, summary.round));
            return detail.stream;
          },
        );
        dashboard.add(homeDashboardFixture(focus: summary));
        detail.add(GrandPrixDetailView(grandPrix: summary.grandPrix));
        await pumpApp(
          tester,
          surfaceSize: _tall,
          disableAnimations: true,
          clock: DateTime.utc(2026, 7, 25, 9),
          repository: repo,
        );
        expect(
          find.bySemanticsLabel(RegExp(r'^NEXT SESSION UNCONFIRMED, Race')),
          findsOneWidget,
        );
        expect(find.text('NEXT SESSION UNCONFIRMED  ·  '), findsOneWidget);
        expect(find.text('NEXT  ·  '), findsNothing);
        expect(
          find.bySemanticsLabel(RegExp('^NEXT SESSION UNCONFIRMED, Race')),
          findsOneWidget,
        );

        // The detail and Home streams can emit in either order. An early detail
        // emission must never certify the older summary row as next.
        detail.add(grandPrixDetailFixture(summary.season, summary.round));
        await tester.pumpAndSettle();
        expect(find.text('NEXT SESSION UNCONFIRMED  ·  '), findsOneWidget);
        expect(find.text('NEXT  ·  '), findsNothing);

        dashboard.add(homeDashboardFixture());
        await tester.pumpAndSettle();
        expect(find.text('NEXT SESSION UNCONFIRMED  ·  '), findsNothing);
        expect(find.bySemanticsLabel(RegExp(r'^NEXT, Sprint')), findsOneWidget);
        expect(find.text('NEXT  ·  '), findsOneWidget);
        expect(repo.grandPrixRefreshCount, 0);
      },
    );

    testWidgets('a matching cached one-session schedule confirms next', (
      WidgetTester tester,
    ) async {
      final HomeFocus summary = homeFocusFixture(
        sessions: [raceSessionBelgian()],
      );
      final FakeRaceWeekendRepository repo = FakeRaceWeekendRepository(
        dashboard: homeDashboardFixture(focus: summary),
        grandPrix: (_, _) => GrandPrixDetailView(
          grandPrix: summary.grandPrix,
          freshness: freshness(generatedAt: DateTime.utc(2026, 7, 18)),
        ),
      );
      await pumpApp(
        tester,
        surfaceSize: _tall,
        disableAnimations: true,
        repository: repo,
      );
      expect(find.text('NEXT  ·  '), findsOneWidget);
      expect(find.text('NEXT SESSION UNCONFIRMED  ·  '), findsNothing);
      expect(repo.grandPrixRefreshCount, 0);
    });

    testWidgets('shows the next session and the delivered programme', (
      WidgetTester tester,
    ) async {
      await pumpHome(tester);
      expect(find.text('NEXT  ·  '), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('home-session-focus')),
        findsOne,
      );
      for (final code in ['FP1', 'SQ', 'SPR', 'Q', 'GP']) {
        expect(find.text(code), findsOneWidget);
      }
    });

    testWidgets('a weekend with no sessions says so', (
      WidgetTester tester,
    ) async {
      await pumpHome(
        tester,
        dashboard: homeDashboardFixture(
          focus: homeFocusFixture(sessions: const <Session>[]),
        ),
      );
      expect(
        find.bySemanticsLabel('Session times not available'),
        findsOneWidget,
      );
    });

    testWidgets('a session with no start time shows no time at all', (
      WidgetTester tester,
    ) async {
      await pumpHome(
        tester,
        dashboard: homeDashboardFixture(
          focus: homeFocusFixture(
            sessions: <Session>[
              const Session(
                id: 'race',
                type: SessionType.race,
                name: 'Race',
                status: SessionStatus.scheduled,
              ),
            ],
          ),
        ),
      );

      expect(find.bySemanticsLabel(RegExp(r'WEEKEND, Race')), findsWidgets);
      expect(find.text('NEXT  ·  '), findsNothing);
      expect(
        renderedText(tester).join(' '),
        isNot(contains('00:00')),
        reason: 'a missing time never becomes midnight',
      );
    });
  });

  group('championship leaders', () {
    testWidgets('a single confirmed leader shows name, team and points', (
      WidgetTester tester,
    ) async {
      await pumpHome(tester);

      expect(find.text('DRIVERS'), findsOneWidget);
      expect(find.text('VER'), findsWidgets);
      expect(find.text('241'), findsWidgets);
    });

    testWidgets('tied leaders are named as tied, never one winner', (
      WidgetTester tester,
    ) async {
      await pumpHome(
        tester,
        dashboard: homeDashboardFixture(
          driverLeaders: <DriverStandingEntry>[
            driverStandingEntry(
              driverId: 'max-verstappen',
              driverName: 'Max Verstappen',
              order: 0,
              position: 1,
              points: 241,
            ),
            driverStandingEntry(
              driverId: 'lando-norris',
              driverName: 'Lando Norris',
              order: 1,
              position: 1,
              points: 241,
            ),
          ],
        ),
      );

      expect(find.text('VER'), findsOneWidget);
      expect(find.text('NOR'), findsOneWidget);
      expect(find.text('241'), findsNWidgets(2));
    });

    testWidgets('an unavailable table keeps the standings action', (
      WidgetTester tester,
    ) async {
      await pumpHome(
        tester,
        dashboard: homeDashboardFixture(
          driverLeaders: const <DriverStandingEntry>[],
        ),
        syncMetadata: unmaterialized(<String>{'standings:drivers:2026'}),
      );

      expect(find.text('Leader unavailable'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('home-driver-table')),
        findsOneWidget,
      );
    });

    testWidgets('a materialized table with no leader yet says so, and is not '
        'reported as missing information', (WidgetTester tester) async {
      await pumpHome(
        tester,
        dashboard: homeDashboardFixture(
          driverLeaders: const <DriverStandingEntry>[],
        ),
      );

      expect(find.text('No leader yet'), findsOneWidget);
      expect(find.text('Leader unavailable'), findsNothing);
      expect(find.text('Some information is unavailable'), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('home-driver-table')),
        findsOneWidget,
      );
    });

    testWidgets('an unresolved identity never leaks an identifier', (
      WidgetTester tester,
    ) async {
      await pumpHome(
        tester,
        dashboard: homeDashboardFixture(
          driverLeaders: <DriverStandingEntry>[
            driverStandingEntry(
              driverId: 'max-verstappen',
              order: 0,
              position: 1,
              points: 241,
            ),
          ],
        ),
      );

      expect(
        find.byKey(const ValueKey<String>('home-standing-max-verstappen')),
        findsOneWidget,
      );
      final String all = renderedText(tester).join(' ');
      expect(all, isNot(contains('max-verstappen')));
      expect(all, isNot(contains('Max-Verstappen')));
    });

    testWidgets('fractional points keep their locale separator', (
      WidgetTester tester,
    ) async {
      await pumpHome(
        tester,
        locale: const Locale('es'),
        dashboard: homeDashboardFixture(
          driverLeaders: <DriverStandingEntry>[
            driverStandingEntry(
              driverId: 'max-verstappen',
              driverName: 'Max Verstappen',
              order: 0,
              position: 1,
              points: 241.5,
            ),
          ],
        ),
      );
      expect(find.text('241,5'), findsWidgets);
    });

    testWidgets('a confirmed zero renders as zero', (
      WidgetTester tester,
    ) async {
      await pumpHome(
        tester,
        dashboard: homeDashboardFixture(
          driverLeaders: <DriverStandingEntry>[
            driverStandingEntry(
              driverId: 'rookie',
              driverName: 'Rookie Driver',
              order: 0,
              position: 1,
              points: 0,
            ),
          ],
        ),
      );
      expect(find.text('0'), findsWidgets);
    });

    testWidgets('the two championships render independently', (
      WidgetTester tester,
    ) async {
      await pumpHome(
        tester,
        dashboard: homeDashboardFixture(
          driverLeaders: const <DriverStandingEntry>[],
        ),
      );
      expect(find.text('No leader yet'), findsOneWidget);
      expect(find.text('CONSTRUCTORS'), findsOneWidget);
      expect(find.textContaining('McLaren'), findsWidgets);
    });
  });

  group('latest completed Grand Prix', () {
    testWidgets('renders without a cached result', (WidgetTester tester) async {
      await pumpHome(tester);
      expect(find.text('Last race'), findsOneWidget);
      expect(find.text('Italian Grand Prix'), findsWidgets);
      // The event has a classified result Home has not loaded: the card says
      // one exists rather than calling it unavailable.
      expect(find.text('Results not available yet'), findsOneWidget);
      expect(find.text('Result unavailable'), findsNothing);
    });

    testWidgets(
      'an event with no classified result and nothing cached says so',
      (WidgetTester tester) async {
        await pumpHome(
          tester,
          dashboard: homeDashboardFixture(
            latestCompleted: calendarEntry(
              round: 12,
              name: 'Italian Grand Prix',
              startDate: '2026-07-10',
              endDate: '2026-07-12',
              status: EventStatus.completed,
            ),
          ),
        );
        expect(
          find.text('Results will appear once the session is complete.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'an unknown-status event with a result is labelled by its result, not as completed',
      (WidgetTester tester) async {
        await pumpHome(
          tester,
          dashboard: homeDashboardFixture(
            latestCompleted: calendarEntry(
              round: 16,
              name: 'Azerbaijan Grand Prix',
              status: EventStatus.unknown,
              hasResults: true,
            ),
          ),
        );
        expect(find.text('Last race'), findsOneWidget);
        expect(find.text('Status unknown'), findsNothing);
        expect(find.text('Completed'), findsNothing);
        expect(find.text('Results not available yet'), findsOneWidget);
      },
    );

    testWidgets('safe race-result enrichment names the winner', (
      WidgetTester tester,
    ) async {
      await pumpHome(
        tester,
        dashboard: homeDashboardFixture(
          latestRaceResult: raceResultFixture(
            sessionType: SessionType.race,
            round: 12,
            entries: const <RaceResultEntry>[
              RaceResultEntry(
                driverId: 'lando-norris',
                constructorId: 'mclaren',
                driverName: 'Lando Norris',
                position: 2,
                status: FinishStatus.finished,
              ),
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

      final Finder latest = find.byType(RaceTicker);
      expect(
        find.bySemanticsLabel(RegExp(r'Position 1, Max Verstappen')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: latest, matching: find.text('Max Verstappen')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: latest, matching: find.text('RED BULL RACING')),
        findsOneWidget,
      );
      expect(find.textContaining('FINAL'), findsWidgets);
    });

    testWidgets('an unresolved winner shows localized copy, not an id', (
      WidgetTester tester,
    ) async {
      await pumpHome(
        tester,
        dashboard: homeDashboardFixture(
          latestRaceResult: raceResultFixture(
            sessionType: SessionType.race,
            round: 12,
            entries: const <RaceResultEntry>[
              RaceResultEntry(
                driverId: 'unresolved-test-driver',
                constructorId: 'red-bull',
                position: 1,
                status: FinishStatus.finished,
              ),
            ],
          ),
        ),
      );

      expect(find.text('Winner unavailable'), findsOneWidget);
      expect(
        renderedText(tester).join(' '),
        isNot(contains('unresolved-test-driver')),
      );
    });

    testWidgets('a sprint classification never names the race winner', (
      WidgetTester tester,
    ) async {
      await pumpHome(
        tester,
        dashboard: homeDashboardFixture(
          latestRaceResult: raceResultFixture(
            sessionType: SessionType.sprint,
            round: 12,
            entries: const <RaceResultEntry>[
              RaceResultEntry(
                driverId: 'oscar-piastri',
                constructorId: 'mclaren',
                driverName: 'Oscar Piastri',
                position: 1,
                status: FinishStatus.finished,
              ),
            ],
          ),
        ),
      );

      expect(find.text('Winner'), findsNothing);
      expect(find.text('Oscar Piastri'), findsNothing);
      expect(find.text('Italian Grand Prix'), findsWidgets);
    });
  });

  group('upcoming events', () {
    testWidgets('renders chronologically and excludes the featured event', (
      WidgetTester tester,
    ) async {
      await pumpHome(tester);

      expect(find.text('Upcoming events'), findsOneWidget);
      final double hungarian = tester
          .getTopLeft(find.text('Hungarian Grand Prix'))
          .dy;
      final double dutch = tester.getTopLeft(find.text('Dutch Grand Prix')).dy;
      expect(hungarian, lessThan(dutch));
      // The Belgian GP is the hero; it never appears twice.
      expect(
        find.byKey(const ValueKey<String>('home-upcoming-2026-13')),
        findsNothing,
      );
    });

    testWidgets(
      'HM-01: under Next Grand Prix an answered empty calendar omits the section',
      (WidgetTester tester) async {
        await pumpHome(
          tester,
          dashboard: homeDashboardFixture(upcoming: const <CalendarEntry>[]),
        );
        expect(find.text('NEXT  ·  '), findsOneWidget);
        expect(find.text('Upcoming events'), findsNothing);
        expect(find.text('No upcoming events'), findsNothing);
        expect(find.bySemanticsLabel('Belgian Grand Prix'), findsWidgets);
        expect(
          find.byType(GvPrimerNotice),
          findsNothing,
          reason: 'an available calendar with nothing left is not a data gap',
        );
      },
    );

    testWidgets('outside pre-event, no upcoming events is one concise line', (
      WidgetTester tester,
    ) async {
      await pumpHome(
        tester,
        dashboard: homeDashboardFixture(
          focus: homeFocusFixture(status: EventStatus.completed),
          upcoming: const <CalendarEntry>[],
        ),
      );
      expect(find.bySemanticsLabel('Belgian Grand Prix'), findsOneWidget);
      expect(find.text('Upcoming events'), findsOneWidget);
      expect(find.text('No upcoming events'), findsOneWidget);
      expect(find.text('View Season Atlas'), findsOneWidget);
      expect(find.byType(GvPrimerNotice), findsNothing);
    });
  });

  group('freshness and partial data', () {
    testWidgets('a bootstrap-only Home shows no updated time', (
      WidgetTester tester,
    ) async {
      await pumpHome(tester, syncMetadata: (String key) => null);
      expect(
        find.textContaining('Last successful check'),
        findsNothing,
        reason: 'no fabricated timestamp is published',
      );
    });

    testWidgets('a directly-synced Home shows no updated time', (
      WidgetTester tester,
    ) async {
      await pumpHome(tester);
      expect(find.textContaining('Last successful check'), findsNothing);
    });

    testWidgets('a stale section produces one safe aggregate notice', (
      WidgetTester tester,
    ) async {
      await pumpHome(
        tester,
        syncMetadata: (String key) => syncedMetadata(
          key,
          staleAfter: key == 'standings:drivers:2026'
              ? DateTime.utc(2026, 7, 18, 11)
              : null,
        ),
      );

      expect(find.text('Some information may be outdated'), findsOneWidget);
      expect(find.bySemanticsLabel('Belgian Grand Prix'), findsWidgets);
    });

    testWidgets('a genuinely unavailable module shows one concise notice', (
      WidgetTester tester,
    ) async {
      await pumpHome(
        tester,
        dashboard: homeDashboardFixture(
          driverLeaders: const <DriverStandingEntry>[],
        ),
        syncMetadata: unmaterialized(<String>{'standings:drivers:2026'}),
      );
      expect(find.text('Some information is unavailable'), findsOneWidget);
      expect(find.byType(HorizonDataNotice), findsOneWidget);
      expect(
        tester.widget<HorizonDataNotice>(find.byType(HorizonDataNotice)).icon,
        Icons.help_outline,
        reason: 'VS-4 / O-2: the help icon marks incomplete information',
      );
    });

    testWidgets('the season finale is never reported as missing information', (
      WidgetTester tester,
    ) async {
      await pumpHome(
        tester,
        dashboard: homeDashboardFixture(
          focus: homeFocusFixture(status: EventStatus.completed),
          upcoming: const <CalendarEntry>[],
        ),
      );

      expect(find.text('No upcoming events'), findsOneWidget);
      expect(find.text('Upcoming events unavailable'), findsNothing);
      expect(
        find.text('Some information is unavailable'),
        findsNothing,
        reason: 'a complete empty answer is not missing information',
      );
      expect(find.byType(GvPrimerNotice), findsNothing);
    });

    // While the materialization records are still being read, neither "nothing
    // here" nor "unavailable" is known, so Home asserts neither.
    group('unresolved materialization', () {
      /// Holds every metadata record unresolved until [emit] is called.
      ({
        Stream<ResourceSyncState?> Function(String key) streams,
        void Function(ResourceSyncState? Function(String key) value) emit,
      })
      pending() {
        final Map<String, StreamController<ResourceSyncState?>> controllers =
            <String, StreamController<ResourceSyncState?>>{};
        return (
          streams: (String key) => controllers
              .putIfAbsent(key, StreamController<ResourceSyncState?>.broadcast)
              .stream,
          emit: (ResourceSyncState? Function(String key) value) {
            for (final MapEntry<String, StreamController<ResourceSyncState?>> e
                in controllers.entries) {
              e.value.add(value(e.key));
            }
          },
        );
      }

      testWidgets('an empty upcoming module asserts nothing while its record '
          'is being read', (WidgetTester tester) async {
        await pumpHome(
          tester,
          dashboard: homeDashboardFixture(upcoming: const <CalendarEntry>[]),
          syncMetadataStream: pending().streams,
        );

        expect(
          find.byKey(const ValueKey<String>('home-upcoming-resolving')),
          findsOneWidget,
        );
        expect(find.text('No upcoming events'), findsNothing);
        expect(find.text('Upcoming events unavailable'), findsNothing);
        expect(find.text('Some information is unavailable'), findsNothing);
        expect(find.byType(GvPrimerNotice), findsNothing);
      });

      testWidgets('neither leader asserts anything while its table is being '
          'read', (WidgetTester tester) async {
        await pumpHome(
          tester,
          dashboard: homeDashboardFixture(
            driverLeaders: const <DriverStandingEntry>[],
            constructorLeaders: const <ConstructorStandingEntry>[],
          ),
          syncMetadataStream: pending().streams,
        );

        expect(
          find.byKey(const ValueKey<String>('home-driver-table')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('home-constructor-table')),
          findsOneWidget,
        );
        expect(find.text('No leader yet'), findsNothing);
        expect(find.text('Leader unavailable'), findsNothing);
        expect(find.text('Some information is unavailable'), findsNothing);
      });

      testWidgets('stored content stays visible, without a freshness claim', (
        WidgetTester tester,
      ) async {
        await pumpHome(tester, syncMetadataStream: pending().streams);

        expect(find.bySemanticsLabel('Belgian Grand Prix'), findsWidgets);
        expect(
          find.text('VER'),
          findsWidgets,
          reason: 'a stored leader keeps rendering while its record is read',
        );
        expect(find.text('Italian Grand Prix'), findsWidgets);
        expect(
          find.textContaining('Last successful check'),
          findsNothing,
          reason: 'no update time is claimed from an unread record',
        );
        expect(find.text('Some information may be outdated'), findsNothing);
        expect(find.byType(GvPrimerNotice), findsNothing);
      });

      testWidgets('resolving settles into the valid empty result', (
        WidgetTester tester,
      ) async {
        final ({
          Stream<ResourceSyncState?> Function(String key) streams,
          void Function(ResourceSyncState? Function(String key) value) emit,
        })
        records = pending();
        await pumpHome(
          tester,
          dashboard: homeDashboardFixture(
            focus: homeFocusFixture(status: EventStatus.completed),
            upcoming: const <CalendarEntry>[],
          ),
          syncMetadataStream: records.streams,
        );
        expect(find.text('No upcoming events'), findsNothing);

        records.emit((String key) => syncedMetadata(key));
        await tester.pumpAndSettle();

        expect(find.text('No upcoming events'), findsOneWidget);
        expect(find.text('Upcoming events unavailable'), findsNothing);
        expect(find.byType(GvPrimerNotice), findsNothing);
      });

      testWidgets('resolving settles into unavailable', (
        WidgetTester tester,
      ) async {
        final ({
          Stream<ResourceSyncState?> Function(String key) streams,
          void Function(ResourceSyncState? Function(String key) value) emit,
        })
        records = pending();
        await pumpHome(
          tester,
          dashboard: homeDashboardFixture(upcoming: const <CalendarEntry>[]),
          syncMetadataStream: records.streams,
        );
        expect(find.text('Upcoming events unavailable'), findsNothing);
        expect(find.byType(GvPrimerNotice), findsNothing);

        records.emit(unmaterialized(<String>{'calendar:2026'}));
        await tester.pumpAndSettle();

        expect(find.text('Upcoming events unavailable'), findsOneWidget);
        expect(find.text('Some information is unavailable'), findsOneWidget);
      });

      testWidgets('resolving settles into available content', (
        WidgetTester tester,
      ) async {
        final ({
          Stream<ResourceSyncState?> Function(String key) streams,
          void Function(ResourceSyncState? Function(String key) value) emit,
        })
        records = pending();
        int refreshes = 0;
        await pumpHome(
          tester,
          syncMetadataStream: records.streams,
          onManualRefresh: () async => refreshes++,
        );
        expect(find.text('Dutch Grand Prix'), findsWidgets);

        records.emit((String key) => syncedMetadata(key));
        await tester.pumpAndSettle();

        expect(find.text('Dutch Grand Prix'), findsWidgets);
        expect(
          refreshes,
          0,
          reason: 'resolving metadata triggers no refresh of any kind',
        );
      });
    });

    testWidgets('an unmaterialized calendar reports upcoming as unavailable', (
      WidgetTester tester,
    ) async {
      await pumpHome(
        tester,
        dashboard: homeDashboardFixture(upcoming: const <CalendarEntry>[]),
        syncMetadata: unmaterialized(<String>{'calendar:2026'}),
      );

      expect(find.text('Upcoming events unavailable'), findsOneWidget);
      expect(find.text('Some information is unavailable'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Belgian Grand Prix'),
        findsWidgets,
        reason: 'the rest of the dashboard still renders',
      );
    });
  });

  group('manual refresh', () {
    testWidgets('the app bar has no manual refresh action', (
      WidgetTester tester,
    ) async {
      int calls = 0;
      await pumpHome(tester, onManualRefresh: () async => calls++);
      expect(calls, 0, reason: 'building Home produces no request');
      expect(find.byKey(const ValueKey<String>('home-refresh')), findsNothing);
      expect(find.byIcon(Icons.refresh), findsNothing);
    });

    testWidgets('pull-to-refresh runs the core refresh once', (
      WidgetTester tester,
    ) async {
      int calls = 0;
      await pumpHome(
        tester,
        surfaceSize: _phone,
        onManualRefresh: () async => calls++,
      );
      expect(calls, 0);

      await tester.fling(find.byType(HomeScreen), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
      expect(calls, 1);
    });

    testWidgets('cached cards stay visible during a refresh', (
      WidgetTester tester,
    ) async {
      final Completer<void> pending = Completer<void>();
      await pumpHome(tester, onManualRefresh: () => pending.future);

      await tester.fling(find.byType(HomeScreen), const Offset(0, 400), 1000);
      await tester.pump();

      expect(find.bySemanticsLabel('Belgian Grand Prix'), findsWidgets);
      expect(find.text('VER'), findsWidgets);
      pending.complete();
      await tester.pumpAndSettle();
    });
  });

  group('environment', () {
    testWidgets('the mock-data banner appears only in fixture mode', (
      WidgetTester tester,
    ) async {
      await pumpHome(tester, mockData: true);
      expect(find.byType(MockDataBanner), findsOneWidget);
    });

    testWidgets('remote mode shows no Sample data banner', (
      WidgetTester tester,
    ) async {
      await pumpHome(tester);
      expect(find.byType(MockDataBanner), findsNothing);
      expect(find.textContaining('Sample data'), findsNothing);
    });
  });

  group('localization', () {
    testWidgets('Spanish renders the dashboard copy', (
      WidgetTester tester,
    ) async {
      await pumpHome(tester, locale: const Locale('es'));

      expect(find.textContaining('ROUND 13'), findsOneWidget);
      expect(find.text('PILOTOS'), findsOneWidget);
      expect(find.text('CONSTRUCTORES'), findsOneWidget);
      expect(find.text('Próximos eventos'), findsOneWidget);
      expect(find.textContaining('TEMPORADA 2026'), findsOneWidget);
      // Proper names are never translated.
      expect(find.bySemanticsLabel('Belgian Grand Prix'), findsWidgets);
    });

    testWidgets('long Spanish copy stays within the layout', (
      WidgetTester tester,
    ) async {
      await pumpHome(tester, locale: const Locale('es'), surfaceSize: _phone);
      expect(tester.takeException(), isNull);
    });
  });

  group('accessibility and responsiveness', () {
    testWidgets('the event name is a semantic heading', (
      WidgetTester tester,
    ) async {
      await pumpHome(tester);
      final Iterable<Semantics> headings = tester
          .widgetList<Semantics>(find.byType(Semantics))
          .where((Semantics s) => s.properties.header ?? false);
      expect(headings, isNotEmpty);
    });

    testWidgets('the session block announces name, time and status', (
      WidgetTester tester,
    ) async {
      await pumpHome(tester);
      expect(
        semanticLabels(tester).any(
          (String l) =>
              l.contains('Weekend programme') &&
              l.contains('Practice 1') &&
              l.contains('UTC') &&
              l.contains('next'),
        ),
        isTrue,
      );
    });

    testWidgets('a driver row announces rank, identity and points', (
      WidgetTester tester,
    ) async {
      await pumpHome(tester);
      expect(find.text('DRIVERS'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'1, VER, PTS 241')), findsOneWidget);
    });

    testWidgets('interactive targets are at least 48 logical pixels', (
      WidgetTester tester,
    ) async {
      await pumpHome(tester);
      final Finder cover = find.byKey(
        const ValueKey<String>('home-dynamic-cover'),
      );
      final Finder controls = find
          .descendant(of: cover, matching: find.byType(IconButton))
          .hitTestable();
      expect(controls, findsNWidgets(2));
      for (final Element element in controls.evaluate()) {
        expect(
          tester.getSize(find.byWidget(element.widget)),
          isA<Size>().having(
            (size) => size.shortestSide,
            'touch extent',
            greaterThanOrEqualTo(44),
          ),
        );
      }
      final Finder targets = find.descendant(
        of: find.byType(HomeScreen),
        matching: find.byType(GvPrimerFocusTarget),
      );
      expect(targets, findsWidgets);
      for (final Element element in targets.evaluate()) {
        final Size size = tester.getSize(find.byWidget(element.widget));
        expect(size.height, greaterThanOrEqualTo(48), reason: '$size');
        expect(size.width, greaterThanOrEqualTo(48), reason: '$size');
      }
    });

    testWidgets('the dashboard survives 200% text on a narrow phone', (
      WidgetTester tester,
    ) async {
      await pumpHome(tester, surfaceSize: _narrow, textScale: 2.0);
      await tester.drag(
        find.byType(CustomScrollView).first,
        const Offset(0, -180),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.bySemanticsLabel('Belgian Grand Prix'), findsWidgets);
    });

    testWidgets('there is exactly one primary vertical scrollable', (
      WidgetTester tester,
    ) async {
      await pumpHome(tester, surfaceSize: _phone);
      final Finder scrollables = find.descendant(
        of: find.byType(HomeScreen),
        matching: find.byType(Scrollable),
      );
      expect(scrollables, findsOneWidget);
    });
  });

  group('no technical values reach the screen', () {
    testWidgets('no identifier, humanised identifier or marker is shown', (
      WidgetTester tester,
    ) async {
      await pumpHome(tester);
      final String all =
          '${renderedText(tester).join(' ')} ${semanticLabels(tester).join(' ')}';

      for (final String forbidden in <String>[
        _unresolvedMarker,
        'spa-francorchamps',
        'max-verstappen',
        'red-bull',
        '2026-belgian-grand-prix',
        'Spa Francorchamps',
        'Belgian Grand Prix 2026',
      ]) {
        expect(all, isNot(contains(forbidden)), reason: forbidden);
      }
    });

    testWidgets('no placeholder-catalogue copy is shown', (
      WidgetTester tester,
    ) async {
      await pumpHome(tester);
      final String all = renderedText(tester).join(' ');
      expect(all, isNot(contains('More coming soon')));
      expect(all, isNot(contains('Preview layout')));
      expect(all, isNot(contains('Profile placeholder')));
    });
  });
}
