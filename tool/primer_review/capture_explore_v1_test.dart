import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/core/media/media_image_loader.dart';
import 'package:gridview/core/preferences/preference_values.dart';
import 'package:gridview/core/widgets/widgets.dart';
import 'package:gridview/features/calendar/presentation/calendar_screen.dart';
import 'package:gridview/features/shared/domain/entities/season_card.dart';
import 'package:gridview/features/standings/presentation/standings_screen.dart';

import '../../test/support/domain_fixtures.dart';
import '../../test/support/entity_fixtures.dart';
import '../../test/support/fake_entity_repository.dart';
import '../../test/support/media_fixtures.dart';
import '../../test/support/primer_fonts.dart';
import '../../test/support/router_harness.dart';

const _northStar = 'design-exploration/ui-north-star';
const _pilots = '$_northStar/flutter-pilots';
const _out = '$_pilots/explore-v1';
const _portraitRefs = 'design-exploration/art-direction/references';
const _viewport = Size(390, 844);
const _season = 2026;
const _spa = (season: _season, round: 13, circuitId: 'spa-francorchamps');

const Map<DriverStandingPortraitKey, String> _portraitFiles = {
  (season: _season, driverId: 'fernando-alonso', constructorId: 'aston-martin'):
      '$_northStar/concepts/drivers-v1/assets/alonso-concept-cutout.png',
  (season: _season, driverId: 'lewis-hamilton', constructorId: 'ferrari'):
      '$_portraitRefs/driver_hamilton_trial.png',
  (season: _season, driverId: 'lando-norris', constructorId: 'mclaren'):
      '$_portraitRefs/driver_norris_trial.png',
  (season: _season, driverId: 'max-verstappen', constructorId: 'red-bull'):
      '$_portraitRefs/driver_verstappen_trial.png',
};

MediaImageRequest _request(String id) =>
    MediaImageRequest(url: 'https://review.invalid/$id.png', cacheKey: id);

// Fixed review snapshot. The competitor order follows the display names, and
// the circuits follow the same sample mid-season sequence as Calendar V1.
List<SeasonDriverCard> _drivers(int season) => [
  for (final (order, (id, name, code, number, team, nationality)) in const [
    ('fernando-alonso', 'Fernando Alonso', 'ALO', 14, 1, 'Spanish'),
    ('kimi-antonelli', 'Kimi Antonelli', 'ANT', 12, 4, 'Italian'),
    ('franco-colapinto', 'Franco Colapinto', 'COL', 43, 0, 'Argentine'),
    ('pierre-gasly', 'Pierre Gasly', 'GAS', 10, 0, 'French'),
    ('lewis-hamilton', 'Lewis Hamilton', 'HAM', 44, 2, 'British'),
    ('charles-leclerc', 'Charles Leclerc', 'LEC', 16, 2, 'Monegasque'),
    ('lando-norris', 'Lando Norris', 'NOR', 4, 3, 'British'),
    ('oscar-piastri', 'Oscar Piastri', 'PIA', 81, 3, 'Australian'),
    ('george-russell', 'George Russell', 'RUS', 63, 4, 'British'),
    ('max-verstappen', 'Max Verstappen', 'VER', 3, 5, 'Dutch'),
  ].indexed)
    driverCard(
      season: season,
      order: order,
      driverId: id,
      name: name,
      shortCode: code,
      raceNumber: number,
      constructorId: _teamFacts[team].$1,
      teamName: _teamFacts[team].$2,
      teamColor: _teamFacts[team].$3,
      nationality: nationality,
    ),
];

const _teamFacts = [
  ('alpine', 'BWT Alpine Formula One Team', '#3C80CC', 'Mercedes'),
  ('aston-martin', 'Aston Martin Aramco Formula One Team', '#229989', 'Honda'),
  ('ferrari', 'Scuderia Ferrari', '#E8002D', 'Ferrari'),
  ('mclaren', 'McLaren Formula 1 Team', '#FF8000', 'Mercedes'),
  ('mercedes', 'Mercedes-AMG PETRONAS F1 Team', '#27B9AF', 'Mercedes'),
  ('red-bull', 'Oracle Red Bull Racing', '#486ADE', 'Red Bull Ford'),
  ('williams', 'Williams Racing', '#4B7FE0', 'Mercedes'),
];

