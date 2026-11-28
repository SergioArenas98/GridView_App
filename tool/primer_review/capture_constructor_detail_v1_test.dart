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
import 'package:gridview/core/widgets/widgets.dart';
import 'package:gridview/features/shared/domain/entities/constructor.dart';
import 'package:gridview/features/shared/domain/entities/entity_profile.dart';
import 'package:gridview/features/shared/domain/entities/season_entry.dart';
import 'package:gridview/features/shared/domain/entities/standing.dart';
import 'package:gridview/features/standings/presentation/standings_screen.dart';

import '../../test/support/entity_fixtures.dart';
import '../../test/support/fake_entity_repository.dart';
import '../../test/support/media_fixtures.dart';
import '../../test/support/primer_fonts.dart';
import '../../test/support/router_harness.dart';

const _northStar = 'design-exploration/ui-north-star';
const _output = '$_northStar/flutter-pilots/constructor-detail-v1';
const _art = '$_northStar/concepts/constructors-v1/assets';
const _viewport = Size(390, 844);
const _insets = EdgeInsets.symmetric(vertical: 24);
const _season = 2026;
const _ferrari = 'ferrari';
const _aston = 'aston-martin';
const _ferrariOfficial = 'Scuderia Ferrari HP';
const _ferrariAbout =
    'Ferrari’s Formula 1 team is based in Maranello, Italy. It has competed '
    'in the World Championship since its inaugural season.';

// These entries authorize concept artwork for the review fixtures only.
// The capture season does not identify the cars' model year.
const _artwork = <({int season, String constructorId}), MediaImageRequest>{
  (season: _season, constructorId: _ferrari): MediaImageRequest(
    url: 'https://review.invalid/ferrari-concept.png',
    cacheKey: 'constructor-detail-ferrari-concept',
  ),
  (season: _season, constructorId: _aston): MediaImageRequest(
    url: 'https://review.invalid/aston-martin-concept.png',
    cacheKey: 'constructor-detail-aston-martin-concept',
  ),
};

TeamProfile _team(int season, String id, {String? officialName}) {
  final bool ferrari = id == _ferrari;
  final bool aston = id == _aston;
  final String name = switch (id) {
    _ferrari => 'Ferrari',
    _aston => 'Aston Martin',
    _ => 'Fixture Racing',
  };
  return TeamProfile(
    constructor: Constructor(
      id: id,
      name: name,
      nationality: ferrari ? 'Italian' : 'British',
      biography: ferrari
          ? _ferrariAbout
          : 'The Aston Martin Formula 1 team is based in Silverstone.',
    ),
    season: season,
    seasonEntry: ConstructorSeasonEntry(
      id: '$season-$id',
      constructorId: id,
      season: season,
      fullName:
          officialName ??
          (ferrari
              ? _ferrariOfficial
              : aston
              ? 'Aston Martin Aramco Formula One Team'
              : name),
      shortName: officialName == null ? name : null,
      colorPrimary: ferrari ? '#E8002D' : (aston ? '#229989' : null),
      powerUnit: ferrari ? 'Ferrari' : 'Honda',
      teamPrincipal: ferrari ? 'Frédéric Vasseur' : null,
      base: ferrari ? 'Maranello, Italy' : 'Silverstone, United Kingdom',
    ),
    // Representative championship figures for the capture only.
    standing: ConstructorStanding(
      season: season,
      constructorId: id,
      position: ferrari ? 3 : 7,
      points: ferrari ? 212.5 : 46.5,
      wins: ferrari ? 3 : null,
    ),
    lineup: ferrari
        ? [
            lineupMember(
              season: season,
              driverId: 'charles-leclerc',
              name: 'Charles Leclerc',
              shortCode: 'LEC',
              raceNumber: 16,
            ),
            lineupMember(
              season: season,
              driverId: 'lewis-hamilton',
              name: 'Lewis Hamilton',
              shortCode: 'HAM',
              raceNumber: 44,
            ),
          ]
        : [
            lineupMember(
              season: season,
              driverId: 'fernando-alonso',
              name: 'Fernando Alonso',
              shortCode: 'ALO',
              raceNumber: 14,
            ),
            lineupMember(
              season: season,
              driverId: 'lance-stroll',
              name: 'Lance Stroll',
              shortCode: 'STR',
              raceNumber: 18,
            ),
          ],
  );
}

