import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/features/constructors/presentation/constructor_detail_screen.dart';
import 'package:gridview/features/drivers/presentation/driver_detail_screen.dart';
import 'package:gridview/features/shared/domain/entities/detail_views.dart';
import 'package:gridview/features/shared/domain/entities/driver.dart';
import 'package:gridview/features/shared/domain/entities/season_entry.dart';
import 'package:gridview/features/standings/application/standings_state.dart';
import 'package:gridview/features/standings/presentation/standings_row_view.dart';
import 'package:gridview/features/standings/presentation/standings_screen.dart';
import 'package:gridview/features/standings/presentation/tower/standings_kit.dart';
import 'package:gridview/l10n/app_localizations_en.dart';

import '../support/domain_fixtures.dart';
import '../support/fake_repository.dart';
import '../support/router_harness.dart';

Finder _row(String id) => find.byKey(ValueKey('standing-$id'));
Finder _mode(String mode) => find.bySemanticsLabel('Show $mode');

Future<void> _selectMode(WidgetTester tester, String mode) async {
  await tester.tap(_mode(mode));
  await tester.pumpAndSettle();
}

ScrollPosition _position(WidgetTester tester) => tester
    .state<ScrollableState>(
      find
          .descendant(
            of: find.byType(StandingsScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    )
    .position;

void main() {
  test('named race numbers require agreement in the matching team spans', () {
    final row = driverStandingsFixture().first;
    final state = StandingsReady(
      season: row.season,
      rows: [row],
      freshness: null,
      provisional: StandingsProvisionalSummary.unspecified,
    );
    final format = StandingsFormatter(AppLocalizationsEn(), 'en');
    const driver = Driver(
      id: 'max-verstappen',
      fullName: 'Max Verstappen',
      permanentNumber: 33,
    );
    SeasonDriver span(String team, int? number) => SeasonDriver(
      driver: driver,
      entry: DriverSeasonEntry(
        id: '$team-$number',
        season: row.season,
        driverId: driver.id,
        constructorId: team,
        raceNumber: number,
      ),
    );
    TowerEntry entry(List<SeasonDriver> roster) =>
        StandingsClassification.drivers(state, roster, format).entries.single;

    expect(entry([span('red-bull', 1), span('old-team', 33)]).raceNumber, 1);
    expect(
      entry([span('red-bull', 1), span('red-bull', 33)]).raceNumber,
      isNull,
    );
    expect(
      entry([span('red-bull', 1), span('red-bull', null)]).permanentNumber,
      isNull,
    );
    expect(entry([span('old-team', 1)]).raceNumber, isNull);
    expect(entry([span('red-bull', null)]).permanentNumber, 33);
    expect(entry(const []).permanentNumber, isNull);
  });

  testWidgets(
    'PTS, GAP and INT preserve fractions and distinguish ties from unavailable intervals',
    (tester) async {
      await pumpApp(
        tester,
        initialLocation: '/standings',
        surfaceSize: const Size(411, 844),
        standings: FakeStandingsRepository(
          drivers: (season) => [
            driverStandingEntry(
              order: 0,
              position: 1,
              driverId: 'leader',
              driverName: 'Leader',
              points: 100.5,
              wins: 3,
            ),
            driverStandingEntry(
              order: 1,
              position: 1,
              driverId: 'tied',
              driverName: 'Tied Leader',
              points: 100.5,
              wins: 1,
            ),
            driverStandingEntry(
              order: 2,
              position: 3,
              driverId: 'third',
              driverName: 'Third',
              points: 90,
              wins: 0,
            ),
            driverStandingEntry(
              order: 3,
              position: 4,
              driverId: 'fourth',
              driverName: 'Fourth',
              points: 80.25,
            ),
            driverStandingEntry(
              order: 4,
              driverId: 'unranked',
              driverName: 'Unranked Driver',
              points: 0,
            ),
          ],
          constructors: (_) => constructorStandingsFixture(),
        ),
      );
      Finder value(String id, String label) =>
          find.descendant(of: _row(id), matching: find.text(label));
      expect(value('third', '0'), findsOneWidget);
      expect(value('fourth', '0'), findsNothing);
      expect(
        value('tied', '1'),
        findsNWidgets(2),
      ); // Published position and one win.
      await _selectMode(tester, 'GAP');
      expect(value('tied', 'LEVEL'), findsOneWidget);
      expect(value('fourth', '−20.25'), findsOneWidget);
      expect(find.text('WINS'), findsNothing);
      await _selectMode(tester, 'INT');
      expect(value('fourth', '−9.75'), findsOneWidget);
      expect(value('tied', 'LEVEL'), findsOneWidget);
      expect(value('unranked', String.fromCharCode(0x2014)), findsNWidgets(2));
    },
  );

  testWidgets('pinned headings block a row tap through the clipped area', (
    tester,
  ) async {
    await pumpApp(
      tester,
      initialLocation: '/standings',
      surfaceSize: const Size(411, 480),
      standings: FakeStandingsRepository(
        drivers: (season) => [
          ...driverStandingsFixture(season: season),
          for (var i = 20; i < 30; i++)
            driverStandingEntry(
              season: season,
              order: i,
              position: i,
              driverId: 'driver-$i',
              driverName: 'Driver $i',
              points: 0,
            ),
        ],
        constructors: (_) => constructorStandingsFixture(),
      ),
    );
    final row = _row('lando-norris');
    _position(tester).jumpTo(tester.getTopLeft(row).dy - 42);
    await tester.pumpAndSettle();

    final heading = tester.getCenter(find.text('POS'));
    final bounds = tester.getRect(row);
    final pinned = Offset(bounds.left + 30, heading.dy);
    expect(bounds.contains(pinned), isTrue);
    expect(
      find.bySemanticsLabel('Constructors championship').hitTestable(),
      findsNothing,
    );
    expect(_mode('INT').hitTestable(), findsOneWidget);
    await tester.tapAt(pinned);
    await tester.pumpAndSettle();
    expect(find.byType(DriverDetailScreen), findsNothing);

    await tester.tapAt(Offset(bounds.center.dx, bounds.bottom - 5));
    await tester.pumpAndSettle();
    expect(find.byType(DriverDetailScreen), findsOneWidget);
  });

  testWidgets(
    'constructor profile return preserves display mode and scroll through an appearance change',
    (tester) async {
      await pumpApp(
        tester,
        initialLocation: '/standings/constructors/2026',
        surfaceSize: const Size(411, 480),
        standings: FakeStandingsRepository(
          drivers: (_) => driverStandingsFixture(),
          constructors: (season) => [
            for (var i = 0; i < 10; i++)
              constructorStandingEntry(
                season: season,
                order: i,
                position: i + 1,
                constructorId: 'team-$i',
                seasonName: 'Team $i',
                points: 100 - i * 10,
              ),
          ],
        ),
      );
      await _selectMode(tester, 'INT');
      final tile = find.byType(StandingsTile);
      final original = Theme.of(tester.element(tile)).brightness;
      final heading = find.text('POS');
      final originalInk = tester.widget<Text>(heading).style!.color;
      await tester.tap(tile);
      await tester.pumpAndSettle();
      expect(Theme.of(tester.element(tile)).brightness, isNot(original));
      expect(tester.widget<Text>(heading).style!.color, isNot(originalInk));
      expect(
        tester.getSemantics(_mode('INT')),
        isSemantics(isSelected: true, isButton: true, hasTapAction: true),
      );

      _position(tester).jumpTo(250);
      await tester.pumpAndSettle();
      final offset = _position(tester).pixels;
      await tester.tap(_row('team-2').hitTestable());
      await tester.pumpAndSettle();
      expect(find.byType(ConstructorDetailScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(_position(tester).pixels, offset);
      expect(
        tester.getSemantics(_mode('INT')),
        isSemantics(isSelected: true, isButton: true, hasTapAction: true),
      );
      expect(find.text('Team 2'), findsOneWidget);
    },
  );
}
