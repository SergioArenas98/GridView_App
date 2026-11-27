// Render the production Home screen with the Phase 8.1 local review fixtures.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/core/media/media_image_loader.dart';
import 'package:gridview/core/media/media_load_outcome.dart';
import 'package:gridview/core/preferences/preference_values.dart';
import 'package:gridview/core/time/timezones.dart';
import 'package:gridview/core/widgets/widgets.dart';
import 'package:gridview/features/calendar/presentation/grand_prix_detail_screen.dart';
import 'package:gridview/features/drivers/presentation/driver_detail_screen.dart';
import 'package:gridview/features/home/presentation/home_screen.dart';
import 'package:gridview/features/home/presentation/widgets/home_explore_strip.dart';
import 'package:gridview/features/home/presentation/widgets/home_featured_constructor.dart';
import 'package:gridview/features/home/presentation/widgets/home_hero.dart';
import 'package:gridview/features/shared/domain/entities/enums.dart';
import 'package:gridview/features/shared/domain/entities/race_result.dart';
import 'package:gridview/features/shared/domain/entities/standing_entry.dart';
import 'package:gridview/features/standings/presentation/standings_screen.dart';
import 'package:gridview/l10n/app_localizations.dart';

import 'package:intl/date_symbol_data_local.dart';

import '../../test/support/domain_fixtures.dart';
import '../../test/support/fake_repository.dart';
import '../../test/support/media_fixtures.dart';
import '../../test/support/primer_fonts.dart';
import '../../test/support/router_harness.dart';

const _root = 'design-exploration/ui-north-star';
const _output = '$_root/flutter-pilots/home-refinement-v1';
const _car = '$_root/concepts/constructors-v1/assets/ferrari-concept.png';
const _track = '$_output/artwork/spa-2026-faceted-layout.png';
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

