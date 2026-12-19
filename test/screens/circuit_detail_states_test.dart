// Circuit Detail (Red Horizon) state, season and association behaviour
// through the real router and providers. Replaces the Primer-era
// circuit_detail_primer_test.dart: the CR-04 event association, season
// scoping, notices and full-page states still apply to the new screen; the
// retired Primer layout assertions do not.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gridview/app/router/entity_navigation.dart';
import 'package:gridview/core/api/errors/api_failure.dart';
import 'package:gridview/core/preferences/preference_values.dart';
import 'package:gridview/core/theme/red_horizon/data_state.dart';
import 'package:gridview/features/circuits/application/circuit_event_association.dart';
import 'package:gridview/features/circuits/presentation/circuit_detail_screen.dart';
import 'package:gridview/features/shared/application/entity_detail_scope.dart';
import 'package:gridview/features/shared/domain/entities/circuit.dart';
import 'package:gridview/features/shared/domain/entities/entity_profile.dart';
import 'package:gridview/features/shared/domain/entities/resource_key.dart';
import 'package:gridview/features/shared/domain/entities/sync_state.dart';
import 'package:gridview/features/shared/domain/refresh_result.dart';

import '../support/domain_fixtures.dart';
import '../support/entity_fixtures.dart';
import '../support/fake_entity_repository.dart';
import '../support/fake_repository.dart';
import '../support/router_harness.dart';

const String _spa = '/circuits/spa-francorchamps';

ResourceSyncState? _never(String key) => null;
ResourceSyncState? _stale(String key) =>
    syncedMetadata(key, staleAfter: DateTime.utc(2000));
Future<RefreshResult> _offline(String id, int season) async =>
    const RefreshFailure(ApiFailure(kind: ApiFailureKind.networkUnavailable));
Future<RefreshResult> _notFound(String id, int season) async =>
    const RefreshFailure(ApiFailure(kind: ApiFailureKind.notFound));

/// Opens Circuit Detail above Home, as from any origin, so Back exists.
Future<(GoRouter, FakeCircuitRepository)> _open(
  WidgetTester tester, {
  CircuitProfile? Function(int season, String id)? profile,
  ResourceSyncState? Function(String key)? metadata,
  Future<RefreshResult> Function(String id, int season)? refresh,
  Size size = const Size(390, 2400),
  double textScale = 1,
  AppThemePreference theme = AppThemePreference.dark,
  int? currentSeason = 2026,
  String path = _spa,
}) async {
  await unmountTestApp(tester);
  final FakeCircuitRepository circuits = FakeCircuitRepository(
    profile:
        profile ??
        (int s, String id) => circuitProfileFixture(season: s, circuitId: id),
    onRefreshDetail: refresh,
  );
  final GoRouter router = await pumpApp(
    tester,
    surfaceSize: size,
    textScale: textScale,
    currentSeason: currentSeason,
    preferences: AppPreferences.defaults.copyWith(theme: theme),
    syncMetadata: metadata,
    circuits: circuits,
  );
  unawaited(router.push(path));
  await tester.pumpAndSettle();
  return (router, circuits);
}

Finder _key(String k) => find.byKey(ValueKey<String>(k));

// --- CR-04 event association -----------------------------------------------

/// Calendar and bootstrap records under test control; every other resource
/// (the circuit's own key included) keeps the harness default (synced).
class _Cr04Metadata {
  _Cr04Metadata({
    this.calendar = const <int, ResourceSyncState?>{},
    this.bootstrap,
  });

  final Map<int, ResourceSyncState?> calendar;
  final ResourceSyncState? bootstrap;
  bool holdCalendar = false;

  final Map<String, StreamController<ResourceSyncState?>> live =
      <String, StreamController<ResourceSyncState?>>{};

  Stream<ResourceSyncState?> call(String key) {
    if (live[key] case final StreamController<ResourceSyncState?> c) {
      return c.stream;
    }
    if (key == ResourceKey.bootstrap()) {
      return Stream<ResourceSyncState?>.value(bootstrap);
    }
    if (key.startsWith('calendar:')) {
      final int season = int.parse(key.split(':').last);
      if (calendar.containsKey(season)) {
        return Stream<ResourceSyncState?>.value(calendar[season]);
      }
      if (holdCalendar) {
        return (live[key] = StreamController<ResourceSyncState?>.broadcast())
            .stream;
      }
      return Stream<ResourceSyncState?>.value(null);
    }
    return Stream<ResourceSyncState?>.value(syncedMetadata(key));
  }

