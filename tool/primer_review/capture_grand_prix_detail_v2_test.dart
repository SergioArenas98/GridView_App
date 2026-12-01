// Opt-in Flutter captures of the Sessions and Results refinement.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/core/api/dto/event_dto.dart';
import 'package:gridview/core/api/dto/result_dto.dart';
import 'package:gridview/core/api/envelope/meta_dto.dart';
import 'package:gridview/core/media/media_image_loader.dart';
import 'package:gridview/core/preferences/preference_values.dart';
import 'package:gridview/core/time/timezones.dart';
import 'package:gridview/core/widgets/widgets.dart';
import 'package:gridview/features/calendar/presentation/calendar_screen.dart';
import 'package:gridview/features/shared/data/mappers/event_mapper.dart';
import 'package:gridview/features/shared/data/mappers/freshness_mapper.dart';
import 'package:gridview/features/shared/data/mappers/result_mapper.dart';
import 'package:gridview/features/shared/domain/entities/grand_prix_view.dart';
import 'package:gridview/features/shared/domain/entities/race_result.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../test/support/domain_fixtures.dart';
import '../../test/support/fake_repository.dart';
import '../../test/support/media_fixtures.dart';
import '../../test/support/primer_fonts.dart';
import '../../test/support/router_harness.dart';

const _pilots = 'design-exploration/ui-north-star/flutter-pilots';
const _output = '$_pilots/grand-prix-detail-v2';
const _spaPath =
    '$_pilots/home-refinement-v1/artwork/spa-2026-faceted-layout.png';
const _contractFixtures = 'services/edge-api/test/fixtures/api/v1';
const _fixtureViewport = Size(390, 2000);
const _insets = EdgeInsets.only(top: 24, bottom: 24);
const _art = MediaImageRequest(
  url: 'https://review.invalid/spa-2026-layout.png',
  cacheKey: 'spa-layout-2026',
);

Finder _key(String value) => find.byKey(ValueKey<String>(value));
Finder get _schedule => _key('gp-schedule');
Finder get _pending => _key('gp-results-section');

Future<void> _show(
  WidgetTester tester, {
  FakeMediaImageLoader? loader,
  GrandPrixDetailView? detail,
  RaceResult? result,
  AppThemePreference theme = AppThemePreference.dark,
  Locale locale = const Locale('en'),
  Size viewport = _fixtureViewport,
  double textScale = 1,
}) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = viewport * 2;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final int round = detail?.grandPrix.round ?? 13;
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
    repository: FakeRaceWeekendRepository(
      grandPrix: (season, round) =>
          detail ?? grandPrixDetailFixture(season, round),
      results: (_, _) => [?result],
    ),
    mediaLoader: loader,
    providerOverrides: [
      if (loader != null)
        calendarCircuitArtProvider.overrideWithValue({
          (season: 2026, round: 13, circuitId: 'spa-francorchamps'): _art,
        }),
    ],
  );
}