Future<void> _open(
  WidgetTester tester,
  FakeMediaImageLoader loader, {
  AppThemePreference theme = AppThemePreference.dark,
  String id = _ferrari,
  int season = _season,
  bool includeArt = true,
  Size size = _viewport,
  double textScale = 1,
  Locale locale = const Locale('en'),
  String? officialName,
}) async {
  await loadArchivo(tester);
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = size * 2;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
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
    constructors: FakeConstructorRepository(
      profile: (s, constructorId) => s == season && constructorId == id
          ? _team(s, constructorId, officialName: officialName)
          : null,
    ),
    mediaLoader: loader,
    providerOverrides: [
      if (includeArt)
        constructorStandingsArtProvider.overrideWithValue(_artwork),
    ],
  );
  unawaited(
    router.push(
      RoutePaths.constructor(id),
      extra: EntityNavigationOrigin('/', season: season),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _key(String value) => find.byKey(ValueKey<String>(value));

void _expectCompactHero(WidgetTester tester) {
  expect(
    tester.getBottomLeft(_key('team-banner')).dy -
        tester.getBottomLeft(find.text('Italian')).dy,
    closeTo(16, 0.01),
  );
  expect(
    find.text("View constructors' standings").hitTestable(),
    findsOneWidget,
  );
}

FakeMediaImageLoader _cachedCars() {
  final File ferrari = File('$_art/ferrari-concept.png');
  final File aston = File('$_art/aston-martin-concept.png');
  expect(ferrari.existsSync(), isTrue);
  expect(aston.existsSync(), isTrue);
  return FakeMediaImageLoader(
    cachedFiles: {
      'constructor-detail-ferrari-concept': ferrari,
      'constructor-detail-aston-martin-concept': aston,
    },
  );
}

Future<void> _waitForCar(WidgetTester tester) async {
  final Finder car = _key('team-banner-car');
  final Finder shown = find.ancestor(
    of: car,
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
    tester.getTopLeft(car).dy,
    greaterThan(tester.getBottomLeft(_key('team-banner-name')).dy),
  );
  expect(tester.widget<GvRemoteImage>(car).fit, BoxFit.contain);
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
  testWidgets('captures Ferrari in Dark and the full page', (tester) async {
    final FakeMediaImageLoader loader = _cachedCars();
    await _open(tester, loader);
    await _waitForCar(tester);
    expect(loader.cacheProbes, ['constructor-detail-ferrari-concept']);
    expect(loader.fetches, isEmpty);
    expect(find.text(_ferrariOfficial), findsOneWidget);
    expect(tester.getSize(_key('team-banner-car')).width, greaterThan(320));
    expect(find.text('212.5').hitTestable(), findsOneWidget);
    expect(find.text('Charles Leclerc').hitTestable(), findsOneWidget);
    await _capture(tester, 'constructor-detail-390x844-dark-ferrari', 844);

    const Size full = Size(390, 1500);
    tester.view.physicalSize = full * tester.view.devicePixelRatio;
    await tester.binding.setSurfaceSize(full);
    await tester.pumpAndSettle();
    expect(find.text('Lewis Hamilton'), findsOneWidget);
    expect(find.text('From season start'), findsNWidgets(2));
    expect(find.text('Maranello, Italy'), findsOneWidget);
    final Finder about = find.text(_ferrariAbout);
    expect(about, findsOneWidget);
    final ListView list = tester.widget(_key('team-detail-list'));
    await _capture(
      tester,
      'constructor-detail-full-scroll-dark-ferrari',
      (tester.getBottomLeft(about).dy + (list.padding! as EdgeInsets).bottom)
          .ceilToDouble(),
    );
  });

  testWidgets('captures Aston Martin in Dark', (tester) async {
    final FakeMediaImageLoader loader = _cachedCars();
    await _open(tester, loader, id: _aston);
    await _waitForCar(tester);
    expect(loader.cacheProbes, ['constructor-detail-aston-martin-concept']);
    expect(find.text('Aston Martin Aramco Formula One Team'), findsOneWidget);
    expect(find.text('Wins'), findsNothing);
    await _capture(tester, 'constructor-detail-390x844-dark-aston-martin', 844);
  });

  testWidgets('captures the compact hero without artwork', (tester) async {
    final FakeMediaImageLoader loader = FakeMediaImageLoader();
    await _open(tester, loader, includeArt: false);
    expect(loader.cacheProbes, isEmpty);
    expect(_key('team-banner-car'), findsNothing);
    _expectCompactHero(tester);
    await _capture(tester, 'constructor-detail-390x844-dark-no-art', 844);
  });

  testWidgets('captures Ferrari in Light', (tester) async {
    await _open(tester, _cachedCars(), theme: AppThemePreference.light);
    await _waitForCar(tester);
    await _capture(tester, 'constructor-detail-390x844-light-ferrari', 844);
  });

  for (final (String id, int season) in [
    (_ferrari, 2025),
    ('fixture-team', _season),
  ]) {
    testWidgets('no car for mismatched constructor or season: $id, $season', (
      tester,
    ) async {
      final FakeMediaImageLoader loader = _cachedCars();
      await _open(tester, loader, id: id, season: season);
      expect(loader.cacheProbes, isEmpty);
      expect(_key('team-banner-car'), findsNothing);
      expect(find.text('$season season'), findsOneWidget);
    });
  }

  testWidgets('failed car load leaves the same compact hero', (tester) async {
    final FakeMediaImageLoader loader = FakeMediaImageLoader();
    await _open(tester, loader);
    expect(loader.fetches, ['constructor-detail-ferrari-concept']);
    expect(find.byKey(GvRemoteImage.failedPlaceholderKey), findsOneWidget);
    _expectCompactHero(tester);
  });

  testWidgets('narrow Spanish large text protects a long name from the car', (
    tester,
  ) async {
    const String longName =
        'Scuderia Ferrari Programa Internacional de Fórmula Uno';
    await _open(
      tester,
      _cachedCars(),
      officialName: longName,
      size: const Size(320, 693),
      textScale: 2,
      locale: const Locale('es'),
    );
    await _waitForCar(tester);
    expect(tester.widget<Text>(_key('team-banner-name')).data, longName);
    await tester.scrollUntilVisible(_key('team-championship'), 200);
    expect(find.text('212,5'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