List<SeasonTeamCard> _teams(int season) {
  final List<SeasonDriverCard> drivers = _drivers(season);
  return [
    for (final (order, (id, name, color, powerUnit)) in _teamFacts.indexed)
      teamCard(
        season: season,
        order: order,
        constructorId: id,
        stableName: name,
        teamColor: color,
        powerUnit: powerUnit,
        lineup: [
          for (final driver in drivers.where((d) => d.constructorId == id))
            lineupMember(
              season: season,
              driverId: driver.driverId,
              name: driver.name,
              shortCode: driver.shortCode,
            ),
        ],
      ),
  ];
}

List<SeasonCircuitCard> _circuits(int season) => [
  for (final (index, (id, name, locality, country, metres, event, start))
      in const [
        (
          'silverstone',
          'Silverstone Circuit',
          'Silverstone',
          'United Kingdom',
          5891,
          'British Grand Prix',
          '2026-07-03',
        ),
        (
          'monza',
          'Autodromo Nazionale Monza',
          'Monza',
          'Italy',
          5793,
          'Italian Grand Prix',
          '2026-07-10',
        ),
        (
          'spa-francorchamps',
          'Circuit de Spa-Francorchamps',
          'Stavelot',
          'Belgium',
          7004,
          'Belgian Grand Prix',
          '2026-07-24',
        ),
        (
          'hungaroring',
          'Hungaroring',
          'Mogyoród',
          'Hungary',
          4381,
          'Hungarian Grand Prix',
          '2026-07-31',
        ),
        (
          'zandvoort',
          'Circuit Zandvoort',
          'Zandvoort',
          'Netherlands',
          4259,
          'Dutch Grand Prix',
          '2026-08-21',
        ),
        (
          'baku',
          'Baku City Circuit',
          'Baku',
          'Azerbaijan',
          6003,
          'Azerbaijan Grand Prix',
          '2026-09-04',
        ),
        (
          'marina-bay',
          'Marina Bay Street Circuit',
          'Singapore',
          'Singapore',
          4940,
          'Singapore Grand Prix',
          '2026-09-18',
        ),
      ].indexed)
    circuitCard(
      season: season,
      order: index + 11,
      circuitId: id,
      name: name,
      locality: locality,
      country: country,
      lengthMeters: metres,
      related: relatedGrandPrix(
        season: season,
        round: index + 11,
        name: event,
        startDate: start,
        endDate: null,
      ),
    ),
];

Future<void> _pump(
  WidgetTester tester, {
  String category = 'drivers',
  AppThemePreference theme = AppThemePreference.dark,
  FakeMediaImageLoader? loader,
  Map<DriverStandingPortraitKey, MediaImageRequest> portraits = const {},
  Map<({int season, String constructorId}), MediaImageRequest> cars = const {},
  Map<({int season, int round, String circuitId}), MediaImageRequest> layouts =
      const {},
  Size size = _viewport,
  double textScale = 1,
  Locale locale = const Locale('en'),
}) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = size * 2;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await pumpApp(
    tester,
    initialLocation: '/explore/$category',
    surfaceSize: size,
    padding: const EdgeInsets.only(top: 24, bottom: 24),
    textScale: textScale,
    locale: locale,
    disableAnimations: true,
    mockData: true,
    clock: DateTime.utc(2026, 7, 18, 12),
    syncMetadata: (String key) =>
        key == 'bootstrap' ? syncedMetadata(key) : null,
    preferences: AppPreferences.defaults.copyWith(theme: theme),
    drivers: FakeDriverRepository(cards: _drivers),
    constructors: FakeConstructorRepository(cards: _teams),
    circuits: FakeCircuitRepository(cards: _circuits),
    mediaLoader: loader,
    providerOverrides: [
      driverStandingsPortraitsProvider.overrideWithValue(portraits),
      constructorStandingsArtProvider.overrideWithValue(cars),
      calendarCircuitArtProvider.overrideWithValue(layouts),
    ],
  );
  expect(tester.takeException(), isNull);
}

