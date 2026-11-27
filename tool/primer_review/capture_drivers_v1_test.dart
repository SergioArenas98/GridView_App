// Run with flutter test --no-pub tool/primer_review/capture_drivers_v1_test.dart.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/core/media/media_image_loader.dart';
import 'package:gridview/core/media/media_load_outcome.dart';
import 'package:gridview/core/preferences/preference_values.dart';
import 'package:gridview/core/widgets/widgets.dart';
import 'package:gridview/features/shared/domain/entities/standing_entry.dart';
import 'package:gridview/features/standings/presentation/standings_screen.dart';
import 'package:gridview/features/standings/presentation/widgets/compact_standings_card.dart';
import 'package:gridview/features/standings/presentation/widgets/driver_standings_card.dart';
import 'package:gridview/features/standings/presentation/widgets/standings_card_frame.dart';

import '../../test/support/domain_fixtures.dart';
import '../../test/support/fake_repository.dart';
import '../../test/support/media_fixtures.dart';
import '../../test/support/primer_fonts.dart';
import '../../test/support/router_harness.dart';

const String _exploration = 'design-exploration';
const String _northStar = '$_exploration/ui-north-star';
const String _out = '$_northStar/flutter-pilots/standings-polish';
const String _references = '$_exploration/art-direction/references';
const Map<String, String> _portraitFiles = <String, String>{
  'max-verstappen': '$_references/driver_verstappen_trial.png',
  'lando-norris': '$_references/driver_norris_trial.png',
  'lewis-hamilton': '$_references/driver_hamilton_trial.png',
  'fernando-alonso':
      '$_northStar/concepts/drivers-v1/assets/alonso-concept-cutout.png',
};

// The fictional table exercises tied ranks and four matched review portraits.
List<DriverStandingEntry> _reviewDrivers(int season) => <DriverStandingEntry>[
  for (final (
        int order,
        (
          String id,
          String name,
          int? rank,
          String teamId,
          String team,
          double points,
          String color,
        ),
      )
      in <(String, String, int?, String, String, double, String)>[
        (
          'max-verstappen',
          'Max Verstappen',
          1,
          'red-bull',
          'Red Bull',
          210.5,
          '#486ADE',
        ),
        (
          'lando-norris',
          'Lando Norris',
          2,
          'mclaren',
          'McLaren',
          198,
          '#FF8000',
        ),
        (
          'lewis-hamilton',
          'Lewis Hamilton',
          3,
          'ferrari',
          'Ferrari',
          192.5,
          '#E8002D',
        ),
        (
          'fernando-alonso',
          'Fernando Alonso',
          3,
          'aston-martin',
          'Aston Martin',
          192.5,
          '#229989',
        ),
        (
          'oscar-piastri',
          'Oscar Piastri',
          5,
          'mclaren',
          'McLaren',
          185,
          '#FF8000',
        ),
        (
          'charles-leclerc',
          'Charles Leclerc',
          6,
          'ferrari',
          'Ferrari',
          165,
          '#E8002D',
        ),
        (
          'george-russell',
          'George Russell',
          7,
          'mercedes',
          'Mercedes',
          98,
          '#27B9AF',
        ),
        (
          'franco-colapinto',
          'Franco Colapinto',
          null,
          'alpine',
          'Alpine',
          0,
          '#3C80CC',
        ),
      ].indexed)
    driverStandingEntry(
      season: season,
      order: order,
      driverId: id,
      driverName: name,
      position: rank,
      constructorId: teamId,
      constructorName: team,
      points: points,
      teamColor: color,
      provisional: rank == null,
    ),
];

MediaImageRequest _request(String id) =>
    MediaImageRequest(url: 'https://review.invalid/$id.png', cacheKey: id);

DriverStandingPortraitKey _portraitKey(DriverStandingEntry entry) => (
  season: entry.season,
  driverId: entry.driverId,
  constructorId: entry.constructorId!,
);

