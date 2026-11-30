import 'dart:async';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/core/database/daos/media_dao.dart';
import 'package:gridview/core/database/daos/season_media_dao.dart';
import 'package:gridview/core/database/entity_validation.dart';
import 'package:gridview/core/database/gridview_database.dart';
import 'package:gridview/core/database/media_tables.dart';
import 'package:gridview/features/shared/domain/entities/enums.dart';
import 'package:gridview/features/shared/domain/entities/media.dart';
import 'package:gridview/features/shared/domain/entities/season_media.dart';

import '../support/season_media_fixtures.dart';

/// Counts SELECT statements, to prove catalog reads are batched (no N+1).
class _SelectCounter extends QueryInterceptor {
  int selects = 0;

  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) {
    selects++;
    return super.runSelect(executor, statement, args);
  }
}

void main() {
  late _SelectCounter counter;
  late GridViewDatabase db;
  late SeasonMediaDao dao;
  late MediaDao media;

  setUp(() {
    counter = _SelectCounter();
    db = GridViewDatabase.forTesting(
      NativeDatabase.memory().interceptWith(counter),
    );
    dao = db.seasonMediaDao;
    media = db.mediaDao;
  });
  tearDown(() => db.close());

  Future<MediaAssetRow?> assetRow(String id) => (db.select(
    db.mediaAssets,
  )..where((MediaAssets m) => m.id.equals(id))).getSingleOrNull();

  Future<List<MediaVariantRow>> variantsOf(String id) => (db.select(
    db.mediaAssetVariants,
  )..where((MediaAssetVariants v) => v.mediaId.equals(id))).get();

  group('replacement and reads', () {
    test('a populated catalog round-trips with strict lookups', () async {
      await dao.replaceSeasonCatalog(populatedCatalog(2026));

      final SeasonMediaCatalog c = (await dao.readSeasonCatalog(2026))!;
      expect(c.catalogVersion, kCatalogDigestA);
      expect(
        c
            .portraitFor(driverId: 'test-driver', constructorId: 'test-team-a')
            ?.id,
        'test-driver-team-a-2026-portrait',
      );
      expect(c.carFor('test-team-a')?.id, 'test-team-a-car-2026');
      expect(c.logoFor('test-team-a')?.id, 'test-team-a-logo');
      expect(
        c.layoutFor(round: 1, circuitId: 'test-circuit')?.id,
        'test-circuit-layout',
      );
      // Strict context: another team, round or circuit gets nothing.
      expect(
        c.portraitFor(driverId: 'test-driver', constructorId: 'test-team-b'),
        isNull,
      );
      expect(c.layoutFor(round: 2, circuitId: 'test-circuit'), isNull);
      expect(c.layoutFor(round: 1, circuitId: 'replaced-circuit'), isNull);
      expect(c.carFor('test-team-b'), isNull);
      // Variants survive.
      expect(c.carFor('test-team-a')!.variants.card!.width, 480);
    });

    test('a season never stored reads as null and has no marker', () async {
      expect(await dao.readSeasonCatalog(2026), isNull);
      expect(await dao.hasSeasonCatalog(2026), isFalse);
    });

    test('an explicit empty catalog keeps its marker and digest', () async {
      await dao.replaceSeasonCatalog(
        SeasonMediaCatalog(season: 2026, catalogVersion: kCatalogDigestEmpty),
      );
      expect(await dao.hasSeasonCatalog(2026), isTrue);
      final SeasonMediaCatalog c = (await dao.readSeasonCatalog(2026))!;
      expect(c.isEmpty, isTrue);
      expect(c.catalogVersion, kCatalogDigestEmpty);
    });

    test('a season with no curated catalog records a null version', () async {
      await dao.replaceSeasonCatalog(SeasonMediaCatalog(season: 2026));
      expect(await dao.hasSeasonCatalog(2026), isTrue);
      expect((await dao.readSeasonCatalog(2026))!.catalogVersion, isNull);
    });

    test('replacing a season withdraws dropped links and sweeps', () async {
      await dao.replaceSeasonCatalog(populatedCatalog(2026));
      await dao.replaceSeasonCatalog(
        SeasonMediaCatalog(season: 2026, catalogVersion: kCatalogDigestEmpty),
      );
      expect(await db.select(db.mediaAssets).get(), isEmpty);
      expect(await db.select(db.mediaAssetVariants).get(), isEmpty);
      expect(await db.select(db.seasonDriverPortraits).get(), isEmpty);
    });

    test('season isolation: one season never touches another', () async {
      await dao.replaceSeasonCatalog(populatedCatalog(2025));
      await dao.replaceSeasonCatalog(
        SeasonMediaCatalog(season: 2026, catalogVersion: kCatalogDigestEmpty),
      );
      final SeasonMediaCatalog c2025 = (await dao.readSeasonCatalog(2025))!;
      expect(c2025.carFor('test-team-a')?.id, 'test-team-a-car-2025');
      expect(c2025.driverPortraits, hasLength(1));
    });

    test('all stored seasons read in the same six selects', () async {
      await dao.replaceSeasonCatalog(populatedCatalog(2024));
      await dao.replaceSeasonCatalog(populatedCatalog(2025));
      await dao.replaceSeasonCatalog(SeasonMediaCatalog(season: 2026));
      counter.selects = 0;
      final Map<int, SeasonMediaCatalog> all = await dao
          .readAllSeasonCatalogs();
      expect(counter.selects, 6);
      expect(all.keys.toSet(), <int>{2024, 2025, 2026});
      expect(all[2024]!.carFor('test-team-a')?.id, 'test-team-a-car-2024');
      expect(all[2025]!.carFor('test-team-a')?.id, 'test-team-a-car-2025');
      expect(all[2024]!.assets, hasLength(4));
      expect(all[2026]!.isEmpty, isTrue);
      expect(all[2026]!.assets, isEmpty);
    });

    test('reads are batched: six selects whatever the size', () async {
      final List<MediaAsset> cars = <MediaAsset>[
        for (int i = 0; i < 20; i++) carOf('team-$i-car', 'team-$i'),
      ];
      await dao.replaceSeasonCatalog(
        SeasonMediaCatalog(
          season: 2026,
          catalogVersion: kCatalogDigestA,
          assets: cars,
          constructorCars: <SeasonConstructorLink>[
            for (int i = 0; i < 20; i++)
              SeasonConstructorLink(
                constructorId: 'team-$i',
                mediaId: 'team-$i-car',
              ),
          ],
        ),
      );
      counter.selects = 0;
      final SeasonMediaCatalog c = (await dao.readSeasonCatalog(2026))!;
      expect(c.constructorCars, hasLength(20));
      expect(counter.selects, 6);
    });
  });

  group('descriptor handling (ADR 0032 D2)', () {
    test('a higher version replaces the descriptor and all variants', () async {
      await dao.replaceSeasonCatalog(populatedCatalog(2026));
      await dao.replaceSeasonCatalog(
        populatedCatalog(
          2026,
          catalogVersion: kCatalogDigestB,
          layout: layoutOf(
            'test-circuit-layout',
            'test-circuit',
            version: 'v2',
          ),
        ),
      );
      expect((await assetRow('test-circuit-layout'))!.version, 'v2');
      final List<MediaVariantRow> v = await variantsOf('test-circuit-layout');
      expect(v, hasLength(2));
      expect(v.every((MediaVariantRow r) => r.url.contains('/v2/')), isTrue);
    });

    test('versions compare numerically (v10 > v9)', () async {
      await dao.replaceSeasonCatalog(
        populatedCatalog(
          2026,
          layout: layoutOf(
            'test-circuit-layout',
            'test-circuit',
            version: 'v9',
          ),
        ),
      );
      await dao.replaceSeasonCatalog(
        populatedCatalog(
          2026,
          layout: layoutOf(
            'test-circuit-layout',
            'test-circuit',
            version: 'v10',
          ),
        ),
      );
      expect((await assetRow('test-circuit-layout'))!.version, 'v10');
    });

    test('a stale lower-version catalog for another season cannot downgrade a '
        'shared asset, and still writes its own links', () async {
      await dao.replaceSeasonCatalog(
        populatedCatalog(
          2026,
          layout: layoutOf(
            'test-circuit-layout',
            'test-circuit',
            version: 'v2',
          ),
        ),
      );
      await dao.replaceSeasonCatalog(populatedCatalog(2025));
      expect((await assetRow('test-circuit-layout'))!.version, 'v2');
      expect(
        (await variantsOf('test-circuit-layout')).first.url,
        contains('/v2/'),
      );
      final SeasonMediaCatalog c2025 = (await dao.readSeasonCatalog(2025))!;
      expect(
        c2025.layoutFor(round: 1, circuitId: 'test-circuit')?.version,
        'v2',
      );
    });

    test('an equal identical descriptor is a no-op', () async {
      await dao.replaceSeasonCatalog(populatedCatalog(2026));
      await dao.replaceSeasonCatalog(populatedCatalog(2025));
      expect(await db.select(db.mediaAssets).get(), hasLength(6));
      expect((await assetRow('test-circuit-layout'))!.version, 'v1');
    });

    test(
      'an equal-version conflict rejects the whole catalog, applying nothing',
      () async {
        await dao.replaceSeasonCatalog(populatedCatalog(2026));
        final SeasonMediaCatalog conflicting = populatedCatalog(
          2026,
          catalogVersion: kCatalogDigestB,
          layout: catalogAsset(
            'test-circuit-layout',
            entityType: MediaEntityType.circuit,
            entityId: 'test-circuit',
            category: MediaCategory.circuitLayout,
            attribution: 'A different credit at the same version',
          ),
        );
        await expectLater(
          dao.replaceSeasonCatalog(conflicting),
          throwsA(isA<MediaVersionConflictException>()),
        );
        final SeasonMediaCatalog c = (await dao.readSeasonCatalog(2026))!;
        expect(c.catalogVersion, kCatalogDigestA);
        expect(
          (await assetRow('test-circuit-layout'))!.attribution,
          'GridView synthetic fixture',
        );
        expect(await db.select(db.seasonDriverPortraits).get(), hasLength(1));
      },
    );

    test(
      'a new version cannot change the subject: the whole catalog is refused',
      () async {
        await dao.replaceSeasonCatalog(populatedCatalog(2026));
        final SeasonMediaCatalog moved = populatedCatalog(
          2026,
          catalogVersion: kCatalogDigestB,
          layout: catalogAsset(
            'test-circuit-layout',
            entityType: MediaEntityType.circuit,
            entityId: 'another-circuit',
            category: MediaCategory.circuitLayout,
            version: 'v2',
          ),
        );
        await expectLater(
          dao.replaceSeasonCatalog(moved),
          throwsA(
            isA<MediaVersionConflictException>().having(
              (MediaVersionConflictException e) => e.subjectChanged,
              'subjectChanged',
              isTrue,
            ),
          ),
        );
        final MediaAssetRow row = (await assetRow('test-circuit-layout'))!;
        expect(row.version, 'v1');
        expect(row.entityId, 'test-circuit');
        expect(
          (await dao.readSeasonCatalog(2026))!.catalogVersion,
          kCatalogDigestA,
        );
      },
    );

    test(
      'an older descriptor of a different subject cannot borrow the stored id',
      () async {
        await dao.replaceSeasonCatalog(
          populatedCatalog(
            2026,
            layout: layoutOf(
              'test-circuit-layout',
              'test-circuit',
              version: 'v2',
            ),
          ),
        );
        // A 2025 catalog naming the id for another category at a lower
        // version would otherwise display the stored 2026 image in its slot.
        await expectLater(
          dao.replaceSeasonCatalog(
            populatedCatalog(
              2025,
              layout: catalogAsset(
                'test-circuit-layout',
                entityType: MediaEntityType.circuit,
                entityId: 'test-circuit',
                category: MediaCategory.hero,
              ),
            ),
          ),
          throwsA(isA<MediaVersionConflictException>()),
        );
        expect(await dao.readSeasonCatalog(2025), isNull);
      },
    );

    test(
      'a swept asset forgets its version (documented, not prevented)',
      () async {
        await dao.replaceSeasonCatalog(
          populatedCatalog(
            2026,
            layout: layoutOf(
              'test-circuit-layout',
              'test-circuit',
              version: 'v3',
            ),
          ),
        );
        await dao.replaceSeasonCatalog(SeasonMediaCatalog(season: 2026));
        expect(await assetRow('test-circuit-layout'), isNull);
        await dao.replaceSeasonCatalog(populatedCatalog(2025));
        expect((await assetRow('test-circuit-layout'))!.version, 'v1');
      },
    );

    test('a malformed version or id is refused before any write', () async {
      await dao.replaceSeasonCatalog(populatedCatalog(2026));
      await expectLater(
        dao.replaceSeasonCatalog(
          populatedCatalog(
            2026,
            layout: layoutOf(
              'test-circuit-layout',
              'test-circuit',
              version: '2',
            ),
          ),
        ),
        throwsA(isA<InvalidEntityException>()),
      );
      expect(
        (await dao.readSeasonCatalog(2026))!.grandPrixLayouts,
        hasLength(1),
      );
    });
  });

  group('shared references and the orphan sweep', () {
    test('a shared asset survives the withdrawal from one season', () async {
      await dao.replaceSeasonCatalog(populatedCatalog(2025));
      await dao.replaceSeasonCatalog(populatedCatalog(2026));
      await dao.replaceSeasonCatalog(SeasonMediaCatalog(season: 2026));
      expect(await assetRow('test-circuit-layout'), isNotNull);
      expect(await assetRow('test-team-a-logo'), isNotNull);
      expect(await assetRow('test-team-a-car-2026'), isNull);
    });

    test('RESTRICT refuses deleting an asset a season references', () async {
      await dao.replaceSeasonCatalog(populatedCatalog(2026));
      await expectLater(
        (db.delete(
          db.mediaAssets,
        )..where((MediaAssets m) => m.id.equals('test-team-a-logo'))).go(),
        throwsA(anything),
      );
      expect(await assetRow('test-team-a-logo'), isNotNull);
    });

    test('the sweep keeps assets any of the seven tables reference', () async {
      await db
          .into(db.drivers)
          .insert(DriversCompanion.insert(id: 'test-driver', fullName: 'T'));
      await media.replaceOwnerMedia(
        MediaEntityType.driver,
        'test-driver',
        <MediaAsset>[portraitOf('legacy-portrait', 'test-driver')],
      );
      await dao.replaceSeasonCatalog(populatedCatalog(2026));
      await dao.replaceSeasonCatalog(SeasonMediaCatalog(season: 2026));
      // The legacy-owned asset is referenced; the catalog's are gone.
      expect(
        (await db.select(db.mediaAssets).get()).map((MediaAssetRow r) => r.id),
        <String>['legacy-portrait'],
      );
    });

    test(
      'the legacy writer cannot delete or downgrade a catalog asset',
      () async {
        await db
            .into(db.drivers)
            .insert(DriversCompanion.insert(id: 'test-driver', fullName: 'T'));
        final MediaAsset v2 = portraitOf(
          'test-driver-team-a-2026-portrait',
          'test-driver',
          version: 'v2',
        );
        await dao.replaceSeasonCatalog(
          SeasonMediaCatalog(
            season: 2026,
            catalogVersion: kCatalogDigestA,
            assets: <MediaAsset>[v2],
            driverPortraits: <SeasonDriverPortraitLink>[
              SeasonDriverPortraitLink(
                driverId: 'test-driver',
                constructorId: 'test-team-a',
                mediaId: v2.id,
              ),
            ],
          ),
        );
        // A legacy write of the same id at a lower version: no downgrade.
        await media.replaceOwnerMedia(
          MediaEntityType.driver,
          'test-driver',
          <MediaAsset>[portraitOf(v2.id, 'test-driver')],
        );
        expect((await assetRow(v2.id))!.version, 'v2');
        // Clearing the legacy owner's media never deletes the catalog asset.
        await media.replaceOwnerMedia(
          MediaEntityType.driver,
          'test-driver',
          const <MediaAsset>[],
        );
        expect(await assetRow(v2.id), isNotNull);
        expect(
          (await dao.readSeasonCatalog(2026))!
              .portraitFor(
                driverId: 'test-driver',
                constructorId: 'test-team-a',
              )
              ?.version,
          'v2',
        );
      },
    );

    test(
      'the legacy writer cannot rebind a catalog asset to another subject',
      () async {
        for (final String id in <String>['test-driver', 'other-driver']) {
          await db
              .into(db.drivers)
              .insert(DriversCompanion.insert(id: id, fullName: id));
        }
        final MediaAsset v1 = portraitOf(
          'test-driver-team-a-2026-portrait',
          'test-driver',
        );
        await dao.replaceSeasonCatalog(
          SeasonMediaCatalog(
            season: 2026,
            catalogVersion: kCatalogDigestA,
            assets: <MediaAsset>[v1],
            driverPortraits: <SeasonDriverPortraitLink>[
              SeasonDriverPortraitLink(
                driverId: 'test-driver',
                constructorId: 'test-team-a',
                mediaId: v1.id,
              ),
            ],
          ),
        );
        // A legacy "ownership move" of the same id at a higher version would
        // otherwise rewrite the subject the season catalog still shows.
        await expectLater(
          media.replaceOwnerMedia(
            MediaEntityType.driver,
            'other-driver',
            <MediaAsset>[portraitOf(v1.id, 'other-driver', version: 'v2')],
          ),
          throwsA(
            isA<MediaVersionConflictException>().having(
              (MediaVersionConflictException e) => e.subjectChanged,
              'subjectChanged',
              isTrue,
            ),
          ),
        );
        final MediaAsset? shown = (await dao.readSeasonCatalog(
          2026,
        ))!.portraitFor(driverId: 'test-driver', constructorId: 'test-team-a');
        expect(shown?.entityId, 'test-driver');
        expect(shown?.version, 'v1');
        // The legacy owner gained nothing: the write rolled back in full.
        expect(
          await media.mediaForOwner(MediaEntityType.driver, 'other-driver'),
          isEmpty,
        );
      },
    );
  });

  group('reactive reads', () {
    /// Lets queued stream events run until [done] holds.
    Future<void> until(bool Function() done) async {
      for (int i = 0; i < 200 && !done(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      expect(done(), isTrue);
    }

    test('attribution drops a withdrawn credit on its own', () async {
      await dao.replaceSeasonCatalog(populatedCatalog(2026));
      final List<List<MediaAttribution>> seen = <List<MediaAttribution>>[];
      final StreamSubscription<List<MediaAttribution>> sub = media
          .watchAttributions()
          .listen(seen.add);
      await until(() => seen.isNotEmpty);
      expect(seen.first, isNotEmpty);
      await dao.replaceSeasonCatalog(SeasonMediaCatalog(season: 2026));
      await until(() => seen.last.isEmpty);
      await sub.cancel();
    });

    test('the season stream re-emits a correction', () async {
      await dao.replaceSeasonCatalog(populatedCatalog(2026));
      final List<SeasonMediaCatalog> seen = <SeasonMediaCatalog>[];
      final StreamSubscription<SeasonMediaCatalog> sub = dao
          .watchSeasonCatalog(2026)
          .listen(seen.add);
      String? layoutVersion() => seen.isEmpty
          ? null
          : seen.last.layoutFor(round: 1, circuitId: 'test-circuit')?.version;
      await until(() => layoutVersion() == 'v1');
      await dao.replaceSeasonCatalog(
        populatedCatalog(
          2026,
          layout: layoutOf(
            'test-circuit-layout',
            'test-circuit',
            version: 'v2',
          ),
        ),
      );
      await until(() => layoutVersion() == 'v2');
      await sub.cancel();
    });

    test('a commit racing the first read is never missed', () async {
      final List<SeasonMediaCatalog> seen = <SeasonMediaCatalog>[];
      final StreamSubscription<SeasonMediaCatalog> sub = dao
          .watchSeasonCatalog(2026)
          .listen(seen.add);
      // Commit immediately, before the initial read can have been delivered.
      await dao.replaceSeasonCatalog(populatedCatalog(2026));
      await until(
        () => seen.isNotEmpty && seen.last.carFor('test-team-a') != null,
      );
      await sub.cancel();
    });

    test('the all-seasons stream follows every season', () async {
      final List<Map<int, SeasonMediaCatalog>> seen =
          <Map<int, SeasonMediaCatalog>>[];
      final StreamSubscription<Map<int, SeasonMediaCatalog>> sub = dao
          .watchAllSeasonCatalogs()
          .listen(seen.add);
      await dao.replaceSeasonCatalog(populatedCatalog(2025));
      await dao.replaceSeasonCatalog(populatedCatalog(2026));
      await until(() => seen.isNotEmpty && seen.last.length == 2);
      await dao.replaceSeasonCatalog(SeasonMediaCatalog(season: 2025));
      await until(() => seen.last[2025]!.isEmpty);
      expect(seen.last[2026]!.carFor('test-team-a'), isNotNull);
      await sub.cancel();
    });

    test('an unmaterialized season streams an empty catalog', () async {
      final SeasonMediaCatalog first = await dao.watchSeasonCatalog(2024).first;
      expect(first.isEmpty, isTrue);
      expect(first.season, 2024);
    });
  });
}
