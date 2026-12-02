import '../support/runtime_breakdown.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gridview/core/api/errors/api_failure.dart';
import 'package:gridview/core/widgets/widgets.dart';
import 'package:gridview/features/constructors/presentation/constructor_detail_screen.dart';
import 'package:gridview/features/drivers/presentation/driver_detail_screen.dart';
import 'package:gridview/features/shared/domain/entities/standing_entry.dart';
import 'package:gridview/features/shared/domain/refresh_result.dart';
import 'package:gridview/features/standings/application/standings_providers.dart';
import 'package:gridview/features/standings/application/standings_state.dart';
import 'package:gridview/features/standings/presentation/standings_screen.dart';
import 'package:gridview/features/standings/presentation/widgets/constructor_classification_row.dart';
import 'package:gridview/features/standings/presentation/widgets/constructor_standings_card.dart';
import 'package:gridview/features/standings/presentation/widgets/driver_standings_card.dart';

import '../support/domain_fixtures.dart';
import '../support/fake_repository.dart';
import '../support/router_harness.dart';

/// A surface tall enough for the whole fixture table, so content assertions do
/// not depend on scroll position.
const Size _tallSurface = Size(400, 1800);

/// A short surface, so both tables genuinely overflow and can be scrolled.
const Size _shortSurface = Size(400, 500);

/// A full grid, so the lists are long enough to scroll independently.
List<DriverStandingEntry> _fullGrid() => <DriverStandingEntry>[
  for (int i = 0; i < 20; i++)
    driverStandingEntry(
      order: i,
      position: i + 1,
      driverId: 'driver-${i + 1}',
      driverName: 'Driver ${i + 1}',
      constructorId: 'team-${(i ~/ 2) + 1}',
      constructorName: 'Team ${(i ~/ 2) + 1}',
      points: (20 - i) * 10,
      wins: i == 0 ? 5 : 0,
    ),
];

List<ConstructorStandingEntry> _fullTeams() => <ConstructorStandingEntry>[
  for (int i = 0; i < 10; i++)
    constructorStandingEntry(
      order: i,
      position: i + 1,
      constructorId: 'team-${i + 1}',
      seasonName: 'Team ${i + 1} Racing',
      points: (10 - i) * 25,
      wins: i == 0 ? 9 : 0,
    ),
];

FakeStandingsRepository _longTables() => FakeStandingsRepository(
  drivers: (int season) => _fullGrid(),
  constructors: (int season) => _fullTeams(),
);

/// A manual refresh attempt on the table of a historical route, without a
/// gesture: a table with no local representation shows a skeleton, which has
/// no pull-to-refresh, and the attempt is what produces its first-load error.
Future<void> _refreshHistorical(
  WidgetTester tester, {
  required int season,
  required StandingsChampionship championship,
}) async {
  await containerOf(tester)
      .read(
        standingsControllerProvider(
          StandingsScope(routeSeason: season, routeChampionship: championship),
        ).notifier,
      )
      .refresh(championship);
  await profileAsync('scenario-settle', tester.pumpAndSettle);
}

/// The manual refresh gesture: pull the selected table down past the
/// indicator's trigger distance (a quarter of the viewport).
Future<void> _pullToRefresh(WidgetTester tester) async {
  await tester.drag(find.byType(ListView).first, const Offset(0, 900));
  await profileAsync('scenario-settle', tester.pumpAndSettle);
}

double _tableOffset(WidgetTester tester) {
  final Finder scrollable = find
      .descendant(
        of: find.byType(StandingsScreen),
        matching: find.byType(Scrollable),
      )
      .last;
  return tester.state<ScrollableState>(scrollable).position.pixels;
}

/// The tappable option of the Primer selector. Its slab layer repeats each
/// label invisibly, without semantics or hit testing, so the plain text finder
/// matches twice.
Finder _segment(String label) => find.descendant(
  of: find.byType(GvPrimerFocusTarget),
  matching: find.text(label),
);

Future<void> _selectConstructors(WidgetTester tester) async {
  await tester.tap(_segment('Constructors'));
  await profileAsync('scenario-settle', tester.pumpAndSettle);
}

Future<void> _selectDrivers(WidgetTester tester) async {
  await tester.tap(_segment('Drivers'));
  await profileAsync('scenario-settle', tester.pumpAndSettle);
}

