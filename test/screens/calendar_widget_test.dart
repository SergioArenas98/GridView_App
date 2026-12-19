import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/core/api/errors/api_failure.dart';
import 'package:gridview/core/theme/red_horizon/data_state.dart';
import 'package:gridview/features/calendar/presentation/atlas/season_atlas.dart';
import 'package:gridview/features/shared/domain/entities/calendar_entry.dart';
import 'package:gridview/features/shared/domain/refresh_result.dart';
import 'package:gridview/features/sync/application/sync_providers.dart';
import 'package:gridview/features/sync/domain/app_sync_state.dart';
import 'package:gridview/features/sync/domain/sync_plan.dart';

import '../support/domain_fixtures.dart';
import '../support/fake_repository.dart';
import '../support/router_harness.dart';

/// Publishes a finished application run whose calendar outcome is [kind].
void _publishCalendarOutcome(
  WidgetTester tester, {
  ApiFailureKind? failure,
  int season = 2026,
}) {
  containerOf(tester)
      .read(appSyncStateProvider.notifier)
      .publish(
        AppSyncCompleted(
          trigger: SyncTrigger.manual,
          outcomes: <ResourceSyncOutcome>[
            ResourceSyncOutcome(
              resourceKey: 'calendar:$season',
              kind: failure == null
                  ? ResourceSyncOutcomeKind.applied
                  : ResourceSyncOutcomeKind.failed,
              failure: failure,
            ),
          ],
        ),
      );
}

void main() {
  group('Calendar states', () {
    testWidgets('shows a skeleton while nothing is cached yet', (
      WidgetTester tester,
    ) async {
      final FakeRaceWeekendRepository repo = FakeRaceWeekendRepository(
        home: homeViewFixture(),
        calendarStream: (int season) =>
            const Stream<List<CalendarEntry>>.empty(),
      );
      await pumpApp(
        tester,
        initialLocation: '/calendar',
        repository: repo,
        disableAnimations: true,
      );

      expect(find.byType(HorizonSkeleton), findsOneWidget);
      expect(find.byType(SeasonAtlas), findsNothing);
    });

    testWidgets('a valid empty calendar is a real empty state, not a loader', (
      WidgetTester tester,
    ) async {
      final FakeRaceWeekendRepository repo = FakeRaceWeekendRepository(
        home: homeViewFixture(),
        calendar: (int season) => const <CalendarEntry>[],
      );
      await pumpApp(tester, initialLocation: '/calendar', repository: repo);

      expect(find.text('No races scheduled yet'), findsOneWidget);
      expect(find.byType(HorizonSkeleton), findsNothing);
      // No first-load error block (Primer V2: an alert empty state).
      expect(find.text("Can't load the calendar"), findsNothing);
    });

    testWidgets('a first-load failure offers a retry that refreshes', (
      WidgetTester tester,
    ) async {
      int refreshes = 0;
      final FakeRaceWeekendRepository repo = FakeRaceWeekendRepository(
        home: homeViewFixture(),
        calendar: (int season) => const <CalendarEntry>[],
        onRefreshCalendar: (int season) async {
          refreshes++;
          return const RefreshSuccess();
        },
      );
      await pumpApp(
        tester,
        initialLocation: '/calendar',
        repository: repo,
        // Nothing has ever synchronised successfully.
        syncMetadata: (String key) => null,
        disableAnimations: true,
      );
      _publishCalendarOutcome(
        tester,
        failure: ApiFailureKind.networkUnavailable,
      );
      await tester.pumpAndSettle();

      expect(find.text("Can't load the calendar"), findsOneWidget);
      expect(find.text('You appear to be offline.'), findsOneWidget);

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(refreshes, greaterThan(0));
    });

    testWidgets('an unresolvable season is a controlled recoverable state', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/calendar',
        currentSeason: null,
        syncMetadata: (String key) => null,
        disableAnimations: true,
      );
      containerOf(tester)
          .read(appSyncStateProvider.notifier)
          .publish(
            const AppSyncSeasonContextUnavailable(
              trigger: SyncTrigger.startup,
              outcomes: <ResourceSyncOutcome>[],
            ),
          );
      await tester.pumpAndSettle();

      expect(find.text('Season not available yet'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });
  });

  testWidgets('an unrelated resource failure leaves Atlas ready', (
    tester,
  ) async {
    await pumpApp(
      tester,
      initialLocation: '/calendar',
      disableAnimations: true,
    );
    containerOf(tester)
        .read(appSyncStateProvider.notifier)
        .publish(
          const AppSyncCompleted(
            trigger: SyncTrigger.manual,
            outcomes: [
              ResourceSyncOutcome(
                resourceKey: 'home:2026',
                kind: ResourceSyncOutcomeKind.failed,
                failure: ApiFailureKind.networkUnavailable,
              ),
            ],
          ),
        );
    await tester.pumpAndSettle();
    expect(find.byType(SeasonAtlas), findsOneWidget);
    expect(find.byType(HorizonDataNotice), findsNothing);
  });
}