Future<void> _waitForSpa(WidgetTester tester) async {
  final Finder image = find.descendant(
    of: _key('gp-band'),
    matching: find.byType(RawImage),
  );
  bool decoded() =>
      image.evaluate().length == 1 &&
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

Rect _crop(WidgetTester tester, Finder first, Finder last) => Rect.fromLTRB(
  0,
  (tester.getTopLeft(first).dy - 12).floorToDouble(),
  _fixtureViewport.width,
  (tester.getBottomLeft(last).dy + 12).ceilToDouble(),
);

Future<void> _capture(WidgetTester tester, String filename, Rect crop) async {
  final OffsetLayer layer =
      tester.binding.renderViews.single.debugLayer! as OffsetLayer;
  final double ratio = tester.view.devicePixelRatio;
  await tester.runAsync(() async {
    final ui.Image image = await layer.toImage(
      Rect.fromLTRB(
        crop.left * ratio,
        crop.top * ratio,
        crop.right * ratio,
        crop.bottom * ratio,
      ),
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

Map<String, dynamic> _readJson(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

Map<String, String> _displayNames(String collection, String field) {
  final data = _readJson('content/registries/$collection.mock.json');
  return {
    for (final row
        in (data[collection] as List<Object?>).cast<Map<String, dynamic>>())
      row['id'] as String: row[field] as String,
  };
}

/// A final classification from the existing mock API contract. Display names
/// come from the local mock registries, as the API carries only competitor IDs.
RaceResult _finalRace() {
  final json = _readJson('$_contractFixtures/results/race-timing.json');
  final result = raceResultFromDto(
    RaceResultDto.fromJson(json['data'] as Map<String, dynamic>),
  );
  final drivers = _displayNames('drivers', 'fullName');
  final constructors = _displayNames('constructors', 'name');
  return RaceResult(
    id: result.id,
    season: result.season,
    round: result.round,
    grandPrixId: result.grandPrixId,
    sessionType: result.sessionType,
    status: result.status,
    fastestLap: result.fastestLap,
    entries: [
      for (final entry in result.entries)
        RaceResultEntry(
          driverId: entry.driverId,
          constructorId: entry.constructorId,
          driverName: drivers[entry.driverId],
          constructorName: constructors[entry.constructorId],
          position: entry.position,
          gridPosition: entry.gridPosition,
          points: entry.points,
          status: entry.status,
          laps: entry.laps,
          elapsedTime: entry.elapsedTime,
          gapToLeader: entry.gapToLeader,
          lapsBehind: entry.lapsBehind,
          fastestLap: entry.fastestLap,
          dnfReason: entry.dnfReason,
          gapText: entry.gapText,
        ),
    ],
  );
}

void main() {
  setUpAll(() async {
    ensureTimeZonesInitialized();
    await initializeDateFormatting('es');
    final String root = Platform.environment['FLUTTER_ROOT']!;
    final File icons = File(
      '$root/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
    );
    await (FontLoader(
      'MaterialIcons',
    )..addFont(icons.readAsBytes().then(ByteData.sublistView))).load();
  });

  testWidgets('captures Spa, the complete timetable and pending Results', (
    WidgetTester tester,
  ) async {
    final File spa = File(_spaPath);
    expect(
      spa.existsSync(),
      isTrue,
      reason: 'Restore the local review archive.',
    );
    await loadArchivo(tester);
    await _show(
      tester,
      loader: FakeMediaImageLoader(cachedFiles: {_art.cacheKey: spa}),
    );
    await _waitForSpa(tester);
    expect(_key('session-name'), findsNWidgets(5));
    expect(_key('gp-session-focus'), findsOneWidget);
    expect(find.text('Next session'), findsOneWidget);
    expect(find.text('12:30 CEST'), findsOneWidget);
    expect(find.text('10:30 UTC'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _capture(
      tester,
      'grand-prix-detail-full-scroll-dark-pending',
      Rect.fromLTRB(
        0,
        0,
        _fixtureViewport.width,
        (tester.getBottomLeft(_pending).dy + 32 + _insets.bottom)
            .ceilToDouble(),
      ),
    );
    await _capture(
      tester,
      'grand-prix-detail-sessions-dark',
      _crop(tester, _schedule, _schedule),
    );
  });

  testWidgets('captures the final race from the existing mock contract', (
    WidgetTester tester,
  ) async {
    final json = _readJson(
      '$_contractFixtures/grand-prix/standard-weekend.json',
    );
    final detail = GrandPrixDetailView(
      grandPrix: grandPrixFromDto(
        GrandPrixDto.fromJson(json['data'] as Map<String, dynamic>),
      ),
      freshness: freshnessFromMeta(
        MetaDto.fromJson(json['meta'] as Map<String, dynamic>),
      ),
    );
    final RaceResult race = _finalRace();
    expect(detail.grandPrix.id, race.grandPrixId);
    await loadArchivo(tester);
    await _show(tester, detail: detail, result: race);
    final Finder classification = _key('results-${race.id}');
    expect(classification, findsOneWidget);
    expect(find.byType(GvPrimerResultRow), findsNWidgets(race.entries.length));
    expect(find.text('Race results'), findsOneWidget);
    expect(find.text('Final'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _capture(
      tester,
      'grand-prix-detail-results-dark-mock',
      Rect.fromLTRB(
        0,
        tester.getTopLeft(_key('results-head-${race.id}')).dy - 20,
        _fixtureViewport.width,
        (tester.getBottomLeft(classification).dy + 12).ceilToDouble(),
      ),
    );
  });

  testWidgets('captures Light and checks 200% Spanish text', (
    WidgetTester tester,
  ) async {
    await loadArchivo(tester);
    await _show(tester, theme: AppThemePreference.light);
    expect(tester.takeException(), isNull);
    await _capture(
      tester,
      'grand-prix-detail-sections-light',
      _crop(tester, _schedule, _pending),
    );
    await _show(
      tester,
      theme: AppThemePreference.light,
      locale: const Locale('es'),
      viewport: const Size(320, 1900),
      textScale: 2,
    );
    expect(find.text('Próxima sesión'), findsOneWidget);
    await tester.scrollUntilVisible(
      _pending,
      280,
      scrollable: find.descendant(
        of: _key('gp-detail-list'),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
    final Finder pendingPanel = _key('gp-results-unavailable');
    expect(pendingPanel, findsOneWidget);
    expect(
      tester.getBottomLeft(_schedule).dy,
      lessThan(tester.getTopLeft(pendingPanel).dy),
    );
    expect(tester.takeException(), isNull);
  });
}
