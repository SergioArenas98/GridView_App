import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gridview/core/media/media_image_loader.dart';
import 'package:gridview/core/preferences/preference_values.dart';
import 'package:gridview/core/widgets/widgets.dart';
import 'package:gridview/features/calendar/presentation/calendar_screen.dart';

import '../../test/support/entity_fixtures.dart';
import '../../test/support/fake_entity_repository.dart';
import '../../test/support/media_fixtures.dart';
import '../../test/support/primer_fonts.dart';
import '../../test/support/router_harness.dart';

const _pilots = 'design-exploration/ui-north-star/flutter-pilots';
const _output = '$_pilots/circuit-detail-v1';
const _spaPath =
    '$_pilots/home-refinement-v1/artwork/spa-2026-faceted-layout.png';
const _spaId = 'spa-francorchamps';
const _viewport = Size(390, 844);
const _insets = EdgeInsets.only(top: 24, bottom: 24);
const _reviewMap = MediaImageRequest(
  url: 'https://review.invalid/spa-2026-layout.png',
  cacheKey: 'spa-layout-2026',
);

Finder _key(String value) => find.byKey(ValueKey<String>(value));
Finder get _map => _key('circuit-media-frame');
Finder get _related => _key('circuit-related-link');

Future<void> _open(
  WidgetTester tester,
  FakeMediaImageLoader loader, {
  AppThemePreference theme = AppThemePreference.dark,
  String circuitId = _spaId,
  int season = 2026,
  int round = 13,
}) async {
  await loadArchivo(tester);
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = _viewport * 2;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final GoRouter router = await pumpApp(
    tester,
    surfaceSize: _viewport,
    padding: _insets,
    disableAnimations: true,
    clock: DateTime.utc(2026, 7, 18, 12, 10),
    preferences: AppPreferences.defaults.copyWith(theme: theme),
    currentSeason: season,
    circuits: FakeCircuitRepository(
      profile: (season, id) => circuitProfileFixture(
        season: season,
        circuitId: id,
        name: id == _spaId ? 'Circuit de Spa-Francorchamps' : 'Fixture circuit',
        related: relatedGrandPrix(season: season, round: round),
      ),
    ),
    mediaLoader: loader,
    providerOverrides: [
      calendarCircuitArtProvider.overrideWithValue({
        (season: 2026, round: 13, circuitId: _spaId): _reviewMap,
      }),
    ],
  );
  unawaited(router.push('/circuits/$circuitId'));
  await tester.pumpAndSettle();
}

FakeMediaImageLoader _cachedSpa() {
  final File spa = File(_spaPath);
  expect(spa.existsSync(), isTrue, reason: 'Restore the local review artwork.');
  return FakeMediaImageLoader(cachedFiles: {_reviewMap.cacheKey: spa});
}

Future<void> _waitForSpa(WidgetTester tester) async {
  for (int frame = 0; frame < 40 && _map.evaluate().isEmpty; frame++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
  expect(_map, findsOneWidget);
  expect(tester.getSize(_map), const Size(358, 358 / 1.5));
  await tester.pumpAndSettle();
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
  testWidgets('captures the verified Spa layout and entire Dark page', (
    tester,
  ) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    final FakeMediaImageLoader loader = _cachedSpa();
    await _open(tester, loader);
    await _waitForSpa(tester);
    expect(loader.cacheProbes, [_reviewMap.cacheKey]);
    expect(loader.fetches, isEmpty);
    expect(
      find.bySemanticsLabel('Track layout of Circuit de Spa-Francorchamps'),
      findsOneWidget,
    );
    expect(find.text('Stavelot, Belgium'), findsOneWidget);
    expect(find.text('7.004'), findsOneWidget);
    expect(find.text('19'), findsOneWidget);
    expect(find.text('Clockwise'), findsOneWidget);
    expect(find.text('1950'), findsOneWidget);
    await _capture(tester, 'circuit-detail-390x844-dark-spa', _viewport.height);
    semantics.dispose();

    await tester.scrollUntilVisible(_related, 200);
    await tester.pumpAndSettle();
    expect(_related.hitTestable(), findsOneWidget);

    const Size full = Size(390, 1500);
    tester.view.physicalSize = full * tester.view.devicePixelRatio;
    await tester.binding.setSurfaceSize(full);
    await tester.pumpAndSettle();
    expect(find.text('1:46.286'), findsOneWidget);
    expect(find.text('2026 season'), findsOneWidget);
    expect(find.text('Belgian Grand Prix'), findsOneWidget);
    expect(_related.hitTestable(), findsOneWidget);
    final ListView list = tester.widget(_key('circuit-detail-list'));
    final double bottom = (list.padding! as EdgeInsets).bottom;
    await _capture(
      tester,
      'circuit-detail-full-scroll-dark-spa',
      (tester.getBottomLeft(_related).dy + bottom).ceilToDouble(),
    );
  });

  testWidgets('captures the compact Dark fallback after a media failure', (
    tester,
  ) async {
    final FakeMediaImageLoader loader = FakeMediaImageLoader();
    await _open(tester, loader);
    expect(loader.fetches, [_reviewMap.cacheKey]);
    expect(_map, findsNothing);
    expect(
      find.byKey(GvRemoteImage.failedPlaceholderKey, skipOffstage: false),
      findsOneWidget,
    );
    expect(_related.hitTestable(), findsOneWidget);
    expect(
      tester.getBottomLeft(_related).dy,
      lessThanOrEqualTo(_viewport.height - _insets.bottom),
    );
    await _capture(
      tester,
      'circuit-detail-390x844-dark-no-art',
      _viewport.height,
    );
  });

  testWidgets('captures the verified Spa diagram in Light', (tester) async {
    await _open(tester, _cachedSpa(), theme: AppThemePreference.light);
    await _waitForSpa(tester);
    await _capture(
      tester,
      'circuit-detail-390x844-light-spa',
      _viewport.height,
    );
  });

  for (final (String id, int season, int round) in [
    ('fixture-circuit', 2026, 13),
    (_spaId, 2025, 13),
    (_spaId, 2026, 12),
  ]) {
    testWidgets('review art is absent for $id, $season round $round', (
      tester,
    ) async {
      final FakeMediaImageLoader loader = FakeMediaImageLoader();
      await _open(tester, loader, circuitId: id, season: season, round: round);
      expect(loader.cacheProbes, isEmpty);
      expect(_map, findsNothing);
      expect(find.text('Circuit facts'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
