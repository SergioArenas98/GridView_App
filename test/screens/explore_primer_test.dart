import '../support/runtime_breakdown.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gridview/core/api/errors/api_failure.dart';
import 'package:gridview/core/preferences/preference_values.dart';
import 'package:gridview/core/preferences/preferences_providers.dart';
import 'package:gridview/core/theme/theme.dart';
import 'package:gridview/core/widgets/widgets.dart';
import 'package:gridview/features/circuits/presentation/circuit_detail_screen.dart';
import 'package:gridview/features/constructors/presentation/constructor_detail_screen.dart';
import 'package:gridview/features/drivers/presentation/driver_detail_screen.dart';
import 'package:gridview/features/explore/application/explore_state.dart';
import 'package:gridview/features/explore/application/explore_ui_state.dart';
import 'package:gridview/features/explore/presentation/explore_collection_view.dart';
import 'package:gridview/features/explore/presentation/explore_screen.dart';
import 'package:gridview/features/explore/presentation/widgets/explore_circuit_tile.dart';
import 'package:gridview/features/explore/presentation/widgets/explore_driver_tile.dart';
import 'package:gridview/features/explore/presentation/widgets/explore_entity_row.dart';
import 'package:gridview/features/explore/presentation/widgets/explore_header.dart';
import 'package:gridview/features/explore/presentation/widgets/explore_status.dart';
import 'package:gridview/features/explore/presentation/widgets/explore_team_tile.dart';
import 'package:gridview/features/home/presentation/widgets/home_card_style.dart';
import 'package:gridview/features/shared/domain/entities/enums.dart';
import 'package:gridview/features/shared/domain/entities/media.dart';
import 'package:gridview/features/shared/domain/entities/season_card.dart';
import 'package:gridview/features/shared/domain/entities/sync_state.dart';
import 'package:gridview/features/sync/application/sync_providers.dart';
import 'package:gridview/features/sync/domain/app_sync_state.dart';
import 'package:gridview/features/sync/domain/sync_plan.dart';

import '../support/domain_fixtures.dart';
import '../support/entity_fixtures.dart';
import '../support/fake_entity_repository.dart';
import '../support/media_fixtures.dart';
import '../support/primer_fonts.dart';
import '../support/reachability.dart';
import '../support/router_harness.dart';

/// Explore V1 presentation coverage for
/// Drivers, Teams and Circuits, the labelled data and spoken standing (RK-2),
/// missing-data omission, the resource-scoped status (N-1, N-2, VS-4), the
/// artwork matching, the team tick, large text, keyboard, themes and
/// scroll retention. Routing, deep links and the basic offset round trips stay
/// in `explore_widget_test.dart`.

const Size _tall = Size(390, 1600);

Future<GoRouter> _pump(
  WidgetTester tester, {
  String location = '/explore',
  Size surfaceSize = _tall,
  Locale locale = const Locale('en'),
  double textScale = 1,
  AppThemePreference theme = AppThemePreference.dark,
  bool disableAnimations = true,
  List<SeasonDriverCard> Function(int season)? drivers,
  Stream<List<SeasonDriverCard>> Function(int season)? driversStream,
  List<SeasonTeamCard> Function(int season)? teams,
  List<SeasonCircuitCard> Function(int season)? circuits,
  ResourceSyncState? Function(String key)? metadata,
}) => pumpApp(
  tester,
  initialLocation: location,
  surfaceSize: surfaceSize,
  locale: locale,
  textScale: textScale,
  disableAnimations: disableAnimations,
  preferences: AppPreferences.defaults.copyWith(theme: theme),
  syncMetadata: metadata,
  drivers: FakeDriverRepository(
    cards: driversStream == null
        ? (drivers ?? (int s) => seasonDriverCardsFixture(season: s))
        : null,
    cardsStream: driversStream,
    profile: (int s, String id) => driverProfileFixture(season: s),
  ),
  constructors: FakeConstructorRepository(
    cards: teams ?? (int s) => seasonTeamCardsFixture(season: s),
    profile: (int s, String id) => teamProfileFixture(season: s),
  ),
  circuits: FakeCircuitRepository(
    cards: circuits ?? (int s) => seasonCircuitCardsFixture(season: s),
    profile: (int s, String id) =>
        circuitProfileFixture(season: s, circuitId: id),
  ),
);

/// Only `drivers:2026` is stale (its `staleAfter` long past); every other
/// resource is fresh.
ResourceSyncState? _driversStale(String key) => key == 'drivers:2026'
    ? syncedMetadata(key, staleAfter: DateTime.utc(2000))
    : syncedMetadata(key);

/// No resource of its own; only bootstrap materialized the collections.
ResourceSyncState? _bootstrapOnly(String key) =>
    key == 'bootstrap' ? syncedMetadata(key) : null;

Future<void> _publish(
  WidgetTester tester,
  AppSyncState state, {
  bool settle = true,
}) async {
  containerOf(tester).read(appSyncStateProvider.notifier).publish(state);
  if (settle) {
    await profileAsync('scenario-settle', tester.pumpAndSettle);
  } else {
    await tester.pump();
  }
}

AppSyncState _outcome(String key, ResourceSyncOutcomeKind kind) =>
    AppSyncCompleted(
      trigger: SyncTrigger.foreground,
      outcomes: <ResourceSyncOutcome>[
        ResourceSyncOutcome(
          resourceKey: key,
          kind: kind,
          failure: kind == ResourceSyncOutcomeKind.failed
              ? ApiFailureKind.networkUnavailable
              : null,
        ),
      ],
    );

Finder _segment(String label) => find.descendant(
  of: find.byType(GvPrimerSegmentedControl),
  matching: find.descendant(
    of: find.byType(GvPrimerFocusTarget),
    matching: find.text(label),
  ),
);

Finder _targetOf(Finder of) =>
    find.descendant(of: of, matching: find.byType(GvPrimerFocusTarget)).first;

FocusNode _nodeOf(WidgetTester tester, Finder target) => Focus.of(
  tester.element(
    find.descendant(of: target, matching: find.byType(GestureDetector)).first,
  ),
);

ExploreTeamTile _team(WidgetTester tester, String key) =>
    tester.widget<ExploreTeamTile>(find.byKey(ValueKey<String>(key)));

ExploreCircuitTile _circuit(WidgetTester tester, String key) =>
    tester.widget<ExploreCircuitTile>(find.byKey(ValueKey<String>(key)));

/// Drivers are the discovery grid: one [ExploreDriverTile] per driver.
ExploreDriverTile _tile(WidgetTester tester, String key) =>
    tester.widget<ExploreDriverTile>(find.byKey(ValueKey<String>(key)));

