import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/app/router/entity_navigation.dart';
import 'package:gridview/app/router/route_paths.dart';
import 'package:gridview/core/media/media_image_loader.dart';
import 'package:gridview/core/preferences/preference_values.dart';
import 'package:gridview/features/shared/domain/entities/driver.dart';
import 'package:gridview/features/shared/domain/entities/entity_profile.dart';
import 'package:gridview/features/shared/domain/entities/standing.dart';
import 'package:gridview/features/standings/presentation/standings_screen.dart';

import '../../test/support/entity_fixtures.dart';
import '../../test/support/fake_entity_repository.dart';
import '../../test/support/media_fixtures.dart';
import '../../test/support/primer_fonts.dart';
import '../../test/support/router_harness.dart';

const _northStar = 'design-exploration/ui-north-star';
const _output = '$_northStar/flutter-pilots/driver-detail-v1';
const _alonsoArt =
    '$_northStar/concepts/drivers-v1/assets/alonso-concept-cutout.png';
const _hamiltonArt =
    'design-exploration/art-direction/references/driver_hamilton_trial.png';
const _viewport = Size(390, 844);
const _insets = EdgeInsets.symmetric(vertical: 24);
const _season = 2026;
const _alonso = 'fernando-alonso';
const _hamilton = 'lewis-hamilton';
const _aston = 'aston-martin';
const _ferrari = 'ferrari';

const _portraitRequests = <DriverStandingPortraitKey, MediaImageRequest>{
  (
    season: _season,
    driverId: _alonso,
    constructorId: _aston,
  ): MediaImageRequest(
    url: 'https://review.invalid/alonso-aston.png',
    cacheKey: 'driver-detail-alonso-aston',
  ),
  (
    season: _season,
    driverId: _hamilton,
    constructorId: _ferrari,
  ): MediaImageRequest(
    url: 'https://review.invalid/hamilton-ferrari.png',
    cacheKey: 'driver-detail-hamilton-ferrari',
  ),
};

const _alonsoDriver = Driver(
  id: _alonso,
  fullName: 'Fernando Alonso',
  shortCode: 'ALO',
  permanentNumber: 14,
  nationality: 'Spanish',
  dateOfBirth: '1981-07-29',
  placeOfBirth: 'Oviedo, Spain',
  biography:
      'Fernando Alonso won the Formula 1 World Drivers’ Championship in '
      '2005 and 2006. He made his Formula 1 debut in 2001 and returned to '
      'the grid in 2021 after two seasons away.',
);

const _hamiltonDriver = Driver(
  id: _hamilton,
  fullName: 'Lewis Hamilton',
  shortCode: 'HAM',
  permanentNumber: 44,
  nationality: 'British',
  dateOfBirth: '1985-01-07',
  placeOfBirth: 'Stevenage, United Kingdom',
  biography:
      'Lewis Hamilton made his Formula 1 debut in 2007 and won his first '
      'World Drivers’ Championship the following year.',
);

