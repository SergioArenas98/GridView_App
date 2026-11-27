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
import 'package:gridview/features/explore/presentation/explore_screen.dart';
import 'package:gridview/features/home/presentation/widgets/home_card_style.dart';
import 'package:gridview/features/shared/domain/entities/season_card.dart';
import 'package:gridview/features/standings/presentation/standings_screen.dart';
import 'package:gridview/features/standings/presentation/widgets/standings_card_frame.dart';

import '../../test/support/domain_fixtures.dart';
import '../../test/support/entity_fixtures.dart';
import '../../test/support/fake_entity_repository.dart';
import '../../test/support/media_fixtures.dart';
import '../../test/support/primer_fonts.dart';
import '../../test/support/router_harness.dart';

const _northStar = 'design-exploration/ui-north-star';
const _pilots = '$_northStar/flutter-pilots';
const _output = '$_pilots/explore-v2';
const _portraits = 'design-exploration/art-direction/references';
const _cars = '$_northStar/concepts/constructors-v1/assets';
const _spaFile =
    '$_pilots/home-refinement-v1/artwork/spa-2026-faceted-layout.png';
const _viewport = Size(390, 844);
const _season = 2026;
const _spa = (season: _season, round: 13, circuitId: 'spa-francorchamps');

const _drivers = [
  (
    'fernando-alonso',
    'Fernando Alonso',
    14,
    'Spanish',
    'aston-martin',
    'Aston Martin Aramco Formula One Team',
    '#229989',
    '$_northStar/concepts/drivers-v1/assets/alonso-concept-cutout.png',
  ),
  (
    'lewis-hamilton',
    'Lewis Hamilton',
    44,
    'British',
    'ferrari',
    'Scuderia Ferrari',
    '#E8002D',
    '$_portraits/driver_hamilton_trial.png',
  ),
  (
    'lando-norris',
    'Lando Norris',
    4,
    'British',
    'mclaren',
    'McLaren Formula 1 Team',
    '#FF8000',
    '$_portraits/driver_norris_trial.png',
  ),
  (
    'oscar-piastri',
    'Oscar Piastri',
    81,
    'Australian',
    'mclaren',
    'McLaren Formula 1 Team',
    '#FF8000',
    null,
  ),
  (
    'max-verstappen',
    'Max Verstappen',
    3,
    'Dutch',
    'red-bull',
    'Oracle Red Bull Racing',
    '#486ADE',
    '$_portraits/driver_verstappen_trial.png',
  ),
];

const _teams = [
  (
    'alpine',
    'Alpine',
    'BWT Alpine Formula One Team',
    '#3C80CC',
    'Mercedes',
    null,
  ),
  (
    'aston-martin',
    'Aston Martin',
    'Aston Martin Aramco Formula One Team',
    '#229989',
    'Honda',
    '$_cars/aston-martin-concept.png',
  ),
  (
    'ferrari',
    'Ferrari',
    'Scuderia Ferrari',
    '#E8002D',
    'Ferrari',
    '$_cars/ferrari-concept.png',
  ),
  ('mclaren', 'McLaren', 'McLaren Formula 1 Team', '#FF8000', 'Mercedes', null),
  (
    'mercedes',
    'Mercedes',
    'Mercedes-AMG PETRONAS F1 Team',
    '#27B9AF',
    'Mercedes',
    null,
  ),
  (
    'red-bull',
    'Red Bull Racing',
    'Oracle Red Bull Racing',
    '#486ADE',
    'Red Bull Ford',
    null,
  ),
];

const _circuits = [
  (
    'silverstone',
    'Silverstone Circuit',
    'Silverstone',
    'United Kingdom',
    5891,
    'British Grand Prix',
  ),
  (
    'monza',
    'Autodromo Nazionale Monza',
    'Monza',
    'Italy',
    5793,
    'Italian Grand Prix',
  ),
  (
    'spa-francorchamps',
    'Circuit de Spa-Francorchamps',
    'Stavelot',
    'Belgium',
    7004,
    'Belgian Grand Prix',
  ),
  (
    'hungaroring',
    'Hungaroring',
    'Mogyoród',
    'Hungary',
    4381,
    'Hungarian Grand Prix',
  ),
  (
    'zandvoort',
    'Circuit Zandvoort',
    'Zandvoort',
    'Netherlands',
    4259,
    'Dutch Grand Prix',
  ),
];

