// Render the production Home screen with the local review fixtures and artwork.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gridview/app/router/route_paths.dart';
import 'package:gridview/core/media/media_image_loader.dart';
import 'package:gridview/core/media/media_load_outcome.dart';
import 'package:gridview/core/preferences/preference_values.dart';
import 'package:gridview/core/time/timezones.dart';
import 'package:gridview/core/widgets/widgets.dart';
import 'package:gridview/features/calendar/presentation/grand_prix_detail_screen.dart';
import 'package:gridview/features/home/presentation/home_screen.dart';
import 'package:gridview/features/home/presentation/widgets/home_explore_strip.dart';
import 'package:gridview/features/home/presentation/widgets/home_featured_constructor.dart';
import 'package:gridview/features/home/presentation/widgets/home_hero.dart';
import 'package:gridview/features/shared/domain/entities/enums.dart';
import 'package:gridview/features/shared/domain/entities/race_result.dart';
import 'package:gridview/features/shared/domain/entities/standing_entry.dart';
import 'package:gridview/features/standings/presentation/standings_screen.dart';

import '../../test/support/domain_fixtures.dart';
import '../../test/support/fake_repository.dart';
import '../../test/support/media_fixtures.dart';
import '../../test/support/primer_fonts.dart';
import '../../test/support/router_harness.dart';

const _root = 'design-exploration/ui-north-star';
const _output = '$_root/flutter-pilots/home-v1';
const _car = '$_root/concepts/constructors-v1/assets/ferrari-concept.png';
const _width = 390.0;
const _height = 844.0;
const _insets = EdgeInsets.only(top: 24, bottom: 24);
const _carRequest = MediaImageRequest(
  url: 'https://review.invalid/ferrari.png',
  cacheKey: 'review-2026-ferrari-home',
);
const _trackRequest = MediaImageRequest(
  url: 'https://review.invalid/layout.png',
  cacheKey: 'unavailable-layout',
);

ConstructorStandingEntry _standing(
  String id,
  String name,
  String color, {
  double points = 342.5,
  int order = 0,
}) => constructorStandingEntry(
  constructorId: id,
  seasonName: name,
  order: order,
  position: 1,
  points: points,
  teamColor: color,
);

final _ferrari = _standing('ferrari', 'Ferrari', '#E8002D');
final _aston = _standing('aston-martin', 'Aston Martin', '#229989');

Future<GoRouter> _pump(
  WidgetTester tester, {
  double height = _height,
  List<ConstructorStandingEntry>? leaders,
  int? artSeason,
  MediaImageLoader? loader,
  bool requestCircuit = false,
  AppThemePreference theme = AppThemePreference.dark,
}) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = Size(_width * 2, height * 2);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);

  final List<ConstructorStandingEntry> teams = leaders ?? [_ferrari];
  return pumpApp(
    tester,
    surfaceSize: Size(_width, height),
    padding: _insets,
    disableAnimations: true,
    mockData: true,
    clock: DateTime.utc(2026, 7, 18, 12, 10),
    syncMetadata: (key) => key == 'home:2026' ? null : syncedMetadata(key),
    preferences: AppPreferences.defaults.copyWith(theme: theme),
    repository: FakeRaceWeekendRepository(
      dashboard: homeDashboardFixture(
        constructorLeaders: teams,
        latestRaceResult: raceResultFixture(
          sessionType: SessionType.race,
          round: 12,
          entries: const <RaceResultEntry>[
            RaceResultEntry(
              driverId: 'max-verstappen',
              constructorId: 'red-bull',
              driverName: 'Max Verstappen',
              constructorName: 'Red Bull Racing',
              position: 1,
              status: FinishStatus.finished,
            ),
          ],
        ),
      ),
      calendar: (season) => calendarFixture(season: season),
      grandPrix: (season, round) => grandPrixDetailFixture(season, round),
    ),
    standings: FakeStandingsRepository(
      drivers: (season) => driverStandingsFixture(season: season),
      constructors: (_) => teams,
    ),
    mediaLoader: loader,
    providerOverrides: [
      constructorStandingsArtProvider.overrideWithValue({
        if (artSeason != null)
          (season: artSeason, constructorId: 'ferrari'): _carRequest,
      }),
      if (requestCircuit)
        homeCircuitArtProvider.overrideWithValue({
          (season: 2026, round: 13, circuitId: 'spa-francorchamps'):
              _trackRequest,
        }),
    ],
  );
}

Future<void> _loadFonts(WidgetTester tester) async {
  await loadArchivo(tester);
  final String root = Platform.environment['FLUTTER_ROOT']!;
  await tester.runAsync(() async {
    final File file = File(
      '$root/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
    );
    await (FontLoader(
      'MaterialIcons',
    )..addFont(file.readAsBytes().then(ByteData.sublistView))).load();
  });
}

Finder get _feature => find.byType(HomeFeaturedConstructor);
Finder get _race => find.byType(HomeHero);
Finder get _navigation => find.byType(GvPrimerBottomNav);

