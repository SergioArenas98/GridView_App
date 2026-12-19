import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/core/theme/red_horizon/data_state.dart';
import 'package:gridview/features/calendar/presentation/atlas/panel/grand_prix_panel.dart';
import 'package:gridview/features/calendar/presentation/atlas/season_atlas.dart';
import 'package:gridview/features/calendar/presentation/calendar_screen.dart';
import 'package:gridview/features/calendar/presentation/grand_prix_detail_screen.dart';
import 'package:gridview/features/shared/domain/entities/enums.dart';
import 'package:gridview/features/shared/domain/entities/home_dashboard.dart';
import 'package:gridview/features/shared/domain/entities/resource_key.dart';
import 'package:gridview/features/shared/domain/entities/session.dart';

import '../support/domain_fixtures.dart';
import '../support/fake_repository.dart';
import '../support/router_harness.dart';

const viewport = Size(411, 914);

void main() {
  testWidgets(
    'Atlas keeps a sparse calendar and shares round selection across views and Back',
    (tester) async {
      final repository = FakeRaceWeekendRepository(
        calendar: (_) => [
          calendarEntry(
            round: 2,
            name: 'Miami Grand Prix',
            circuitId: 'miami',
            startDate: '2026-04-30',
            endDate: '2026-05-02',
          ),
          calendarEntry(
            round: 9,
            name: 'Unmapped Grand Prix',
            circuitId: 'unmapped-venue',
            status: EventStatus.unknown,
          ),
          calendarEntry(
            round: 11,
            name: 'Monaco Grand Prix',
            circuitId: 'monaco',
            sessions: [
              Session(
                id: 'monaco-race',
                type: SessionType.race,
                status: SessionStatus.scheduled,
                startTime: DateTime.utc(2026, 6, 7, 13),
              ),
            ],
          ),
        ],
        grandPrix: grandPrixDetailFixture,
      );
      final router = await pumpApp(
        tester,
        initialLocation: '/calendar',
        surfaceSize: viewport,
        disableAnimations: true,
        repository: repository,
        clock: DateTime.utc(2026, 4, 25),
      );

      await tester.tap(
        find.byKey(const ValueKey(('atlas-view', AtlasView.calendar))),
      );
      await tester.pumpAndSettle();
      expect(find.text('DATES UNAVAILABLE'), findsOneWidget);
      expect(find.byKey(const ValueKey(('atlas-dated', 2))), findsOneWidget);
      expect(find.byKey(const ValueKey(('atlas-undated', 11))), findsNothing);
      expect(find.byKey(const ValueKey(('atlas-dated', 11))), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey(('atlas-undated', 9))));
      await tester.pumpAndSettle();
      expect(find.text('UNMAPPED'), findsOneWidget);
      await tapNav(tester, 'Standings');
      await tapNav(tester, 'Atlas');
      expect(find.text('UNMAPPED'), findsOneWidget);
      expect(find.text('DATES UNAVAILABLE'), findsOneWidget);
      expect(repository.grandPrixRefreshCount, 0);
      expect(repository.resultsRefreshCount, 0);

      await tester.tap(
        find.byKey(const ValueKey(('atlas-view', AtlasView.atlas))),
      );
      await tester.pumpAndSettle();
      expect(find.text('Venue location unavailable'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey(('atlas-view', AtlasView.calendar))),
      );
      await tester.pumpAndSettle();

      await tester.tapAt(
        tester.getTopLeft(find.byType(GrandPrixPanel)) + const Offset(95, 55),
      );
      await tester.pumpAndSettle();
      final detail = tester.widget<GrandPrixDetailScreen>(
        find.byType(GrandPrixDetailScreen),
      );
      expect((detail.season, detail.round), (2026, 9));
      router.pop();
      await tester.pumpAndSettle();
      expect(shellLocation(router), '/calendar');
      expect(find.byType(CalendarScreen), findsOneWidget);
      expect(find.text('UNMAPPED'), findsOneWidget);
      expect(find.text('DATES UNAVAILABLE'), findsOneWidget);
    },
  );

  testWidgets(
    'Home Race Strip selects the event in the existing Calendar branch',
    (tester) async {
      final event = calendarEntry(
        round: 13,
        name: 'Monaco Grand Prix',
        circuitId: 'monaco',
      );
      final router = await pumpApp(
        tester,
        surfaceSize: const Size(411, 1200),
        disableAnimations: true,
        repository: FakeRaceWeekendRepository(
          dashboard: HomeDashboardView(
            seasonYear: 2026,
            focus: homeFocusFixture(),
            calendar: [event],
          ),
          calendar: (_) => [event],
        ),
      );
      final round = find.byKey(const ValueKey('home-race-round-13'));
      await tester.ensureVisible(round);
      await tester.pumpAndSettle();
      await tester.tap(round);
      await tester.pumpAndSettle();
      expect(shellLocation(router), '/calendar');
      expect(find.text('MONACO'), findsOneWidget);
    },
  );

  testWidgets('stale Atlas content remains selectable while refresh runs', (
    tester,
  ) async {
    var refreshes = 0;
    await pumpApp(
      tester,
      initialLocation: '/calendar',
      surfaceSize: viewport,
      disableAnimations: true,
      syncMetadata: (key) => syncedMetadata(
        key,
        staleAfter: key == ResourceKey.calendar(2026)
            ? DateTime(2026, 1)
            : null,
      ),
      onManualRefresh: () async {
        refreshes++;
      },
    );
    expect(find.byType(HorizonDataNotice), findsOneWidget);
    expect(find.byType(GrandPrixPanel), findsOneWidget);
    await tester.tap(find.text('Refresh'));
    await tester.pumpAndSettle();
    expect(refreshes, 1);
    expect(find.byType(GrandPrixPanel), findsOneWidget);
  });
}