Finder _row(String id) => find.byKey(ValueKey<String>('explore-$id'));

Finder _inside(String id, Finder matching) =>
    find.descendant(of: _row(id), matching: matching);

Future<void> _select(WidgetTester tester, String name) async {
  await tester.tap(
    find
        .descendant(
          of: find.byType(GvPrimerSegmentedControl),
          matching: find.text(name),
        )
        .hitTestable(),
  );
  await tester.pumpAndSettle();
}

Future<void> _waitForArt(WidgetTester tester, String id) async {
  final Finder image = _inside(id, find.byType(RawImage));
  bool ready() =>
      image.evaluate().isNotEmpty &&
      tester.renderObject<RenderImage>(image).image != null;
  for (int frame = 0; frame < 40 && !ready(); frame++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
  expect(ready(), isTrue, reason: '$id artwork decoded');
  await tester.pumpAndSettle();
}

Future<void> _loadFonts(WidgetTester tester) async {
  await loadArchivo(tester);
  final String root = Platform.environment['FLUTTER_ROOT']!;
  await tester.runAsync(() async {
    final File icons = File(
      '$root/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
    );
    await (FontLoader(
      'MaterialIcons',
    )..addFont(icons.readAsBytes().then(ByteData.sublistView))).load();
  });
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
    expect(Size(image.width.toDouble(), image.height.toDouble()), _viewport);
    final ByteData data = (await image.toByteData(
      format: ui.ImageByteFormat.png,
    ))!;
    image.dispose();
    File('$_out/$name')
      ..createSync(recursive: true)
      ..writeAsBytesSync(data.buffer.asUint8List());
  });
}

void _expectOrdered(WidgetTester tester, List<String> ids) {
  final tops = ids.map((id) => tester.getTopLeft(_row(id)).dy);
  expect(tops, orderedEquals(tops.toList()..sort()));
  expect(tops.toSet(), hasLength(ids.length));
}