List<SeasonDriverCard> _driverCards(int season) => [
  for (final (order, (id, name, no, nationality, team, fullTeam, color, _))
      in _drivers.indexed)
    driverCard(
      season: season,
      order: order,
      driverId: id,
      name: name,
      raceNumber: no,
      nationality: nationality,
      constructorId: team,
      teamName: fullTeam,
      teamColor: color,
    ),
];

List<SeasonTeamCard> _teamCards(int season) => [
  for (final (order, (id, name, fullName, color, powerUnit, _))
      in _teams.indexed)
    teamCard(
      season: season,
      order: order,
      constructorId: id,
      stableName: name,
      shortName: name,
      seasonName: fullName,
      teamColor: color,
      powerUnit: powerUnit,
    ),
];

List<SeasonCircuitCard> _circuitCards(int season) => [
  for (final (index, (id, name, city, country, metres, event))
      in _circuits.indexed)
    circuitCard(
      season: season,
      order: index + 11,
      circuitId: id,
      name: name,
      locality: city,
      country: country,
      lengthMeters: metres,
      related: relatedGrandPrix(season: season, round: index + 11, name: event),
    ),
];

MediaImageRequest _request(String id) => MediaImageRequest(
  url: 'https://review.invalid/$id.png',
  cacheKey: 'explore-v2-$id',
);

Future<void> _pump(
  WidgetTester tester, {
  FakeMediaImageLoader? loader,
  bool attachArt = true,
  bool conceptCars = false,
  Size size = _viewport,
  AppThemePreference theme = AppThemePreference.dark,
  double textScale = 1,
  Locale locale = const Locale('en'),
  String category = 'drivers',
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
    padding: const EdgeInsets.symmetric(vertical: 24),
    disableAnimations: true,
    locale: locale,
    textScale: textScale,
    clock: DateTime.utc(_season, 7, 18, 12),
    mockData: true,
    syncMetadata: (key) => key == 'bootstrap' ? syncedMetadata(key) : null,
    preferences: AppPreferences.defaults.copyWith(theme: theme),
    drivers: FakeDriverRepository(cards: _driverCards),
    constructors: FakeConstructorRepository(cards: _teamCards),
    circuits: FakeCircuitRepository(cards: _circuitCards),
    mediaLoader: loader,
    providerOverrides: [
      if (attachArt) ...[
        driverStandingsPortraitsProvider.overrideWithValue({
          for (final (id, _, _, _, team, _, _, file) in _drivers)
            if (file != null)
              (season: _season, driverId: id, constructorId: team): _request(
                id,
              ),
        }),
        calendarCircuitArtProvider.overrideWithValue({
          _spa: _request(_spa.circuitId),
        }),
      ],
      // A test-only concept catalogue for the sample fixture. This does not
      // add any entries to the app's season-matched artwork catalogue.
      if (conceptCars)
        constructorStandingsArtProvider.overrideWithValue({
          for (final (id, _, _, _, _, file) in _teams)
            if (file != null)
              (season: _season, constructorId: id): _request(id),
        }),
    ],
  );
  expect(tester.takeException(), isNull);
}

Future<void> _loadFonts(WidgetTester tester) async {
  await loadArchivo(tester);
  final root = Platform.environment['FLUTTER_ROOT']!;
  await tester.runAsync(() async {
    final icons = File(
      '$root/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
    );
    await (FontLoader(
      'MaterialIcons',
    )..addFont(icons.readAsBytes().then(ByteData.sublistView))).load();
  });
}

Finder _card(String id) => find.byKey(ValueKey<String>('explore-$id'));
Finder _onCard(String id, Finder target) =>
    find.descendant(of: _card(id), matching: target);
Finder _name(String id) =>
    _onCard(id, find.byKey(const ValueKey<String>('explore-row-name')));
Finder _art(String id) =>
    _onCard(id, find.byKey(const ValueKey<String>('explore-row-media')));

StandingsLiverySurface _surface(WidgetTester tester, String id) =>
    tester.widget<StandingsLiverySurface>(
      _onCard(id, find.byType(StandingsLiverySurface)),
    );

Future<void> _select(WidgetTester tester, String label) async {
  await tester.tap(
    find
        .descendant(
          of: find.byType(GvPrimerSegmentedControl),
          matching: find.text(label),
        )
        .hitTestable(),
  );
  await tester.pumpAndSettle();
}

