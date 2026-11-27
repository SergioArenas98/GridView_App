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
import 'package:gridview/features/calendar/presentation/widgets/calendar_event_row.dart';
import 'package:gridview/features/shared/domain/entities/calendar_entry.dart';
import 'package:gridview/features/shared/domain/entities/circuit.dart';
import 'package:gridview/features/shared/domain/entities/enums.dart';

import '../../test/support/domain_fixtures.dart';
import '../../test/support/fake_repository.dart';
import '../../test/support/media_fixtures.dart';
import '../../test/support/primer_fonts.dart';
import '../../test/support/router_harness.dart';

const _pilots = 'design-exploration/ui-north-star/flutter-pilots';
const _out = '$_pilots/calendar-v1';
const _spa = '$_pilots/home-refinement-v1/artwork/spa-2026-faceted-layout.png';
const _spaEdition = (season: 2026, round: 13, circuitId: 'spa-francorchamps');
const _spaRequest = MediaImageRequest(
  url: 'https://review.invalid/spa-2026-layout.png',
  cacheKey: 'calendar-review-spa-2026',
);
const _viewport = Size(390, 844);

// Synthetic 2026 season, extending the same mid-season fixture used on Home.
// Dates and lifecycle states are review data, not official classifications.
List<CalendarEntry> _season(int season) => [
  _race(
    season,
    1,
    'Australian',
    '2026-03-06',
    '2026-03-08',
    'Albert Park',
    'Melbourne',
    'Australia',
  ),
  _race(
    season,
    2,
    'Chinese',
    '2026-03-13',
    '2026-03-15',
    'Shanghai International Circuit',
    'Shanghai',
    'China',
  ),
  _race(
    season,
    3,
    'Japanese',
    '2026-03-27',
    '2026-03-29',
    'Suzuka Circuit',
    'Suzuka',
    'Japan',
  ),
  _race(
    season,
    4,
    'Bahrain',
    null,
    null,
    'Bahrain International Circuit',
    'Sakhir',
    'Bahrain',
    status: EventStatus.postponed,
  ),
  _race(
    season,
    5,
    'Saudi Arabian',
    '2026-04-17',
    '2026-04-19',
    'Jeddah Corniche Circuit',
    'Jeddah',
    'Saudi Arabia',
    status: EventStatus.cancelled,
  ),
  _race(
    season,
    6,
    'Miami',
    '2026-05-01',
    '2026-05-03',
    'Miami International Autodrome',
    'Miami Gardens',
    'United States',
  ),
  _race(
    season,
    7,
    'Canadian',
    '2026-05-22',
    '2026-05-24',
    'Circuit Gilles-Villeneuve',
    'Montréal',
    'Canada',
  ),
  _race(
    season,
    8,
    'Monaco',
    '2026-06-05',
    '2026-06-07',
    'Circuit de Monaco',
    'Monte Carlo',
    'Monaco',
  ),
  _race(
    season,
    9,
    'Spanish',
    '2026-06-12',
    '2026-06-14',
    'Circuit de Barcelona-Catalunya',
    'Montmeló',
    'Spain',
  ),
  _race(
    season,
    10,
    'Austrian',
    '2026-06-26',
    '2026-06-28',
    'Red Bull Ring',
    'Spielberg',
    'Austria',
    status: EventStatus.unknown,
  ),
  ...calendarFixture(season: season),
  _race(
    season,
    16,
    'Azerbaijan',
    '2026-09-04',
    '2026-09-06',
    'Baku City Circuit',
    'Baku',
    'Azerbaijan',
  ),
  _race(
    season,
    17,
    'Singapore',
    '2026-09-18',
    '2026-09-20',
    'Marina Bay Street Circuit',
    'Singapore',
    null,
  ),
  _race(
    season,
    18,
    'United States',
    '2026-10-02',
    '2026-10-04',
    'Circuit of the Americas',
    'Austin',
    'United States',
  ),
  _race(
    season,
    19,
    'Mexico City',
    '2026-10-16',
    '2026-10-18',
    'Autódromo Hermanos Rodríguez',
    'Mexico City',
    'Mexico',
  ),
  _race(
    season,
    20,
    'São Paulo',
    '2026-10-30',
    '2026-11-01',
    'Autódromo José Carlos Pace',
    'São Paulo',
    'Brazil',
  ),
  _race(
    season,
    21,
    'Las Vegas',
    '2026-11-13',
    '2026-11-15',
    'Las Vegas Strip Circuit',
    'Las Vegas',
    'United States',
  ),
  _race(
    season,
    22,
    'Qatar',
    '2026-11-20',
    '2026-11-22',
    'Lusail International Circuit',
    'Lusail',
    'Qatar',
  ),
  _race(
    season,
    23,
    'Abu Dhabi',
    '2026-11-27',
    '2026-11-29',
    'Yas Marina Circuit',
    'Abu Dhabi',
    'United Arab Emirates',
  ),
];