Future<void> _pump(
  WidgetTester tester, {
  Size viewport = const Size(390, 844),
  AppThemePreference theme = AppThemePreference.dark,
  double textScale = 1,
  Locale locale = const Locale('en'),
  StandingsCardBackground? background,
  MediaImageLoader? loader,
  Map<DriverStandingPortraitKey, MediaImageRequest> portraits = const {},
  List<DriverStandingEntry> Function(int) drivers = _reviewDrivers,
}) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
  await pumpApp(
    tester,
    initialLocation: '/standings',
    surfaceSize: viewport,
    padding: const EdgeInsets.only(top: 24, bottom: 24),
    disableAnimations: true,
    preferences: AppPreferences.defaults.copyWith(theme: theme),
    standings: FakeStandingsRepository(
      drivers: drivers,
      constructors: (int season) => constructorStandingsFixture(season: season),
    ),
    syncMetadata: (String key) =>
        key.startsWith('standings:') ? null : syncedMetadata(key),
    locale: locale,
    textScale: textScale,
    mediaLoader: loader,
    providerOverrides: [
      if (background != null)
        standingsCardBackgroundProvider.overrideWithValue(background),
      driverStandingsPortraitsProvider.overrideWithValue(portraits),
    ],
  );
}

Finder _row(String id) => find.byKey(ValueKey<String>('driver-standing-$id'));

Finder _inRow(String id, Finder child) =>
    find.descendant(of: _row(id), matching: child);

Future<void> _loadFonts(WidgetTester tester) async {
  await loadArchivo(tester);
  final String root = Platform.environment['FLUTTER_ROOT']!;
  await tester.runAsync(() async {
    final File file = File(
      '$root/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
    );
    final FontLoader icons = FontLoader('MaterialIcons')
      ..addFont(file.readAsBytes().then(ByteData.sublistView));
    await icons.load();
  });
}