void main() {
  testWidgets(
    'captures the three Flutter collections and an offline fallback',
    (WidgetTester tester) async {
      await _loadFonts(tester);
      final portraits = {
        for (final entry in _portraitFiles.entries)
          entry.key: _request(entry.key.driverId),
      };
      final MediaImageRequest spa = _request(_spa.circuitId);
      final loader = FakeMediaImageLoader(
        cachedFiles: {
          for (final entry in _portraitFiles.entries)
            entry.key.driverId: File(entry.value),
          spa.cacheKey: File(
            '$_pilots/home-refinement-v1/artwork/spa-2026-faceted-layout.png',
          ),
        },
      );
      await _pump(
        tester,
        loader: loader,
        portraits: portraits,
        layouts: {_spa: spa},
      );
      const alonso = 'driver-fernando-alonso';
      await _waitForArt(tester, alonso);
      await _waitForArt(tester, 'driver-lewis-hamilton');
      _expectOrdered(tester, [
        alonso,
        'driver-kimi-antonelli',
        'driver-franco-colapinto',
      ]);
      final Rect driver = tester.getRect(_row(alonso));
      final Rect name = tester.getRect(
        _inside(alonso, find.byKey(const ValueKey<String>('explore-row-name'))),
      );
      await _capture(tester, 'drivers-flutter-390x844-dark.png');

      await _select(tester, 'Teams');
      _expectOrdered(tester, [
        'team-alpine',
        'team-aston-martin',
        'team-ferrari',
      ]);
      expect(_row('team-aston-martin').hitTestable(), findsOneWidget);
      await _capture(tester, 'teams-flutter-390x844-dark.png');

      await _select(tester, 'Circuits');
      const spaRow = 'circuit-spa-francorchamps';
      _expectOrdered(tester, ['circuit-silverstone', 'circuit-monza', spaRow]);
      await _waitForArt(tester, spaRow);
      expect(
        _inside('circuit-monza', find.byType(GvRemoteImage)),
        findsNothing,
      );
      expect(_row(spaRow).hitTestable(), findsOneWidget);
      expect(
        tester.getRect(_row(spaRow)).bottom,
        lessThan(tester.getTopLeft(find.byType(GvPrimerBottomNav)).dy),
      );
      expect(loader.fetches, isEmpty);
      await _capture(tester, 'circuits-flutter-390x844-dark.png');

      await _pump(tester, loader: FakeMediaImageLoader(), portraits: portraits);
      expect(
        _inside(alonso, find.byKey(GvRemoteImage.failedPlaceholderKey)),
        findsOneWidget,
      );
      expect(find.byType(GvImagePlaceholder), findsNothing);
      expect(tester.getRect(_row(alonso)), driver);
      expect(
        tester.getRect(_inside(alonso, find.text('Fernando Alonso'))),
        name,
      );
      expect(_row(alonso).hitTestable(), findsOneWidget);
      await _capture(tester, 'drivers-flutter-390x844-dark-no-art.png');

      await _pump(tester);
      expect(tester.getRect(_row(alonso)), driver);
      expect(
        tester.getRect(_inside(alonso, find.text('Fernando Alonso'))),
        name,
      );
    },
  );

  testWidgets(
    'art requires exact applicability and yields room at large text',
    (WidgetTester tester) async {
      await _loadFonts(tester);
      final loader = FakeMediaImageLoader();
      final portrait = _request('portrait');
      final car = _request('car');
      final map = _request('map');
      await _pump(
        tester,
        loader: loader,
        portraits: {
          (
            season: 2025,
            driverId: 'fernando-alonso',
            constructorId: 'aston-martin',
          ): portrait,
          (season: 2026, driverId: 'lewis-hamilton', constructorId: 'mercedes'):
              portrait,
          (season: 2026, driverId: 'other', constructorId: 'aston-martin'):
              portrait,
        },
        cars: {
          (season: 2025, constructorId: 'aston-martin'): car,
          (season: 2026, constructorId: 'other'): car,
        },
        layouts: {
          (season: 2025, round: 13, circuitId: 'spa-francorchamps'): map,
          (season: 2026, round: 14, circuitId: 'spa-francorchamps'): map,
          (season: 2026, round: 13, circuitId: 'monza'): map,
        },
      );
      expect(find.byType(GvRemoteImage), findsNothing);
      await _select(tester, 'Teams');
      expect(find.byType(GvRemoteImage), findsNothing);
      await _select(tester, 'Circuits');
      expect(find.byType(GvRemoteImage), findsNothing);
      expect(loader.cacheProbes, isEmpty);

      await _pump(
        tester,
        category: 'teams',
        theme: AppThemePreference.light,
        loader: loader,
        cars: {(season: 2026, constructorId: 'aston-martin'): car},
      );
      expect(
        _inside('team-aston-martin', find.byType(GvRemoteImage)),
        findsOneWidget,
      );
      expect(_inside('team-ferrari', find.byType(GvRemoteImage)), findsNothing);

      await _pump(
        tester,
        theme: AppThemePreference.light,
        size: const Size(320, 693),
        locale: const Locale('es'),
        textScale: 2,
        portraits: {_portraitFiles.keys.first: portrait},
      );
      final Finder alonso = _row('driver-fernando-alonso');
      await tester.ensureVisible(alonso);
      await tester.pumpAndSettle();
      expect(alonso.hitTestable(), findsOneWidget);
      expect(find.byType(GvRemoteImage), findsNothing);
    },
  );
}
