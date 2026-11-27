// Render the production Home screen with the Phase 8.2 local review fixtures.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gridview/core/media/media_image_loader.dart';
import 'package:gridview/core/media/media_load_outcome.dart';
import 'package:gridview/core/preferences/preference_values.dart';
import 'package:gridview/core/time/timezones.dart';
import 'package:gridview/core/widgets/widgets.dart';
import 'package:gridview/features/home/presentation/home_screen.dart';
import 'package:gridview/features/home/presentation/widgets/home_explore_strip.dart';
import 'package:gridview/features/home/presentation/widgets/home_hero.dart';
import 'package:gridview/features/home/presentation/widgets/home_leader_card.dart';
import 'package:gridview/features/home/presentation/widgets/home_session_block.dart';
import 'package:gridview/features/shared/domain/entities/enums.dart';
import 'package:gridview/features/shared/domain/entities/race_result.dart';
import 'package:gridview/features/shared/domain/entities/standing_entry.dart';
import 'package:gridview/features/standings/presentation/standings_screen.dart';

import 'package:intl/date_symbol_data_local.dart';

import '../../test/support/domain_fixtures.dart';
import '../../test/support/fake_repository.dart';
import '../../test/support/media_fixtures.dart';
import '../../test/support/primer_fonts.dart';
import '../../test/support/router_harness.dart';

const _root = 'design-exploration/ui-north-star';
const _output = '$_root/flutter-pilots/home-refinement-v2';
const _car = '$_root/concepts/constructors-v1/assets/ferrari-concept.png';
const _track =
    '$_root/flutter-pilots/home-refinement-v1/artwork/spa-2026-faceted-layout.png';
const _bust =
    'design-exploration/art-direction/references/driver_verstappen_trial.png';
const _width = 390.0;
const _height = 844.0;
const _insets = EdgeInsets.only(top: 24, bottom: 24);
const _carRequest = MediaImageRequest(
  url: 'https://review.invalid/ferrari.png',
  cacheKey: 'review-2026-ferrari-home',
);
const _trackRequest = MediaImageRequest(
  url: 'https://review.invalid/layout.png',
  cacheKey: 'spa-layout-2026',
);

const _portraitRequest = MediaImageRequest(
  url: 'https://review.invalid/driver.png',
  cacheKey: 'home-verstappen-2026-red-bull',
);
const DriverStandingPortraitKey _reviewDriver = (
  season: 2026,
  driverId: 'max-verstappen',
  constructorId: 'red-bull',
);

