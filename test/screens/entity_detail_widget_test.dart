import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/core/api/errors/api_failure.dart';
import 'package:gridview/features/calendar/presentation/grand_prix_detail_screen.dart';
import 'package:gridview/features/constructors/presentation/constructor_detail_screen.dart';
import 'package:gridview/features/drivers/presentation/driver_detail_screen.dart';
import 'package:gridview/features/shared/domain/entities/entity_profile.dart';
import 'package:gridview/features/shared/domain/entities/enums.dart';
import 'package:gridview/features/shared/domain/entities/season_card.dart';
import 'package:gridview/features/shared/domain/entities/standing.dart';
import 'package:gridview/features/shared/domain/entities/sync_state.dart';
import 'package:gridview/features/shared/domain/refresh_result.dart';
import 'package:gridview/features/standings/application/standings_state.dart';
import 'package:gridview/features/standings/presentation/standings_screen.dart';

import '../support/entity_fixtures.dart';
import '../support/fake_entity_repository.dart';
import '../support/router_harness.dart';

const Size _tallSurface = Size(400, 2400);

/// No resource has ever synchronised, so nothing is materialized and a profile
/// that is nonetheless present is a **partial**, collection-derived one.
ResourceSyncState? _neverSynced(String key) => null;

/// The circuit name as rendered. Step 55C.11: the Primer sheet keeps a
/// short hyphenated word whole with a word joiner (U+2060) after its hyphen,
/// so the visible text is compared with the joiner removed.
Finder _circuitName(String name) => find.byWidgetPredicate(
  (Widget w) => w is Text && w.data?.replaceAll('⁠', '') == name,
);

/// A name as read: the Red Horizon profile hero sets given and family name on
/// separate lines.
Finder _name(String name) => find.byWidgetPredicate(
  (Widget w) =>
      w is Text &&
      (w.data ?? w.textSpan?.toPlainText())?.replaceAll(RegExp(r'\s+'), ' ') ==
          name,
);

/// Whether a statistic [label] is shown with [value] in the same cell.
bool _stat(WidgetTester tester, String label, String value) {
  for (final Element element in find.text(label).evaluate()) {
    bool found = false;
    element.visitAncestorElements((Element ancestor) {
      if (ancestor.widget is! Flex) return true;
      found = find
          .descendant(
            of: find.byElementPredicate((Element e) => e == ancestor),
            matching: find.text(value),
          )
          .evaluate()
          .isNotEmpty;
      return false;
    });
    if (found) return true;
  }
  return false;
}

