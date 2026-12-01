import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/core/media/media_image_loader.dart';
import 'package:gridview/core/media/media_load_outcome.dart';
import 'package:gridview/features/shared/domain/entities/enums.dart';
import 'package:gridview/features/shared/domain/entities/media.dart';
import 'package:gridview/features/shared/domain/entities/season_card.dart';
import 'package:gridview/features/shared/domain/entities/season_media.dart';
import 'package:gridview/features/shared/domain/media/media_slot_policy.dart';
import 'package:gridview/features/shared/presentation/season_media_art.dart';
import 'package:gridview/features/standings/presentation/standings_screen.dart';

import '../support/entity_fixtures.dart';
import '../support/fake_entity_repository.dart';
import '../support/fake_season_media_repository.dart';
import '../support/router_harness.dart';
import '../support/season_media_fixtures.dart';
import '../support/synthetic_png.dart';

/// M7 (ADR 0032 D1/D8): the redesigned slots read the persisted season media
/// catalog by exact key, never across seasons, teams or rounds, and the review
/// overrides keep precedence.
void main() {
  group('exact-key lookups', () {
    final SeasonMediaCatalog transfer = SeasonMediaCatalog(
      season: 2026,
      catalogVersion: kCatalogDigestA,
      assets: <MediaAsset>[
        portraitOf('driver-team-a-2026', 'test-driver'),
        portraitOf('driver-team-b-2026', 'test-driver'),
        logoOf('team-b-logo', 'test-team-b'),
        layoutOf('north-layout', 'test-circuit-north'),
      ],
      driverPortraits: const <SeasonDriverPortraitLink>[
        SeasonDriverPortraitLink(
          driverId: 'test-driver',
          constructorId: 'test-team-a',
          mediaId: 'driver-team-a-2026',
        ),
        SeasonDriverPortraitLink(
          driverId: 'test-driver',
          constructorId: 'test-team-b',
          mediaId: 'driver-team-b-2026',
        ),
        // Dormant: a driver absent from local sporting data.
        SeasonDriverPortraitLink(
          driverId: 'never-raced',
          constructorId: 'test-team-a',
          mediaId: 'driver-team-a-2026',
        ),
      ],
      constructorLogos: const <SeasonConstructorLink>[
        SeasonConstructorLink(
          constructorId: 'test-team-b',
          mediaId: 'team-b-logo',
        ),
      ],
      grandPrixLayouts: const <SeasonGrandPrixLayoutLink>[
        SeasonGrandPrixLayoutLink(
          round: 3,
          circuitId: 'test-circuit-north',
          mediaId: 'north-layout',
        ),
      ],
    );

    test('a mid-season transfer gives each team its own portrait', () {
      expect(
        catalogDriverPortrait(
          transfer,
          driverId: 'test-driver',
          constructorId: 'test-team-a',
        )?.mediaId,
        'driver-team-a-2026',
      );
      expect(
        catalogDriverPortrait(
          transfer,
          driverId: 'test-driver',
          constructorId: 'test-team-b',
        )?.mediaId,
        'driver-team-b-2026',
      );
      expect(
        catalogDriverPortrait(
          transfer,
          driverId: 'test-driver',
          constructorId: 'test-team-c',
        ),
        isNull,
        reason: 'no cross-team fallback',
      );
    });

    test('a dormant association never answers another subject', () {
      // The dormant link points at a real asset, but its owner is another
      // driver: the presentation boundary refuses the mismatch.
      expect(
        catalogDriverPortrait(
          transfer,
          driverId: 'never-raced',
          constructorId: 'test-team-a',
        ),
        isNull,
      );
    });

    test('a layout shows only when the asserted circuit still matches', () {
      expect(
        catalogGrandPrixLayout(
          transfer,
          round: 3,
          circuitId: 'test-circuit-north',
        )?.mediaId,
        'north-layout',
      );
      // The round's circuit changed locally: no layout, not the old one.
      expect(
        catalogGrandPrixLayout(transfer, round: 3, circuitId: 'replacement'),
        isNull,
      );
      expect(
        catalogGrandPrixLayout(
          transfer,
          round: 4,
          circuitId: 'test-circuit-north',
        ),
        isNull,
      );
    });

    test('the team row substitutes the same season\x27s logo only', () {
      expect(
        catalogConstructorArt(transfer, constructorId: 'test-team-b'),
        isNull,
        reason: 'car-only slots never show a logo',
      );
      expect(
        catalogConstructorArt(
          transfer,
          constructorId: 'test-team-b',
          preference: MediaSlotPolicy.seasonTeamRow,
        )?.category,
        MediaCategory.logo,
      );
    });

    test('a category outside the slot policy is refused', () {
      final SeasonMediaCatalog malformed = SeasonMediaCatalog(
        season: 2026,
        assets: <MediaAsset>[logoOf('team-a-logo', 'test-team-a')],
        // A car association naming a logo asset.
        constructorCars: const <SeasonConstructorLink>[
          SeasonConstructorLink(
            constructorId: 'test-team-a',
            mediaId: 'team-a-logo',
          ),
        ],
      );
      expect(
        catalogConstructorArt(malformed, constructorId: 'test-team-a'),
        isNull,
      );
    });

    test('no catalog means no media', () {
      expect(
        catalogDriverPortrait(
          null,
          driverId: 'test-driver',
          constructorId: 'test-team-a',
        ),
        isNull,
      );
    });
  });

  group('slots read the persisted catalog', () {
    late Directory tmp;
    late File bytes;

    setUp(() {
      tmp = Directory.systemTemp.createTempSync('gv_m7_slots');
      bytes = writePng(tmp, 'm7.png', bandedPng(16, 16));
    });
    tearDown(() {
      if (tmp.existsSync()) tmp.deleteSync(recursive: true);
    });

    SeasonMediaCatalog portraitCatalog(int season, {String version = 'v1'}) =>
        SeasonMediaCatalog(
          season: season,
          catalogVersion: kCatalogDigestA,
          assets: <MediaAsset>[
            portraitOf('m7-portrait-$season', 'm7-driver', version: version),
          ],
          driverPortraits: <SeasonDriverPortraitLink>[
            SeasonDriverPortraitLink(
              driverId: 'm7-driver',
              constructorId: 'm7-team',
              mediaId: 'm7-portrait-$season',
            ),
          ],
        );

    FakeDriverRepository drivers(int season) => FakeDriverRepository(
      cards: (int year) => <SeasonDriverCard>[
        driverCard(
          season: year,
          driverId: 'm7-driver',
          name: 'M7 Driver',
          order: 0,
          constructorId: 'm7-team',
          teamName: 'M7 Team',
        ),
      ],
    );

    testWidgets('Explore requests the exact season portrait', (
      WidgetTester tester,
    ) async {
      final _RecordingLoader loader = _RecordingLoader(bytes);
      final FakeSeasonMediaRepository media = FakeSeasonMediaRepository(
        <int, SeasonMediaCatalog>{
          2025: portraitCatalog(2025),
          2026: portraitCatalog(2026),
        },
      );
      await pumpApp(
        tester,
        initialLocation: '/explore/drivers',
        surfaceSize: const Size(400, 900),
        disableAnimations: true,
        mediaLoader: loader,
        drivers: drivers(2026),
        seasonMedia: media,
      );
      await tester.pumpAndSettle();

      expect(
        loader.keys.any((String k) => k.contains('m7-portrait-2026')),
        isTrue,
      );
      expect(
        loader.keys.any((String k) => k.contains('m7-portrait-2025')),
        isFalse,
        reason: 'never another season\x27s portrait',
      );
      expect(media.onDemandSeasons, isEmpty, reason: 'current season');
    });

    testWidgets('a correction reaches the visible slot on its own', (
      WidgetTester tester,
    ) async {
      final _RecordingLoader loader = _RecordingLoader(bytes);
      final FakeSeasonMediaRepository media = FakeSeasonMediaRepository(
        <int, SeasonMediaCatalog>{2026: portraitCatalog(2026)},
      );
      await pumpApp(
        tester,
        initialLocation: '/explore/drivers',
        surfaceSize: const Size(400, 900),
        disableAnimations: true,
        mediaLoader: loader,
        drivers: drivers(2026),
        seasonMedia: media,
      );
      await tester.pumpAndSettle();
      expect(loader.keys.any((String k) => k.contains('|v1|')), isTrue);

      media.emit(<int, SeasonMediaCatalog>{
        2026: portraitCatalog(2026, version: 'v2'),
      });
      await tester.pumpAndSettle();
      expect(loader.keys.any((String k) => k.contains('|v2|')), isTrue);
    });

    testWidgets('an empty or missing catalog keeps the placeholder', (
      WidgetTester tester,
    ) async {
      final _RecordingLoader loader = _RecordingLoader(bytes);
      await pumpApp(
        tester,
        initialLocation: '/explore/drivers',
        surfaceSize: const Size(400, 900),
        disableAnimations: true,
        mediaLoader: loader,
        drivers: drivers(2026),
        seasonMedia: FakeSeasonMediaRepository(<int, SeasonMediaCatalog>{
          2026: SeasonMediaCatalog(season: 2026),
        }),
      );
      await tester.pumpAndSettle();
      expect(loader.keys, isEmpty);
    });

    testWidgets('a review override keeps precedence over the catalog', (
      WidgetTester tester,
    ) async {
      final _RecordingLoader loader = _RecordingLoader(bytes);
      const MediaImageRequest review = MediaImageRequest(
        url: 'https://media.gridview.invalid/review/portrait.webp',
        cacheKey: 'review-portrait',
      );
      await pumpApp(
        tester,
        initialLocation: '/explore/drivers',
        surfaceSize: const Size(400, 900),
        disableAnimations: true,
        mediaLoader: loader,
        drivers: drivers(2026),
        seasonMedia: FakeSeasonMediaRepository(<int, SeasonMediaCatalog>{
          2026: portraitCatalog(2026),
        }),
        providerOverrides: [
          driverStandingsPortraitsProvider.overrideWithValue({
            (season: 2026, driverId: 'm7-driver', constructorId: 'm7-team'):
                review,
          }),
        ],
      );
      await tester.pumpAndSettle();
      expect(loader.keys, contains('review-portrait'));
      expect(loader.keys.any((String k) => k.contains('m7-portrait')), isFalse);
    });

    testWidgets('a historical season asks for its catalog on demand', (
      WidgetTester tester,
    ) async {
      final _RecordingLoader loader = _RecordingLoader(bytes);
      final FakeSeasonMediaRepository media = FakeSeasonMediaRepository(
        <int, SeasonMediaCatalog>{2024: portraitCatalog(2024)},
      );
      await pumpApp(
        tester,
        initialLocation: '/explore/drivers',
        surfaceSize: const Size(400, 900),
        disableAnimations: true,
        mediaLoader: loader,
        drivers: FakeDriverRepository(
          cards: (int year) => <SeasonDriverCard>[
            driverCard(
              season: 2024,
              driverId: 'm7-driver',
              name: 'M7 Driver',
              order: 0,
              constructorId: 'm7-team',
            ),
          ],
        ),
        seasonMedia: media,
      );
      await tester.pumpAndSettle();
      expect(media.onDemandSeasons, contains(2024));
      expect(
        loader.keys.any((String k) => k.contains('m7-portrait-2024')),
        isTrue,
      );
    });
  });

  group('call sites use their exact context', () {
    late Directory tmp;
    late File bytes;

    setUp(() {
      tmp = Directory.systemTemp.createTempSync('gv_m7_sites');
      bytes = writePng(tmp, 'm7.png', bandedPng(16, 16));
    });
    tearDown(() {
      if (tmp.existsSync()) tmp.deleteSync(recursive: true);
    });

    Future<_RecordingLoader> pumpAt(
      WidgetTester tester,
      String location,
      Map<int, SeasonMediaCatalog> catalogs, {
      FakeConstructorRepository? constructors,
      FakeCircuitRepository? circuits,
    }) async {
      final _RecordingLoader loader = _RecordingLoader(bytes);
      await pumpApp(
        tester,
        initialLocation: location,
        surfaceSize: const Size(400, 900),
        disableAnimations: true,
        mediaLoader: loader,
        constructors: constructors,
        circuits: circuits,
        seasonMedia: FakeSeasonMediaRepository(catalogs),
      );
      await tester.pumpAndSettle();
      return loader;
    }

    bool requested(_RecordingLoader loader, String mediaId) =>
        loader.keys.any((String k) => k.startsWith('$mediaId|'));

    SeasonMediaCatalog constructorCatalog(int season, String constructorId) =>
        SeasonMediaCatalog(
          season: season,
          catalogVersion: kCatalogDigestA,
          assets: <MediaAsset>[
            carOf('$constructorId-car-$season', constructorId),
            logoOf('$constructorId-logo-$season', constructorId),
          ],
          constructorCars: <SeasonConstructorLink>[
            SeasonConstructorLink(
              constructorId: constructorId,
              mediaId: '$constructorId-car-$season',
            ),
          ],
          constructorLogos: <SeasonConstructorLink>[
            SeasonConstructorLink(
              constructorId: constructorId,
              mediaId: '$constructorId-logo-$season',
            ),
          ],
        );

    testWidgets('constructor standings request the season car', (
      WidgetTester tester,
    ) async {
      final _RecordingLoader loader = await pumpAt(
        tester,
        '/standings/constructors/2026',
        <int, SeasonMediaCatalog>{
          2025: constructorCatalog(2025, 'mclaren'),
          2026: constructorCatalog(2026, 'mclaren'),
        },
      );
      expect(requested(loader, 'mclaren-car-2026'), isTrue);
      expect(requested(loader, 'mclaren-car-2025'), isFalse);
      expect(requested(loader, 'mclaren-logo-2026'), isFalse);
    });

    testWidgets('team detail requests its season car and logo only', (
      WidgetTester tester,
    ) async {
      final _RecordingLoader loader = await pumpAt(
        tester,
        '/constructors/alpine',
        <int, SeasonMediaCatalog>{
          2025: constructorCatalog(2025, 'alpine'),
          2026: constructorCatalog(2026, 'alpine'),
        },
      );
      expect(requested(loader, 'alpine-car-2026'), isTrue);
      expect(requested(loader, 'alpine-logo-2026'), isTrue);
      expect(requested(loader, 'alpine-car-2025'), isFalse);
      expect(requested(loader, 'alpine-logo-2025'), isFalse);
    });

    testWidgets('driver detail requests the portrait of the team it shows', (
      WidgetTester tester,
    ) async {
      final _RecordingLoader loader = await pumpAt(
        tester,
        '/drivers/max-verstappen',
        <int, SeasonMediaCatalog>{
          2026: SeasonMediaCatalog(
            season: 2026,
            catalogVersion: kCatalogDigestA,
            assets: <MediaAsset>[
              portraitOf('max-red-bull-2026', 'max-verstappen'),
              portraitOf('max-other-team-2026', 'max-verstappen'),
            ],
            driverPortraits: const <SeasonDriverPortraitLink>[
              SeasonDriverPortraitLink(
                driverId: 'max-verstappen',
                constructorId: 'red-bull',
                mediaId: 'max-red-bull-2026',
              ),
              SeasonDriverPortraitLink(
                driverId: 'max-verstappen',
                constructorId: 'other-team',
                mediaId: 'max-other-team-2026',
              ),
            ],
          ),
        },
      );
      expect(requested(loader, 'max-red-bull-2026'), isTrue);
      expect(requested(loader, 'max-other-team-2026'), isFalse);
    });

    SeasonMediaCatalog layoutCatalog(String assertedCircuit) =>
        SeasonMediaCatalog(
          season: 2026,
          catalogVersion: kCatalogDigestA,
          assets: <MediaAsset>[layoutOf('round-13-layout', assertedCircuit)],
          grandPrixLayouts: <SeasonGrandPrixLayoutLink>[
            SeasonGrandPrixLayoutLink(
              round: 13,
              circuitId: assertedCircuit,
              mediaId: 'round-13-layout',
            ),
          ],
        );

    FakeCircuitRepository circuitWithEdition() => FakeCircuitRepository(
      profile: (int season, String circuitId) => circuitProfileFixture(
        season: season,
        circuitId: circuitId,
        related: relatedGrandPrix(season: season, round: 13),
      ),
    );

    testWidgets('circuit detail requests the layout of its exact edition', (
      WidgetTester tester,
    ) async {
      final _RecordingLoader loader = await pumpAt(
        tester,
        '/circuits/spa-francorchamps',
        <int, SeasonMediaCatalog>{2026: layoutCatalog('spa-francorchamps')},
        circuits: circuitWithEdition(),
      );
      expect(requested(loader, 'round-13-layout'), isTrue);
    });

    testWidgets(
      'circuit detail shows no layout when the round circuit changed',
      (WidgetTester tester) async {
        final _RecordingLoader loader = await pumpAt(
          tester,
          '/circuits/spa-francorchamps',
          <int, SeasonMediaCatalog>{2026: layoutCatalog('another-circuit')},
          circuits: circuitWithEdition(),
        );
        expect(requested(loader, 'round-13-layout'), isFalse);
      },
    );

    testWidgets('the Explore team row falls back to the same season logo', (
      WidgetTester tester,
    ) async {
      final _RecordingLoader loader = await pumpAt(
        tester,
        '/explore/teams',
        <int, SeasonMediaCatalog>{
          2026: SeasonMediaCatalog(
            season: 2026,
            catalogVersion: kCatalogDigestA,
            assets: <MediaAsset>[logoOf('m7-team-logo-2026', 'm7-team')],
            constructorLogos: const <SeasonConstructorLink>[
              SeasonConstructorLink(
                constructorId: 'm7-team',
                mediaId: 'm7-team-logo-2026',
              ),
            ],
          ),
        },
        constructors: FakeConstructorRepository(
          cards: (int season) => <SeasonTeamCard>[
            teamCard(
              season: season,
              constructorId: 'm7-team',
              stableName: 'M7 Team',
              order: 0,
            ),
          ],
        ),
      );
      expect(requested(loader, 'm7-team-logo-2026'), isTrue);
    });
  });
}

/// Records every cache key the shared loader is asked for.
class _RecordingLoader implements MediaImageLoader {
  _RecordingLoader(this._bytes);

  final File _bytes;
  final List<String> keys = <String>[];

  @override
  Future<File?> cached(MediaImageRequest request) async {
    keys.add(request.cacheKey);
    return null;
  }

  @override
  Future<MediaLoadOutcome> load(MediaImageRequest request) async {
    keys.add(request.cacheKey);
    return MediaLoaded(file: _bytes, fromCache: false);
  }
}
