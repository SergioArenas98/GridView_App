// Opt-in review captures for the Grand Prix hero, using the real route.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/core/media/media_image_loader.dart';
import 'package:gridview/core/preferences/preference_values.dart';
import 'package:gridview/core/time/timezones.dart';
import 'package:gridview/core/widgets/widgets.dart';
import 'package:gridview/features/calendar/presentation/calendar_screen.dart';
import 'package:gridview/features/calendar/presentation/widgets/grand_prix_schedule.dart';
import 'package:gridview/l10n/app_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../test/support/domain_fixtures.dart';
import '../../test/support/fake_repository.dart';
import '../../test/support/media_fixtures.dart';
import '../../test/support/primer_fonts.dart';
import '../../test/support/router_harness.dart';

const _pilots = 'design-exploration/ui-north-star/flutter-pilots';
const _output = '$_pilots/grand-prix-detail-v1';
const _spaPath =
    '$_pilots/home-refinement-v1/artwork/spa-2026-faceted-layout.png';
const _viewport = Size(390, 844);
const _insets = EdgeInsets.only(top: 24, bottom: 24);
const _spa = (season: 2026, round: 13, circuitId: 'spa-francorchamps');
const _art = MediaImageRequest(
  url: 'https://review.invalid/spa-2026-layout.png',
  cacheKey: 'spa-layout-2026',
);

Finder _key(String value) => find.byKey(ValueKey<String>(value));
Finder get _hero => _key('gp-band');
Finder get _media =>
    find.descendant(of: _hero, matching: find.byType(GvRemoteImage));