Future<void> _pump(
  WidgetTester tester, {
  double width = _width,
  double height = _height,
  bool useArtwork = false,
  MediaImageLoader? loader,
  DriverStandingPortraitKey driverKey = _reviewDriver,
  List<DriverStandingEntry>? drivers,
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

  final List<ConstructorStandingEntry> teams = [
    constructorStandingEntry(
      constructorId: 'ferrari',
      seasonName: 'Ferrari',
      order: 0,
      position: 1,
      points: 342.5,
      teamColor: '#E8002D',
    ),
  ];
  await pumpApp(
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
        if (useArtwork) (season: 2026, constructorId: 'ferrari'): _carRequest,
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

Finder get _feature => find.byType(HomeFeaturedConstructor);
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
    File('$_output/$name.png').writeAsBytesSync(png.buffer.asUint8List());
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

Future<void> _expectDiagramSemantics(WidgetTester tester, bool visible) async {
  final SemanticsHandle semantics = tester.ensureSemantics();
  try {
    await tester.pump();
    final String label = AppLocalizations.of(
      tester.element(_race),
    ).circuitLayoutImage('Circuit de Spa-Francorchamps');
    expect(
      find.bySemanticsLabel(label),
      visible ? findsOneWidget : findsNothing,
    );
  } finally {
    semantics.dispose();
  }
}

void main() {
  setUpAll(() async {
    ensureTimeZonesInitialized();
    await initializeDateFormatting('es');
  });

  testWidgets('captures Home, full scroll, and the verified circuit card', (
    tester,
  ) async {
    await _loadFonts(tester);
    final loader = _cachedArtwork();
    await _pump(tester, useArtwork: true, loader: loader);
    await _waitForImages(tester, [_feature, _race]);
    final Rect race = tester.getRect(_race);
    final Rect navigation = tester.getRect(_navigation);
    expect(race.bottom, lessThan(navigation.top));
    await _expectDiagramSemantics(tester, true);
    _expectTextClearOfArtwork(tester, _race);
    await _capture(tester, 'home-flutter-390x844-dark');
    await _capture(
      tester,
      'grand-prix-flutter-spa-dark',
      crop: race.inflate(4),
    );

    const double tall = 2200;
    await _pump(tester, height: tall, useArtwork: true, loader: loader);
    final double contentBottom =
        tester.getRect(find.byType(HomeExploreStrip)).bottom + 24;
    final double fullHeight =
        (contentBottom + tall - tester.getRect(_navigation).top).ceilToDouble();
    await _pump(tester, height: fullHeight, useArtwork: true, loader: loader);
    await _waitForImages(tester, [_feature, _race, _driver]);
    _expectTextClearOfArtwork(tester, _driver);
    expect(loader.fetches, isEmpty);
    expect(tester.takeException(), isNull);
    await _capture(tester, 'home-flutter-full-scroll-dark');

    await _pump(tester);
    expect(tester.getRect(_race), race);
    expect(tester.getRect(_navigation), navigation);
    expect(_within(_race, find.byType(GvRemoteImage)), findsNothing);
    await _pump(tester, height: fullHeight);
    expect(
      _within(_driver, find.byKey(GvRemoteImage.noMediaPlaceholderKey)),
      findsOneWidget,
    );
    await _capture(tester, 'home-flutter-full-scroll-dark-no-art');
  });

  testWidgets('Light renders both artworks without crossing the text', (
    tester,
  ) async {
    await _loadFonts(tester);
    await _pump(
      tester,
      height: 2200,
      useArtwork: true,
      loader: _cachedArtwork(),
      theme: AppThemePreference.light,
    );
    await _waitForImages(tester, [_race, _driver]);
    _expectTextClearOfArtwork(tester, _race);
    _expectTextClearOfArtwork(tester, _driver);
    expect(tester.takeException(), isNull);
  });

  testWidgets('localized details remain available offline in Light', (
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
    await _pump(
      tester,
      width: 320,
      height: 2800,
      textScale: 2,
      useArtwork: true,
      loader: loader,
      theme: AppThemePreference.light,
      locale: const Locale('es'),
    );
    for (final Finder card in [_race, _driver]) {
      expect(
        _within(card, find.byKey(GvRemoteImage.failedPlaceholderKey)),
        findsOneWidget,
      );
    }
    expect(_within(_race, find.text('24–26 jul')), findsOneWidget);
    expect(_within(_race, find.text('Belgian Grand Prix')), findsOneWidget);
    expect(
      _within(_race, find.text('Circuit de Spa-Francorchamps')),
      findsOneWidget,
    );
    expect(_within(_race, find.textContaining('Stavelot')), findsNothing);
    await _expectDiagramSemantics(tester, false);
    _expectTextClearOfArtwork(tester, _race);
    _expectTextClearOfArtwork(tester, _driver);
    expect(tester.takeException(), isNull);
    await tester.tap(_race);
    await tester.pumpAndSettle();
    final detail = tester.widget<GrandPrixDetailScreen>(
      find.byType(GrandPrixDetailScreen),
    );
    expect((detail.season, detail.round), (2026, 13));
  });

  testWidgets(
    'the portrait requires the resolved driver, constructor and season',
    (tester) async {
      await _loadFonts(tester);
      final loader = _cachedArtwork();
      for (final DriverStandingPortraitKey mismatched
          in <DriverStandingPortraitKey>[
            (
              season: 2025,
              driverId: 'max-verstappen',
              constructorId: 'red-bull',
            ),
            (
              season: 2026,
              driverId: 'max-verstappen',
              constructorId: 'ferrari',
            ),
          ]) {
        await _pump(
          tester,
          height: 2100,
          useArtwork: true,
          loader: loader,
          driverKey: mismatched,
        );
        expect(
          _within(_driver, find.byKey(GvRemoteImage.noMediaPlaceholderKey)),
          findsOneWidget,
        );
      }
      await _pump(
        tester,
        height: 2100,
        useArtwork: true,
        loader: loader,
        drivers: [
          driverStandingEntry(
            order: 0,
            position: 1,
            driverId: 'lando-norris',
            driverName: 'Lando Norris',
            constructorId: 'mclaren',
            constructorName: 'McLaren',
            points: 242.5,
          ),
        ],
      );
      expect(
        _within(_driver, find.byKey(GvRemoteImage.noMediaPlaceholderKey)),
        findsOneWidget,
      );
      expect(_within(_driver, find.text('Lando Norris')), findsOneWidget);
      expect(_within(_driver, find.text('McLaren')), findsOneWidget);
      expect(_within(_driver, find.text('242.5 pts')), findsOneWidget);
      expect(loader.cacheProbes, isNot(contains(_portraitRequest.cacheKey)));
      await tester.tap(_driver);
      await tester.pumpAndSettle();
      final detail = tester.widget<DriverDetailScreen>(
        find.byType(DriverDetailScreen),
      );
      expect(detail.driverId, 'lando-norris');
    },
  );
}
