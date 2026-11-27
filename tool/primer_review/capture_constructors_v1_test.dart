// Run with flutter test tool/primer_review/capture_constructors_v1_test.dart.
// The widget tester renders the real router, shell and Standings screen.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gridview/core/media/media_image_loader.dart';
import 'package:gridview/core/media/media_load_outcome.dart';
import 'package:gridview/core/preferences/preference_values.dart';
import 'package:gridview/core/widgets/widgets.dart';
import 'package:gridview/features/constructors/presentation/constructor_detail_screen.dart';
import 'package:gridview/features/shared/domain/entities/standing_entry.dart';
import 'package:gridview/features/standings/presentation/standings_screen.dart';
import 'package:gridview/features/standings/presentation/widgets/compact_standings_card.dart';
import 'package:gridview/features/standings/presentation/widgets/constructor_standings_card.dart';
import 'package:gridview/features/standings/presentation/widgets/driver_standings_card.dart';
import 'package:gridview/features/standings/presentation/widgets/standings_card_frame.dart';

import '../../test/support/domain_fixtures.dart';
import '../../test/support/fake_repository.dart';
import '../../test/support/media_fixtures.dart';
import '../../test/support/primer_fonts.dart';
import '../../test/support/router_harness.dart';

const String _exploration = 'design-exploration/ui-north-star';
const String _out = '$_exploration/flutter-pilots/standings-polish';
const String _conceptAssets = '$_exploration/concepts/constructors-v1/assets';

// The fictional concept table is a frozen visual comparison fixture only.
List<ConstructorStandingEntry> _reviewStandings(int season) => [
  for (final (int i, (String id, String name, double points, String? color))
      in <(String, String, double, String?)>[
        ('ferrari', 'Ferrari', 342.5, '#E8002D'),
        ('aston-martin', 'Aston Martin', 284, '#229989'),
        ('mclaren', 'McLaren', 261.5, '#FF8000'),
        ('red-bull', 'Red Bull', 249, '#486ADE'),
        ('mercedes', 'Mercedes', 180, '#27B9AF'),
        ('alpine', 'Alpine', 22, '#3C80CC'),
        ('audi', 'Audi', 0, null),
      ].indexed)
    constructorStandingEntry(
      season: season,
      constructorId: id,
      seasonName: name,
      order: i,
      position: i + 1,
      points: points,
      teamColor: color,
    ),
];

MediaImageRequest _request(String id) =>
    MediaImageRequest(url: 'https://review.invalid/$id.png', cacheKey: id);

Future<GoRouter> _pump(
  WidgetTester tester, {
  AppThemePreference theme = AppThemePreference.dark,
  Map<String, MediaImageRequest> requests = const {},
  MediaImageLoader? loader,
  List<ConstructorStandingEntry> Function(int) standings = _reviewStandings,
  Size viewport = const Size(390, 844),
  double textScale = 1,
  Locale locale = const Locale('en'),
  StandingsCardBackground? background,
}) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
  return pumpApp(
    tester,
    initialLocation: '/standings/constructors/2026',
    surfaceSize: viewport,
    padding: const EdgeInsets.only(top: 24, bottom: 24),
    disableAnimations: true,
    preferences: AppPreferences.defaults.copyWith(theme: theme),
    standings: FakeStandingsRepository(
      drivers: (int season) => driverStandingsFixture(season: season),
      constructors: standings,
    ),
    syncMetadata: (String key) =>
        key.startsWith('standings:') ? null : syncedMetadata(key),
    mediaLoader: loader,
    textScale: textScale,
    locale: locale,
    providerOverrides: [
      if (background != null)
        standingsCardBackgroundProvider.overrideWithValue(background),
      constructorStandingsArtProvider.overrideWithValue({
        for (final MapEntry<String, MediaImageRequest> entry
            in requests.entries)
          (season: 2026, constructorId: entry.key): entry.value,
      }),
    ],
  );
}

Finder _card(String id) => find.descendant(
  of: find.byKey(ValueKey<String>('constructor-standing-$id')),
  matching: find.byType(StandingsCardFrame),
);

Finder _inCard(String id, Finder child) =>
    find.descendant(of: _card(id), matching: child);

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

class _DeferredArtLoader implements MediaImageLoader {
  final Map<String, Completer<MediaLoadOutcome>> responses = {
    'ferrari': Completer<MediaLoadOutcome>(),
    'aston-martin': Completer<MediaLoadOutcome>(),
  };

  @override
  Future<File?> cached(MediaImageRequest request) async => null;

  @override
  Future<MediaLoadOutcome> load(MediaImageRequest request) =>
      responses[request.cacheKey]!.future;
}

