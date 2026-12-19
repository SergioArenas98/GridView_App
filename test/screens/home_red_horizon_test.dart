import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/core/theme/red_horizon/red_horizon.dart';
import 'package:gridview/features/home/application/home_championship_summary.dart';
import 'package:gridview/features/home/presentation/widgets/red_horizon/championship_grid.dart';
import 'package:gridview/features/home/presentation/widgets/red_horizon/race_strip.dart';
import 'package:gridview/features/home/presentation/widgets/red_horizon/race_ticker.dart';
import 'package:gridview/features/home/presentation/widgets/red_horizon/weekend_timeline.dart';
import 'package:gridview/features/shared/domain/entities/enums.dart';
import 'package:gridview/features/shared/domain/entities/home_dashboard.dart';
import 'package:gridview/features/shared/domain/entities/race_result.dart';

import '../support/domain_fixtures.dart';
import 'home_widget_test.dart' show pumpHome;

void main() {
  testWidgets('the elapsed finale stays distinct from a completed season', (
    tester,
  ) async {
    final previous = calendarEntry(
      round: 12,
      name: 'Italian Grand Prix',
      status: EventStatus.unknown,
      hasResults: true,
    );
    final finale = calendarEntry(
      round: 13,
      name: 'Belgian Grand Prix',
      endDate: '2026-07-26',
      status: EventStatus.scheduled,
    );
    await pumpHome(
      tester,
      clock: DateTime.utc(2026, 8, 1),
      dashboard: HomeDashboardView(
        seasonYear: 2026,
        focus: HomeFocus(
          grandPrix: finale.grandPrix,
          source: HomeFocusSource.homeSnapshot,
        ),
        calendar: [previous, finale],
        latestCompleted: previous,
      ),
    );
    expect(find.text('SCHEDULE ELAPSED'), findsWidgets);
    expect(find.text('ELAPSED'), findsOneWidget);
    expect(find.text('NO UPCOMING EVENTS'), findsOneWidget);
    expect(find.text('01/2'), findsOneWidget);
    expect(find.text('SEASON COMPLETE'), findsNothing);
  });

  testWidgets('a timed result blade fits at 200 percent text', (tester) async {
    await pumpHome(
      tester,
      surfaceSize: const Size(320, 1800),
      textScale: 2,
      dashboard: homeDashboardFixture(
        latestRaceResult: raceResultFixture(
          round: 12,
          sessionType: SessionType.race,
          entries: const [
            RaceResultEntry(
              driverId: 'published-driver',
              constructorId: 'published-team',
              driverName: 'Published Driver',
              constructorName: 'Published Constructor',
              position: 1,
              points: 25,
              elapsedTime: Duration(hours: 1, minutes: 32, seconds: 1),
              status: FinishStatus.finished,
            ),
          ],
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    final ticker = find.byType(RaceTicker);
    expect(
      find.descendant(of: ticker, matching: find.text('1:32:01.000')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: ticker, matching: find.text('25 PTS')),
      findsOneWidget,
    );
  });

  testWidgets(
    'dynamic season strip and published preview keep optional gaps absent',
    (tester) async {
      final finished = calendarEntry(
        season: 2027,
        round: 1,
        name: 'Melbourne Grand Prix',
        status: EventStatus.unknown,
        hasResults: true,
      );
      final next = calendarEntry(
        season: 2027,
        round: 2,
        name: 'Suzuka Grand Prix',
        format: WeekendFormat.sprint,
      );
      await pumpHome(
        tester,
        currentSeason: 2027,
        clock: DateTime.utc(2027, 3, 10),
        dashboard: HomeDashboardView(
          seasonYear: 2027,
          focus: HomeFocus(
            grandPrix: next.grandPrix,
            source: HomeFocusSource.calendarFallback,
          ),
          calendar: [finished, next],
          latestCompleted: finished,
          latestRaceResult: raceResultFixture(
            season: 2027,
            round: 1,
            sessionType: SessionType.race,
            entries: [
              const RaceResultEntry(
                driverId: 'published-driver',
                constructorId: 'published-team',
                driverName: 'Published Driver',
                position: 2,
                points: 0,
                status: FinishStatus.finished,
              ),
            ],
          ),
          driverStandings: driverStandingsFixture(season: 2027),
          constructorStandings: constructorStandingsFixture(season: 2027),
        ),
      );
      final strip = find.byType(RaceStrip);
      final ticker = find.byType(RaceTicker);
      expect(find.text('01/2'), findsOneWidget);
      expect(
        find.descendant(of: strip, matching: find.text('MEL')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: strip, matching: find.text('S')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: ticker, matching: find.text('Published Driver')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: ticker, matching: find.text('0 PTS')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: ticker, matching: find.textContaining('+')),
        findsNothing,
      );
      expect(find.textContaining('FINAL'), findsOneWidget);
      expect(find.byType(GridChampionship), findsOneWidget);
    },
  );

  testWidgets('undated later rounds do not get a next-race marker', (
    tester,
  ) async {
    final finished = calendarEntry(
      round: 12,
      name: 'Italian Grand Prix',
      hasResults: true,
      status: EventStatus.unknown,
    );
    final undated = calendarEntry(
      round: 13,
      name: 'Belgian Grand Prix',
      status: EventStatus.unknown,
    );
    await pumpHome(
      tester,
      dashboard: HomeDashboardView(
        seasonYear: 2026,
        focus: HomeFocus(
          grandPrix: undated.grandPrix,
          source: HomeFocusSource.calendarFallback,
        ),
        latestCompleted: finished,
        calendar: [finished, undated],
      ),
    );
    final strip = find.byType(RaceStrip);
    expect(
      find.descendant(of: strip, matching: find.text('BEL')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: strip, matching: find.text('NEXT')),
      findsNothing,
    );
    expect(find.text('SCHEDULE UNCONFIRMED'), findsOneWidget);
  });

  testWidgets('the cover counts down only to a confirmed upcoming start', (
    tester,
  ) async {
    await pumpHome(tester);
    final cover = find.byKey(const ValueKey<String>('home-dynamic-cover'));
    expect(
      find.descendant(of: cover, matching: find.textContaining('IN 5 DAYS')),
      findsOneWidget,
    );

    await pumpHome(
      tester,
      clock: DateTime.utc(2026, 8),
      dashboard: homeDashboardFixture(
        focus: homeFocusFixture(status: EventStatus.completed),
        upcoming: [],
      ),
    );
    expect(
      find.descendant(
        of: cover,
        matching: find.textContaining(RegExp(r'IN \d')),
      ),
      findsNothing,
    );
    expect(find.bySemanticsLabel('Belgian Grand Prix'), findsOneWidget);
    expect(find.byType(WeekendTimeline), findsOneWidget);
  });

  testWidgets('the cover appearance shortcut updates the production theme', (
    tester,
  ) async {
    await pumpHome(tester);
    final cover = find.byKey(const ValueKey<String>('home-dynamic-cover'));
    expect(tester.element(cover).palette, same(redHorizonDark));
    await tester.tap(find.byTooltip('Switch to light appearance'));
    await tester.pumpAndSettle();
    expect(tester.element(cover).palette, same(redHorizonLight));
  });

  test('championship differences require comparable published ranks', () {
    ChampionshipSummary row(int? position, double points) => (
      id: '$position-$points',
      position: position,
      points: points,
      name: null,
      color: null,
      provisional: null,
    );
    final published = HomeChampionshipSummary([
      row(1, 25),
      row(2, 22.5),
      row(3, 20),
    ]);
    expect(published.value(1, ChampionshipMetric.gap), 2.5);
    expect(published.value(2, ChampionshipMetric.gap), 5);
    expect(published.value(2, ChampionshipMetric.interval), 2.5);
    expect(published.value(0, ChampionshipMetric.interval), isNull);
    final partial = HomeChampionshipSummary([row(1, 25), row(null, 0)]);
    expect(partial.value(1, ChampionshipMetric.gap), isNull);
    expect(partial.value(1, ChampionshipMetric.points), 0);
  });
}