Finder get _list => find
    .descendant(
      of: find.byType(ExploreScreen),
      matching: find.byType(Scrollable),
    )
    .last;

double _offset(WidgetTester tester) =>
    tester.state<ScrollableState>(_list).position.pixels;

List<GvPrimerNotice> _notices(WidgetTester tester) =>
    tester.widgetList<GvPrimerNotice>(find.byType(GvPrimerNotice)).toList();

List<String> _traversal(SemanticsNode node) => <String>[
  if (node.label.isNotEmpty) node.label,
  for (final SemanticsNode child in node.debugListChildrenInOrder(
    DebugSemanticsDumpOrder.traversalOrder,
  ))
    ..._traversal(child),
];

List<SeasonDriverCard> _grid(int season) => <SeasonDriverCard>[
  for (int i = 0; i < 20; i++)
    driverCard(
      season: season,
      order: i,
      driverId: 'driver-${i + 1}',
      name: 'Driver ${i + 1}',
      raceNumber: i + 1,
      teamName: 'Team ${(i ~/ 2) + 1}',
      position: i + 1,
      points: (20 - i) * 10.0,
    ),
];

void main() {
  group('driver cards', () {
    testWidgets(
      'puts identity first and keeps standings in the accessible label',
      (WidgetTester tester) async {
        await _pump(tester);
        final ExploreDriverTile max = _tile(
          tester,
          'explore-driver-max-verstappen',
        );
        expect(max.name, 'Max Verstappen');
        expect(max.team, 'Oracle Red Bull Racing');
        expect(max.number, '1');
        expect(max.teamColor, const Color(0xFF1E41FF));
        expect(max.portrait?.call(160), isNull);
        // The tile leads with identity; nationality and standings are spoken.
        expect(find.text('Dutch'), findsNothing);
        expect(find.text('402.5'), findsNothing);
        expect(
          max.semanticLabel,
          'Max Verstappen, Oracle Red Bull Racing, Number 1, Dutch, Position 2, 402.5 points',
        );
        final ExploreDriverTile col = _tile(
          tester,
          'explore-driver-franco-colapinto',
        );
        expect(col.semanticLabel, contains('0 points'));
        expect(col.semanticLabel, isNot(contains('Position')));
      },
    );

    testWidgets('omits missing affiliations and facts', (
      WidgetTester tester,
    ) async {
      await _pump(tester);
      final ExploreDriverTile unaffiliated = _tile(
        tester,
        'explore-driver-unaffiliated-entrant',
      );
      expect(unaffiliated.team, isNull);
      expect(unaffiliated.number, '55');
      expect(unaffiliated.teamColor, isNull);
      expect(unaffiliated.semanticLabel, 'Unaffiliated Entrant, Number 55');
      final ExploreDriverTile reserve = _tile(
        tester,
        'explore-driver-reserve-entrant',
      );
      expect(reserve.number, isNull);
      expect(reserve.team, isNull);
      expect(reserve.semanticLabel, 'Reserve Entrant');
      expect(find.textContaining('not-synced-team'), findsNothing);
    });

    testWidgets('Spanish: localized number label and spoken points', (
      WidgetTester tester,
    ) async {
      await _pump(tester, locale: const Locale('es'));
      final ExploreDriverTile max = _tile(
        tester,
        'explore-driver-max-verstappen',
      );
      expect(
        max.semanticLabel,
        'Max Verstappen, Oracle Red Bull Racing, Número 1, Dutch, Posición 2, 402,5 puntos',
      );
    });

    testWidgets('each card exposes one labelled details link', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await _pump(tester);
      const String label =
          'Lando Norris, McLaren Formula 1 Team, Number 4, British, Position 1, 460.5 points';
      expect(
        tester.getSemantics(find.bySemanticsLabel(label)),
        isSemantics(label: label, isLink: true, hasTapAction: true),
      );
      expect(find.bySemanticsLabel('Lando Norris'), findsNothing);
      handle.dispose();
    });
  });

  group('team and circuit cards', () {
    testWidgets('teams prefer short names and speak the full season identity', (
      WidgetTester tester,
    ) async {
      await _pump(tester, location: '/explore/teams');
      final ExploreTeamTile alpine = _team(tester, 'explore-team-alpine');
      expect(alpine.name, 'Alpine');
      expect(alpine.context, contains('Power unit Renault'));
      expect(alpine.teamColor, const Color(0xFF0093CC));
      expect(
        alpine.semanticLabel,
        'BWT Alpine Formula One Team, Position 6, 22 points, Power unit Renault, Pierre Gasly, Jack Doohan, Franco Colapinto',
      );
      final ExploreTeamTile redBull = _team(tester, 'explore-team-red-bull');
      expect(redBull.name, 'Oracle Red Bull Racing');
      // One consistent name form: surnames, also where codes exist.
      expect(redBull.lineup, 'Verstappen');
    });

    testWidgets('a team with no additional facts shows its stable name', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        location: '/explore/teams',
        teams: (int s) => [
          teamCard(
            season: s,
            order: 0,
            constructorId: 'bare',
            stableName: 'Bare Test Team',
          ),
        ],
      );
      final ExploreTeamTile bare = _team(tester, 'explore-team-bare');
      expect(bare.name, 'Bare Test Team');
      expect(bare.context, isEmpty);
      expect(bare.lineup, isNull);
      expect(bare.semanticLabel, 'Bare Test Team');
    });

    testWidgets('circuits prioritize location and localized length', (
      WidgetTester tester,
    ) async {
      await _pump(tester, location: '/explore/circuits');
      final ExploreCircuitTile monza = _circuit(
        tester,
        'explore-circuit-monza',
      );
      expect(monza.location, 'Monza, Italy');
      expect(monza.length, '5.793 km');
      expect(
        monza.semanticLabel,
        'Autodromo Nazionale Monza, Monza, Italy, 5.793 km, Italian Grand Prix',
      );
      expect(find.textContaining('Italian Grand Prix'), findsNothing);
      await _pump(
        tester,
        location: '/explore/circuits',
        locale: const Locale('es'),
      );
      expect(_circuit(tester, 'explore-circuit-monza').length, '5,793 km');
    });

    testWidgets('a circuit with no additional facts shows its name', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        location: '/explore/circuits',
        circuits: (int s) => [
          circuitCard(
            season: s,
            order: 1,
            circuitId: 'bare',
            name: 'Bare Test Circuit',
          ),
        ],
      );
      final ExploreCircuitTile bare = _circuit(tester, 'explore-circuit-bare');
      expect(bare.location, isNull);
      expect(bare.length, isNull);
      expect(bare.semanticLabel, 'Bare Test Circuit');
    });
  });

  group('resource-scoped status (N-1, N-2, VS-4)', () {
    testWidgets('refreshing: the progress line, cached rows stay', (
      WidgetTester tester,
    ) async {
      await _pump(tester);
      await _publish(tester, const AppSyncRunning(trigger: SyncTrigger.manual));
      expect(find.byType(ExploreProgressLine), findsOneWidget);
      expect(find.text('Max Verstappen'), findsOneWidget);
      expect(_notices(tester), isEmpty);
    });

    testWidgets('failure alone: the existing "Update failed", alert icon; '
        'cached rows stay', (WidgetTester tester) async {
      await _pump(tester);
      await _publish(
        tester,
        _outcome('drivers:2026', ResourceSyncOutcomeKind.failed),
      );
      expect(_notices(tester).single.cause, GvPrimerNoticeCause.failure);
      expect(_notices(tester).single.message, 'Update failed');
      expect(find.text('Max Verstappen'), findsOneWidget);
    });

    for (final (Locale locale, String text) in const <(Locale, String)>[
      (
        Locale('en'),
        'This data may be out of date — showing the last saved version.',
      ),
      (
        Locale('es'),
        'Estos datos pueden estar desactualizados — mostrando la última '
            'versión guardada.',
      ),
    ]) {
      testWidgets('${locale.languageCode}: stale alone: the established '
          'out-of-date notice (EF-2), clock icon', (WidgetTester tester) async {
        await _pump(tester, locale: locale, metadata: _driversStale);
        expect(_notices(tester).single.cause, GvPrimerNoticeCause.stale);
        expect(_notices(tester).single.message, text);
        expect(find.text('Showing saved data'), findsNothing);
      });
    }

    for (final (Locale locale, String text) in const <(Locale, String)>[
      (Locale('en'), "Couldn't refresh. Saved data may be out of date."),
      (
        Locale('es'),
        'No se pudo actualizar. Los datos guardados pueden estar '
            'desactualizados.',
      ),
    ]) {
      testWidgets('${locale.languageCode}: failure + stale of the same '
          'collection is the one N-2 notice', (WidgetTester tester) async {
        await _pump(tester, locale: locale, metadata: _driversStale);
        await _publish(
          tester,
          _outcome('drivers:2026', ResourceSyncOutcomeKind.failed),
        );
        expect(_notices(tester), hasLength(1));
        expect(_notices(tester).single.cause, GvPrimerNoticeCause.failure);
        expect(_notices(tester).single.message, text);
      });
    }

    testWidgets("one collection's status never reaches another", (
      WidgetTester tester,
    ) async {
      await _pump(tester, location: '/explore/teams', metadata: _driversStale);
      await _publish(
        tester,
        _outcome('drivers:2026', ResourceSyncOutcomeKind.failed),
      );
      expect(_notices(tester), isEmpty, reason: 'drivers is not teams');
      await tester.tap(_segment('Drivers'));
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      expect(_notices(tester), hasLength(1), reason: 'N-2 on drivers only');
    });

    testWidgets('an unrelated core failure is not an Explore notice', (
      WidgetTester tester,
    ) async {
      await _pump(tester);
      await _publish(
        tester,
        _outcome('standings:drivers:2026', ResourceSyncOutcomeKind.failed),
      );
      await _publish(
        tester,
        _outcome('calendar:2026', ResourceSyncOutcomeKind.failed),
      );
      expect(_notices(tester), isEmpty);
    });

    testWidgets('a bootstrap-materialized collection is never called stale '
        'and claims no time', (WidgetTester tester) async {
      await _pump(tester, metadata: _bootstrapOnly);
      expect(find.text('Max Verstappen'), findsOneWidget);
      expect(_notices(tester), isEmpty);
      expect(find.textContaining('Last successful check'), findsNothing);
    });

    testWidgets('an empty synchronized collection is empty, not missing, and '
        'keeps its own notice', (WidgetTester tester) async {
      await _pump(
        tester,
        metadata: _driversStale,
        drivers: (int s) => const <SeasonDriverCard>[],
      );
      expect(find.text('No drivers yet'), findsOneWidget);
      expect(find.byType(ExploreSkeleton), findsNothing);
      expect(
        _notices(tester).single.message,
        'This data may be out of date — showing the last saved version.',
      );
      expect(find.widgetWithText(GvPrimerButton, 'Try again'), findsOneWidget);
    });

    testWidgets('still resolving: the skeleton, never "empty"', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        driversStream: (int s) => const Stream<List<SeasonDriverCard>>.empty(),
      );
      expect(find.byType(ExploreSkeleton), findsOneWidget);
      expect(find.text('No drivers yet'), findsNothing);
      expect(find.byKey(const ValueKey<String>('explore-error')), findsNothing);
    });

    testWidgets('nothing local and a failed first load: the alert error with '
        'a retry, not the skeleton', (WidgetTester tester) async {
      await _pump(
        tester,
        drivers: (int s) => const <SeasonDriverCard>[],
        metadata: (String key) => null,
      );
      await _publish(
        tester,
        _outcome('drivers:2026', ResourceSyncOutcomeKind.failed),
      );
      final GvPrimerEmptyState error = tester.widget<GvPrimerEmptyState>(
        find.byKey(const ValueKey<String>('explore-error')),
      );
      expect(error.glyph, GvPrimerGlyph.alert);
      expect(error.title, "Can't load the drivers");
      expect(find.byType(ExploreSkeleton), findsNothing);
      expect(find.widgetWithText(GvPrimerButton, 'Try again'), findsOneWidget);
    });

    testWidgets('reduced motion: the progress line stands still at 30%', (
      WidgetTester tester,
    ) async {
      await _pump(tester);
      await _publish(tester, const AppSyncRunning(trigger: SyncTrigger.manual));
      final Rect line = tester.getRect(
        find.byKey(const ValueKey<String>('explore-progress')),
      );
      final Rect bar = tester.getRect(
        find.byKey(const ValueKey<String>('explore-progress-bar')),
      );
      expect(bar.left - line.left, closeTo(line.width * 0.3, 0.01));
      expect(bar.width, closeTo(line.width * 0.4, 0.01));
      await tester.pump(const Duration(milliseconds: 700));
      expect(
        tester
            .getRect(find.byKey(const ValueKey<String>('explore-progress-bar')))
            .left,
        bar.left,
      );
    });

    testWidgets('with animations the progress line sweeps', (
      WidgetTester tester,
    ) async {
      await _pump(tester, disableAnimations: false);
      await _publish(
        tester,
        const AppSyncRunning(trigger: SyncTrigger.manual),
        settle: false,
      );
      await tester.pump(const Duration(milliseconds: 100));
      final double first = tester
          .getRect(find.byKey(const ValueKey<String>('explore-progress-bar')))
          .left;
      await tester.pump(const Duration(milliseconds: 500));
      final double later = tester
          .getRect(find.byKey(const ValueKey<String>('explore-progress-bar')))
          .left;
      expect(later, isNot(first));
      // Leave the indeterminate line before the test ends.
      await _publish(
        tester,
        _outcome('drivers:2026', ResourceSyncOutcomeKind.applied),
        settle: false,
      );
      await tester.pump();
      expect(find.byType(ExploreProgressLine), findsNothing);
    });
  });

  group('scroll retention', () {
    testWidgets('background refresh outcomes and Drift emissions never reset '
        'the position', (WidgetTester tester) async {
      final StreamController<List<SeasonDriverCard>> drift =
          StreamController<List<SeasonDriverCard>>.broadcast();
      addTearDown(drift.close);
      await _pump(
        tester,
        surfaceSize: const Size(390, 700),
        driversStream: (int s) => drift.stream,
      );
      drift.add(_grid(2026));
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      await tester.drag(_list, const Offset(0, -500));
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      expect(_offset(tester), greaterThan(0));
      // A tile whose top edge is on screen at this position (grid tiles are
      // taller than half this viewport, so "fully visible" is too strict).
      final Rect viewport = tester.getRect(_list);
      final Key key = find
          .byType(ExploreDriverTile)
          .evaluate()
          .map((Element e) => e.widget.key!)
          .firstWhere((Key k) {
            final Rect r = tester.getRect(find.byKey(k));
            return r.top >= viewport.top && r.top < viewport.bottom;
          });
      final Finder row = find.byKey(key);
      final Rect before = tester.getRect(row);

      await _publish(
        tester,
        _outcome('drivers:2026', ResourceSyncOutcomeKind.applied),
      );
      expect(tester.getRect(row), before);
      await _publish(
        tester,
        _outcome('drivers:2026', ResourceSyncOutcomeKind.failed),
      );
      // The notice is added above, in the scrolling status: the offset grows
      // by its height so the rows on screen stay where they were (EF-1).
      expect(tester.getRect(row), before);
      drift.add(<SeasonDriverCard>[
        ..._grid(2026),
        driverCard(order: 99, driverId: 'late', name: 'Late Entrant'),
      ]);
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      expect(tester.getRect(row), before);
    });

    testWidgets('the selected category survives a detail round trip', (
      WidgetTester tester,
    ) async {
      final GoRouter router = await _pump(tester, location: '/explore/teams');
      await tester.tap(find.text('McLaren Formula 1 Team'));
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      expect(find.byType(ConstructorDetailScreen), findsOneWidget);
      await tester.pageBack();
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      expect(shellLocation(router), '/explore/teams');
      expect(find.text('McLaren Formula 1 Team'), findsOneWidget);
    });

    test('offsets are remembered per category and per season', () {
      final ProviderContainer container = ProviderContainer();
      addTearDown(container.dispose);
      final ExploreUiController ui = container.read(
        exploreUiStateProvider.notifier,
      );
      ui.rememberOffset(
        category: ExploreCategory.drivers,
        season: 2026,
        offset: 300,
      );
      ui.rememberOffset(
        category: ExploreCategory.circuits,
        season: 2026,
        offset: 120,
      );
      ExploreUiState state = container.read(exploreUiStateProvider);
      expect(state.offsetFor(ExploreCategory.drivers, 2026), 300);
      expect(state.offsetFor(ExploreCategory.teams, 2026), 0);
      expect(state.offsetFor(ExploreCategory.circuits, 2026), 120);
      expect(
        state.offsetFor(ExploreCategory.drivers, 2027),
        0,
        reason: 'another season starts at the top',
      );

      ui.rememberOffset(
        category: ExploreCategory.teams,
        season: 2027,
        offset: 50,
      );
      state = container.read(exploreUiStateProvider);
      expect(state.offsetFor(ExploreCategory.teams, 2027), 50);
      expect(
        state.offsetFor(ExploreCategory.drivers, 2027),
        0,
        reason: "the previous season's offsets are dropped",
      );
    });
  });

  group('card artwork', () {
    testWidgets('no media references: no image widgets and aligned names', (
      WidgetTester tester,
    ) async {
      await _pump(tester);
      expect(find.byType(GvRemoteImage), findsNothing);
      expect(find.byType(GvImagePlaceholder), findsNothing);
      // Two columns: every name starts at the same inset inside its own tile.
      final Set<double> insets = <double>{
        for (final Element tile in find.byType(ExploreDriverTile).evaluate())
          tester
                  .getTopLeft(
                    find.descendant(
                      of: find.byWidget(tile.widget),
                      matching: find.byKey(
                        const ValueKey<String>('explore-row-name'),
                      ),
                    ),
                  )
                  .dx -
              tester.getTopLeft(find.byWidget(tile.widget)).dx,
      };
      expect(insets, <double>{12});
    });

    testWidgets('artwork slots only load for rows with a usable owner match', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        drivers: (int s) => <SeasonDriverCard>[
          driverCard(
            season: s,
            order: 0,
            driverId: 'with-media',
            name: 'With Media',
            media: entityMediaOf(<MediaAsset>[
              portraitAsset(id: 'with-media-portrait-v1', owner: 'with-media'),
            ], ownerId: 'with-media'),
          ),
          driverCard(
            season: s,
            order: 1,
            driverId: 'without-media',
            name: 'Without Media',
          ),
          driverCard(
            season: s,
            order: 2,
            driverId: 'wrong-owner',
            name: 'Wrong Owner',
            media: entityMediaOf(
              <MediaAsset>[
                portraitAsset(id: 'other-portrait-v1', owner: 'other'),
              ],
              ownerType: MediaEntityType.driver,
              ownerId: 'other',
            ),
          ),
        ],
      );
      final Finder slots = find.byKey(
        const ValueKey<String>('explore-row-media'),
      );
      expect(slots, findsOneWidget);
      // The photo area spans its tile; the copy keeps its own block below.
      final Rect slot = tester.getRect(slots);
      final Rect withMedia = tester.getRect(
        find.byKey(const ValueKey<String>('explore-driver-with-media')),
      );
      expect(slot.width, withMedia.width);
      expect(slot.height, greaterThan(120));
      expect(find.byType(GvImagePlaceholder), findsNothing);
      expect(find.byKey(GvRemoteImage.pendingPlaceholderKey), findsOneWidget);
      // Names keep one inset whether or not the tile has a portrait.
      double inset(String id, String name) =>
          tester.getTopLeft(find.text(name)).dx -
          tester
              .getTopLeft(find.byKey(ValueKey<String>('explore-driver-$id')))
              .dx;
      expect(
        inset('with-media', 'With Media'),
        inset('without-media', 'Without Media'),
      );
      expect(find.textContaining('portrait'), findsNothing);
      expect(find.textContaining('http'), findsNothing);
    });
  });

  testWidgets(
    'driver cards use distinct team palettes and muted fallback glow',
    (WidgetTester tester) async {
      await _pump(tester);
      final List<ExploreDriverTile> tiles = tester
          .widgetList<ExploreDriverTile>(find.byType(ExploreDriverTile))
          .toList();
      expect(tiles, hasLength(5));
      expect(tiles[0].teamColor, isNot(tiles[1].teamColor));
      // An unaffiliated driver keeps the neutral backdrop.
      expect(tiles.where((t) => t.teamColor == null), isNotEmpty);
      // Without media every tile shows its race number (or initials) as the
      // anchor numeral, never a placeholder icon.
      expect(
        find.byKey(const ValueKey<String>('explore-row-missing')),
        findsNWidgets(5),
      );
      expect(find.byType(GvImagePlaceholder), findsNothing);
    },
  );

  group('keyboard and reading order', () {
    testWidgets('Tab moves between the options; Enter and Space select', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      final GoRouter router = await _pump(tester);
      _nodeOf(
        tester,
        find.ancestor(
          of: _segment('Drivers'),
          matching: find.byType(GvPrimerFocusTarget),
        ),
      ).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(
        FocusManager.instance.primaryFocus,
        _nodeOf(
          tester,
          find.ancestor(
            of: _segment('Teams'),
            matching: find.byType(GvPrimerFocusTarget),
          ),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      expect(shellLocation(router), '/explore/teams');
      expect(
        tester.getSemantics(find.bySemanticsLabel('Teams').first),
        isSemantics(isSelected: true, isButton: true),
      );

      _nodeOf(
        tester,
        find.ancestor(
          of: _segment('Circuits'),
          matching: find.byType(GvPrimerFocusTarget),
        ),
      ).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      expect(shellLocation(router), '/explore/circuits');
      handle.dispose();
    });

    testWidgets('Enter on a focused driver row opens that driver; Space on a '
        'circuit row opens that circuit', (WidgetTester tester) async {
      await _pump(tester);
      _nodeOf(
        tester,
        _targetOf(
          find.byKey(const ValueKey<String>('explore-driver-lando-norris')),
        ),
      ).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      expect(
        tester
            .widget<DriverDetailScreen>(find.byType(DriverDetailScreen))
            .driverId,
        'lando-norris',
      );

      await _pump(tester, location: '/explore/circuits');
      _nodeOf(
        tester,
        _targetOf(find.byKey(const ValueKey<String>('explore-circuit-monza'))),
      ).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      expect(
        tester
            .widget<CircuitDetailScreen>(find.byType(CircuitDetailScreen))
            .circuitId,
        'monza',
      );
    });

    testWidgets('keyboard focus shows the ring on a row and on an option', (
      WidgetTester tester,
    ) async {
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTraditional;
      addTearDown(
        () => FocusManager.instance.highlightStrategy =
            FocusHighlightStrategy.automatic,
      );
      await _pump(tester);
      bool ringVisible(Finder target) => tester
          .widget<GvPrimerFocusRing>(
            find.descendant(
              of: target,
              matching: find.byType(GvPrimerFocusRing),
            ),
          )
          .visible;
      final Finder row = _targetOf(
        find.byKey(const ValueKey<String>('explore-driver-max-verstappen')),
      );
      expect(ringVisible(row), isFalse);
      _nodeOf(tester, row).requestFocus();
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      expect(ringVisible(row), isTrue);

      final Finder teams = find.ancestor(
        of: _segment('Teams'),
        matching: find.byType(GvPrimerFocusTarget),
      );
      _nodeOf(tester, teams).requestFocus();
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      expect(ringVisible(teams), isTrue);
      expect(ringVisible(row), isFalse);
    });

    testWidgets('header reading order: title, Settings, season, category '
        'selector', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await _pump(tester);
      final List<String> labels = _traversal(
        tester.getSemantics(find.byType(ExploreHeader)),
      );
      final List<int> at = <String>[
        'Explore',
        'Open settings',
        '2026 season',
        'Explore category',
        'Drivers',
        'Teams',
        'Circuits',
      ].map(labels.indexOf).toList();
      expect(at.every((int i) => i >= 0), isTrue, reason: '$labels');
      for (int i = 1; i < at.length; i++) {
        expect(at[i], greaterThan(at[i - 1]), reason: '$labels');
      }
      handle.dispose();
    });
  });

  group('themes', () {
    for (final (AppThemePreference pref, GvPrimerRoles roles)
        in <(AppThemePreference, GvPrimerRoles)>[
          (AppThemePreference.dark, GvPrimerRoles.dark),
          (AppThemePreference.light, GvPrimerRoles.light),
        ]) {
      testWidgets('${pref.wire}: page colour and opaque pinned header', (
        WidgetTester tester,
      ) async {
        await _pump(tester, theme: pref);
        final Scaffold scaffold = tester.widget<Scaffold>(
          find
              .descendant(
                of: find.byType(ExploreScreen),
                matching: find.byType(Scaffold),
              )
              .first,
        );
        expect(
          scaffold.backgroundColor,
          pref == AppThemePreference.dark ? homeDarkPage : roles.surface.page,
        );
        final DecoratedBox header = tester.widget<DecoratedBox>(
          find
              .descendant(
                of: find.byType(ExploreHeader),
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        final Color headerColor = (header.decoration as BoxDecoration).color!;
        expect(
          headerColor,
          pref == AppThemePreference.dark ? homeDarkHeader : roles.surface.page,
        );
      });
    }

    testWidgets('switching Dark → Light at runtime keeps the category and the '
        'offset', (WidgetTester tester) async {
      await _pump(
        tester,
        surfaceSize: const Size(390, 700),
        location: '/explore/teams',
        teams: (int s) => <SeasonTeamCard>[
          for (int i = 0; i < 12; i++)
            teamCard(
              season: s,
              order: i,
              constructorId: 'team-$i',
              stableName: 'Team ${i + 1}',
              position: i + 1,
              points: (12 - i) * 10.0,
            ),
        ],
      );
      await tester.drag(_list, const Offset(0, -300));
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      final double before = _offset(tester);
      expect(before, greaterThan(0));
      await containerOf(tester)
          .read(appPreferencesProvider.notifier)
          .setTheme(AppThemePreference.light);
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      expect(
        tester
            .widget<Scaffold>(
              find
                  .descendant(
                    of: find.byType(ExploreScreen),
                    matching: find.byType(Scaffold),
                  )
                  .first,
            )
            .backgroundColor,
        GvPrimerRoles.light.surface.page,
      );
      expect(find.text('Max Verstappen'), findsNothing);
      expect(_offset(tester), closeTo(before, 0.5));
    });
  });

  group('large text (320×693 @200%)', () {
    for (final Locale locale in const <Locale>[Locale('en'), Locale('es')]) {
      testWidgets(
        '${locale.languageCode}: the selector stays on one '
        'line with 48dp options; the driver and circuit names lead their cards',
        (WidgetTester tester) async {
          await loadArchivo(tester);
          await _pump(
            tester,
            surfaceSize: const Size(320, 693),
            locale: locale,
            textScale: 2,
          );
          expect(tester.takeException(), isNull);
          final List<Rect> options = <Rect>[
            for (final Element e
                in find
                    .descendant(
                      of: find.byType(GvPrimerSegmentedControl),
                      matching: find.byType(GvPrimerFocusTarget),
                    )
                    .evaluate())
              tester.getRect(find.byWidget(e.widget)),
          ];
          expect(options, hasLength(3));
          expect(
            options.map((Rect r) => r.top).toSet(),
            hasLength(1),
            reason: 'one line, never stacked',
          );
          for (final Rect r in options) {
            expect(r.height, greaterThanOrEqualTo(48));
          }
          final Finder max = find.byKey(
            const ValueKey<String>('explore-driver-max-verstappen'),
          );
          // Discovery tile: the number and the whole name are both shown, inside
          // the tile and never on top of each other (the single-column tile puts
          // the copy beside the photo, so the number may sit beside the name).
          final Rect tile = tester.getRect(max);
          final Rect maxName = tester.getRect(
            find.descendant(
              of: max,
              matching: find.byKey(const ValueKey<String>('explore-row-name')),
            ),
          );
          final Rect maxNumber = tester.getRect(
            find.descendant(
              of: max,
              matching: find.byKey(const ValueKey<String>('explore-row-fig')),
            ),
          );
          expect(maxName.overlaps(maxNumber), isFalse);
          expect(maxName.bottom, lessThanOrEqualTo(tile.bottom));

          // At 200% the selector is one scrolling line, so the option is
          // scrolled into view first, as a user would.
          final Finder circuits = _segment(
            locale.languageCode == 'es' ? 'Circuitos' : 'Circuits',
          );
          await tester.ensureVisible(circuits);
          await profileAsync('scenario-settle', tester.pumpAndSettle);
          await tester.tap(circuits);
          await profileAsync('scenario-settle', tester.pumpAndSettle);
          final Finder monza = find.byKey(
            const ValueKey<String>('explore-circuit-monza'),
          );
          final Rect fig = tester.getRect(
            find.descendant(
              of: monza,
              matching: find.byKey(const ValueKey<String>('explore-row-fig')),
            ),
          );
          final Rect name = tester.getRect(
            find.descendant(
              of: monza,
              matching: find.byKey(const ValueKey<String>('explore-row-name')),
            ),
          );
          expect(fig.top, greaterThan(name.bottom));
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('status placement (owner-approved EF-1)', () {
    for (final Locale locale in const <Locale>[Locale('en'), Locale('es')]) {
      for (final (Size size, double scale) in const <(Size, double)>[
        (Size(390, 844), 1),
        (Size(320, 693), 2),
      ]) {
        for (final AppThemePreference theme in const <AppThemePreference>[
          AppThemePreference.dark,
          AppThemePreference.light,
        ]) {
          final String name =
              '${locale.languageCode} ${size.width.toInt()}@'
              '${(scale * 100).toInt()}% ${theme.wire}';
          testWidgets('$name: title, season and selector pinned; '
              'progress and N-2 scroll before the rows; last row clears '
              'the navigation', (WidgetTester tester) async {
            await loadArchivo(tester);
            await _pump(
              tester,
              surfaceSize: size,
              locale: locale,
              textScale: scale,
              theme: theme,
              drivers: _grid,
              metadata: (String key) => key == 'drivers:2026'
                  ? syncedMetadata(
                      key,
                      lastSuccessAt: DateTime.utc(2026, 7, 18, 9, 5),
                      staleAfter: DateTime.utc(2000),
                    )
                  : syncedMetadata(key),
            );
            await _publish(
              tester,
              _outcome('drivers:2026', ResourceSyncOutcomeKind.failed),
            );
            expect(tester.takeException(), isNull);
            final Rect header = tester.getRect(find.byType(ExploreHeader));
            final Rect nav = tester.getRect(find.byType(GvPrimerBottomNav));
            // The pinned share: title, season and selector only.
            expect(
              header.height / size.height,
              lessThan(scale == 1 ? 0.20 : 0.42),
              reason: name,
            );
            expect(
              find.descendant(
                of: find.byType(ExploreHeader),
                matching: find.byType(GvPrimerNotice),
              ),
              findsNothing,
            );
            final Finder status = find.byKey(
              const ValueKey<String>('explore-status'),
            );
            final Rect statusAt = tester.getRect(status);
            expect(statusAt.top, greaterThanOrEqualTo(header.bottom));
            expect(
              find.descendant(of: _list, matching: find.byType(GvPrimerNotice)),
              findsOneWidget,
              reason: 'the N-2 notice is inside the scrolling list',
            );
            // The status block is readable: whole when it fits, otherwise
            // (Spanish at 320 @200%, ≈279px against a 251px list) every line
            // of it can be scrolled whole into view. It scrolls with the rows
            // (EF-1), never behind the navigation.
            await expectReachable(
              tester,
              target: status,
              scrollable: _list,
              header: find.byType(ExploreHeader),
              navigation: find.byType(GvPrimerBottomNav),
              reason: '$name status',
            );
            tester.state<ScrollableState>(_list).position.jumpTo(0);
            await profileAsync('scenario-settle', tester.pumpAndSettle);
            // Step 55C.15R (owner decision D1): at 320 @200% the approved
            // 2 × 2 navigation leaves no room for the first row under the
            // Spanish status block on opening, so "the first row sits right
            // under the status" became "the rows follow the status and are
            // reachable": the first row is scrolled to, whole, after the
            // status and tappable; then the last one.
            final Finder firstRow = find.byKey(
              const ValueKey<String>('explore-driver-driver-1'),
            );
            await expectReachable(
              tester,
              target: firstRow,
              scrollable: _list,
              header: find.byType(ExploreHeader),
              navigation: find.byType(GvPrimerBottomNav),
              reason: '$name first row',
            );
            if (status.evaluate().isNotEmpty) {
              expect(
                tester.getRect(firstRow).top,
                greaterThanOrEqualTo(tester.getRect(status).bottom),
                reason: 'the rows follow the status',
              );
            }

            await scrollToEnd(tester, _list);
            expect(tester.takeException(), isNull);
            expect(tester.getRect(find.byType(ExploreHeader)), header);
            expect(
              status.evaluate().isEmpty ||
                  tester.getRect(status).top < statusAt.top,
              isTrue,
              reason: 'the status moves with the rows',
            );
            final Rect last = tester.getRect(
              find.byKey(const ValueKey<String>('explore-driver-driver-20')),
            );
            expect(last.bottom, lessThanOrEqualTo(nav.top), reason: name);
            await expectReachable(
              tester,
              target: find.byKey(
                const ValueKey<String>('explore-driver-driver-20'),
              ),
              scrollable: _list,
              header: find.byType(ExploreHeader),
              navigation: find.byType(GvPrimerBottomNav),
              reason: '$name last row',
            );
          });
        }
      }
    }

    testWidgets('reading order: selector, notice, then the rows', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await _pump(
        tester,
        metadata: (String key) => key == 'drivers:2026'
            ? syncedMetadata(
                key,
                lastSuccessAt: DateTime.utc(2026, 7, 18, 9, 5),
                staleAfter: DateTime.utc(2000),
              )
            : syncedMetadata(key),
      );
      await _publish(
        tester,
        _outcome('drivers:2026', ResourceSyncOutcomeKind.failed),
      );
      final List<String> labels = _traversal(
        tester.getSemantics(find.byType(ExploreScreen)),
      );
      final int selector = labels.indexOf('Circuits');
      final int notice = labels.indexWhere(
        (String l) => l.contains("Couldn't refresh"),
      );
      final int row = labels.indexWhere(
        (String l) => l.startsWith('Max Verstappen'),
      );
      expect(
        <int>[selector, notice, row].every((int i) => i >= 0),
        isTrue,
        reason: '$labels',
      );
      expect(selector, lessThan(notice));
      expect(notice, lessThan(row));
      handle.dispose();
    });

    testWidgets('scrolled into the list: a failure appearing, a refresh '
        'starting and a success clearing it never move the rows on screen', (
      WidgetTester tester,
    ) async {
      await _pump(tester, surfaceSize: const Size(390, 700), drivers: _grid);
      final Finder row = find.byKey(
        const ValueKey<String>('explore-driver-driver-6'),
      );
      await tester.scrollUntilVisible(row, 140, scrollable: _list);
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      final Rect before = tester.getRect(row);

      await _publish(
        tester,
        _outcome('drivers:2026', ResourceSyncOutcomeKind.failed),
      );
      // Built just above the viewport (in the cache extent), so the
      // correction path is the one exercised.
      expect(find.byType(GvPrimerNotice, skipOffstage: false), findsOneWidget);
      expect(tester.getRect(row), before);

      await _publish(
        tester,
        const AppSyncRunning(trigger: SyncTrigger.manual),
        settle: false,
      );
      await tester.pump();
      expect(tester.getRect(row), before);
      await _publish(
        tester,
        _outcome('drivers:2026', ResourceSyncOutcomeKind.applied),
      );
      expect(find.byType(GvPrimerNotice, skipOffstage: false), findsNothing);
      expect(
        find.byType(ExploreProgressLine, skipOffstage: false),
        findsNothing,
      );
      expect(tester.getRect(row), before);

      // The remembered offset follows the corrected position, so a category
      // round trip restores exactly this view.
      expect(
        containerOf(
          tester,
        ).read(exploreUiStateProvider).offsetFor(ExploreCategory.drivers, 2026),
        closeTo(_offset(tester), 0.01),
      );
      await tester.tap(_segment('Teams'));
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      await tester.tap(_segment('Drivers'));
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      expect(tester.getRect(row), before);
    });

    testWidgets('at the top: a new notice is revealed above the rows', (
      WidgetTester tester,
    ) async {
      await _pump(tester, drivers: _grid);
      final Finder row = find.byKey(
        const ValueKey<String>('explore-driver-driver-1'),
      );
      final double before = tester.getRect(row).top;
      await _publish(
        tester,
        _outcome('drivers:2026', ResourceSyncOutcomeKind.failed),
      );
      expect(_offset(tester), 0);
      final Rect notice = tester.getRect(find.byType(GvPrimerNotice));
      expect(notice.bottom, lessThanOrEqualTo(tester.getRect(row).top));
      expect(tester.getRect(row).top, greaterThan(before));
    });

    testWidgets('all three categories keep independent offsets with a status '
        'present', (WidgetTester tester) async {
      await _pump(
        tester,
        surfaceSize: const Size(390, 700),
        metadata: (String key) =>
            syncedMetadata(key, staleAfter: DateTime.utc(2000)),
        drivers: _grid,
        teams: (int s) => <SeasonTeamCard>[
          for (int i = 0; i < 12; i++)
            teamCard(
              season: s,
              order: i,
              constructorId: 'team-$i',
              stableName: 'Team ${i + 1}',
            ),
        ],
        circuits: (int s) => <SeasonCircuitCard>[
          for (int i = 0; i < 14; i++)
            circuitCard(
              season: s,
              order: i + 1,
              circuitId: 'circuit-$i',
              name: 'Circuit ${i + 1}',
              locality: 'City ${i + 1}',
            ),
        ],
      );
      expect(find.byType(GvPrimerNotice), findsOneWidget);
      final Map<String, double> at = <String, double>{};
      for (final (String label, double drag) in const <(String, double)>[
        ('Drivers', -300),
        ('Teams', -150),
        ('Circuits', -220),
      ]) {
        await tester.tap(_segment(label));
        await profileAsync('scenario-settle', tester.pumpAndSettle);
        expect(_offset(tester), 0, reason: 'a fresh list starts at the top');
        await tester.drag(_list, Offset(0, drag));
        await profileAsync('scenario-settle', tester.pumpAndSettle);
        at[label] = _offset(tester);
        expect(at[label], greaterThan(0));
      }
      for (final String label in const <String>[
        'Teams',
        'Drivers',
        'Circuits',
        'Teams',
      ]) {
        await tester.tap(_segment(label));
        await profileAsync('scenario-settle', tester.pumpAndSettle);
        expect(_offset(tester), closeTo(at[label]!, 0.5), reason: label);
      }
    });
  });

  group('no last-successful-check caption', () {
    testWidgets('no collection shows a check time', (
      WidgetTester tester,
    ) async {
      final DateTime drivers = DateTime.utc(2026, 7, 18, 9, 5);
      final DateTime teams = DateTime.utc(2026, 7, 18, 11, 45);
      await _pump(
        tester,
        metadata: (String key) => switch (key) {
          'drivers:2026' => syncedMetadata(key, lastSuccessAt: drivers),
          'constructors:2026' => syncedMetadata(key, lastSuccessAt: teams),
          'circuits:2026' => null,
          _ => syncedMetadata(key),
        },
      );
      expect(find.textContaining('Last successful check'), findsNothing);
      await tester.tap(_segment('Teams'));
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      expect(find.textContaining('Last successful check'), findsNothing);
      await tester.tap(_segment('Circuits'));
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      expect(
        find.byKey(const ValueKey<String>('explore-freshness')),
        findsNothing,
      );
    });

    testWidgets('while refreshing, only the progress line shows', (
      WidgetTester tester,
    ) async {
      final DateTime drivers = DateTime.utc(2026, 7, 18, 9, 5);
      await _pump(
        tester,
        metadata: (String key) => syncedMetadata(key, lastSuccessAt: drivers),
      );
      await _publish(tester, const AppSyncRunning(trigger: SyncTrigger.manual));
      expect(find.textContaining('Last successful check'), findsNothing);
      expect(find.byType(ExploreProgressLine), findsOneWidget);
    });
  });

  testWidgets('loading placeholders align with the collection cards', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      driversStream: (int s) => const Stream<List<SeasonDriverCard>>.empty(),
    );
    final Finder blocks = find.descendant(
      of: find.byType(ExploreSkeleton),
      matching: find.byType(GvPrimerSkeleton),
    );
    expect(blocks, findsNWidgets(12));
    expect(find.byType(GvRemoteImage), findsNothing);
    final double start = GvPrimerLayout.gutter + ExploreEntityRow.textInset;
    expect(tester.getTopLeft(blocks.at(0)).dx, start);
    expect(tester.getTopLeft(blocks.at(1)).dx, start);
    expect(
      tester.getSize(blocks.at(0)).width,
      greaterThan(tester.getSize(blocks.at(1)).width),
    );
    expect(
      tester
          .getSize(find.byKey(const ValueKey<String>('explore-skeleton-row-0')))
          .height,
      ExploreCardKind.driver.height,
    );
  });

  group('responsive matrix (EN/ES × 390@100% / 320@200% × Dark/Light × '
      'categories)', () {
    for (final Locale locale in const <Locale>[Locale('en'), Locale('es')]) {
      for (final (Size size, double scale) in const <(Size, double)>[
        (Size(390, 844), 1),
        (Size(320, 693), 2),
      ]) {
        for (final AppThemePreference theme in const <AppThemePreference>[
          AppThemePreference.dark,
          AppThemePreference.light,
        ]) {
          for (final (String location, String lastKey)
              in const <(String, String)>[
                ('/explore/drivers', 'explore-driver-reserve-entrant'),
                ('/explore/teams', 'explore-team-red-bull'),
                ('/explore/circuits', 'explore-circuit-spa-francorchamps'),
              ]) {
            final String name =
                '${locale.languageCode} ${size.width.toInt()}@'
                '${(scale * 100).toInt()}% ${theme.wire} $location';
            testWidgets('$name: no overflow; header above the navigation; '
                'the last row clears the navigation', (
              WidgetTester tester,
            ) async {
              await loadArchivo(tester);
              await _pump(
                tester,
                location: location,
                surfaceSize: size,
                locale: locale,
                textScale: scale,
                theme: theme,
              );
              expect(tester.takeException(), isNull);
              final Rect header = tester.getRect(find.byType(ExploreHeader));
              final Rect nav = tester.getRect(find.byType(GvPrimerBottomNav));
              expect(header.bottom, lessThan(nav.top), reason: name);
              for (int i = 0; i < 3; i++) {
                final ScrollPosition p = tester
                    .state<ScrollableState>(_list)
                    .position;
                p.jumpTo(p.maxScrollExtent);
                await profileAsync('scenario-settle', tester.pumpAndSettle);
              }
              expect(tester.takeException(), isNull);
              final Rect last = tester.getRect(
                find.byKey(ValueKey<String>(lastKey)),
              );
              expect(last.bottom, lessThanOrEqualTo(nav.top), reason: name);
              // Step 55C.15R (owner decision D1): at 320 @200% a circuit row
              // (≈293px) is taller than the list left by the approved 2 × 2
              // navigation (251px), so "the whole last row is in view" cannot
              // hold. The row must still be traversable: every line of its
              // text and its media slot can be scrolled whole into view, and
              // its one action (the row) takes a tap. A row that fits keeps
              // the original whole-row check.
              final Finder lastRow = find.byKey(ValueKey<String>(lastKey));
              final Rect area = visibleListArea(
                tester,
                scrollable: _list,
                header: find.byType(ExploreHeader),
                navigation: find.byType(GvPrimerBottomNav),
              );
              // The list's own bottom padding (the gap above the navigation
              // at the end of the scroll) counts: the row never sits flush.
              final double bottomGap = nav.top - last.bottom;
              if (last.height + bottomGap <= area.height) {
                expect(last.top, greaterThanOrEqualTo(header.bottom));
              }
              await expectReachable(
                tester,
                target: lastRow,
                scrollable: _list,
                header: find.byType(ExploreHeader),
                navigation: find.byType(GvPrimerBottomNav),
                reason: '$name last row',
              );
              expect(tester.takeException(), isNull);
            });
          }
        }
      }
    }

    testWidgets('es 320@200% with the N-2 notice: no overflow and the last '
        'row stays reachable', (WidgetTester tester) async {
      await loadArchivo(tester);
      await _pump(
        tester,
        surfaceSize: const Size(320, 693),
        locale: const Locale('es'),
        textScale: 2,
        metadata: _driversStale,
      );
      await _publish(
        tester,
        _outcome('drivers:2026', ResourceSyncOutcomeKind.failed),
      );
      expect(tester.takeException(), isNull);
      for (int i = 0; i < 3; i++) {
        final ScrollPosition p = tester.state<ScrollableState>(_list).position;
        p.jumpTo(p.maxScrollExtent);
        await profileAsync('scenario-settle', tester.pumpAndSettle);
      }
      final Rect nav = tester.getRect(find.byType(GvPrimerBottomNav));
      expect(
        tester
            .getRect(
              find.byKey(
                const ValueKey<String>('explore-driver-reserve-entrant'),
              ),
            )
            .bottom,
        lessThanOrEqualTo(nav.top),
      );
    });
  });
}