Future<GoRouter> _pump(
  WidgetTester tester, {
  double width = _width,
  double height = _height,
  bool useArtwork = false,
  MediaImageLoader? loader,
  DriverStandingPortraitKey driverKey = _reviewDriver,
  List<DriverStandingEntry>? drivers,
  List<ConstructorStandingEntry>? constructors,
  int constructorArtSeason = 2026,
  AppThemePreference theme = AppThemePreference.dark,
  Locale locale = const Locale('en'),
  double textScale = 1,
}) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = Size(width * 2, height * 2);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);

  final List<ConstructorStandingEntry> teams =
      constructors ??
      [
        constructorStandingEntry(
          constructorId: 'ferrari',
          seasonName: 'Ferrari',
          order: 0,
          position: 1,
          points: 342.5,
          teamColor: '#E8002D',
        ),
      ];
  return pumpApp(
    tester,
    surfaceSize: Size(width, height),
    textScale: textScale,
    locale: locale,
    padding: _insets,
    disableAnimations: true,
    mockData: true,
    clock: DateTime.utc(2026, 7, 18, 12, 10),
    syncMetadata: (key) => key == 'home:2026' ? null : syncedMetadata(key),
    preferences: AppPreferences.defaults.copyWith(theme: theme),
    repository: FakeRaceWeekendRepository(
      dashboard: homeDashboardFixture(
        constructorLeaders: teams,
        driverLeaders: drivers,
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
        if (useArtwork)
          (season: constructorArtSeason, constructorId: 'ferrari'): _carRequest,
      }),
      if (useArtwork)
        driverStandingsPortraitsProvider.overrideWithValue({
          driverKey: _portraitRequest,
        }),
      if (useArtwork)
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

Finder get _leaders => find.byType(HomeChampionshipBand);
Finder get _sessions => find.byType(HomeSessionBlock);
Finder get _constructor => find.byKey(const ValueKey('home-team-leader'));
Finder get _race => find.byType(HomeHero);
Finder get _driver => find.byKey(const ValueKey('home-driver-leader'));
Finder get _navigation => find.byType(GvPrimerBottomNav);
Finder _within(Finder parent, Finder child) =>
    find.descendant(of: parent, matching: child);

Future<void> _waitForImages(WidgetTester tester, List<Finder> cards) async {
  bool done() => cards.every((card) {
    final Finder image = _within(card, find.byType(RawImage));
    return image.evaluate().length == 1 &&
        tester.renderObject<RenderImage>(image).image != null;
  });

  for (int frame = 0; frame < 40 && !done(); frame++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
  expect(done(), isTrue);
  await tester.pumpAndSettle();
}

Future<void> _capture(WidgetTester tester, String name, {Rect? crop}) async {
  final RenderView view = tester.binding.renderViews.single;
  final OffsetLayer layer = view.debugLayer! as OffsetLayer;
  final double ratio = tester.view.devicePixelRatio;
  final Rect logical = crop ?? (Offset.zero & view.size);
  await tester.runAsync(() async {
    final ui.Image image = await layer.toImage(
      Rect.fromLTRB(
        logical.left * ratio,
        logical.top * ratio,
        logical.right * ratio,
        logical.bottom * ratio,
      ),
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

FakeMediaImageLoader _cachedArtwork() => FakeMediaImageLoader(
  cachedFiles: {
    _carRequest.cacheKey: File(_car),
    _trackRequest.cacheKey: File(_track),
    _portraitRequest.cacheKey: File(_bust),
  },
);

void _expectTextClearOfArtwork(WidgetTester tester, Finder card) {
  final Rect art = tester.getRect(_within(card, find.byType(GvRemoteImage)));
  for (final RenderParagraph line in tester.renderObjectList<RenderParagraph>(
    _within(card, find.byType(RichText)),
  )) {
    final Rect bounds = line.localToGlobal(Offset.zero) & line.size;
    expect(
      bounds.overlaps(art.deflate(0.5)),
      isFalse,
      reason: line.text.toPlainText(),
    );
  }
}

void main() {
  setUpAll(() async {
    ensureTimeZonesInitialized();
    await initializeDateFormatting('es');
  });

  testWidgets('race and sessions lead, with one card per championship', (
    tester,
  ) async {
    await _loadFonts(tester);
    final loader = _cachedArtwork();
    await _pump(tester, useArtwork: true, loader: loader);
    await _waitForImages(tester, [_race]);
    final Rect race = tester.getRect(_race);
    final Rect sessions = tester.getRect(_sessions);
    final Rect nav = tester.getRect(_navigation);
    expect(race.bottom, lessThan(sessions.top));
    expect(sessions.bottom, lessThan(nav.top));
    expect(sessions.bottom, lessThan(tester.getRect(_leaders).top));
    expect(find.text('Championship Leaders'), findsOneWidget);
    await _capture(tester, 'home-flutter-390x844-dark');

    const double tall = 2300;
    await _pump(tester, height: tall, useArtwork: true, loader: loader);
    final double contentBottom =
        tester.getRect(find.byType(HomeExploreStrip)).bottom + 24;
    final double fullHeight =
        (contentBottom + tall - tester.getRect(_navigation).top).ceilToDouble();
    await _pump(tester, height: fullHeight, useArtwork: true, loader: loader);
    await _waitForImages(tester, [_race, _driver, _constructor]);
    expect(find.byType(HomeLeaderCard), findsNWidgets(2));
    expect(find.text('Ferrari'), findsOneWidget);
    expect(_within(_driver, find.text('Max Verstappen')), findsOneWidget);
    expect(_within(_constructor, find.text('342.5 pts')), findsOneWidget);
    expect(loader.fetches, isEmpty);
    final Rect leaders = tester.getRect(_leaders);
    for (final Finder card in [_driver, _constructor]) {
      _expectTextClearOfArtwork(tester, card);
      final Finder frame = find.ancestor(
        of: card,
        matching: find.byType(HomeLeaderCard),
      );
      expect(tester.getSize(frame).height, inInclusiveRange(130, 160));
    }
    await _capture(tester, 'home-flutter-full-scroll-dark');
    await _capture(
      tester,
      'championship-leaders-flutter-dark',
      crop: leaders.inflate(4),
    );

    await _pump(tester, height: fullHeight);
    expect(tester.getRect(_race), race);
    expect(tester.getRect(_leaders), leaders);
    expect(_within(_leaders, find.byType(RawImage)), findsNothing);
    for (final Finder card in [_driver, _constructor]) {
      expect(
        _within(card, find.byKey(GvRemoteImage.noMediaPlaceholderKey)),
        findsOneWidget,
      );
    }
    expect(tester.takeException(), isNull);
    await _capture(tester, 'home-flutter-full-scroll-dark-no-art');
  });

  testWidgets('Light keeps both leader cards readable with matched art', (
    tester,
  ) async {
    await _loadFonts(tester);
    await _pump(
      tester,
      height: 2300,
      useArtwork: true,
      loader: _cachedArtwork(),
      theme: AppThemePreference.light,
    );
    await _waitForImages(tester, [_driver, _constructor]);
    for (final Finder card in [_driver, _constructor]) {
      _expectTextClearOfArtwork(tester, card);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('failed art keeps both standings actions and localized copy', (
    tester,
  ) async {
    await _loadFonts(tester);
    final loader = FakeMediaImageLoader(
      failures: {
        _carRequest.cacheKey: MediaFailureKind.network,
        _trackRequest.cacheKey: MediaFailureKind.network,
        _portraitRequest.cacheKey: MediaFailureKind.network,
      },
    );
    for (final (String key, String route) in [
      ('home-driver-leader', '/standings/drivers/2026'),
      ('home-team-leader', '/standings/constructors/2026'),
    ]) {
      final router = await _pump(
        tester,
        width: 320,
        height: 2800,
        textScale: 2,
        useArtwork: true,
        loader: loader,
        theme: AppThemePreference.light,
        locale: const Locale('es'),
      );
      expect(find.text('Líderes del campeonato'), findsOneWidget);
      expect(_within(_race, find.text('24–26 jul')), findsOneWidget);
      for (final Finder card in [_driver, _constructor]) {
        expect(
          _within(card, find.byKey(GvRemoteImage.failedPlaceholderKey)),
          findsOneWidget,
        );
        _expectTextClearOfArtwork(tester, card);
      }
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(ValueKey('$key-standings')));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, route);
    }
  });

  testWidgets('team and season mismatches never load leader artwork', (
    tester,
  ) async {
    final loader = _cachedArtwork();
    await _pump(
      tester,
      height: 2300,
      useArtwork: true,
      loader: loader,
      driverKey: (
        season: 2026,
        driverId: 'max-verstappen',
        constructorId: 'ferrari',
      ),
      constructorArtSeason: 2025,
    );
    expect(_within(_driver, find.text('Max Verstappen')), findsOneWidget);
    expect(_within(_constructor, find.text('Ferrari')), findsOneWidget);
    for (final Finder card in [_driver, _constructor]) {
      expect(
        _within(card, find.byKey(GvRemoteImage.noMediaPlaceholderKey)),
        findsOneWidget,
      );
    }
    expect(loader.cacheProbes, isNot(contains(_portraitRequest.cacheKey)));
    expect(loader.cacheProbes, isNot(contains(_carRequest.cacheKey)));
  });

  testWidgets(
    'a different resolved constructor replaces Ferrari; ties show no rank or art',
    (tester) async {
      final loader = _cachedArtwork();
      await _pump(
        tester,
        height: 2300,
        useArtwork: true,
        loader: loader,
        drivers: [
          driverStandingEntry(
            driverId: 'max-verstappen',
            driverName: 'Max Verstappen',
            constructorId: 'red-bull',
            order: 0,
            position: 1,
            points: 241,
          ),
          driverStandingEntry(
            driverId: 'lando-norris',
            driverName: 'Lando Norris',
            constructorId: 'mclaren',
            order: 1,
            position: 1,
            points: 241,
          ),
        ],
        constructors: [
          constructorStandingEntry(
            constructorId: 'mclaren',
            seasonName: 'McLaren Formula 1 Team',
            order: 0,
            position: 1,
            points: 300.5,
          ),
        ],
      );
      expect(_within(_driver, find.text('Tied leaders')), findsOneWidget);
      expect(_within(_driver, find.text('P1')), findsNothing);
      expect(_within(_driver, find.byType(GvRemoteImage)), findsNothing);
      expect(find.text('Ferrari'), findsNothing);
      expect(
        _within(_constructor, find.text('McLaren Formula 1 Team')),
        findsOneWidget,
      );
      expect(_within(_constructor, find.text('300.5 pts')), findsOneWidget);
      expect(loader.cacheProbes, isNot(contains(_portraitRequest.cacheKey)));
      expect(loader.cacheProbes, isNot(contains(_carRequest.cacheKey)));
    },
  );
}