  StreamController<ResourceSyncState?> control(String key) =>
      live[key] = StreamController<ResourceSyncState?>.broadcast();
}

ResourceSyncState _calendarRecord(int season, {DateTime? staleAfter}) =>
    syncedMetadata(
      ResourceKey.calendar(season),
      season: season,
      staleAfter: staleAfter,
    );

ResourceSyncState _bootstrapRecord(int season) =>
    syncedMetadata(ResourceKey.bootstrap(), season: season);

CircuitProfile _noEvent(int s, String id) =>
    circuitProfileFixture(season: s, circuitId: id, withRelated: false);

Future<FakeRaceWeekendRepository> _openCr04(
  WidgetTester tester, {
  required _Cr04Metadata metadata,
  CircuitProfile? Function(int season, String id)? profile,
  Stream<CircuitProfile?> Function(int season, String id)? profileStream,
  Future<RefreshResult> Function(String id, int season)? refresh,
  int? originSeason,
  bool settle = true,
}) async {
  await unmountTestApp(tester);
  final FakeRaceWeekendRepository calendarRepo = FakeRaceWeekendRepository();
  final GoRouter router = await pumpApp(
    tester,
    surfaceSize: const Size(390, 2400),
    currentSeason: 2026,
    syncMetadataStream: metadata.call,
    repository: calendarRepo,
    circuits: FakeCircuitRepository(
      profile: profileStream == null ? (profile ?? _noEvent) : null,
      profileStream: profileStream,
      onRefreshDetail: refresh,
    ),
  );
  unawaited(
    router.push(
      _spa,
      extra: originSeason == null
          ? null
          : EntityNavigationOrigin('/', season: originSeason),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }
  return calendarRepo;
}

/// The visible season-calendar state: 'A' (an event row), 'B' (a confirmed
/// absence) or 'C' (no section at all). Fails on any mixture.
String _relatedState(WidgetTester tester) {
  final bool section = _key('circuit-season-calendar').evaluate().isNotEmpty;
  final bool row = find
      .byWidgetPredicate(
        (Widget w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('circuit-event-'),
      )
      .evaluate()
      .isNotEmpty;
  final bool none = find
      .textContaining('No Grand Prix at this circuit')
      .evaluate()
      .isNotEmpty;
  if (section && row && !none) return 'A';
  if (section && none && !row) return 'B';
  if (!section && !row && !none) return 'C';
  return 'mixed(section: $section, row: $row, none: $none)';
}

CircuitEventAssociation _association(WidgetTester tester) {
  final ProviderContainer container = ProviderScope.containerOf(
    tester.element(find.byType(CircuitDetailScreen)),
  );
  final CircuitDetailScreen screen = tester.widget(
    find.byType(CircuitDetailScreen),
  );
  return container.read(
    circuitEventAssociationProvider(
      EntityDetailScope(
        entityId: screen.circuitId,
        originSeason: screen.originSeason,
      ),
    ),
  );
}

List<String> _notices(WidgetTester tester) => <String>[
  for (final HorizonDataNotice n in tester.widgetList(
    find.byType(HorizonDataNotice),
  ))
    n.message,
];

void main() {
  group('CR-04 season event association', () {
    testWidgets('event + materialized calendar: A', (tester) async {
      await _openCr04(
        tester,
        metadata: _Cr04Metadata(
          calendar: <int, ResourceSyncState?>{2026: _calendarRecord(2026)},
        ),
        profile: (int s, String id) =>
            circuitProfileFixture(season: s, circuitId: id),
      );
      expect(_relatedState(tester), 'A');
      expect(_association(tester), CircuitEventAssociation.linked);
    });

    testWidgets('event from a single snapshot, no calendar: A', (tester) async {
      await _openCr04(
        tester,
        metadata: _Cr04Metadata(),
        profile: (int s, String id) =>
            circuitProfileFixture(season: s, circuitId: id),
      );
      expect(_relatedState(tester), 'A');
      expect(find.text('Belgian Grand Prix'), findsOneWidget);
    });

    testWidgets('no event + materialized calendar: B', (tester) async {
      await _openCr04(
        tester,
        metadata: _Cr04Metadata(
          calendar: <int, ResourceSyncState?>{2026: _calendarRecord(2026)},
        ),
      );
      expect(_relatedState(tester), 'B');
      expect(_association(tester), CircuitEventAssociation.confirmedNone);
      expect(find.text('Locate in Season Atlas'), findsNothing);
    });

    testWidgets('no event + no materialized calendar: C, facts kept', (
      tester,
    ) async {
      await _openCr04(tester, metadata: _Cr04Metadata());
      expect(_relatedState(tester), 'C');
      expect(_association(tester), CircuitEventAssociation.unknown);
      expect(_key('circuit-file'), findsOneWidget);
    });

    testWidgets('calendar metadata still loading: no premature absence', (
      tester,
    ) async {
      final _Cr04Metadata metadata = _Cr04Metadata()..holdCalendar = true;
      await _openCr04(tester, metadata: metadata, settle: false);
      expect(_relatedState(tester), 'C');
      expect(_association(tester), CircuitEventAssociation.resolving);
      metadata.live[ResourceKey.calendar(2026)]!.add(_calendarRecord(2026));
      await tester.pumpAndSettle();
      expect(_relatedState(tester), 'B');
    });

    testWidgets('first launch offline, no calendar or bootstrap: C', (
      tester,
    ) async {
      await _openCr04(tester, metadata: _Cr04Metadata(), refresh: _offline);
      expect(_relatedState(tester), 'C');
      expect(find.byType(HorizonDataNotice), findsWidgets);
    });

    testWidgets('offline with a bootstrap for this season: B', (tester) async {
      await _openCr04(
        tester,
        metadata: _Cr04Metadata(bootstrap: _bootstrapRecord(2026)),
        refresh: _offline,
      );
      expect(_relatedState(tester), 'B');
    });

    testWidgets('bootstrap only for another season: C', (tester) async {
      await _openCr04(
        tester,
        metadata: _Cr04Metadata(bootstrap: _bootstrapRecord(2025)),
      );
      expect(_relatedState(tester), 'C');
    });

    testWidgets('stale but materialized calendar: B', (tester) async {
      await _openCr04(
        tester,
        metadata: _Cr04Metadata(
          calendar: <int, ResourceSyncState?>{
            2026: _calendarRecord(2026, staleAfter: DateTime.utc(2000)),
          },
        ),
      );
      expect(_relatedState(tester), 'B');
    });

    testWidgets('historical origin season follows its own calendar', (
      tester,
    ) async {
      await _openCr04(
        tester,
        metadata: _Cr04Metadata(
          calendar: <int, ResourceSyncState?>{2026: _calendarRecord(2026)},
          bootstrap: _bootstrapRecord(2026),
        ),
        originSeason: 2024,
      );
      expect(_relatedState(tester), 'C');

      await _openCr04(
        tester,
        metadata: _Cr04Metadata(
          calendar: <int, ResourceSyncState?>{2024: _calendarRecord(2024)},
        ),
        originSeason: 2024,
      );
      expect(_relatedState(tester), 'B');
      expect(
        find.text('No Grand Prix at this circuit in 2024.'),
        findsOneWidget,
      );
    });

    testWidgets('calendar sync removes, then adds the event (live)', (
      tester,
    ) async {
      final StreamController<CircuitProfile?> profiles =
          StreamController<CircuitProfile?>.broadcast();
      addTearDown(profiles.close);
      await _openCr04(
        tester,
        metadata: _Cr04Metadata(
          calendar: <int, ResourceSyncState?>{2026: _calendarRecord(2026)},
        ),
        profileStream: (int s, String id) => profiles.stream,
        settle: false,
      );
      profiles.add(circuitProfileFixture(circuitId: 'spa-francorchamps'));
      await tester.pumpAndSettle();
      expect(_relatedState(tester), 'A');
      profiles.add(
        circuitProfileFixture(
          circuitId: 'spa-francorchamps',
          withRelated: false,
        ),
      );
      await tester.pumpAndSettle();
      expect(_relatedState(tester), 'B');
      profiles.add(circuitProfileFixture(circuitId: 'spa-francorchamps'));
      await tester.pumpAndSettle();
      expect(_relatedState(tester), 'A');
    });

    testWidgets('calendar metadata changes while visible: C → B → C', (
      tester,
    ) async {
      final _Cr04Metadata metadata = _Cr04Metadata();
      final StreamController<ResourceSyncState?> calendar = metadata.control(
        ResourceKey.calendar(2026),
      );
      addTearDown(calendar.close);
      await _openCr04(tester, metadata: metadata, settle: false);
      calendar.add(null);
      await tester.pumpAndSettle();
      expect(_relatedState(tester), 'C');
      calendar.add(_calendarRecord(2026));
      await tester.pumpAndSettle();
      expect(_relatedState(tester), 'B');
      calendar.add(null);
      await tester.pumpAndSettle();
      expect(_relatedState(tester), 'C');
    });

    testWidgets('opening Circuit Detail never requests the calendar', (
      tester,
    ) async {
      final FakeRaceWeekendRepository repo = await _openCr04(
        tester,
        metadata: _Cr04Metadata(),
      );
      expect(repo.calendarRefreshCount, 0);
    });
  });

  group('season and navigation', () {
    testWidgets('refresh is scoped to circuit:<id>:<season>', (tester) async {
      final (_, FakeCircuitRepository circuits) = await _open(
        tester,
        currentSeason: 2025,
      );
      expect(circuits.detailRefreshes, <DetailRefreshCall>[
        (entityId: 'spa-francorchamps', season: 2025),
      ]);
      expect(circuits.collectionRefreshCount, 0);
    });

    testWidgets('season unavailable requests nothing and offers retry', (
      tester,
    ) async {
      final (_, FakeCircuitRepository circuits) = await _open(
        tester,
        currentSeason: null,
      );
      expect(circuits.detailRefreshCount, 0);
      expect(find.text('Season unavailable'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('a deep link resolves the current season', (tester) async {
      final FakeCircuitRepository circuits = defaultFakeCircuits();
      await unmountTestApp(tester);
      await pumpApp(
        tester,
        initialLocation: _spa,
        surfaceSize: const Size(390, 2400),
        currentSeason: 2025,
        circuits: circuits,
      );
      expect(circuits.detailRefreshes.single.season, 2025);
      expect(find.textContaining('2025'), findsWidgets);
    });
  });

  group('venue without a verified outline (M4)', () {
    CircuitProfile madring(int s, String id) => circuitProfileFixture(
      season: s,
      circuitId: 'madrid',
      name: 'Madring',
      locality: null,
      country: null,
      lengthMeters: null,
      cornerCount: null,
      direction: null,
      firstGrandPrixYear: null,
      withLapRecord: false,
    );

    testWidgets('shows the placeholder and the host country', (tester) async {
      await _open(tester, path: '/circuits/madrid', profile: madring);
      expect(_key('circuit-layout-unavailable'), findsOneWidget);
      expect(find.text('Track layout not available yet'), findsOneWidget);
      // No country is published: the venue's host country names the place.
      expect(find.text('SPAIN'), findsOneWidget);
    });

    testWidgets('a venue with an outline shows no placeholder', (tester) async {
      await _open(tester);
      expect(_key('circuit-layout-unavailable'), findsNothing);
    });

    testWidgets('the placeholder reads in Spanish', (tester) async {
      await unmountTestApp(tester);
      final GoRouter router = await pumpApp(
        tester,
        surfaceSize: const Size(390, 2400),
        locale: const Locale('es'),
        circuits: FakeCircuitRepository(profile: madring),
      );
      unawaited(router.push('/circuits/madrid'));
      await tester.pumpAndSettle();
      expect(
        find.text('Trazado del circuito aún no disponible'),
        findsOneWidget,
      );
    });
  });

  group('circuit file gates', () {
    testWidgets('no lap record without a time', (tester) async {
      await _open(
        tester,
        profile: (int s, String id) => circuitProfileFixture(
          season: s,
          circuitId: id,
          lapRecord: const LapRecord(driverId: 'valtteri-bottas'),
        ),
      );
      expect(find.text('RACE LAP RECORD'), findsNothing);
      expect(find.textContaining('valtteri-bottas'), findsNothing);
    });

    testWidgets('race distance, lap count and identifiers never appear', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await _open(tester);
      expect(find.textContaining('Race distance'), findsNothing);
      expect(find.text('Laps'), findsNothing);
      expect(find.textContaining('spa-francorchamps'), findsNothing);
      expect(find.bySemanticsLabel(RegExp('spa-francorchamps')), findsNothing);
      handle.dispose();
    });
  });

  group('states and notices', () {
    testWidgets('failure, stale, combined and partial notices keep content', (
      tester,
    ) async {
      await _open(tester);
      expect(_notices(tester), isEmpty);

      await _open(tester, refresh: _offline);
      expect(_notices(tester), hasLength(1));

      await _open(tester, metadata: _stale);
      expect(_notices(tester), <String>['Details may be outdated']);

      await _open(tester, metadata: _stale, refresh: _offline);
      expect(_notices(tester), hasLength(1));
      expect(_key('circuit-file'), findsOneWidget, reason: 'content kept');

      await _open(tester, metadata: _never, refresh: _offline);
      expect(_notices(tester), isNotEmpty);
      expect(find.text('Circuit de Spa-Francorchamps'), findsOneWidget);
    });

    testWidgets('loading keeps the bar and announces once', (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await unmountTestApp(tester);
      final GoRouter router = await pumpApp(
        tester,
        surfaceSize: const Size(390, 844),
        circuits: FakeCircuitRepository(
          profileStream: (int s, String id) =>
              const Stream<CircuitProfile?>.empty(),
        ),
      );
      unawaited(router.push(_spa));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(HorizonSkeleton), findsNWidgets(2));
      expect(find.bySemanticsLabel('Loading'), findsOneWidget);
      expect(_key('circuit-detail-back'), findsOneWidget);
      expect(find.text('Circuit Details'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('full-page states keep the bar; first-load error retries', (
      tester,
    ) async {
      final (_, FakeCircuitRepository circuits) = await _open(
        tester,
        profile: (int s, String id) => null,
        refresh: _offline,
        size: const Size(320, 693),
        textScale: 2,
      );
      expect(_key('circuit-detail-back'), findsOneWidget);
      expect(find.byType(HorizonDataMessage), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(circuits.detailRefreshCount, 2);

      await _open(
        tester,
        profile: (int s, String id) => null,
        refresh: _notFound,
      );
      expect(find.byType(HorizonDataMessage), findsOneWidget);
      expect(find.byIcon(Icons.location_off_outlined), findsOneWidget);
      expect(find.text('Try again'), findsNothing);
    });
  });

  group('responsive', () {
    for (final AppThemePreference theme in <AppThemePreference>[
      AppThemePreference.dark,
      AppThemePreference.light,
    ]) {
      for (final (Size size, double scale) in <(Size, double)>[
        (const Size(390, 2400), 1),
        (const Size(320, 2400), 2),
      ]) {
        testWidgets('${theme.wire} ${size.width.toInt()} '
            '@${(scale * 100).toInt()}%: long names never overflow', (
          tester,
        ) async {
          await _open(
            tester,
            profile: (int s, String id) => circuitProfileFixture(
              season: s,
              circuitId: id,
              name:
                  'Synthetic Autódromo Internacional Extraordinarily-Long-'
                  'Hyphenated Circuit Name',
              locality: 'Synthetic Municipality of the Very Long Place Name',
              country: 'Synthetic Republic',
              lapRecordDriverName:
                  'Synthetic Maximilian-Alexander Long-Surname',
              related: relatedGrandPrix(
                season: s,
                name: 'Synthetic Extraordinarily Long Title Sponsor Grand Prix',
              ),
            ),
            size: size,
            textScale: scale,
            theme: theme,
          );
          expect(tester.takeException(), isNull);
          expect(_key('circuit-layered-stage'), findsOneWidget);
        });
      }
    }
  });
}
