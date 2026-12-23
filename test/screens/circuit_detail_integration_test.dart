import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/app/router/entity_navigation.dart';
import 'package:gridview/core/api/errors/api_failure.dart';
import 'package:gridview/features/calendar/application/atlas_selection.dart';
import 'package:gridview/features/calendar/presentation/atlas/geo/geo_data.dart';
import 'package:gridview/features/calendar/presentation/calendar_screen.dart';
import 'package:gridview/features/calendar/presentation/grand_prix_detail_screen.dart';
import 'package:gridview/features/circuits/presentation/circuit_detail_screen.dart';
import 'package:gridview/features/circuits/presentation/red_horizon/circuit_detail_facts.dart';
import 'package:gridview/features/drivers/presentation/driver_detail_screen.dart';
import 'package:gridview/features/home/presentation/home_screen.dart';
import 'package:gridview/features/shared/domain/entities/circuit.dart';
import 'package:gridview/features/shared/domain/entities/entity_profile.dart';
import 'package:gridview/features/shared/domain/entities/enums.dart';
import 'package:gridview/features/shared/domain/entities/grand_prix.dart';
import 'package:gridview/features/shared/domain/entities/race_result.dart';
import 'package:gridview/features/shared/domain/refresh_result.dart';

import '../support/entity_fixtures.dart';
import '../support/fake_entity_repository.dart';
import '../support/router_harness.dart';

RaceResult _race({
  int season = 2026,
  int round = 13,
  ResultStatus status = ResultStatus.finalResult,
  int? laps = 44,
}) => RaceResult(
  id: '$season-belgian-grand-prix-race-results',
  season: season,
  round: round,
  grandPrixId: '$season-belgian-grand-prix',
  sessionType: SessionType.race,
  status: status,
  // A race fastest lap that must never be read as the circuit lap record.
  fastestLap: const FastestLap(
    driverId: 'second',
    time: Duration(minutes: 1, seconds: 44, milliseconds: 701),
    lap: 40,
  ),
  entries: [
    RaceResultEntry(
      driverId: 'winner',
      constructorId: 'team',
      driverName: 'Winning Driver',
      position: 1,
      laps: laps,
      status: FinishStatus.finished,
    ),
    const RaceResultEntry(
      driverId: 'second',
      constructorId: 'team',
      driverName: 'Second Driver',
      position: 2,
      laps: 44,
      status: FinishStatus.finished,
      fastestLap: true,
    ),
  ],
);

CircuitProfile _spa({
  bool withLapRecord = true,
  List<CircuitPublishedRace> races = const [],
}) {
  final base = circuitProfileFixture(withLapRecord: withLapRecord);
  return CircuitProfile(
    circuit: Circuit(
      id: base.circuit.id,
      name: base.circuit.name,
      locality: base.circuit.locality,
      country: base.circuit.country,
      countryCode: 'BE',
      latitude: 50.4372,
      longitude: 5.9714,
      lengthMeters: base.circuit.lengthMeters,
      cornerCount: base.circuit.cornerCount,
      direction: base.circuit.direction,
      firstGrandPrixYear: base.circuit.firstGrandPrixYear,
      lapRecord: base.circuit.lapRecord,
    ),
    season: base.season,
    relatedGrandPrix: base.relatedGrandPrix,
    lapRecordDriverName: base.lapRecordDriverName,
    publishedRaces: races,
  );
}

CircuitPublishedRace _published(RaceResult result) => CircuitPublishedRace(
  season: result.season,
  round: result.round,
  result: result,
  eventName: 'Belgian Grand Prix',
);

GrandPrix _event({
  required String circuitId,
  int round = 16,
  String? startDate,
  String? endDate,
  DateTime? raceStart,
}) => GrandPrix(
  id: '2026-r$round',
  season: 2026,
  round: round,
  eventSlug: 'r$round',
  name: 'Bahrain Grand Prix',
  circuitId: circuitId,
  status: EventStatus.unknown,
  format: WeekendFormat.standard,
  startDate: startDate,
  endDate: endDate,
  raceStartTime: raceStart,
  sessions: const [],
  hasResults: false,
);

