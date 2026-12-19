import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/core/api/errors/api_failure.dart';
import 'package:gridview/core/preferences/preference_values.dart';
import 'package:gridview/core/theme/red_horizon/data_state.dart';
import 'package:gridview/features/calendar/presentation/atlas/season_atlas.dart';
import 'package:gridview/features/shared/domain/entities/calendar_entry.dart';
import 'package:gridview/features/sync/application/sync_providers.dart';
import 'package:gridview/features/sync/domain/app_sync_state.dart';
import 'package:gridview/features/sync/domain/sync_plan.dart';

import '../support/domain_fixtures.dart';
import '../support/fake_repository.dart';
import '../support/router_harness.dart';

/// Before the clock the harness pins (2026-07-18 12:10Z): a stale resource.
final DateTime _past = DateTime.utc(2026, 7, 18, 11);

Future<void> _pump(
  WidgetTester tester, {
  Size surfaceSize = const Size(400, 1600),
  Locale locale = const Locale('en'),
  double textScale = 1,
  AppThemePreference theme = AppThemePreference.dark,
  bool stale = false,
  List<CalendarEntry> Function(int season)? calendar,
}) => pumpApp(
  tester,
  initialLocation: '/calendar',
  surfaceSize: surfaceSize,
  locale: locale,
  textScale: textScale,
  disableAnimations: true,
  preferences: AppPreferences.defaults.copyWith(theme: theme),
  syncMetadata: (String key) =>
      syncedMetadata(key, staleAfter: stale ? _past : null),
  repository: FakeRaceWeekendRepository(
    home: homeViewFixture(),
    calendar: calendar ?? (int season) => calendarFixture(season: season),
    grandPrix: (int season, int round) => grandPrixDetailFixture(season, round),
  ),
);

Future<void> _failCalendarRefresh(WidgetTester tester) async {
  containerOf(tester)
      .read(appSyncStateProvider.notifier)
      .publish(
        const AppSyncCompleted(
          trigger: SyncTrigger.manual,
          outcomes: <ResourceSyncOutcome>[
            ResourceSyncOutcome(
              resourceKey: 'calendar:2026',
              kind: ResourceSyncOutcomeKind.failed,
              failure: ApiFailureKind.networkUnavailable,
            ),
          ],
        ),
      );
  await tester.pumpAndSettle();
}

List<HorizonDataNotice> _notices(WidgetTester tester) => tester
    .widgetList<HorizonDataNotice>(find.byType(HorizonDataNotice))
    .toList();

void main() {
  group('notices (N-1, N-2, VS-4)', () {
    testWidgets('failure + stale of the calendar resource is one combined '
        'notice', (WidgetTester tester) async {
      await _pump(tester, stale: true);
      await _failCalendarRefresh(tester);

      final List<HorizonDataNotice> notices = _notices(tester);
      expect(notices, hasLength(1));
      expect(notices.single.icon, Icons.cloud_off_outlined);
      expect(
        notices.single.message,
        "Couldn't refresh. Saved data may be out of date.",
      );
      expect(find.byType(SeasonAtlas), findsOneWidget);
    });

    testWidgets('the combined wording is the approved Spanish text', (
      WidgetTester tester,
    ) async {
      await _pump(tester, stale: true, locale: const Locale('es'));
      await _failCalendarRefresh(tester);
      expect(
        _notices(tester).single.message,
        'No se pudo actualizar. Los datos guardados pueden estar '
        'desactualizados.',
      );
    });

    testWidgets('failure alone keeps the existing alert notice', (
      WidgetTester tester,
    ) async {
      await _pump(tester);
      await _failCalendarRefresh(tester);
      final List<HorizonDataNotice> notices = _notices(tester);
      expect(notices, hasLength(1));
      expect(notices.single.icon, Icons.cloud_off_outlined);
      expect(notices.single.message, "Couldn't refresh — showing saved data.");
    });

    testWidgets('stale alone keeps the existing clock notice', (
      WidgetTester tester,
    ) async {
      await _pump(tester, stale: true);
      final List<HorizonDataNotice> notices = _notices(tester);
      expect(notices, hasLength(1));
      expect(notices.single.icon, Icons.schedule);
      expect(
        notices.single.message,
        'This data may be out of date — showing the last saved version.',
      );
    });

    testWidgets('fresh and successful: no notice at all', (
      WidgetTester tester,
    ) async {
      await _pump(tester);
      expect(find.byType(HorizonDataNotice), findsNothing);
    });
  });
}