Future<void> _waitForArt(WidgetTester tester, String id) async {
  for (
    int frame = 0;
    frame < 40 && _surface(tester, id).focalGlowStrength < 0.9;
    frame++
  ) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
  expect(_surface(tester, id).focalGlowStrength, greaterThan(0.9));
}

void _checkCard(WidgetTester tester, String id, {required double fraction}) {
  final Rect card = tester.getRect(_card(id));
  final Rect image = tester.getRect(_art(id));
  expect(image.width / card.width, greaterThanOrEqualTo(fraction));
  expect(tester.getRect(_name(id)).overlaps(image), isFalse);
  expect(_onCard(id, find.byType(HomeChevron)).hitTestable(), findsOneWidget);
  expect(
    card.bottom,
    lessThanOrEqualTo(tester.getTopLeft(find.byType(GvPrimerBottomNav)).dy),
  );
}

OverlayEntry _conceptNotice(WidgetTester tester) {
  // The review harness owns the simulated 24dp status-bar strip.
  final OverlayEntry entry = OverlayEntry(
    builder: (context) => const Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: ColoredBox(
        color: Color(0xFF422C1D),
        child: SizedBox(
          height: 24,
          child: Center(
            child: Text(
              'Unverified car concepts · review only',
              style: TextStyle(
                fontFamily: 'Archivo',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFFFFD6AC),
                decoration: TextDecoration.none,
              ),
            ),
          ),
        ),
      ),
    ),
  );
  Overlay.of(
    tester.element(find.byType(ExploreScreen)),
    rootOverlay: true,
  ).insert(entry);
  return entry;
}

Future<void> _writeImage(ui.Image image, String name) async {
  final ByteData data = (await image.toByteData(
    format: ui.ImageByteFormat.png,
  ))!;
  image.dispose();
  File('$_output/$name')
    ..createSync(recursive: true)
    ..writeAsBytesSync(data.buffer.asUint8List());
}

Future<void> _capture(WidgetTester tester, String page) async {
  final RenderView view = tester.binding.renderViews.single;
  final OffsetLayer layer = view.debugLayer! as OffsetLayer;
  final double ratio = tester.view.devicePixelRatio;
  await tester.runAsync(() async {
    final ui.Image image = await layer.toImage(
      Offset.zero & (view.size * ratio),
      pixelRatio: 1 / ratio,
    );
    expect(Size(image.width.toDouble(), image.height.toDouble()), _viewport);
    await _writeImage(image, '$page.png');
  });
}

Future<void> _compare(WidgetTester tester) async {
  const int width = 824;
  const int height = 2676;
  const List<String> categories = ['Drivers', 'Teams', 'Circuits'];
  await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawColor(const Color(0xFF0B121E), BlendMode.src);
    for (final (index, category) in categories.indexed) {
      final double top = 12 + index * 888;
      final file = '${category.toLowerCase()}-flutter-390x844-dark.png';
      for (final (version, left) in [(1, 14.0), (2, 420.0)]) {
        final title =
            ui.ParagraphBuilder(ui.ParagraphStyle(fontFamily: 'Archivo'))
              ..pushStyle(
                ui.TextStyle(
                  color: const Color(0xFFDCE7F5),
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              )
              ..addText('$category · Explore V$version');
        canvas.drawParagraph(
          title.build()..layout(const ui.ParagraphConstraints(width: 390)),
          Offset(left, top),
        );
        final ui.Codec codec = await ui.instantiateImageCodec(
          File('$_pilots/explore-v$version/$file').readAsBytesSync(),
        );
        final ui.Image image = (await codec.getNextFrame()).image;
        canvas.drawImage(image, Offset(left, top + 26), Paint());
        image.dispose();
        codec.dispose();
      }
    }
    final ui.Picture picture = recorder.endRecording();
    final ui.Image comparison = await picture.toImage(width, height);
    picture.dispose();
    await _writeImage(comparison, 'explore-v1-v2-side-by-side.png');
  });
}