CalendarEntry _race(
  int season,
  int round,
  String name,
  String? start,
  String? end,
  String circuit,
  String locality,
  String? country, {
  EventStatus? status,
}) => calendarEntry(
  season: season,
  round: round,
  name: '$name Grand Prix',
  startDate: start,
  endDate: end,
  status:
      status ??
      (round < _spaEdition.round
          ? EventStatus.completed
          : EventStatus.scheduled),
  circuit: Circuit(
    id: 'review-$round',
    name: circuit,
    locality: locality,
    country: country,
  ),
);

Finder _card(int round) =>
    find.byKey(ValueKey<String>('calendar-event-$round'));
Finder _inCard(Finder finder) =>
    find.descendant(of: _card(_spaEdition.round), matching: finder);

Finder get _list => find
    .descendant(
      of: find.byType(CalendarScreen),
      matching: find.byType(Scrollable),
    )
    .first;

Future<void> _frameNearbyRounds(WidgetTester tester) async {
  final ScrollPosition position = tester.state<ScrollableState>(_list).position;
  final double previousTop = tester.getTopLeft(_card(12)).dy;
  final double listTop = tester.getTopLeft(_list).dy;
  // Keep one complete preceding event in the review viewport.
  position.jumpTo(position.pixels + previousTop - listTop - 12);
  await tester.pumpAndSettle();
}

Future<void> _loadFonts(WidgetTester tester) async {
  await loadArchivo(tester);
  final String root = Platform.environment['FLUTTER_ROOT']!;
  await tester.runAsync(() async {
    final File icons = File(
      '$root/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
    );
    final FontLoader loader = FontLoader('MaterialIcons')
      ..addFont(icons.readAsBytes().then(ByteData.sublistView));
    await loader.load();
  });
}

Future<void> _pump(
  WidgetTester tester, {
  Size size = _viewport,
  AppThemePreference theme = AppThemePreference.dark,
  FakeMediaImageLoader? loader,
  ({int season, int round, String circuitId}) edition = _spaEdition,
}) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = size * 2;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await pumpApp(
    tester,
    initialLocation: '/calendar',
    surfaceSize: size,
    padding: const EdgeInsets.only(top: 24, bottom: 24),
    disableAnimations: true,
    mockData: true,
    clock: DateTime.utc(2026, 7, 18, 12, 10),
    syncMetadata: (String key) =>
        key == 'calendar:2026' ? null : syncedMetadata(key),
    preferences: AppPreferences.defaults.copyWith(theme: theme),
    repository: FakeRaceWeekendRepository(calendar: _season),
    mediaLoader: loader,
    providerOverrides: [
      if (loader != null)
        calendarCircuitArtProvider.overrideWithValue({edition: _spaRequest}),
    ],
  );
  expect(tester.takeException(), isNull);
}

Future<void> _waitForMap(WidgetTester tester) async {
  final Finder image = _inCard(find.byType(RawImage));
  bool decoded() =>
      image.evaluate().isNotEmpty &&
      tester.renderObject<RenderImage>(image).image != null;
  for (int frame = 0; frame < 40 && !decoded(); frame++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
  expect(decoded(), isTrue);
  await tester.pumpAndSettle();
}

Future<void> _capture(WidgetTester tester, String path) async {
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
    File(path)
      ..createSync(recursive: true)
      ..writeAsBytesSync(png.buffer.asUint8List());
  });
}