Future<void> _waitForCar(WidgetTester tester) async {
  final Finder artwork = find.descendant(
    of: _feature,
    matching: find.byType(RawImage),
  );
  bool painted() =>
      artwork.evaluate().isNotEmpty &&
      tester.renderObject<RenderImage>(artwork).image != null;
  for (int frame = 0; frame < 40 && !painted(); frame++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
  expect(painted(), isTrue);
  await tester.pumpAndSettle();
}

Future<void> _capture(WidgetTester tester, String name) async {
  final RenderView view = tester.binding.renderViews.single;
  final OffsetLayer layer = view.debugLayer! as OffsetLayer;
  final double ratio = tester.view.devicePixelRatio;
  await tester.runAsync(() async {
    final ui.Image image = await layer.toImage(
      Offset.zero & (view.size * ratio),
      pixelRatio: 1 / ratio,
    );
    final ByteData png = (await image.toByteData(
      format: ui.ImageByteFormat.png,
    ))!;
    image.dispose();
    File('$_output/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(png.buffer.asUint8List());
  });
}

void main() {
  setUp(ensureTimeZonesInitialized);

  testWidgets('captures real Home at 390 × 844 and full scroll', (
    tester,
  ) async {
    await _loadFonts(tester);
    final loader = FakeMediaImageLoader(
      cachedFiles: {_carRequest.cacheKey: File(_car)},
    );
    await _pump(tester, artSeason: 2026, loader: loader);
    await _waitForCar(tester);
    expect(loader.fetches, isEmpty);
    expect(_feature, findsOneWidget);
    expect(
      find.descendant(of: _feature, matching: find.text('342.5 pts')),
      findsOneWidget,
    );
    final Rect feature = tester.getRect(_feature);
    final Rect race = tester.getRect(_race);
    final Finder focused = find.byKey(const ValueKey('home-session-focus'));
    final Rect nav = tester.getRect(_navigation);
    expect(race.top, greaterThan(feature.bottom));
    expect(tester.getRect(focused).bottom, lessThan(nav.top));
    expect(tester.takeException(), isNull);
    await _capture(tester, 'home-flutter-390x844-dark');

    // Measure the full dashboard at the same width, then fit the viewport
    // to its contents with the original top and bottom insets.
    const double tall = 2200;
    await _pump(tester, height: tall, artSeason: 2026, loader: loader);
    final double contentBottom =
        tester.getRect(find.byType(HomeExploreStrip)).bottom + 24;
    final double fullHeight =
        (contentBottom + tall - tester.getRect(_navigation).top).ceilToDouble();
    await _pump(tester, height: fullHeight, artSeason: 2026, loader: loader);
    await _waitForCar(tester);
    expect(
      find.byKey(const ValueKey('home-quick-circuits')).hitTestable(),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await _capture(tester, 'home-flutter-full-scroll-dark');

    await _pump(tester);
    expect(tester.getRect(_feature), feature);
    expect(tester.getRect(_race), race);
    expect(tester.getRect(_navigation), nav);
    expect(find.byKey(GvRemoteImage.noMediaPlaceholderKey), findsOneWidget);
    await _capture(tester, 'home-flutter-390x844-dark-no-art');
  });

  testWidgets('confirmed constructor identity drives the feature and route', (
    tester,
  ) async {
    await _loadFonts(tester);
    final loader = FakeMediaImageLoader(
      cachedFiles: {_carRequest.cacheKey: File(_car)},
    );
    final GoRouter router = await _pump(
      tester,
      leaders: [_aston],
      artSeason: 2026,
      loader: loader,
      theme: AppThemePreference.light,
    );
    expect(
      find.descendant(of: _feature, matching: find.text('Aston Martin')),
      findsOneWidget,
    );
    expect(find.byKey(GvRemoteImage.noMediaPlaceholderKey), findsOneWidget);
    expect(loader.cacheProbes, isEmpty);
    expect(tester.takeException(), isNull);
    await tester.tap(_feature);
    await tester.pumpAndSettle();
    expect(
      router.routeInformationProvider.value.uri.path,
      RoutePaths.standingsConstructors(2026),
    );

    await _pump(tester, leaders: [_ferrari, _aston]);
    expect(_feature, findsNothing);
    expect(_race.hitTestable(), findsOneWidget);

    await _pump(tester, leaders: []);
    expect(_feature, findsNothing);
    expect(_race.hitTestable(), findsOneWidget);

    await _pump(tester, artSeason: 2025, loader: loader);
    expect(_feature, findsOneWidget);
    expect(find.byKey(GvRemoteImage.noMediaPlaceholderKey), findsOneWidget);
    expect(loader.cacheProbes, isEmpty);
  });

  testWidgets('offline artwork keeps cards and access to the Grand Prix', (
    tester,
  ) async {
    await _loadFonts(tester);
    final loader = FakeMediaImageLoader(
      failures: {
        _carRequest.cacheKey: MediaFailureKind.network,
        _trackRequest.cacheKey: MediaFailureKind.network,
      },
    );
    await _pump(tester, artSeason: 2026, loader: loader, requestCircuit: true);
    expect(find.byKey(GvRemoteImage.failedPlaceholderKey), findsNWidgets(2));
    expect(
      find.bySemanticsLabel('Track layout of Circuit de Spa-Francorchamps'),
      findsNothing,
    );
    expect(_race.hitTestable(), findsOneWidget);
    for (final String fact in <String>[
      'Belgian Grand Prix',
      'Round 13',
      'Sprint weekend',
    ]) {
      expect(
        find.descendant(of: _race, matching: find.text(fact)),
        findsOneWidget,
      );
    }
    expect(find.byKey(const ValueKey('home-session-focus')), findsOneWidget);
    await tester.tap(_race);
    await tester.pumpAndSettle();
    final detail = tester.widget<GrandPrixDetailScreen>(
      find.byType(GrandPrixDetailScreen),
    );
    expect((detail.season, detail.round), (2026, 13));
    expect(tester.takeException(), isNull);
  });
}