void main() {
  group('driver detail', () {
    testWidgets('renders a complete profile with no placeholder data', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/drivers/max-verstappen',
        surfaceSize: _tallSurface,
      );

      expect(find.byType(DriverDetailScreen), findsOneWidget);
      expect(_name('Max Verstappen'), findsOneWidget);
      expect(find.text('Oracle Red Bull Racing'), findsWidgets);
      expect(find.text('Dutch'), findsWidgets);
      expect(find.text('Hasselt, Belgium'), findsOneWidget);
      // Fractional points survive.
      expect(find.text('402.5'), findsOneWidget);
      expect(_stat(tester, 'Wins', '7'), isTrue);

      // No technical identifier and no placeholder copy.
      expect(find.text('Identifier'), findsNothing);
      expect(find.textContaining('max-verstappen'), findsNothing);
      expect(find.text('Profile placeholder'), findsNothing);
    });

    testWidgets('a partial profile renders without claiming detail freshness', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/drivers/max-verstappen',
        surfaceSize: _tallSurface,
        syncMetadata: _neverSynced,
        drivers: FakeDriverRepository(
          profile: (int s, String id) =>
              partialDriverProfileFixture(season: s, driverId: id),
        ),
      );

      expect(_name('Max Verstappen'), findsOneWidget);
      expect(
        find.text('Some profile information is unavailable'),
        findsOneWidget,
      );
      // Unknown facts are omitted, never shown as empty rows or zeros.
      expect(find.text('Nationality'), findsNothing);
      expect(find.text('Born'), findsNothing);
      expect(find.text('Position'), findsNothing);
    });

    testWidgets('a missing biography, birth data and standing stay hidden', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/drivers/lando-norris',
        surfaceSize: _tallSurface,
        drivers: FakeDriverRepository(
          profile: (int s, String id) => driverProfileFixture(
            season: s,
            driverId: id,
            name: 'Lando Norris',
            biography: null,
            dateOfBirth: null,
            placeOfBirth: null,
            nationality: null,
            permanentNumber: null,
            withStanding: false,
          ),
        ),
      );

      expect(_name('Lando Norris'), findsOneWidget);
      expect(find.text('Born'), findsNothing);
      expect(find.text('Place of birth'), findsNothing);
      expect(find.text('Nationality'), findsNothing);
      expect(find.text('Permanent number'), findsNothing);
      expect(find.text('Position'), findsNothing);
      // The screen is still useful: the season's team is present.
      expect(find.text('Team'), findsOneWidget);
    });

    testWidgets(
      'no team association shows no team section or fabricated name',
      (WidgetTester tester) async {
        await pumpApp(
          tester,
          initialLocation: '/drivers/unaffiliated',
          surfaceSize: _tallSurface,
          drivers: FakeDriverRepository(
            profile: (int s, String id) => driverProfileFixture(
              season: s,
              driverId: id,
              name: 'Unaffiliated Entrant',
              participations: <DriverParticipation>[
                participation(
                  season: s,
                  driverId: id,
                  constructorId: 'not-synced-team',
                ),
              ],
              withStanding: false,
            ),
          ),
        );

        expect(_name('Unaffiliated Entrant'), findsOneWidget);
        expect(find.textContaining('not-synced-team'), findsNothing);
        expect(find.textContaining('Not Synced'), findsNothing);
        // Red Horizon omits the Team section and its Constructor action.
        expect(find.text('Team'), findsNothing);
        expect(find.text('Constructor'), findsNothing);
      },
    );

    testWidgets('only the span covering the round is presented as the team', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/drivers/franco-colapinto',
        surfaceSize: _tallSurface,
        drivers: FakeDriverRepository(
          profile: (int s, String id) => driverProfileFixture(
            season: s,
            driverId: id,
            name: 'Franco Colapinto',
            participations: <DriverParticipation>[
              participation(
                season: s,
                driverId: id,
                constructorId: 'alpine',
                teamName: 'BWT Alpine Formula One Team',
                startRound: 7,
              ),
              participation(
                season: s,
                driverId: id,
                constructorId: 'williams',
                teamName: 'Williams Racing',
                endRound: 6,
                entryId: 'span-2',
              ),
            ],
            withStanding: false,
          ),
        ),
      );

      // Red Horizon (approved Driver Profile): the relevant affiliation is the
      // span covering the round (12 in these fixtures), never a flattened
      // season or an earlier team.
      expect(find.text('BWT Alpine Formula One Team'), findsWidgets);
      expect(find.textContaining('Round 12'), findsOneWidget);
      expect(find.textContaining('Williams'), findsNothing);
    });

    testWidgets(
      'a span with no observed boundary never reads as a full season',
      (WidgetTester tester) async {
        await pumpApp(
          tester,
          initialLocation: '/drivers/max-verstappen',
          surfaceSize: _tallSurface,
          drivers: FakeDriverRepository(
            profile: (int s, String id) => driverProfileFixture(
              season: s,
              driverId: id,
              name: 'Max Verstappen',
              participations: <DriverParticipation>[
                participation(
                  season: s,
                  driverId: id,
                  constructorId: 'red-bull',
                  teamName: 'Oracle Red Bull Racing',
                ),
              ],
              withStanding: false,
            ),
          ),
        );

        expect(find.text('Oracle Red Bull Racing'), findsWidgets);
        expect(find.textContaining('Full season'), findsNothing);
      },
    );

    testWidgets('a reserve entry names its team, never a blank or an id', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/drivers/reserve',
        surfaceSize: _tallSurface,
        drivers: FakeDriverRepository(
          profile: (int s, String id) => driverProfileFixture(
            season: s,
            driverId: id,
            name: 'Reserve Entrant',
            participations: <DriverParticipation>[
              participation(
                season: s,
                driverId: id,
                constructorId: 'alpine',
                teamName: 'BWT Alpine Formula One Team',
                role: DriverRole.reserve,
              ),
            ],
            withStanding: false,
          ),
        ),
      );
      // The approved layout does not show the participation role (listed as
      // a remaining limitation); the team is still named, never an id.
      expect(find.text('BWT Alpine Formula One Team'), findsWidgets);
      expect(find.textContaining('alpine'), findsNothing);
      expect(find.textContaining('reserve'), findsNothing);
    });

    testWidgets(
      'an unranked entrant with zero statistics shows no false position',
      (WidgetTester tester) async {
        await pumpApp(
          tester,
          initialLocation: '/drivers/zero',
          surfaceSize: _tallSurface,
          drivers: FakeDriverRepository(
            profile: (int s, String id) => driverProfileFixture(
              season: s,
              driverId: id,
              name: 'Zero Points',
              standing: DriverStanding(
                season: s,
                driverId: id,
                points: 0,
                wins: 0,
              ),
            ),
          ),
        );

        // No position is published, so none is shown; confirmed zeros are.
        expect(find.text('Position'), findsNothing);
        expect(_stat(tester, 'Points', '0'), isTrue, reason: 'a known zero');
        expect(_stat(tester, 'Wins', '0'), isTrue, reason: 'a known zero');
        // Podiums was never supplied, so it is absent rather than zero.
        expect(find.text('Podiums'), findsNothing);
      },
    );

    testWidgets('a definitive not-found renders a controlled state', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/drivers/ghost',
        surfaceSize: _tallSurface,
        drivers: FakeDriverRepository(
          onRefreshDetail: (String id, int s) async =>
              const RefreshFailure(ApiFailure(kind: ApiFailureKind.notFound)),
        ),
      );
      expect(find.text('Not available'), findsOneWidget);
      expect(find.textContaining('ghost'), findsNothing);
    });

    testWidgets('a 404 with a real summary keeps the content visible', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/drivers/max-verstappen',
        surfaceSize: _tallSurface,
        drivers: FakeDriverRepository(
          profile: (int s, String id) =>
              partialDriverProfileFixture(season: s, driverId: id),
          onRefreshDetail: (String id, int s) async =>
              const RefreshFailure(ApiFailure(kind: ApiFailureKind.notFound)),
        ),
      );
      expect(_name('Max Verstappen'), findsOneWidget);
      expect(
        find.text('Some profile information is unavailable'),
        findsOneWidget,
      );
      expect(find.text('Not available'), findsNothing);
    });

    testWidgets('a transient failure with no content offers a retry', (
      WidgetTester tester,
    ) async {
      final FakeDriverRepository drivers = FakeDriverRepository(
        onRefreshDetail: (String id, int s) async => const RefreshFailure(
          ApiFailure(kind: ApiFailureKind.networkUnavailable),
        ),
      );
      await pumpApp(
        tester,
        initialLocation: '/drivers/someone',
        surfaceSize: _tallSurface,
        drivers: drivers,
      );
      expect(find.text("Can't load this profile"), findsOneWidget);
      expect(drivers.detailRefreshCount, 1);

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(drivers.detailRefreshCount, 2);
    });

    testWidgets('a non-blocking failure keeps cached content visible', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/drivers/max-verstappen',
        surfaceSize: _tallSurface,
        drivers: FakeDriverRepository(
          profile: (int s, String id) =>
              driverProfileFixture(season: s, driverId: id),
          onRefreshDetail: (String id, int s) async => const RefreshFailure(
            ApiFailure(kind: ApiFailureKind.networkUnavailable),
          ),
        ),
      );
      expect(_name('Max Verstappen'), findsOneWidget);
      expect(find.text('Update failed'), findsOneWidget);
    });

    testWidgets('the hero name is a semantic heading', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await pumpApp(
        tester,
        initialLocation: '/drivers/max-verstappen',
        surfaceSize: _tallSurface,
      );
      expect(
        tester
            .getSemantics(_name('Max Verstappen'))
            .getSemanticsData()
            .flagsCollection
            .isHeader,
        isTrue,
      );
      handle.dispose();
    });

    testWidgets('large text does not break the layout', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/drivers/max-verstappen',
        surfaceSize: _tallSurface,
        textScale: 2.0,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('team detail', () {
    testWidgets('renders season branding, facts and the round line-up', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/constructors/alpine',
        surfaceSize: _tallSurface,
      );

      expect(find.text('BWT Alpine Formula One Team'), findsWidgets);
      expect(
        find.textContaining('Alpine'),
        findsWidgets,
        reason: 'the stable identity remains visible as a fallback',
      );
      expect(find.text('Renault'), findsOneWidget);
      expect(find.text('Enstone, United Kingdom'), findsOneWidget);
      expect(find.text('A526'), findsOneWidget);

      // Red Horizon (approved Constructor Profile): Drivers lists the spans
      // covering the round (12 here), with their observed boundary. Jack
      // Doohan's span ended at round 6, so he is not listed for round 12.
      expect(find.text('2026 · Round 12'), findsOneWidget);
      expect(find.text('Pierre Gasly'), findsOneWidget);
      expect(find.text('Franco Colapinto'), findsOneWidget);
      expect(find.textContaining(RegExp(r'From round\s7\b')), findsOneWidget);
      expect(find.text('Jack Doohan'), findsNothing);

      expect(find.text('Identifier'), findsNothing);
      expect(find.textContaining('alpine'), findsNothing);
    });

    testWidgets('a partial team profile hides empty fact sections', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/constructors/alpine',
        surfaceSize: _tallSurface,
        syncMetadata: _neverSynced,
        constructors: FakeConstructorRepository(
          profile: (int s, String id) =>
              partialTeamProfileFixture(season: s, constructorId: id),
        ),
      );
      expect(find.text('BWT Alpine Formula One Team'), findsWidgets);
      expect(find.text('Constructor information'), findsNothing);
      expect(find.text('Position'), findsNothing);
      expect(
        find.text('Some profile information is unavailable'),
        findsOneWidget,
      );
    });

    testWidgets('an incomplete line-up never invents a name', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/constructors/alpine',
        surfaceSize: _tallSurface,
        constructors: FakeConstructorRepository(
          profile: (int s, String id) => teamProfileFixture(
            season: s,
            constructorId: id,
            lineup: const <TeamLineupMember>[],
          ),
        ),
      );
      // The Drivers section states the gap instead of naming anyone.
      expect(
        find.text('No driver entries confirmed for this round.'),
        findsOneWidget,
      );
      expect(find.textContaining('Not Synced'), findsNothing);
    });

    testWidgets('a returning driver is listed once, for the covering span', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/constructors/alpine',
        surfaceSize: _tallSurface,
        constructors: FakeConstructorRepository(
          profile: (int s, String id) => teamProfileFixture(
            season: s,
            constructorId: id,
            lineup: <TeamLineupMember>[
              lineupMember(
                driverId: 'jack-doohan',
                name: 'Jack Doohan',
                endRound: 6,
              ),
              lineupMember(
                driverId: 'jack-doohan',
                name: 'Jack Doohan',
                startRound: 12,
              ),
            ],
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Jack Doohan'), findsOneWidget);
      expect(find.textContaining(RegExp(r'From round\s12\b')), findsOneWidget);
      expect(find.textContaining(RegExp(r'Until round\s6\b')), findsNothing);
    });

    testWidgets('a line-up row opens the driver by stable id', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/constructors/alpine',
        surfaceSize: _tallSurface,
      );
      await tester.tap(find.text('Pierre Gasly'));
      await tester.pumpAndSettle();
      expect(find.byType(DriverDetailScreen), findsOneWidget);
    });

    testWidgets('the standings action carries the exact season', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/constructors/alpine',
        surfaceSize: _tallSurface,
        currentSeason: 2024,
      );
      expect(find.text('2024 · Standings'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(ConstructorDetailScreen),
          matching: find.text('Standings'),
        ),
      );
      await tester.pumpAndSettle();

      final StandingsScreen standings = tester.widget<StandingsScreen>(
        find.byType(StandingsScreen),
      );
      expect(standings.season, 2024, reason: 'the exact origin season travels');
      expect(standings.championship, StandingsChampionship.constructors);
    });
  });

  group('circuit detail', () {
    testWidgets('renders physical facts, the lap record and the event', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/circuits/spa-francorchamps',
        surfaceSize: _tallSurface,
      );

      expect(_circuitName('Circuit de Spa-Francorchamps'), findsWidgets);
      expect(find.textContaining('STAVELOT, BELGIUM'), findsOneWidget);
      // Red Horizon circuit file: the figure and its unit label apart.
      expect(find.text('7.004'), findsOneWidget);
      expect(find.text('LAP LENGTH \u00b7 KM'), findsOneWidget);
      expect(find.text('19'), findsWidgets);
      expect(find.text('Clockwise'), findsOneWidget);
      expect(find.text('1950'), findsOneWidget);
      expect(
        find.text('1:46.286 \u00b7 Valtteri Bottas \u00b7 2018'),
        findsOneWidget,
      );
      expect(find.text('Belgian Grand Prix'), findsOneWidget);

      expect(find.text('Identifier'), findsNothing);
      expect(find.textContaining('spa-francorchamps'), findsNothing);
    });

    testWidgets('a missing lap-record driver is omitted, never an id', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/circuits/monza',
        surfaceSize: _tallSurface,
        circuits: FakeCircuitRepository(
          profile: (int s, String id) => circuitProfileFixture(
            season: s,
            circuitId: id,
            name: 'Autodromo Nazionale Monza',
            lapRecordDriverName: null,
          ),
        ),
      );
      // Red Horizon omits an unresolved holder: time and year remain.
      expect(find.text('1:46.286 \u00b7 2018'), findsOneWidget);
      expect(find.textContaining('valtteri-bottas'), findsNothing);
    });

    testWidgets('an unknown direction is omitted from the circuit file', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/circuits/monza',
        surfaceSize: _tallSurface,
        circuits: FakeCircuitRepository(
          profile: (int s, String id) => circuitProfileFixture(
            season: s,
            circuitId: id,
            direction: CircuitDirection.unknown,
          ),
        ),
      );
      expect(find.text('DIRECTION'), findsNothing);
      expect(find.text('Clockwise'), findsNothing);
      expect(find.text('7.004'), findsOneWidget);
    });

    testWidgets('an unnamed related event is never shown by identifier', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/circuits/monza',
        surfaceSize: _tallSurface,
        circuits: FakeCircuitRepository(
          profile: (int s, String id) => circuitProfileFixture(
            season: s,
            circuitId: id,
            related: relatedGrandPrix(season: s, name: null),
          ),
        ),
      );
      // With no saved calendar to name it, the event row is omitted.
      expect(
        find.byKey(const ValueKey<String>('circuit-event-2026-13')),
        findsNothing,
      );
      // Never the Phase 3 skeleton placeholder, and never the identifier.
      expect(find.text('Profile placeholder'), findsNothing);
      expect(find.textContaining('spa-francorchamps'), findsNothing);
    });

    testWidgets('no related event this season is a valid state', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/circuits/test-venue',
        surfaceSize: _tallSurface,
        circuits: FakeCircuitRepository(
          profile: (int s, String id) => circuitProfileFixture(
            season: s,
            circuitId: id,
            withRelated: false,
          ),
        ),
      );
      // The saved season calendar holds no event at this venue: the absence
      // is stated, and Locate in Season Atlas has no round to select.
      expect(
        find.text('No Grand Prix at this circuit in 2026.'),
        findsOneWidget,
      );
      expect(find.text('Locate in Season Atlas'), findsNothing);
      expect(_circuitName('Circuit de Spa-Francorchamps'), findsWidgets);
    });

    testWidgets('missing physical facts hide the card entirely', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/circuits/monza',
        surfaceSize: _tallSurface,
        circuits: FakeCircuitRepository(
          profile: (int s, String id) => circuitProfileFixture(
            season: s,
            circuitId: id,
            lengthMeters: null,
            cornerCount: null,
            direction: null,
            firstGrandPrixYear: null,
            withLapRecord: false,
          ),
        ),
      );
      expect(find.text('Circuit facts'), findsNothing);
      expect(find.text('Lap record'), findsNothing);
      // The circuit is still useful.
      expect(_circuitName('Circuit de Spa-Francorchamps'), findsWidgets);
    });

    testWidgets('the related event opens the exact season and round', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/circuits/spa-francorchamps',
        surfaceSize: _tallSurface,
      );
      await tester.tap(find.text('Belgian Grand Prix'));
      await tester.pumpAndSettle();

      final GrandPrixDetailScreen event = tester.widget<GrandPrixDetailScreen>(
        find.byType(GrandPrixDetailScreen),
      );
      expect(event.season, 2026);
      expect(
        event.round,
        13,
        reason: 'the exact related round, from local data',
      );
    });

    testWidgets('race distance and event laps never become circuit identity', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/circuits/spa-francorchamps',
        surfaceSize: _tallSurface,
      );
      // The circuit facts card carries length and corners, never a lap count.
      expect(find.text('Laps'), findsNothing);
    });
  });

  group('season context and on-demand ownership', () {
    testWidgets('a deep link resolves the local current season', (
      WidgetTester tester,
    ) async {
      final FakeDriverRepository drivers = FakeDriverRepository(
        profile: (int s, String id) =>
            driverProfileFixture(season: s, driverId: id),
      );
      await pumpApp(
        tester,
        initialLocation: '/drivers/max-verstappen',
        surfaceSize: _tallSurface,
        currentSeason: 2025,
        drivers: drivers,
      );
      expect(drivers.detailRefreshes, <DetailRefreshCall>[
        (entityId: 'max-verstappen', season: 2025),
      ]);
    });

    testWidgets('with no resolvable season nothing is requested', (
      WidgetTester tester,
    ) async {
      final FakeDriverRepository drivers = FakeDriverRepository(
        profile: (int s, String id) =>
            driverProfileFixture(season: s, driverId: id),
      );
      await pumpApp(
        tester,
        initialLocation: '/drivers/max-verstappen',
        surfaceSize: _tallSurface,
        currentSeason: null,
        drivers: drivers,
      );
      expect(drivers.detailRefreshCount, 0);
      expect(find.text('Season unavailable'), findsOneWidget);
    });

    testWidgets('opening one detail refreshes nothing else', (
      WidgetTester tester,
    ) async {
      final FakeDriverRepository drivers = defaultFakeDrivers();
      final FakeConstructorRepository constructors = defaultFakeConstructors();
      final FakeCircuitRepository circuits = defaultFakeCircuits();
      await pumpApp(
        tester,
        initialLocation: '/drivers/max-verstappen',
        surfaceSize: _tallSurface,
        drivers: drivers,
        constructors: constructors,
        circuits: circuits,
      );

      expect(drivers.detailRefreshCount, 1);
      expect(drivers.collectionRefreshCount, 0);
      expect(constructors.detailRefreshCount, 0);
      expect(constructors.collectionRefreshCount, 0);
      expect(circuits.detailRefreshCount, 0);
      expect(circuits.collectionRefreshCount, 0);
    });

    testWidgets('local content renders before the refresh completes', (
      WidgetTester tester,
    ) async {
      final Completer<RefreshResult> gate = Completer<RefreshResult>();
      await pumpApp(
        tester,
        initialLocation: '/drivers/max-verstappen',
        surfaceSize: _tallSurface,
        drivers: FakeDriverRepository(
          profile: (int s, String id) =>
              partialDriverProfileFixture(season: s, driverId: id),
          onRefreshDetail: (String id, int s) => gate.future,
        ),
      );
      // Rendering never waited for the request.
      expect(_name('Max Verstappen'), findsOneWidget);

      gate.complete(const RefreshSuccess());
      await tester.pumpAndSettle();
    });
  });
}