void main() {
  testWidgets('Calendar V1 viewport, full season, and unavailable artwork', (
    WidgetTester tester,
  ) async {
    await _loadFonts(tester);
    final SemanticsHandle semantics = tester.ensureSemantics();
    final FakeMediaImageLoader loader = FakeMediaImageLoader(
      cachedFiles: {_spaRequest.cacheKey: File(_spa)},
    );
    await _pump(tester, loader: loader);
    await _waitForMap(tester);
    expect(loader.fetches, isEmpty);
    final Finder featured = _card(_spaEdition.round);
    expect(
      tester.widget<CalendarEventRow>(featured).emphasis,
      CalendarRowEmphasis.next,
    );
    expect(
      find.bySemanticsLabel('Track layout of Circuit de Spa-Francorchamps'),
      findsOneWidget,
    );
    final Rect initialRect = tester.getRect(featured);
    expect(
      tester.state<ScrollableState>(_list).position.pixels,
      greaterThan(0),
    );
    expect(initialRect.top, greaterThan(tester.getTopLeft(_list).dy));
    expect(
      initialRect.bottom,
      lessThan(tester.getTopLeft(find.byType(GvPrimerBottomNav)).dy),
    );
    await _frameNearbyRounds(tester);
    final Rect featuredRect = tester.getRect(featured);
    expect(_card(12).hitTestable(), findsOneWidget);
    expect(_card(14).hitTestable(), findsOneWidget);
    await _capture(tester, '$_out/calendar-flutter-390x844-dark.png');

    final FakeMediaImageLoader offline = FakeMediaImageLoader();
    await _pump(tester, loader: offline);
    expect(offline.fetches, [_spaRequest.cacheKey]);
    expect(tester.getRect(featured), initialRect);
    await _frameNearbyRounds(tester);
    expect(tester.getRect(featured), featuredRect);
    expect(
      _inCard(find.byKey(GvRemoteImage.failedPlaceholderKey)),
      findsOneWidget,
    );
    expect(_inCard(find.byType(GvImagePlaceholder)), findsNothing);
    expect(
      find.bySemanticsLabel('Track layout of Circuit de Spa-Francorchamps'),
      findsNothing,
    );
    semantics.dispose();
    await _capture(tester, '$_out/calendar-flutter-390x844-dark-no-art.png');

    await _pump(tester, size: const Size(390, 3600), loader: loader);
    final double listEnd = tester.getBottomLeft(_card(23)).dy;
    final double navHeight = tester
        .getSize(find.byType(GvPrimerBottomNav))
        .height;
    final double fullHeight = (listEnd + 32 + navHeight).ceilToDouble();
    await _pump(tester, size: Size(390, fullHeight), loader: loader);
    await _waitForMap(tester);
    final List<CalendarEventRow> rows = tester
        .widgetList<CalendarEventRow>(find.byType(CalendarEventRow))
        .toList();
    expect(
      rows.map((row) => row.entry.round),
      orderedEquals(List.generate(23, (index) => index + 1)),
    );
    expect(find.text('Postponed'), findsOneWidget);
    expect(find.text('Cancelled'), findsOneWidget);
    expect(find.text('Status unknown'), findsOneWidget);
    expect(_card(23).hitTestable(), findsOneWidget);
    await _capture(tester, '$_out/calendar-flutter-full-scroll-dark.png');
  });

  testWidgets('Light layout and artwork require an exact matching edition', (
    WidgetTester tester,
  ) async {
    await _loadFonts(tester);
    final FakeMediaImageLoader loader = FakeMediaImageLoader(
      cachedFiles: {_spaRequest.cacheKey: File(_spa)},
    );
    for (final edition in const [
      (season: 2025, round: 13, circuitId: 'spa-francorchamps'),
      (season: 2026, round: 14, circuitId: 'spa-francorchamps'),
      (season: 2026, round: 13, circuitId: 'monza'),
    ]) {
      await _pump(
        tester,
        theme: AppThemePreference.light,
        loader: loader,
        edition: edition,
      );
      expect(loader.cacheProbes, isEmpty);
      expect(_inCard(find.byType(GvRemoteImage)), findsNothing);
      expect(_card(13).hitTestable(), findsOneWidget);
    }
  });
}