void main() {
  testWidgets('captures V2 with matched art, offline fallback and comparison', (
    WidgetTester tester,
  ) async {
    await _loadFonts(tester);
    final loader = FakeMediaImageLoader(
      cachedFiles: {
        for (final (id, _, _, _, _, _, _, file) in _drivers)
          if (file != null) _request(id).cacheKey: File(file),
        for (final (id, _, _, _, _, file) in _teams)
          if (file != null) _request(id).cacheKey: File(file),
        _request(_spa.circuitId).cacheKey: File(_spaFile),
      },
    );
    await _pump(tester, loader: loader, conceptCars: true);
    const portraitRows = [
      'driver-fernando-alonso',
      'driver-lewis-hamilton',
      'driver-lando-norris',
    ];
    final List<Rect> original = [];
    final List<Rect> copy = [];
    for (final id in portraitRows) {
      await _waitForArt(tester, id);
      _checkCard(tester, id, fraction: 0.38);
      original.add(tester.getRect(_card(id)));
      copy.add(tester.getRect(_name(id)));
    }
    expect(
      original.map((rect) => rect.top),
      orderedEquals(original.map((rect) => rect.top).toList()..sort()),
    );
    await _capture(tester, 'drivers-flutter-390x844-dark');

    await _select(tester, 'Teams');
    final OverlayEntry banner = _conceptNotice(tester);
    try {
      await tester.pumpAndSettle();
      expect(
        find.text('Unverified car concepts · review only'),
        findsOneWidget,
      );
      for (final id in ['team-aston-martin', 'team-ferrari']) {
        await _waitForArt(tester, id);
        _checkCard(tester, id, fraction: 0.53);
      }
      expect(_art('team-alpine'), findsNothing);
      await _capture(tester, 'teams-flutter-390x844-dark');
    } finally {
      banner.remove();
      banner.dispose();
    }

    await _select(tester, 'Circuits');
    const spa = 'circuit-spa-francorchamps';
    await _waitForArt(tester, spa);
    _checkCard(tester, spa, fraction: 0.38);
    expect(_art('circuit-monza'), findsNothing);
    final SemanticsHandle handle = tester.ensureSemantics();
    try {
      await tester.pump();
      expect(
        find.bySemanticsLabel(
          RegExp(r'Track layout of Circuit de Spa-Francorchamps'),
        ),
        findsOneWidget,
      );
    } finally {
      handle.dispose();
    }
    expect(loader.fetches, isEmpty);
    await _capture(tester, 'circuits-flutter-390x844-dark');

    await _pump(tester, loader: FakeMediaImageLoader());
    for (final (index, id) in portraitRows.indexed) {
      expect(
        _onCard(id, find.byKey(GvRemoteImage.failedPlaceholderKey)),
        findsOneWidget,
      );
      expect(_surface(tester, id).focalGlowStrength, lessThan(0.65));
      expect(tester.getRect(_card(id)), original[index]);
      expect(tester.getRect(_name(id)), copy[index]);
      expect(_card(id).hitTestable(), findsOneWidget);
    }
    expect(find.byType(GvImagePlaceholder), findsNothing);
    await _capture(tester, 'drivers-flutter-390x844-dark-no-art');

    await _pump(tester, attachArt: false);
    for (final (index, id) in portraitRows.indexed) {
      expect(_art(id), findsNothing);
      expect(tester.getRect(_card(id)), original[index]);
    }
    await _select(tester, 'Teams');
    expect(find.byType(GvRemoteImage), findsNothing);
    await _compare(tester);
  });

  testWidgets(
    'wrapped copy and decorative art occupy separate areas in Light',
    (WidgetTester tester) async {
      await _loadFonts(tester);
      await _pump(
        tester,
        theme: AppThemePreference.light,
        size: const Size(320, 693),
        textScale: 2,
        locale: const Locale('es'),
        loader: FakeMediaImageLoader(
          cachedFiles: {
            _request(_drivers.first.$1).cacheKey: File(_drivers.first.$8!),
          },
        ),
      );
      const alonso = 'driver-fernando-alonso';
      await _waitForArt(tester, alonso);
      final Rect name = tester.getRect(_name(alonso));
      final Rect image = tester.getRect(_art(alonso));
      final Rect team = tester.getRect(
        find.text('Aston Martin Aramco Formula One Team'),
      );
      expect(name.bottom, lessThan(team.top));
      expect(team.bottom, lessThan(image.top));
      expect(
        _surface(tester, alonso).palette.base.computeLuminance(),
        greaterThan(0.7),
      );
      await tester.ensureVisible(_name(alonso));
      await tester.pumpAndSettle();
      expect(_name(alonso).hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