Future<void> _waitForPortraits(
  WidgetTester tester,
  Iterable<String> ids,
) async {
  bool painted(String id) {
    final Finder image = _inRow(id, find.byType(RawImage));
    return image.evaluate().isNotEmpty &&
        tester.renderObject<RenderImage>(image).image != null;
  }

  // The file decode progresses in real async time and paints on a widget frame.
  for (int frame = 0; frame < 40 && !ids.every(painted); frame++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
  expect(ids.every(painted), isTrue);
  await tester.pumpAndSettle();
}

Future<void> _capture(WidgetTester tester, String path) async {
  final RenderView view = tester.binding.renderViews.single;
  final OffsetLayer layer = view.debugLayer! as OffsetLayer;
  final double ratio = tester.view.devicePixelRatio;
  await tester.runAsync(() async {
    final ui.Image image = await layer.toImage(
      Offset.zero & (view.size * ratio),
      pixelRatio: 2 / ratio,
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

class _DeferredPortraitLoader implements MediaImageLoader {
  final Map<String, Completer<MediaLoadOutcome>> outcomes = {
    for (final String id in ['max-verstappen', 'lando-norris'])
      id: Completer<MediaLoadOutcome>(),
  };

  @override
  Future<File?> cached(MediaImageRequest request) async => null;

  @override
  Future<MediaLoadOutcome> load(MediaImageRequest request) =>
      outcomes[request.cacheKey]!.future;
}

void main() {
  testWidgets('captures both Drivers treatments with and without portraits', (
    WidgetTester tester,
  ) async {
    await _loadFonts(tester);
    final FakeMediaImageLoader loader = FakeMediaImageLoader(
      cachedFiles: _portraitFiles.map(
        (String id, String path) => MapEntry(id, File(path)),
      ),
    );
    final List<DriverStandingEntry> illustrated = _reviewDrivers(2026)
        .where(
          (DriverStandingEntry entry) =>
              _portraitFiles.containsKey(entry.driverId),
        )
        .toList();
    final Map<DriverStandingPortraitKey, MediaImageRequest> portraits = {
      for (final DriverStandingEntry entry in illustrated)
        _portraitKey(entry): _request(entry.driverId),
    };
    final Map<String, Rect> cards = <String, Rect>{};
    for (final StandingsCardBackground background
        in StandingsCardBackground.values) {
      final String path = '$_out/${background.name}';
      await _pump(
        tester,
        loader: loader,
        portraits: portraits,
        background: background,
      );
      await _waitForPortraits(tester, _portraitFiles.keys);
      for (final DriverStandingEntry entry in illustrated) {
        final String id = entry.driverId;
        final Rect card = tester.getRect(
          _inRow(id, find.byType(StandingsCardFrame)),
        );
        expect(card.size, Size(358, entry.orderIndex == 0 ? 220 : 92));
        expect(card, cards.putIfAbsent(id, () => card));
        final Rect art = tester.getRect(_inRow(id, find.byType(GvRemoteImage)));
        final Rect name = tester.getRect(
          _inRow(id, find.text(entry.driverName!)),
        );
        expect(art.left, greaterThan(name.right));
      }
      expect(find.byType(DriverStandingsCard), findsOneWidget);
      expect(find.text('P3'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
      await _capture(tester, '$path/drivers-390x844-dark.png');

      await _pump(tester, background: background);
      for (final MapEntry<String, Rect> card in cards.entries) {
        expect(
          tester.getRect(_inRow(card.key, find.byType(StandingsCardFrame))),
          card.value,
        );
        expect(
          _inRow(card.key, find.byKey(GvRemoteImage.noMediaPlaceholderKey)),
          findsOneWidget,
        );
      }
      await _capture(tester, '$path/drivers-390x844-dark-no-art.png');
    }
  });

  testWidgets(
    'both tiers require matching portrait ownership, team and season',
    (WidgetTester tester) async {
      final _DeferredPortraitLoader loader = _DeferredPortraitLoader();
      await _pump(
        tester,
        viewport: const Size(390, 1600),
        loader: loader,
        portraits: {
          for (final DriverStandingEntry entry in _reviewDrivers(2026))
            if (loader.outcomes.containsKey(entry.driverId))
              _portraitKey(entry): _request(entry.driverId),
          (season: 2025, driverId: 'lewis-hamilton', constructorId: 'ferrari'):
              _request('wrong-season'),
          (season: 2026, driverId: 'fernando-alonso', constructorId: 'alpine'):
              _request('wrong-team'),
        },
      );
      expect(find.byType(DriverStandingsCard), findsOneWidget);
      expect(find.byType(CompactStandingsCard), findsNWidgets(7));
      expect(find.byKey(GvRemoteImage.pendingPlaceholderKey), findsNWidgets(2));
      expect(find.byKey(GvRemoteImage.noMediaPlaceholderKey), findsNWidgets(6));
      final Map<String, Rect> pending = {
        for (final String id in loader.outcomes.keys)
          id: tester.getRect(_row(id)),
      };
      loader.outcomes['max-verstappen']!.complete(
        const MediaLoadFailed(MediaFailureKind.http),
      );
      loader.outcomes['lando-norris']!.complete(
        const MediaLoadFailed(MediaFailureKind.network),
      );
      await tester.pumpAndSettle();
      for (final MapEntry<String, Rect> card in pending.entries) {
        expect(tester.getRect(_row(card.key)), card.value);
        expect(
          _inRow(card.key, find.byKey(GvRemoteImage.failedPlaceholderKey)),
          findsOneWidget,
        );
      }
      final SemanticsNode link = tester.getSemantics(
        find.bySemanticsLabel(RegExp('Max Verstappen.*210[.]5 points')),
      );
      expect(link.flagsCollection.isLink, isTrue);
      expect(link.getSemanticsData().hasAction(ui.SemanticsAction.tap), isTrue);
    },
  );

  testWidgets(
    'Light at 320dp and 200% grows the compact card around a long name',
    (WidgetTester tester) async {
      await _loadFonts(tester);
      const String name = 'Maximiliano Alessandro Villanueva-Hernández';
      await _pump(
        tester,
        viewport: const Size(320, 693),
        theme: AppThemePreference.light,
        locale: const Locale('es'),
        textScale: 2,
        drivers: (int season) => [
          driverStandingEntry(
            season: season,
            driverId: 'first',
            driverName: 'First Driver',
            position: 1,
            order: 0,
            points: 40,
          ),
          driverStandingEntry(
            season: season,
            driverId: 'long-name',
            driverName: name,
            position: 3,
            order: 1,
            points: 18.5,
            constructorId: 'mclaren',
            constructorName: 'McLaren Formula 1 Team',
            teamColor: '#FF8000',
          ),
        ],
      );
      await tester.scrollUntilVisible(
        find.text(name),
        140,
        scrollable: find.byType(Scrollable).last,
      );
      final Rect text = tester.getRect(find.text(name));
      expect(text.height, greaterThan(60));
      expect(
        tester
            .getSize(_inRow('long-name', find.byType(CompactStandingsCard)))
            .height,
        greaterThan(92),
      );
      expect(
        tester.getRect(_inRow('long-name', find.byType(GvRemoteImage))).top,
        greaterThan(text.bottom),
      );
      expect(find.text('18,5'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