Future<void> _show(
  WidgetTester tester, {
  FakeMediaImageLoader? loader,
  bool requestArt = false,
  int round = 13,
  Size viewport = _viewport,
  AppThemePreference theme = AppThemePreference.dark,
  Locale locale = const Locale('en'),
  double textScale = 1,
}) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = viewport * 2;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await pumpApp(
    tester,
    initialLocation: '/calendar/2026/$round',
    surfaceSize: viewport,
    textScale: textScale,
    locale: locale,
    padding: _insets,
    disableAnimations: true,
    clock: DateTime.utc(2026, 7, 18, 12, 10),
    mockData: true,
    preferences: AppPreferences.defaults.copyWith(
      theme: theme,
      timeDisplay: TimeDisplayPreference.both,
    ),
    repository: FakeRaceWeekendRepository(grandPrix: grandPrixDetailFixture),
    mediaLoader: loader,
    providerOverrides: [
      if (requestArt)
        calendarCircuitArtProvider.overrideWithValue({_spa: _art}),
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

Future<void> _waitForArt(WidgetTester tester) async {
  final Finder rawImage = find.descendant(
    of: _media,
    matching: find.byType(RawImage),
  );
  bool decoded() =>
      rawImage.evaluate().length == 1 &&
      tester.renderObject<RenderImage>(rawImage).image != null;
  for (int frame = 0; frame < 40 && !decoded(); frame++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
  expect(decoded(), isTrue);
  await tester.pumpAndSettle();

  final Rect art = tester.getRect(_media);
  expect(art.bottom, lessThan(tester.getTopLeft(_key('gp-circuit-link')).dy));
  for (final String key in ['gp-band-name', 'gp-band-facts', 'gp-band-chips']) {
    expect(art.top, greaterThan(tester.getBottomLeft(_key(key)).dy));
  }
  final AppLocalizations l10n = AppLocalizations.of(tester.element(_hero));
  expect(
    find.bySemanticsLabel(
      l10n.circuitLayoutImage('Circuit de Spa-Francorchamps'),
    ),
    findsOneWidget,
  );
  expect(tester.takeException(), isNull);
}

Future<void> _capture(WidgetTester tester, String filename) async {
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
    Directory(_output).createSync(recursive: true);
    File('$_output/$filename.png').writeAsBytesSync(png.buffer.asUint8List());
  });
}

void main() {
  setUpAll(() async {
    ensureTimeZonesInitialized();
    await initializeDateFormatting('es');
  });

  testWidgets('captures the Spa hero, supporting sections and text fallback', (
    WidgetTester tester,
  ) async {
    final File spa = File(_spaPath);
    expect(
      spa.existsSync(),
      isTrue,
      reason: 'Restore the local review archive.',
    );
    final FakeMediaImageLoader loader = FakeMediaImageLoader(
      cachedFiles: {_art.cacheKey: spa},
    );
    await _loadFonts(tester);

    await _show(tester, loader: loader, requestArt: true);
    await _waitForArt(tester);
    expect(tester.getSize(_media).width, greaterThan(290));
    await _capture(tester, 'grand-prix-detail-390x844-dark-spa');

    final Finder pending = _key('gp-results-unavailable');
    await tester.scrollUntilVisible(
      pending,
      300,
      scrollable: find.descendant(
        of: _key('gp-detail-list'),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
    final Rect results = tester.getRect(pending);
    final Rect list = tester.getRect(_key('gp-detail-list'));
    expect(results.top, greaterThanOrEqualTo(list.top));
    expect(results.bottom, lessThanOrEqualTo(list.bottom));

    await _show(
      tester,
      viewport: const Size(390, 1800),
      loader: loader,
      requestArt: true,
    );
    await _waitForArt(tester);
    expect(find.byType(GrandPrixSchedule), findsOneWidget);
    expect(pending, findsOneWidget);
    final double contentHeight =
        (tester.getBottomLeft(pending).dy + 32 + _insets.bottom).ceilToDouble();
    await _show(
      tester,
      viewport: Size(390, contentHeight),
      loader: loader,
      requestArt: true,
    );
    await _waitForArt(tester);
    expect(tester.getBottomLeft(pending).dy, lessThan(contentHeight));
    await _capture(tester, 'grand-prix-detail-full-scroll-dark-spa');

    await _show(tester);
    expect(_media, findsNothing);
    expect(_key('gp-circuit-link').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
    final Rect textOnly = tester.getRect(_hero);
    await _capture(tester, 'grand-prix-detail-390x844-dark-no-art');

    final FakeMediaImageLoader offline = FakeMediaImageLoader();
    await _show(tester, loader: offline, requestArt: true);
    expect(_key('gv-remote-image-failed'), findsOneWidget);
    expect(find.byType(GvImagePlaceholder), findsNothing);
    expect(find.bySemanticsLabel(RegExp(r'^Track layout of')), findsNothing);
    expect(tester.getRect(_hero), textOnly);
    expect(loader.fetches, isEmpty);
  });

  testWidgets('Light capture and narrow Spanish large-text review', (
    WidgetTester tester,
  ) async {
    final FakeMediaImageLoader loader = FakeMediaImageLoader(
      cachedFiles: {_art.cacheKey: File(_spaPath)},
    );
    await _loadFonts(tester);
    await _show(
      tester,
      loader: loader,
      requestArt: true,
      theme: AppThemePreference.light,
    );
    await _waitForArt(tester);
    await _capture(tester, 'grand-prix-detail-390x844-light-spa');

    await _show(
      tester,
      loader: loader,
      requestArt: true,
      viewport: const Size(320, 1080),
      theme: AppThemePreference.light,
      locale: const Locale('es'),
      textScale: 2,
    );
    await _waitForArt(tester);
    expect(find.text('Ver circuito'), findsOneWidget);
    expect(find.text('Fechas'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^24\s+jul')), findsOneWidget);
    expect(
      tester.getRect(_key('gp-band-name')).right,
      lessThan(tester.getRect(_hero).right),
    );
  });

  testWidgets('a different edition never requests the Spa review artwork', (
    WidgetTester tester,
  ) async {
    final FakeMediaImageLoader loader = FakeMediaImageLoader();
    await _show(tester, loader: loader, requestArt: true, round: 12);
    expect(_media, findsNothing);
    expect(loader.cacheProbes, isEmpty);
    expect(loader.fetches, isEmpty);
    expect(_key('gp-circuit-link').hitTestable(), findsOneWidget);
  });
}
