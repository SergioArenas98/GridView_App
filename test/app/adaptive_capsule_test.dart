import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/core/theme/red_horizon/adaptive_capsule.dart';
import 'package:gridview/features/calendar/presentation/atlas/panel/grand_prix_panel.dart';
import 'package:gridview/features/home/presentation/home_screen.dart';
import 'package:gridview/features/settings/presentation/settings_screen.dart';
import 'package:gridview/features/standings/presentation/standings_screen.dart';

import '../support/domain_fixtures.dart';
import '../support/fake_repository.dart';
import '../support/primer_fonts.dart';
import '../support/router_harness.dart';

const viewport = Size(411, 914);
final capsule = find.byType(AdaptiveCapsule);

Finder destination(String name) =>
    find.descendant(of: capsule, matching: find.byTooltip(name));

ScrollPosition position(WidgetTester tester, Type screen) => tester
    .state<ScrollableState>(
      find
          .descendant(
            of: find.byType(screen),
            matching: find.byType(Scrollable),
          )
          .first,
    )
    .position;

void main() {
  testWidgets(
    'the three Capsule targets animate their selection and return to preserved branches',
    (tester) async {
      await loadExo2(tester);
      final router = await pumpApp(tester, surfaceSize: viewport);
      for (final name in ['Home', 'Atlas', 'Standings']) {
        expect(destination(name), findsOneWidget);
      }
      expect(destination('Explore'), findsNothing);
      expect(destination('Calendar'), findsNothing);
      final homeWidth = tester.getSize(destination('Home')).width;
      final standingsWidth = tester.getSize(destination('Standings')).width;
      expect(homeWidth, greaterThan(standingsWidth));
      await tester.tap(destination('Standings'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        tester.getSize(destination('Standings')).width,
        greaterThan(standingsWidth),
      );
      expect(
        tester.getSize(destination('Standings')).width,
        lessThan(homeWidth),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getSize(destination('Standings')).width,
        closeTo(homeWidth, .01),
      );
      expect(shellLocation(router), '/standings');
      expect(
        tester.getSemantics(
          find.descendant(
            of: capsule,
            matching: find.bySemanticsLabel('Standings'),
          ),
        ),
        isSemantics(
          isSelected: true,
          isButton: true,
          isInMutuallyExclusiveGroup: true,
          hasTapAction: true,
        ),
      );

      await tapNav(tester, 'Home');
      await tester.tap(find.byTooltip('Open settings'));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(capsule, findsNothing);
      router.pop();
      await tester.pumpAndSettle();
      expect(destination('Home'), findsOneWidget);
    },
  );

  testWidgets(
    'the last Home and Standings targets clear the glass and Atlas stays above it',
    (tester) async {
      await loadExo2(tester);
      await pumpApp(
        tester,
        surfaceSize: viewport,
        disableAnimations: true,
        standings: FakeStandingsRepository(
          drivers: (season) => [
            for (var index = 0; index < 21; index++)
              driverStandingEntry(
                season: season,
                order: index,
                position: index + 1,
                driverId: 'driver-$index',
                driverName: 'Driver $index',
                points: 100.0 - index,
              ),
          ],
          constructors: (_) => constructorStandingsFixture(),
        ),
      );
      final dockTop = tester.getTopLeft(destination('Home')).dy;
      final home = position(tester, HomeScreen);
      home.jumpTo(home.maxScrollExtent);
      await tester.pumpAndSettle();
      final grid = find.byKey(const ValueKey('home-constructor-table'));
      expect(grid.hitTestable(), findsOneWidget);
      expect(tester.getBottomLeft(grid).dy, lessThan(dockTop));
      final offset = home.pixels;
      expect(offset, greaterThan(0));

      await tapNav(tester, 'Atlas');
      final panel = find.byType(GrandPrixPanel);
      expect(tester.getBottomLeft(panel).dy, lessThan(dockTop));
      await tapNav(tester, 'Standings');
      final standings = position(tester, StandingsScreen);
      standings.jumpTo(standings.maxScrollExtent);
      await tester.pumpAndSettle();
      final last = find.byKey(const ValueKey('standing-driver-20'));
      expect(last.hitTestable(), findsOneWidget);
      expect(dockTop - tester.getBottomLeft(last).dy, closeTo(20, .5));

      await tapNav(tester, 'Home');
      expect(position(tester, HomeScreen).pixels, offset);
    },
  );
}