void main() {
  group('loading, empty and error states', () {
    testWidgets('an unmaterialized table shows the structured skeleton', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/standings',
        // The skeleton shimmer is a perpetual animation; reduced motion keeps
        // the frame deterministic.
        disableAnimations: true,
        // No resource metadata at all and no accepted bootstrap.
        syncMetadata: (String key) => null,
        standings: FakeStandingsRepository(
          drivers: (int season) => const <DriverStandingEntry>[],
          constructors: (int season) => const <ConstructorStandingEntry>[],
        ),
      );
      expect(find.byType(GvPrimerSkeleton), findsWidgets);
      expect(find.byType(GvPrimerEmptyState), findsNothing);
      // The selector stays usable while loading.
      expect(find.byType(GvPrimerSegmentedControl), findsOneWidget);
    });

    testWidgets('a materialized empty drivers table shows a real empty state', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/standings',
        standings: FakeStandingsRepository(
          drivers: (int season) => const <DriverStandingEntry>[],
          constructors: (int season) => constructorStandingsFixture(),
        ),
      );
      expect(find.text("No drivers' standings yet"), findsOneWidget);
      expect(find.byType(GvPrimerSkeleton), findsNothing);
      // An empty table offers no retry: it is not an error.
      expect(find.byType(GvPrimerButton), findsNothing);
    });

    testWidgets(
      'a materialized empty constructors table shows a real empty state',
      (WidgetTester tester) async {
        await pumpApp(
          tester,
          initialLocation: '/standings/constructors/2026',
          standings: FakeStandingsRepository(
            drivers: (int season) => driverStandingsFixture(),
            constructors: (int season) => const <ConstructorStandingEntry>[],
          ),
        );
        expect(find.text("No constructors' standings yet"), findsOneWidget);
        expect(find.byType(GvPrimerSkeleton), findsNothing);
      },
    );

    testWidgets('bootstrap-materialized empty renders empty, not loading', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/standings',
        // Only bootstrap succeeded, for this exact season.
        syncMetadata: (String key) =>
            key == 'bootstrap' ? syncedMetadata(key) : null,
        standings: FakeStandingsRepository(
          drivers: (int season) => const <DriverStandingEntry>[],
          constructors: (int season) => const <ConstructorStandingEntry>[],
        ),
      );
      expect(find.text("No drivers' standings yet"), findsOneWidget);
      expect(find.byType(GvPrimerSkeleton), findsNothing);
      await _selectConstructors(tester);
      expect(find.text("No constructors' standings yet"), findsOneWidget);
    });

    testWidgets('bootstrap-only rows claim no update time', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/standings',
        syncMetadata: (String key) =>
            key == 'bootstrap' ? syncedMetadata(key) : null,
      );
      expect(find.text('Max Verstappen'), findsOneWidget);
      expect(find.textContaining('Last successful check'), findsNothing);
      expect(find.byType(GvPrimerNotice), findsNothing);
    });

    testWidgets('a drivers first-load failure shows a section-level error', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/standings/drivers/2024',
        disableAnimations: true,
        syncMetadata: (String key) => null,
        standings: FakeStandingsRepository(
          drivers: (int season) => const <DriverStandingEntry>[],
          constructors: (int season) => const <ConstructorStandingEntry>[],
          onRefreshDrivers: (int season) async => const RefreshFailure(
            ApiFailure(kind: ApiFailureKind.serverUnavailable),
          ),
        ),
      );
      // A refresh attempt on a table with no local representation produces the
      // first-load error state.
      await _refreshHistorical(
        tester,
        season: 2024,
        championship: StandingsChampionship.drivers,
      );
      await profileAsync('scenario-settle', tester.pumpAndSettle);

      expect(find.byType(GvPrimerEmptyState), findsOneWidget);
      expect(find.text("Can't load the drivers' standings"), findsOneWidget);
      expect(find.widgetWithText(GvPrimerButton, 'Try again'), findsOneWidget);
      // The application shell and the selector remain usable.
      expect(find.byType(GvPrimerSegmentedControl), findsOneWidget);
      expect(find.text('Standings'), findsWidgets);
    });

    testWidgets('a constructors first-load failure is scoped to that table', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/standings/constructors/2024',
        disableAnimations: true,
        syncMetadata: (String key) => null,
        standings: FakeStandingsRepository(
          drivers: (int season) => const <DriverStandingEntry>[],
          constructors: (int season) => const <ConstructorStandingEntry>[],
          onRefreshConstructors: (int season) async => const RefreshFailure(
            ApiFailure(kind: ApiFailureKind.serverUnavailable),
          ),
        ),
      );
      await _refreshHistorical(
        tester,
        season: 2024,
        championship: StandingsChampionship.constructors,
      );
      await profileAsync('scenario-settle', tester.pumpAndSettle);

      expect(
        find.text("Can't load the constructors' standings"),
        findsOneWidget,
      );
      expect(find.text("Can't load the drivers' standings"), findsNothing);
    });
  });

  group('populated tables', () {
    testWidgets(
      'the drivers table renders positions, names, teams and points',
      (WidgetTester tester) async {
        await pumpApp(
          tester,
          initialLocation: '/standings',
          surfaceSize: _tallSurface,
        );

        expect(find.text('Max Verstappen'), findsOneWidget);
        expect(find.text('2026 season'), findsOneWidget);
        expect(find.text('Red Bull Racing'), findsOneWidget);
        expect(find.text('6 wins'), findsOneWidget);
        // Integer points drop the meaningless decimal; fractions survive.
        expect(find.text('241'), findsOneWidget);
        expect(find.text('232.5'), findsOneWidget);
        // A confirmed zero is shown as zero.
        expect(find.text('0'), findsWidgets);
        // A confirmed zero wins is shown, not hidden.
        expect(find.text('0 wins'), findsNWidgets(2));
        expect(find.text('Alpine'), findsOneWidget);
        // No placeholder content remains.
        expect(find.text('Alex Driver'), findsNothing);
        expect(find.text('Scuderia Rossa'), findsNothing);
      },
    );

    testWidgets('an unranked row shows an em dash, never a zero position', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/standings',
        surfaceSize: _tallSurface,
      );
      expect(find.text('Reserve Entrant'), findsOneWidget);
      expect(find.text('—'), findsOneWidget);
      // Its accessible meaning is explicit rather than silent: unranked
      // (DD RK-1), never "Position unavailable".
      expect(
        find.bySemanticsLabel(RegExp(r'^Unranked, Reserve Entrant, ')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp('Position unavailable')),
        findsNothing,
      );
    });

    testWidgets('a compact card with no team renders only supplied details', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/standings',
        surfaceSize: _tallSurface,
      );
      final Iterable<String?> text = tester
          .widgetList<Text>(
            find.descendant(
              of: find.byKey(
                const ValueKey<String>('driver-standing-reserve-entrant'),
              ),
              matching: find.byType(Text),
            ),
          )
          .map((Text widget) => widget.data);
      // Initials stand in for the missing portrait; the unit lives in the
      // classification's Pts column heading.
      expect(text, ['—', 'RE', 'Reserve Entrant', '0']);
    });

    testWidgets('the constructors table uses season branding', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/standings/constructors/2026',
        surfaceSize: _tallSurface,
      );
      expect(find.text('McLaren Formula 1 Team'), findsOneWidget);
      expect(find.text('460.5'), findsOneWidget);
      // A team with no season branding falls back to its stable name.
      expect(find.text('Ferrari'), findsOneWidget);
    });

    testWidgets('leader emphasis comes from a confirmed position 1 only', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/standings',
        surfaceSize: _tallSurface,
        standings: FakeStandingsRepository(
          drivers: (int season) => <DriverStandingEntry>[
            // Delivered first but *not* position 1, and with the most points.
            driverStandingEntry(
              order: 0,
              driverId: 'unranked-top',
              driverName: 'Unranked Top',
              points: 999,
            ),
            driverStandingEntry(
              order: 1,
              position: 1,
              driverId: 'real-leader',
              driverName: 'Real Leader',
              points: 10,
            ),
          ],
        ),
      );
      expect(
        find.bySemanticsLabel(RegExp('Real Leader.*Championship leader')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp('Unranked Top.*leader')),
        findsNothing,
      );
    });

    testWidgets('several confirmed leaders are announced as tied', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/standings',
        surfaceSize: _tallSurface,
        standings: FakeStandingsRepository(
          drivers: (int season) => <DriverStandingEntry>[
            driverStandingEntry(
              order: 0,
              position: 1,
              driverId: 'tied-a',
              driverName: 'Tied A',
              points: 100,
            ),
            driverStandingEntry(
              order: 1,
              position: 1,
              driverId: 'tied-b',
              driverName: 'Tied B',
              points: 100,
            ),
          ],
        ),
      );
      expect(
        find.bySemanticsLabel(RegExp('Tied for the championship lead')),
        findsNWidgets(2),
      );
      // Duplicate displayed positions stay duplicated.
      expect(find.text('1'), findsNWidgets(2));
    });

    testWidgets('rows keep their delivered order', (WidgetTester tester) async {
      await pumpApp(
        tester,
        initialLocation: '/standings',
        surfaceSize: _tallSurface,
        standings: FakeStandingsRepository(
          drivers: (int season) => <DriverStandingEntry>[
            driverStandingEntry(
              order: 0,
              position: 9,
              driverId: 'first-delivered',
              driverName: 'First Delivered',
              points: 1,
            ),
            driverStandingEntry(
              order: 1,
              position: 1,
              driverId: 'second-delivered',
              driverName: 'Second Delivered',
              points: 500,
            ),
          ],
        ),
      );
      final double first = tester.getTopLeft(find.text('First Delivered')).dy;
      final double second = tester.getTopLeft(find.text('Second Delivered')).dy;
      expect(first, lessThan(second));
    });
  });

  group('unresolved identities', () {
    testWidgets('an unresolved identity shows the localized fallback', (
      WidgetTester tester,
    ) async {
      // The identity behind the standing has not synchronised yet, so the read
      // model carries no name at all.
      await pumpApp(
        tester,
        initialLocation: '/standings',
        surfaceSize: _tallSurface,
        standings: FakeStandingsRepository(
          drivers: (int season) => <DriverStandingEntry>[
            driverStandingEntry(
              order: 0,
              position: 1,
              driverId: 'unsynced-driver',
              driverName: null,
              constructorId: 'unsynced-team',
              points: 25,
            ),
          ],
          constructors: (int season) => <ConstructorStandingEntry>[
            constructorStandingEntry(
              order: 0,
              position: 1,
              constructorId: 'unsynced-team',
              points: 25,
            ),
          ],
        ),
      );

      expect(find.text('Name unavailable'), findsOneWidget);
      // Never the identifier, and never anything humanised from it.
      expect(find.text('unsynced-driver'), findsNothing);
      expect(find.text('Unsynced Driver'), findsNothing);
      expect(find.textContaining('unsynced'), findsNothing);
      // The row still announces its position and points.
      expect(
        find.bySemanticsLabel(
          'Position 1, Name unavailable, 25 points, Championship leader',
        ),
        findsOneWidget,
      );

      // The same holds for the constructors' table.
      await _selectConstructors(tester);
      expect(find.text('Name unavailable'), findsOneWidget);
      expect(find.text('unsynced-team'), findsNothing);
      expect(find.text('Unsynced Team'), findsNothing);
    });

    testWidgets('an unresolved team leaves the row without a team line', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/standings',
        surfaceSize: _tallSurface,
        standings: FakeStandingsRepository(
          drivers: (int season) => <DriverStandingEntry>[
            driverStandingEntry(
              order: 0,
              position: 1,
              driverId: 'known-driver',
              driverName: 'Known Driver',
              constructorId: 'unsynced-team',
              points: 25,
              wins: 1,
            ),
          ],
        ),
      );
      expect(find.text('Known Driver'), findsOneWidget);
      // Wins render; the unavailable team contributes nothing and leaves no
      // dangling separator.
      expect(find.text('1 win'), findsOneWidget);
      expect(find.textContaining('unsynced'), findsNothing);
    });

    testWidgets('a driver row still navigates by its stable id', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/standings',
        surfaceSize: _tallSurface,
        standings: FakeStandingsRepository(
          drivers: (int season) => <DriverStandingEntry>[
            driverStandingEntry(
              order: 0,
              position: 1,
              driverId: 'unsynced-driver',
              driverName: null,
              points: 25,
            ),
          ],
        ),
      );
      await tester.tap(find.text('Name unavailable'));
      await profileAsync('scenario-settle', tester.pumpAndSettle);

      expect(
        tester
            .widget<DriverDetailScreen>(find.byType(DriverDetailScreen))
            .driverId,
        'unsynced-driver',
        reason: 'identity and routing survive an unavailable name',
      );
    });
  });

  group('provisional', () {
    testWidgets('rows that all agree show one section-level notice', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/standings',
        surfaceSize: _tallSurface,
        standings: FakeStandingsRepository(
          drivers: (int season) => <DriverStandingEntry>[
            driverStandingEntry(
              order: 0,
              position: 1,
              driverId: 'a',
              driverName: 'Row A',
              points: 10,
              provisional: true,
            ),
            driverStandingEntry(
              order: 1,
              position: 2,
              driverId: 'b',
              driverName: 'Row B',
              points: 5,
              provisional: true,
            ),
          ],
        ),
      );
      expect(
        find.text('These standings are provisional and may still change.'),
        findsOneWidget,
      );
      // No repeated chip on every row.
      expect(find.text('Provisional'), findsNothing);
    });

    testWidgets('disagreeing rows are marked individually', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/standings',
        surfaceSize: _tallSurface,
        standings: FakeStandingsRepository(
          drivers: (int season) => <DriverStandingEntry>[
            driverStandingEntry(
              order: 0,
              position: 1,
              driverId: 'a',
              driverName: 'Row A',
              points: 10,
              provisional: true,
            ),
            driverStandingEntry(
              order: 1,
              position: 2,
              driverId: 'b',
              driverName: 'Row B',
              points: 5,
              provisional: false,
            ),
          ],
        ),
      );
      // No false global claim…
      expect(
        find.text('These standings are provisional and may still change.'),
        findsNothing,
      );
      // …and row-level correctness is retained.
      expect(find.textContaining('Provisional'), findsOneWidget);
    });

    testWidgets('a null provisional flag claims nothing', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/standings',
        surfaceSize: _tallSurface,
      );
      expect(
        find.text('These standings are provisional and may still change.'),
        findsNothing,
      );
      expect(find.text('Provisional'), findsNothing);
    });
  });

  group('freshness and failure scoping', () {
    testWidgets('no last-check time is shown for either table', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/standings',
        surfaceSize: _tallSurface,
        syncMetadata: (String key) => switch (key) {
          'standings:drivers:2026' => syncedMetadata(
            key,
            lastSuccessAt: DateTime.utc(2026, 7, 18, 9, 5),
          ),
          'standings:constructors:2026' => syncedMetadata(
            key,
            lastSuccessAt: DateTime.utc(2026, 7, 18, 11, 45),
          ),
          _ => syncedMetadata(key),
        },
      );
      expect(find.textContaining('Last successful check'), findsNothing);
      await _selectConstructors(tester);
      expect(find.textContaining('Last successful check'), findsNothing);
    });

    testWidgets('a stale selected table shows a cached-data notice', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/standings',
        surfaceSize: _tallSurface,
        syncMetadata: (String key) =>
            syncedMetadata(key, staleAfter: DateTime.utc(2026, 7, 18, 11)),
      );
      expect(find.byType(GvPrimerNotice), findsOneWidget);
      expect(
        find.text(
          'This data may be out of date — showing the last saved version.',
        ),
        findsOneWidget,
      );
      // The rows stay visible.
      expect(find.text('Max Verstappen'), findsOneWidget);
    });

    testWidgets('a failed refresh keeps the rows and stays non-blocking', (
      WidgetTester tester,
    ) async {
      final FakeStandingsRepository repo = FakeStandingsRepository(
        drivers: (int season) => driverStandingsFixture(),
        constructors: (int season) => constructorStandingsFixture(),
        onRefreshDrivers: (int season) async => const RefreshFailure(
          ApiFailure(kind: ApiFailureKind.networkUnavailable),
        ),
      );
      await pumpApp(
        tester,
        initialLocation: '/standings/drivers/2024',
        surfaceSize: _tallSurface,
        standings: repo,
      );

      await _pullToRefresh(tester);
      await profileAsync('scenario-settle', tester.pumpAndSettle);

      // Non-blocking: no first-load error block, no retry button.
      expect(find.byType(GvPrimerEmptyState), findsNothing);
      expect(find.byType(GvPrimerButton), findsNothing);
      expect(find.text('Max Verstappen'), findsOneWidget);
      expect(
        find.text("Couldn't refresh — showing saved data."),
        findsOneWidget,
      );
    });
  });

  group('selector', () {
    testWidgets('Drivers is selected on the first root visit', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/standings',
        surfaceSize: _tallSurface,
      );
      expect(find.text('Max Verstappen'), findsOneWidget);
      expect(find.text('McLaren Formula 1 Team'), findsNothing);
    });

    testWidgets('switching the selector issues no request', (
      WidgetTester tester,
    ) async {
      final FakeStandingsRepository repo = _longTables();
      await pumpApp(
        tester,
        initialLocation: '/standings',
        surfaceSize: _tallSurface,
        standings: repo,
      );
      expect(repo.driversRefreshCount, 0);
      expect(repo.constructorsRefreshCount, 0);

      await _selectConstructors(tester);
      await _selectDrivers(tester);
      await _selectConstructors(tester);

      expect(repo.driversRefreshCount, 0);
      expect(repo.constructorsRefreshCount, 0);
    });

    testWidgets('the selection survives a branch switch', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/standings',
        surfaceSize: _tallSurface,
      );
      await _selectConstructors(tester);
      expect(find.text('McLaren Formula 1 Team'), findsOneWidget);

      await tapNav(tester, 'Home');
      await tapNav(tester, 'Standings');
      expect(find.text('McLaren Formula 1 Team'), findsOneWidget);
      expect(find.text('Max Verstappen'), findsNothing);
    });

    testWidgets('the selection survives a detail round trip', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/standings',
        surfaceSize: _tallSurface,
      );
      await _selectConstructors(tester);

      await tester.tap(find.text('McLaren Formula 1 Team'));
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      expect(find.byType(ConstructorDetailScreen), findsOneWidget);

      await tester.binding.handlePopRoute();
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      expect(find.byType(StandingsScreen), findsOneWidget);
      expect(find.text('McLaren Formula 1 Team'), findsOneWidget);
    });

    testWidgets('repeated taps do not stack routes or reset the list', (
      WidgetTester tester,
    ) async {
      final GoRouter router = await pumpApp(
        tester,
        initialLocation: '/standings',
        surfaceSize: _shortSurface,
        standings: _longTables(),
      );
      await tester.drag(find.byType(ListView), const Offset(0, -200));
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      final double scrolled = _tableOffset(tester);
      expect(scrolled, greaterThan(0));

      await _selectDrivers(tester);
      await _selectDrivers(tester);

      expect(shellLocation(router), '/standings');
      expect(find.byType(StandingsScreen), findsOneWidget);
      expect(_tableOffset(tester), closeTo(scrolled, 0.5));
    });

    testWidgets('a fresh application session defaults back to Drivers', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/standings',
        surfaceSize: _tallSurface,
      );
      await _selectConstructors(tester);
      expect(find.text('McLaren Formula 1 Team'), findsOneWidget);

      // A new application session. The tree is torn down first so the provider
      // scope really is recreated — nothing about the selection is persisted to
      // disk in Phase 7B, so the new session must start at Drivers.
      await tester.pumpWidget(const SizedBox.shrink());
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      await pumpApp(
        tester,
        initialLocation: '/standings',
        surfaceSize: _tallSurface,
      );
      expect(find.text('Max Verstappen'), findsOneWidget);
      expect(find.text('McLaren Formula 1 Team'), findsNothing);
    });
  });

  group('scroll preservation', () {
    testWidgets('the two tables keep independent offsets', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/standings',
        surfaceSize: _shortSurface,
        standings: _longTables(),
      );

      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      final double drivers = _tableOffset(tester);
      expect(drivers, greaterThan(0));

      await _selectConstructors(tester);
      // The other table starts at the top of its own authoritative order.
      expect(_tableOffset(tester), 0);
      await tester.drag(find.byType(ListView), const Offset(0, -120));
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      final double constructors = _tableOffset(tester);
      expect(constructors, greaterThan(0));
      expect(constructors, isNot(closeTo(drivers, 1)));

      // Switching back restores each table's own position.
      await _selectDrivers(tester);
      expect(_tableOffset(tester), closeTo(drivers, 0.5));
      await _selectConstructors(tester);
      expect(_tableOffset(tester), closeTo(constructors, 0.5));
    });

    testWidgets('a branch switch preserves both offsets', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/standings',
        surfaceSize: _shortSurface,
        standings: _longTables(),
      );
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      final double drivers = _tableOffset(tester);

      await _selectConstructors(tester);
      await tester.drag(find.byType(ListView), const Offset(0, -100));
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      final double constructors = _tableOffset(tester);

      await tapNav(tester, 'Calendar');
      await tapNav(tester, 'Standings');

      expect(_tableOffset(tester), closeTo(constructors, 0.5));
      await _selectDrivers(tester);
      expect(_tableOffset(tester), closeTo(drivers, 0.5));
    });

    testWidgets('returning from a Driver detail restores the Drivers offset', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/standings',
        surfaceSize: _shortSurface,
        standings: _longTables(),
      );
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      final double before = _tableOffset(tester);

      // The first row visible after the drag (geometry depends on the font).
      await tester.tap(
        find.textContaining(RegExp(r'^Driver \d+$')).hitTestable().first,
      );
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      expect(find.byType(DriverDetailScreen), findsOneWidget);

      await tester.binding.handlePopRoute();
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      expect(_tableOffset(tester), closeTo(before, 0.5));
    });

    testWidgets(
      'returning from a Constructor detail restores the Constructors offset',
      (WidgetTester tester) async {
        await pumpApp(
          tester,
          initialLocation: '/standings',
          surfaceSize: _shortSurface,
          standings: _longTables(),
        );
        await _selectConstructors(tester);
        await tester.drag(find.byType(ListView), const Offset(0, -150));
        await profileAsync('scenario-settle', tester.pumpAndSettle);
        final double before = _tableOffset(tester);
        expect(before, greaterThan(0));

        // The leader card has scrolled away; any visible team opens its detail.
        await tester.tap(
          find
              .byWidgetPredicate(
                (Widget w) =>
                    w is ConstructorStandingsCard ||
                    w is ConstructorClassificationRow,
              )
              .hitTestable()
              .first,
        );
        await profileAsync('scenario-settle', tester.pumpAndSettle);
        expect(find.byType(ConstructorDetailScreen), findsOneWidget);

        await tester.binding.handlePopRoute();
        await profileAsync('scenario-settle', tester.pumpAndSettle);
        expect(_tableOffset(tester), closeTo(before, 0.5));
      },
    );

    testWidgets('a local stream emission does not reset the list', (
      WidgetTester tester,
    ) async {
      final StreamController<List<DriverStandingEntry>> controller =
          StreamController<List<DriverStandingEntry>>.broadcast();
      addTearDown(controller.close);

      await pumpApp(
        tester,
        initialLocation: '/standings',
        surfaceSize: _shortSurface,
        // The table starts unmaterialized (the stream has not emitted), so the
        // skeleton shimmer must not keep the frame busy.
        disableAnimations: true,
        standings: FakeStandingsRepository(
          driversStream: (int season) => controller.stream,
          constructors: (int season) => _fullTeams(),
        ),
      );
      controller.add(_fullGrid());
      await profileAsync('scenario-settle', tester.pumpAndSettle);

      await tester.drag(find.byType(ListView), const Offset(0, -250));
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      final double before = _tableOffset(tester);
      expect(before, greaterThan(0));

      // A later emission of the same table.
      controller.add(_fullGrid());
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      expect(_tableOffset(tester), closeTo(before, 0.5));
    });
  });

  group('navigation', () {
    testWidgets('a driver row opens the driver by stable id', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/standings',
        surfaceSize: _tallSurface,
      );
      await tester.tap(find.text('Max Verstappen'));
      await profileAsync('scenario-settle', tester.pumpAndSettle);

      expect(find.byType(DriverDetailScreen), findsOneWidget);
      // The stable GridView id, never the display name.
      expect(
        tester
            .widget<DriverDetailScreen>(find.byType(DriverDetailScreen))
            .driverId,
        'max-verstappen',
      );
    });

    testWidgets('a constructor row opens the constructor by stable id', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/standings/constructors/2026',
        surfaceSize: _tallSurface,
      );
      await tester.tap(find.text('McLaren Formula 1 Team'));
      await profileAsync('scenario-settle', tester.pumpAndSettle);

      expect(find.byType(ConstructorDetailScreen), findsOneWidget);
      // The stable id, never the season display name.
      expect(
        tester
            .widget<ConstructorDetailScreen>(
              find.byType(ConstructorDetailScreen),
            )
            .constructorId,
        'mclaren',
      );
    });

    testWidgets('system back returns to the Standings branch', (
      WidgetTester tester,
    ) async {
      final GoRouter router = await pumpApp(
        tester,
        initialLocation: '/standings',
        surfaceSize: _tallSurface,
      );
      await tester.tap(find.text('Max Verstappen'));
      await profileAsync('scenario-settle', tester.pumpAndSettle);

      await tester.binding.handlePopRoute();
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      expect(find.byType(StandingsScreen), findsOneWidget);
      expect(shellLocation(router), '/standings');
    });
  });

  group('manual refresh', () {
    testWidgets('pull-to-refresh runs the manual core refresh once', (
      WidgetTester tester,
    ) async {
      int calls = 0;
      await pumpApp(
        tester,
        initialLocation: '/standings',
        surfaceSize: _shortSurface,
        standings: _longTables(),
        onManualRefresh: () async => calls++,
      );

      await tester.fling(find.byType(ListView), const Offset(0, 320), 1000);
      await profileAsync('scenario-settle', tester.pumpAndSettle);

      expect(calls, 1);
      // The rows were never replaced by a loader.
      expect(find.text('Driver 1'), findsOneWidget);
    });

    testWidgets('a historical route refreshes only the selected championship', (
      WidgetTester tester,
    ) async {
      final FakeStandingsRepository repo = _longTables();
      int core = 0;
      await pumpApp(
        tester,
        initialLocation: '/standings/drivers/2024',
        surfaceSize: _tallSurface,
        standings: repo,
        onManualRefresh: () async => core++,
      );
      await _pullToRefresh(tester);
      await profileAsync('scenario-settle', tester.pumpAndSettle);

      expect(repo.driverRefreshSeasons, <int>[2024]);
      expect(repo.constructorRefreshSeasons, isEmpty);
      expect(core, 0, reason: 'no current-season core run for a past season');
    });
  });

  group('accessibility', () {
    testWidgets('a row announces position, name, team, points and wins', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/standings',
        surfaceSize: _tallSurface,
      );
      expect(
        find.bySemanticsLabel(
          'Position 1, Max Verstappen, Red Bull Racing, 241 points, 6 wins, '
          'Championship leader',
        ),
        findsOneWidget,
      );
    });

    testWidgets('the selector exposes selected semantics', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/standings',
        surfaceSize: _tallSurface,
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Drivers').first),
        isSemantics(isSelected: true, isButton: true),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Constructors').first),
        isSemantics(isSelected: false),
      );

      await _selectConstructors(tester);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Constructors').first),
        isSemantics(isSelected: true, isButton: true),
      );
    });

    testWidgets('the app bar has no manual refresh action', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/standings',
        surfaceSize: _tallSurface,
      );
      expect(find.bySemanticsLabel('Refresh standings'), findsNothing);
      expect(find.byIcon(Icons.refresh), findsNothing);
    });

    testWidgets('interactive targets are at least 48 logical pixels', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/standings',
        surfaceSize: _tallSurface,
      );
      for (final Element element
          in find
              .byWidgetPredicate(
                (Widget w) =>
                    w is ConstructorClassificationRow ||
                    w is DriverStandingsCard,
              )
              .evaluate()) {
        expect(
          tester.getSize(find.byWidget(element.widget)).height,
          greaterThanOrEqualTo(48),
        );
      }
      for (final String label in <String>['Drivers', 'Constructors']) {
        final Finder target = find.ancestor(
          of: _segment(label),
          matching: find.byType(GvPrimerFocusTarget),
        );
        expect(tester.getSize(target).height, greaterThanOrEqualTo(48));
      }
      for (final String key in <String>['standings-settings']) {
        final Size size = tester.getSize(find.byKey(ValueKey<String>(key)));
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
      }
    });

    testWidgets('a large text scale keeps position, name and points visible', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/standings',
        surfaceSize: _tallSurface,
        textScale: 2.0,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Max Verstappen'), findsOneWidget);
      expect(find.text('241'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('standings-leader-rank')),
        findsOneWidget,
      );
    });

    testWidgets('Spanish copy and decimal comma render without overflow', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/standings',
        surfaceSize: _tallSurface,
        locale: const Locale('es'),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Clasificaciones'), findsWidgets);
      expect(find.text('Pilotos'), findsWidgets);
      // Locale-aware decimals: a comma in Spanish.
      expect(find.text('232,5'), findsOneWidget);
      expect(find.text('Red Bull Racing'), findsOneWidget);
      expect(find.text('6 victorias'), findsOneWidget);
    });
  });
}