void main() {
  group('bundled outline applicability', () {
    late GeoData geo;
    setUpAll(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      geo = await GeoData.load();
    });

    test('a mapped outline that matches the published length is used', () {
      final layout = applicableCircuitLayout(
        geo,
        'spa-francorchamps',
        lengthMeters: 7004,
      );
      expect(layout?.source, 'be-1925');
      expect(
        (layoutPerimeter(layout!) - 7004).abs() / 7004,
        lessThan(layoutLengthTolerance),
      );
    });

    test('an unpublished country is named from the verified outline', () {
      // Staging publishes only the name for Las Vegas; its verified outline
      // carries the country code the flag already uses.
      final facts = CircuitDetailFacts(
        profile: const CircuitProfile(
          circuit: Circuit(id: 'las-vegas-strip', name: 'Las Vegas Strip'),
          season: 2026,
        ),
        locale: 'en',
        seasonEvents: const [],
        layout: applicableCircuitLayout(geo, 'las-vegas-strip'),
      );
      expect(facts.flag, isNotEmpty);
      expect(facts.location, 'United States');
    });

    test('a published country is never replaced by the outline', () {
      final facts = CircuitDetailFacts(
        profile: const CircuitProfile(
          circuit: Circuit(
            id: 'spa-francorchamps',
            name: 'Circuit de Spa-Francorchamps',
            locality: 'Stavelot',
            country: 'Belgium',
            countryCode: 'BE',
          ),
          season: 2026,
        ),
        locale: 'en',
        seasonEvents: const [],
        layout: applicableCircuitLayout(geo, 'spa-francorchamps'),
      );
      expect(facts.location, 'Stavelot, Belgium');
    });

    test('a known earlier configuration is not presented as current', () {
      // Yas Marina was 5.554 km before its 2021 reconfiguration.
      expect(
        applicableCircuitLayout(geo, 'yas-marina', lengthMeters: 5281),
        isNotNull,
      );
      expect(
        applicableCircuitLayout(geo, 'yas-marina', lengthMeters: 5554),
        isNull,
      );
    });

    test('the 2027 venues match their lap length and name their country', () {
      for (final (id, metres, country) in const [
        ('bahrain-international', 5412, 'Bahrain'),
        ('portimao', 4653, 'Portugal'),
        ('istanbul-park', 5338, 'Turkey'),
      ]) {
        final layout = applicableCircuitLayout(geo, id, lengthMeters: metres);
        expect(layout, isNotNull, reason: id);
        final facts = CircuitDetailFacts(
          profile: CircuitProfile(
            circuit: Circuit(id: id, name: id),
            season: 2027,
          ),
          locale: 'en',
          seasonEvents: const [],
          layout: layout,
        );
        expect(facts.location, country);
        expect(facts.flag, isNotEmpty);
        expect(facts.shape, isNotNull);
      }
    });

    test('venues without a verified outline get none, never a substitute', () {
      expect(applicableCircuitLayout(geo, 'madrid'), isNull);
      expect(applicableCircuitLayout(geo, 'sepang'), isNull);
      expect(applicableCircuitLayout(geo, 'unknown-venue'), isNull);
      // Sepang hosts the Bahrain-branded edition; the Sakhir outline is not
      // reached through the event name.
      expect(
        applicableCircuitLayout(geo, 'sepang'),
        isNot(geo.circuits['bahrain']),
      );
    });

    test('every mapped 2026 venue outline is within tolerance of its '
        'current lap length', () {
      const lengths = {
        'albert-park': 5278,
        'shanghai': 5451,
        'suzuka': 5807,
        'miami': 5412,
        'gilles-villeneuve': 4361,
        'monaco': 3337,
        'barcelona-catalunya': 4657,
        'spielberg': 4318,
        'silverstone': 5891,
        'spa-francorchamps': 7004,
        'hungaroring': 4381,
        'zandvoort': 4259,
        'monza': 5793,
        'baku': 6003,
        'marina-bay': 4940,
        'circuit-of-the-americas': 5513,
        'hermanos-rodriguez': 4304,
        'jose-carlos-pace': 4309,
        'las-vegas-strip': 6201,
        'lusail': 5419,
        'yas-marina': 5281,
      };
      for (final MapEntry(:key, :value) in lengths.entries) {
        expect(
          applicableCircuitLayout(geo, key, lengthMeters: value),
          isNotNull,
          reason: key,
        );
      }
    });
  });

  group('circuit facts', () {
    test('permanent facts stay apart from event facts', () {
      final facts = CircuitDetailFacts(
        profile: _spa(races: [_published(_race())]),
        locale: 'en',
        seasonEvents: [
          _event(
            circuitId: 'spa-francorchamps',
            round: 13,
            startDate: '2026-07-24',
            endDate: '2026-07-26',
          ),
        ],
      );
      expect(facts.metrics, [
        ('7.004', 'Lap length \u00b7 km'),
        ('19', 'Corners'),
        ('1950', 'First Grand Prix'),
      ]);
      expect(facts.lines.map((line) => line.$1), [
        'Race lap record',
        'Direction',
        'Coordinates',
      ]);
      expect(facts.lapRecord, '1:46.286 \u00b7 Valtteri Bottas \u00b7 2018');
      expect(facts.coordinates, '50.4372\u00b0 N  \u00b7  5.9714\u00b0 E');
      expect(facts.flag, isNotEmpty);
      expect(facts.roundLabel, 'ROUND 13   /   2026');
      expect(facts.events.single.when, '24\u201326 Jul 2026');
      expect(facts.winners.single.laps, 44);
      expect(facts.winners.single.driverName, 'Winning Driver');
    });

    test('a race fastest lap is never shown as the circuit lap record', () {
      final facts = CircuitDetailFacts(
        profile: _spa(withLapRecord: false, races: [_published(_race())]),
        locale: 'en',
        seasonEvents: const [],
      );
      expect(facts.lapRecord, isNull);
      expect(
        facts.lines.map((line) => line.$1),
        isNot(contains('Race lap record')),
      );
    });

    test(
      'a sparse venue omits the circuit file and keeps its host country',
      () {
        final facts = CircuitDetailFacts(
          profile: const CircuitProfile(
            circuit: Circuit(
              id: 'sepang',
              name: 'Sepang International Circuit',
            ),
            season: 2026,
          ),
          locale: 'en',
          seasonEvents: [
            _event(
              circuitId: 'sepang',
              raceStart: DateTime.utc(2026, 10, 4, 7),
            ),
          ],
        );
        expect(facts.hasCircuitFile, isFalse);
        expect(facts.location, 'Malaysia');
        expect(facts.flag, isEmpty);
        expect(facts.shape, isNull);
        expect(facts.events.single.name, 'Bahrain Grand Prix');
        expect(facts.events.single.when, 'Race 4 Oct 2026');
        expect(facts.roundLabel, 'ROUND 16   /   2026');
      },
    );

    test('provisional and unnamed winners are handled honestly', () {
      final unnamed = _race(round: 12);
      final facts = CircuitDetailFacts(
        profile: _spa(
          races: [
            _published(_race(status: ResultStatus.provisional, laps: null)),
            _published(
              RaceResult(
                id: unnamed.id,
                season: 2025,
                round: 12,
                grandPrixId: unnamed.grandPrixId,
                sessionType: SessionType.race,
                status: ResultStatus.finalResult,
                entries: const [
                  RaceResultEntry(
                    driverId: 'unresolved',
                    constructorId: 'team',
                    position: 1,
                    status: FinishStatus.finished,
                  ),
                ],
              ),
            ),
          ],
        ),
        locale: 'en',
        seasonEvents: const [],
      );
      expect(facts.winners.single.provisional, isTrue);
      expect(facts.winners.single.laps, isNull);
    });
  });

  group('Circuit Detail screen', () {
    Future<void> reveal(WidgetTester tester, Finder target) async {
      await tester.scrollUntilVisible(
        target,
        160,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey<String>('circuit-detail-list')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
    }

    Future<void> open(
      WidgetTester tester, {
      required CircuitProfile Function(int, String) profile,
      Future<RefreshResult> Function(String, int)? refresh,
      String path = '/circuits/spa-francorchamps',
    }) async {
      final router = await pumpApp(
        tester,
        disableAnimations: true,
        surfaceSize: const Size(411, 914),
        circuits: FakeCircuitRepository(
          profile: profile,
          onRefreshDetail: refresh,
        ),
        providerOverrides: [
          atlasGeographyProvider.overrideWith((ref) => GeoData.empty()),
        ],
      );
      unawaited(router.push('/calendar/2026/13'));
      await tester.pumpAndSettle();
      unawaited(
        router.push(
          path,
          extra: const EntityNavigationOrigin(
            '/calendar/2026/13',
            season: 2026,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('renders the published facts, season event and winner', (
      tester,
    ) async {
      await open(
        tester,
        profile: (season, id) => _spa(races: [_published(_race())]),
      );
      expect(find.text('Circuit Details'), findsOneWidget);
      expect(find.text('Circuit de Spa-Francorchamps'), findsOneWidget);
      expect(find.text('ROUND 13   /   2026'), findsOneWidget);
      expect(find.text('7.004'), findsOneWidget);
      expect(
        find.text('1:46.286 \u00b7 Valtteri Bottas \u00b7 2018'),
        findsOneWidget,
      );
      expect(find.text('1:44.701', findRichText: true), findsNothing);
      expect(find.text('Belgian Grand Prix'), findsOneWidget);
      expect(
        find.text('24\u201326 Jul 2026 \u00b7 Race Weekend'),
        findsOneWidget,
      );
      final winner = find.text('Winning Driver');
      await reveal(tester, winner);
      expect(find.text('PUBLISHED RACE RESULT \u00b7 44 LAPS'), findsOneWidget);
      await reveal(tester, find.text('Locate in Season Atlas'));
      expect(find.text('Locate in Season Atlas'), findsOneWidget);
      // No Map sources control and no oversized numeral are part of the page.
      expect(find.textContaining('Map sources'), findsNothing);
    });

    testWidgets('a sparse venue rebalances without empty sections', (
      tester,
    ) async {
      await open(
        tester,
        path: '/circuits/madrid',
        profile: (season, id) => CircuitProfile(
          circuit: const Circuit(id: 'madrid', name: 'Madring'),
          season: season,
        ),
      );
      expect(find.text('Madring'), findsOneWidget);
      expect(find.text('CIRCUIT FILE'), findsNothing);
      expect(find.text('Recorded winners'), findsNothing);
    });

    testWidgets('the season event returns to the originating Race Weekend', (
      tester,
    ) async {
      await open(tester, profile: (season, id) => _spa());
      await tester.tap(find.text('Belgian Grand Prix'));
      await tester.pumpAndSettle();
      final gp = tester.widget<GrandPrixDetailScreen>(
        find.byType(GrandPrixDetailScreen),
      );
      expect((gp.season, gp.round), (2026, 13));
      // The origin was that Race Weekend, so the link returned to it.
      expect(find.byType(CircuitDetailScreen), findsNothing);
      expect(find.byType(GrandPrixDetailScreen), findsOneWidget);
    });

    testWidgets('Locate in Season Atlas shares the round with Atlas', (
      tester,
    ) async {
      await open(tester, profile: (season, id) => _spa());
      final container = ProviderScope.containerOf(
        tester.element(find.byType(CircuitDetailScreen)),
      );
      final locate = find.text('Locate in Season Atlas');
      await reveal(tester, locate);
      await tester.tap(locate);
      await tester.pumpAndSettle();
      expect(container.read(atlasSelectionProvider), (season: 2026, round: 13));
      expect(find.byType(CircuitDetailScreen), findsNothing);
      expect(find.byType(CalendarScreen), findsOneWidget);

      // Locate switches to the Atlas destination, so system Back there
      // returns to Home instead of closing the app.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(CalendarScreen), findsNothing);
      expect(container.read(atlasSelectionProvider), (season: 2026, round: 13));
    });

    testWidgets('a winner opens the driver in that race context', (
      tester,
    ) async {
      await open(
        tester,
        profile: (season, id) => _spa(races: [_published(_race())]),
      );
      final winner = find.text('Winning Driver');
      await reveal(tester, winner);
      await tester.tap(winner);
      await tester.pumpAndSettle();
      final driver = tester.widget<DriverDetailScreen>(
        find.byType(DriverDetailScreen),
      );
      expect((driver.driverId, driver.originRound), ('winner', 13));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(CircuitDetailScreen), findsOneWidget);
      expect(winner.hitTestable(), findsOneWidget);
    });

    testWidgets('a failed refresh keeps the saved circuit usable', (
      tester,
    ) async {
      await open(
        tester,
        profile: (season, id) => _spa(),
        refresh: (id, season) async => const RefreshFailure(
          ApiFailure(kind: ApiFailureKind.networkUnavailable),
        ),
      );
      expect(find.text('Circuit de Spa-Francorchamps'), findsOneWidget);
      expect(find.text('7.004'), findsOneWidget);
      expect(find.byIcon(Icons.cloud_off_outlined), findsOneWidget);
    });

    testWidgets('a first-load failure without saved data offers retry', (
      tester,
    ) async {
      final circuits = FakeCircuitRepository(
        profileStream: (season, id) => Stream<CircuitProfile?>.value(null),
        onRefreshDetail: (id, season) async => const RefreshFailure(
          ApiFailure(kind: ApiFailureKind.networkUnavailable),
        ),
      );
      final router = await pumpApp(
        tester,
        disableAnimations: true,
        circuits: circuits,
        providerOverrides: [
          atlasGeographyProvider.overrideWith((ref) => GeoData.empty()),
        ],
      );
      unawaited(router.push('/circuits/spa-francorchamps'));
      await tester.pumpAndSettle();
      expect(find.text('Try again'), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(circuits.detailRefreshCount, 2);
    });
  });
}