void main() {
  testWidgets('captures both Constructors treatments with and without cars', (
    WidgetTester tester,
  ) async {
    await _loadFonts(tester);
    const List<String> artIds = ['ferrari', 'aston-martin'];
    final FakeMediaImageLoader loader = FakeMediaImageLoader(
      cachedFiles: {
        for (final String id in artIds)
          id: File('$_conceptAssets/$id-concept.png'),
      },
    );
    final Map<String, Rect> cards = <String, Rect>{};
    for (final StandingsCardBackground background
        in StandingsCardBackground.values) {
      final String path = '$_out/${background.name}';
      await _pump(
        tester,
        background: background,
        loader: loader,
        requests: {for (final String id in artIds) id: _request(id)},
      );
      bool carsPainted() => artIds.every((String id) {
        final Finder image = _inCard(id, find.byType(RawImage));
        return image.evaluate().isNotEmpty &&
            tester.renderObject<RenderImage>(image).image != null;
      });
      for (int frame = 0; frame < 40 && !carsPainted(); frame++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
      }
      expect(carsPainted(), isTrue);
      await tester.pumpAndSettle();
      expect(loader.fetches, isEmpty);
      for (final String id in artIds) {
        final Rect card = tester.getRect(_card(id));
        expect(card.size, Size(358, id == 'ferrari' ? 188 : 92));
        expect(card, cards.putIfAbsent(id, () => card));
      }
      expect(find.byType(ConstructorStandingsCard), findsOneWidget);
      expect(find.byType(CompactStandingsCard), findsWidgets);
      expect(tester.takeException(), isNull);
      await _capture(tester, '$path/constructors-390x844-dark.png');

      await _pump(tester, background: background);
      for (final MapEntry<String, Rect> card in cards.entries) {
        expect(tester.getRect(_card(card.key)), card.value);
        expect(
          _inCard(card.key, find.byKey(GvRemoteImage.noMediaPlaceholderKey)),
          findsOneWidget,
        );
      }
      await _capture(tester, '$path/constructors-390x844-dark-no-art.png');
    }

    final GoRouter router = await _pump(
      tester,
      theme: AppThemePreference.light,
    );
    expect(tester.getRect(_card('ferrari')), cards['ferrari']);
    expect(tester.takeException(), isNull);
    await tester.tap(_card('aston-martin'));
    await tester.pumpAndSettle();
    final ConstructorDetailScreen detail = tester.widget(
      find.byType(ConstructorDetailScreen),
    );
    expect(detail.constructorId, 'aston-martin');
    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Drivers').hitTestable());
    await tester.pumpAndSettle();
    expect(find.byType(ConstructorStandingsCard), findsNothing);
    expect(find.byType(DriverStandingsCard), findsWidgets);
  });

  testWidgets('loading, HTTP failure and offline preserve card and semantics', (
    WidgetTester tester,
  ) async {
    final _DeferredArtLoader loader = _DeferredArtLoader();
    await _pump(
      tester,
      loader: loader,
      requests: {
        for (final String id in loader.responses.keys) id: _request(id),
      },
    );
    final Map<String, Rect> pending = {
      for (final String id in loader.responses.keys)
        id: tester.getRect(_card(id)),
    };
    expect(find.byKey(GvRemoteImage.pendingPlaceholderKey), findsNWidgets(2));
    loader.responses['ferrari']!.complete(
      const MediaLoadFailed(MediaFailureKind.http),
    );
    loader.responses['aston-martin']!.complete(
      const MediaLoadFailed(MediaFailureKind.network),
    );
    await tester.pumpAndSettle();
    for (final MapEntry<String, Rect> card in pending.entries) {
      expect(tester.getRect(_card(card.key)), card.value);
      expect(
        _inCard(card.key, find.byKey(GvRemoteImage.failedPlaceholderKey)),
        findsOneWidget,
      );
    }
    final Finder target = find.bySemanticsLabel(RegExp('Ferrari.*342[.]5'));
    expect(target, findsOneWidget);
    expect(
      tester.getSemantics(target).getSemanticsData().flagsCollection.isLink,
      isTrue,
    );
    expect(find.text('Car art placeholder'), findsNothing);
    await tester.tap(_card('ferrari'));
    await tester.pumpAndSettle();
    expect(find.byType(ConstructorDetailScreen), findsOneWidget);
  });

  testWidgets('320dp at 200% wraps long names and keeps unranked data', (
    WidgetTester tester,
  ) async {
    await _loadFonts(tester);
    const String name = 'Equipo Internacional de Automovilismo Deportivo';
    await _pump(
      tester,
      viewport: const Size(320, 693),
      textScale: 2,
      locale: const Locale('es'),
      standings: (int season) => [
        constructorStandingEntry(
          season: season,
          constructorId: 'long-name',
          seasonName: name,
          order: 0,
          points: 14.5,
          teamColor: '#FFFF00',
        ),
      ],
    );
    final Finder card = _card('long-name');
    expect(tester.getSize(card).height, greaterThan(188));
    expect(tester.getSize(find.text(name)).height, greaterThan(100));
    expect(_inCard('long-name', find.text('14,5')), findsOneWidget);
    expect(_inCard('long-name', find.text('—')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