Future<void> _open(
  WidgetTester tester,
  FakeMediaImageLoader loader, {
  AppThemePreference theme = AppThemePreference.dark,
  Driver driver = _alonsoDriver,
  int season = _season,
  String? constructor,
  bool includeArt = true,
  Size size = _viewport,
  double textScale = 1,
  Locale locale = const Locale('en'),
}) async {
  await loadArchivo(tester);
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = size * 2;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final bool alonso = driver.id == _alonso;
  final String team = constructor ?? (alonso ? _aston : _ferrari);
  final router = await pumpApp(
    tester,
    surfaceSize: size,
    padding: _insets,
    disableAnimations: true,
    clock: DateTime.utc(_season, 7, 18, 12, 10),
    preferences: AppPreferences.defaults.copyWith(theme: theme),
    currentSeason: _season,
    textScale: textScale,
    locale: locale,
    drivers: FakeDriverRepository(
      profile: (s, id) => s != season || id != driver.id
          ? null
          : DriverProfile(
              driver: driver,
              season: s,
              participations: [
                participation(
                  season: s,
                  driverId: id,
                  constructorId: team,
                  teamName: switch (team) {
                    _aston => 'Aston Martin Aramco Formula One Team',
                    _ferrari => 'Scuderia Ferrari',
                    _ => 'Mercedes-AMG PETRONAS F1 Team',
                  },
                  teamColor: team == _aston ? '#229989' : '#E8002D',
                  raceNumber: driver.permanentNumber,
                ),
              ],
              // Representative fixture values for layout, not live results.
              standing: DriverStanding(
                season: s,
                driverId: id,
                position: alonso ? 8 : 4,
                points: alonso ? 47.5 : 114,
                constructorId: team,
                wins: alonso ? 0 : 1,
                podiums: alonso ? 1 : 4,
              ),
            ),
    ),
    mediaLoader: loader,
    providerOverrides: [
      if (includeArt)
        driverStandingsPortraitsProvider.overrideWithValue(_portraitRequests),
    ],
  );
  unawaited(
    router.push(
      RoutePaths.driver(driver.id),
      extra: EntityNavigationOrigin('/', season: season),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _key(String value) => find.byKey(ValueKey<String>(value));

FakeMediaImageLoader _cachedPortraits() {
  final File alonso = File(_alonsoArt);
  final File hamilton = File(_hamiltonArt);
  expect(
    alonso.existsSync(),
    isTrue,
    reason: 'Restore the Alonso review cutout.',
  );
  expect(
    hamilton.existsSync(),
    isTrue,
    reason: 'Restore the Hamilton review art.',
  );
  return FakeMediaImageLoader(
    cachedFiles: {
      'driver-detail-alonso-aston': alonso,
      'driver-detail-hamilton-ferrari': hamilton,
    },
  );
}

Future<void> _waitForPortrait(WidgetTester tester) async {
  final Finder portrait = _key('driver-plate-portrait');
  final Finder shown = find.ancestor(
    of: portrait,
    matching: find.byWidgetPredicate((w) => w is Opacity && w.opacity == 1),
  );
  for (int frame = 0; frame < 40 && shown.evaluate().isEmpty; frame++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
  expect(shown, findsOneWidget);
  expect(
    tester.getTopLeft(portrait).dy,
    greaterThanOrEqualTo(
      tester.getBottomLeft(_key('driver-plate-name')).dy - 0.01,
    ),
  );
  expect(
    tester.getBottomRight(portrait).dy,
    tester.getBottomRight(_key('driver-plate')).dy,
  );
  expect(tester.takeException(), isNull);
}

Future<void> _capture(WidgetTester tester, String name, double height) async {
  expect(tester.takeException(), isNull);
  final OffsetLayer layer =
      tester.binding.renderViews.single.debugLayer! as OffsetLayer;
  final double ratio = tester.view.devicePixelRatio;
  await tester.runAsync(() async {
    final ui.Image image = await layer.toImage(
      Rect.fromLTWH(0, 0, _viewport.width * ratio, height * ratio),
      pixelRatio: 1 / ratio,
    );
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    Directory(_output).createSync(recursive: true);
    File('$_output/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}

void main() {
  testWidgets('captures Alonso in Dark and the full scroll', (tester) async {
    final FakeMediaImageLoader loader = _cachedPortraits();
    await _open(tester, loader);
    await _waitForPortrait(tester);
    expect(loader.cacheProbes, ['driver-detail-alonso-aston']);
    expect(loader.fetches, isEmpty);
    expect(find.text('Fernando Alonso'), findsOneWidget);
    expect(
      tester.widget<Text>(_key('driver-hero-team')).data,
      'Aston Martin Aramco Formula One Team',
    );
    expect(tester.widget<Text>(_key('driver-plate-figure')).data, '14');
    expect(
      tester.getSize(_key('driver-plate-portrait')).width,
      greaterThan(200),
    );
    await _capture(tester, 'driver-detail-390x844-dark-alonso', 844);

    const Size full = Size(390, 1500);
    tester.view.physicalSize = full * tester.view.devicePixelRatio;
    await tester.binding.setSurfaceSize(full);
    await tester.pumpAndSettle();
    expect(find.text('47.5'), findsOneWidget);
    expect(find.text('Oviedo, Spain'), findsOneWidget);
    final Finder about = find.text(_alonsoDriver.biography!);
    expect(about, findsOneWidget);
    final ListView list = tester.widget(_key('driver-detail-list'));
    await _capture(
      tester,
      'driver-detail-full-scroll-dark-alonso',
      (tester.getBottomLeft(about).dy + (list.padding! as EdgeInsets).bottom)
          .ceilToDouble(),
    );
  });

  testWidgets('captures the compact Dark hero without review artwork', (
    tester,
  ) async {
    final FakeMediaImageLoader loader = FakeMediaImageLoader();
    await _open(tester, loader, includeArt: false);
    expect(loader.cacheProbes, isEmpty);
    expect(_key('driver-plate-portrait'), findsNothing);
    expect(find.text('Fernando Alonso').hitTestable(), findsOneWidget);
    expect(find.text("View drivers' standings").hitTestable(), findsOneWidget);
    await _capture(tester, 'driver-detail-390x844-dark-no-art', 844);
  });

  testWidgets('captures Alonso in Light', (tester) async {
    await _open(tester, _cachedPortraits(), theme: AppThemePreference.light);
    await _waitForPortrait(tester);
    await _capture(tester, 'driver-detail-390x844-light-alonso', 844);
  });

  testWidgets('captures Hamilton with the Ferrari portrait', (tester) async {
    final FakeMediaImageLoader loader = _cachedPortraits();
    await _open(tester, loader, driver: _hamiltonDriver);
    await _waitForPortrait(tester);
    expect(loader.cacheProbes, ['driver-detail-hamilton-ferrari']);
    expect(
      tester.widget<Text>(_key('driver-hero-team')).data,
      'Scuderia Ferrari',
    );
    await _capture(tester, 'driver-detail-390x844-dark-hamilton', 844);
  });

  for (final (Driver driver, int season, String team) in [
    (_alonsoDriver, 2025, _aston),
    (_hamiltonDriver, _season, 'mercedes'),
    (
      const Driver(id: 'fixture-driver', fullName: 'Fixture Driver'),
      _season,
      _aston,
    ),
  ]) {
    testWidgets('art is scoped to ${driver.id}, $season and $team', (
      tester,
    ) async {
      final FakeMediaImageLoader loader = _cachedPortraits();
      await _open(
        tester,
        loader,
        driver: driver,
        season: season,
        constructor: team,
      );
      expect(loader.cacheProbes, isEmpty);
      expect(_key('driver-plate-portrait'), findsNothing);
      expect(find.text('$season season'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('narrow Spanish large text stacks a long name and portrait', (
    tester,
  ) async {
    const String longName = 'Fernando Maximiliano Alejandro Alonso';
    await _open(
      tester,
      _cachedPortraits(),
      driver: const Driver(
        id: _alonso,
        fullName: longName,
        nationality: 'Española',
        permanentNumber: 14,
      ),
      size: const Size(320, 693),
      textScale: 2,
      locale: const Locale('es'),
    );
    await _waitForPortrait(tester);
    expect(find.text(longName), findsOneWidget);
    expect(
      tester.getBottomLeft(_key('driver-plate-board')).dy,
      lessThanOrEqualTo(tester.getTopLeft(_key('driver-plate-portrait')).dy),
    );
    await tester.scrollUntilVisible(_key('driver-championship'), 200);
    expect(find.text('47,5'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
