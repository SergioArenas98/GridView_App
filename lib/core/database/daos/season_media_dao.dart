import 'dart:async';

import 'package:drift/drift.dart';

import '../../../features/shared/domain/entities/media.dart';
import '../../../features/shared/domain/entities/season_media.dart';
import '../entity_validation.dart';
import '../gridview_database.dart';
import '../media_tables.dart';
import '../season_media_tables.dart';
import 'media_dao.dart';

part 'season_media_dao.g.dart';

/// Local data source for the season media catalogs (ADR 0032 D7).
///
/// A season's catalog owns its link rows and its marker only. Asset
/// descriptors are shared, written through [MediaDao.upsertAssetsMonotonic] and
/// removed only by [MediaDao.sweepOrphanAssets]. Nothing Drift-shaped escapes:
/// writes take and reads return a domain [SeasonMediaCatalog].
@DriftAccessor(
  tables: <Type>[
    MediaAssets,
    MediaAssetVariants,
    SeasonDriverPortraits,
    SeasonConstructorMedia,
    SeasonGrandPrixLayouts,
    SeasonMediaCatalogs,
  ],
)
class SeasonMediaDao extends DatabaseAccessor<GridViewDatabase>
    with _$SeasonMediaDaoMixin {
  SeasonMediaDao(super.db);

  static const String _car = 'car';
  static const String _logo = 'logo';

  MediaDao get _media => attachedDatabase.mediaDao;

  // ---------------------------------------------------------------------------
  // Writes
  // ---------------------------------------------------------------------------

  /// Replaces [catalog]'s season, transactionally:
  ///
  /// 1. upsert the catalog's assets under the version-monotonic rule (an
  ///    equal-version conflict, or an id whose stored descriptor names a
  ///    different subject, throws [MediaVersionConflictException]);
  /// 2. delete the season's link rows;
  /// 3. insert the new ones and upsert the marker;
  /// 4. run the orphan sweep.
  ///
  /// Any failure rolls back to the previous catalog. Other seasons' links are
  /// never touched; a shared descriptor may advance, which is valid for every
  /// season that references it (ADR 0032 D2). Throws [InvalidEntityException]
  /// for a scalar violation and before anything is written.
  Future<void> replaceSeasonCatalog(SeasonMediaCatalog catalog) async {
    _validate(catalog);
    final int season = catalog.season;
    await transaction(() async {
      await _media.upsertAssetsMonotonic(catalog.assets, bindSubject: true);

      await (delete(
        seasonDriverPortraits,
      )..where((SeasonDriverPortraits t) => t.season.equals(season))).go();
      await (delete(
        seasonConstructorMedia,
      )..where((SeasonConstructorMedia t) => t.season.equals(season))).go();
      await (delete(
        seasonGrandPrixLayouts,
      )..where((SeasonGrandPrixLayouts t) => t.season.equals(season))).go();

      await batch((Batch b) {
        b.insertAll(seasonDriverPortraits, <SeasonDriverPortraitsCompanion>[
          for (final SeasonDriverPortraitLink l in catalog.driverPortraits)
            SeasonDriverPortraitsCompanion.insert(
              season: season,
              driverId: l.driverId,
              constructorId: l.constructorId,
              mediaId: l.mediaId,
            ),
        ]);
        b.insertAll(seasonConstructorMedia, <SeasonConstructorMediaCompanion>[
          for (final SeasonConstructorLink l in catalog.constructorCars)
            _constructorLink(season, l, _car),
          for (final SeasonConstructorLink l in catalog.constructorLogos)
            _constructorLink(season, l, _logo),
        ]);
        b.insertAll(seasonGrandPrixLayouts, <SeasonGrandPrixLayoutsCompanion>[
          for (final SeasonGrandPrixLayoutLink l in catalog.grandPrixLayouts)
            SeasonGrandPrixLayoutsCompanion.insert(
              season: season,
              round: l.round,
              circuitId: l.circuitId,
              mediaId: l.mediaId,
            ),
        ]);
        b.insert(
          seasonMediaCatalogs,
          SeasonMediaCatalogsCompanion.insert(
            season: Value<int>(season),
            catalogVersion: Value<String?>(catalog.catalogVersion),
          ),
          mode: InsertMode.insertOrReplace,
        );
      });

      await _media.sweepOrphanAssets();
    });
  }

  SeasonConstructorMediaCompanion _constructorLink(
    int season,
    SeasonConstructorLink link,
    String kind,
  ) => SeasonConstructorMediaCompanion.insert(
    season: season,
    constructorId: link.constructorId,
    kind: kind,
    mediaId: link.mediaId,
  );

  void _validate(SeasonMediaCatalog catalog) {
    validateSeason(catalog.season);
    for (final MediaAsset a in catalog.assets) {
      validateSlug(a.id, field: 'media id');
      mediaVersionNumber(a.version);
    }
    for (final SeasonDriverPortraitLink l in catalog.driverPortraits) {
      validateSlug(l.driverId, field: 'portrait driver id');
      validateSlug(l.constructorId, field: 'portrait constructor id');
    }
    for (final SeasonConstructorLink l in <SeasonConstructorLink>[
      ...catalog.constructorCars,
      ...catalog.constructorLogos,
    ]) {
      validateSlug(l.constructorId, field: 'constructor media id');
    }
    for (final SeasonGrandPrixLayoutLink l in catalog.grandPrixLayouts) {
      validateRound(l.round);
      validateSlug(l.circuitId, field: 'layout circuit id');
    }
  }

  // ---------------------------------------------------------------------------
  // Reads
  // ---------------------------------------------------------------------------

  /// Whether [season]'s catalog was ever materialized (possibly empty): the
  /// ADR 0012 local representation of `media:<year>`.
  Future<bool> hasSeasonCatalog(int season) async {
    final SeasonMediaCatalogRow? row =
        await (select(seasonMediaCatalogs)
              ..where((SeasonMediaCatalogs t) => t.season.equals(season)))
            .getSingleOrNull();
    return row != null;
  }

  /// [season]'s stored catalog, or null when none was ever materialized.
  ///
  /// Batched: the marker, three link queries, one asset query and one variant
  /// query, whatever the catalog size. A pure local read.
  Future<SeasonMediaCatalog?> readSeasonCatalog(int season) async =>
      (await _readCatalogs(season: season))[season];

  /// Every stored season's catalog, keyed by season: the same six batched
  /// queries as [readSeasonCatalog], whatever the number of seasons. Only
  /// seasons whose catalog was materialized appear.
  Future<Map<int, SeasonMediaCatalog>> readAllSeasonCatalogs() =>
      _readCatalogs();

  Future<Map<int, SeasonMediaCatalog>> _readCatalogs({int? season}) async {
    final SimpleSelectStatement<
      $SeasonMediaCatalogsTable,
      SeasonMediaCatalogRow
    >
    markerQuery = select(seasonMediaCatalogs);
    if (season != null) {
      markerQuery.where((SeasonMediaCatalogs t) => t.season.equals(season));
    }
    final List<SeasonMediaCatalogRow> markers = await markerQuery.get();
    if (markers.isEmpty) return const <int, SeasonMediaCatalog>{};

    final SimpleSelectStatement<
      $SeasonDriverPortraitsTable,
      SeasonDriverPortraitRow
    >
    portraitQuery = select(seasonDriverPortraits);
    final SimpleSelectStatement<
      $SeasonConstructorMediaTable,
      SeasonConstructorMediaRow
    >
    constructorQuery = select(seasonConstructorMedia);
    final SimpleSelectStatement<
      $SeasonGrandPrixLayoutsTable,
      SeasonGrandPrixLayoutRow
    >
    layoutQuery = select(seasonGrandPrixLayouts);
    if (season != null) {
      portraitQuery.where((SeasonDriverPortraits t) => t.season.equals(season));
      constructorQuery.where(
        (SeasonConstructorMedia t) => t.season.equals(season),
      );
      layoutQuery.where((SeasonGrandPrixLayouts t) => t.season.equals(season));
    }
    final List<SeasonDriverPortraitRow> portraits = await portraitQuery.get();
    final List<SeasonConstructorMediaRow> constructorRows =
        await constructorQuery.get();
    final List<SeasonGrandPrixLayoutRow> layouts = await layoutQuery.get();

    final Map<String, MediaAsset> assets = await _media.readAssetsById(<String>{
      for (final SeasonDriverPortraitRow r in portraits) r.mediaId,
      for (final SeasonConstructorMediaRow r in constructorRows) r.mediaId,
      for (final SeasonGrandPrixLayoutRow r in layouts) r.mediaId,
    });

    SeasonConstructorLink link(SeasonConstructorMediaRow r) =>
        SeasonConstructorLink(
          constructorId: r.constructorId,
          mediaId: r.mediaId,
        );

    SeasonMediaCatalog build(SeasonMediaCatalogRow marker) {
      final int year = marker.season;
      final List<SeasonDriverPortraitLink> seasonPortraits =
          <SeasonDriverPortraitLink>[
            for (final SeasonDriverPortraitRow r in portraits)
              if (r.season == year)
                SeasonDriverPortraitLink(
                  driverId: r.driverId,
                  constructorId: r.constructorId,
                  mediaId: r.mediaId,
                ),
          ];
      final List<SeasonConstructorMediaRow> seasonConstructors =
          <SeasonConstructorMediaRow>[
            for (final SeasonConstructorMediaRow r in constructorRows)
              if (r.season == year) r,
          ];
      final List<SeasonGrandPrixLayoutLink> seasonLayouts =
          <SeasonGrandPrixLayoutLink>[
            for (final SeasonGrandPrixLayoutRow r in layouts)
              if (r.season == year)
                SeasonGrandPrixLayoutLink(
                  round: r.round,
                  circuitId: r.circuitId,
                  mediaId: r.mediaId,
                ),
          ];
      final Set<String> used = <String>{
        for (final SeasonDriverPortraitLink l in seasonPortraits) l.mediaId,
        for (final SeasonConstructorMediaRow r in seasonConstructors) r.mediaId,
        for (final SeasonGrandPrixLayoutLink l in seasonLayouts) l.mediaId,
      };
      return SeasonMediaCatalog(
        season: year,
        catalogVersion: marker.catalogVersion,
        assets: <MediaAsset>[
          for (final String id in used)
            if (assets[id] case final MediaAsset a) a,
        ],
        driverPortraits: seasonPortraits,
        constructorCars: <SeasonConstructorLink>[
          for (final SeasonConstructorMediaRow r in seasonConstructors)
            if (r.kind == _car) link(r),
        ],
        constructorLogos: <SeasonConstructorLink>[
          for (final SeasonConstructorMediaRow r in seasonConstructors)
            if (r.kind == _logo) link(r),
        ],
        grandPrixLayouts: seasonLayouts,
      );
    }

    return <int, SeasonMediaCatalog>{
      for (final SeasonMediaCatalogRow m in markers) m.season: build(m),
    };
  }

  /// The tables whose commits can change what a catalog read returns.
  List<ResultSetImplementation<dynamic, dynamic>> get _catalogTables =>
      <ResultSetImplementation<dynamic, dynamic>>[
        mediaAssets,
        mediaAssetVariants,
        seasonDriverPortraits,
        seasonConstructorMedia,
        seasonGrandPrixLayouts,
        seasonMediaCatalogs,
      ];

  /// Streaming form of [readSeasonCatalog]: emits the stored catalog (empty
  /// when none is stored) and re-emits after any media commit, so a visible
  /// slot picks up a correction or withdrawal without asking for anything.
  Stream<SeasonMediaCatalog> watchSeasonCatalog(int season) => _watch(
    () async =>
        await readSeasonCatalog(season) ?? SeasonMediaCatalog.empty(season),
  );

  /// Streaming form of [readAllSeasonCatalogs], re-emitted after any media
  /// commit. The production media slots read this one stream.
  Stream<Map<int, SeasonMediaCatalog>> watchAllSeasonCatalogs() =>
      _watch(readAllSeasonCatalogs);

  /// Re-reads with [read] once on listen and after every catalog commit.
  ///
  /// The table-update subscription is taken **before** the initial read, so a
  /// commit landing between the two is never missed, and every read runs in
  /// order through one pipeline, so an older result never follows a newer
  /// one. A failed read is reported as an error event and the stream keeps
  /// listening.
  Stream<T> _watch<T>(Future<T> Function() read) =>
      Stream<T>.multi((MultiStreamController<T> out) {
        final StreamController<void> triggers = StreamController<void>();
        final StreamSubscription<Set<TableUpdate>> updates = attachedDatabase
            .tableUpdates(TableUpdateQuery.onAllTables(_catalogTables))
            .listen((_) => triggers.add(null));
        triggers.add(null);
        final StreamSubscription<T> reads = triggers.stream
            .asyncMap((_) => read())
            .listen(out.add, onError: out.addError);
        out.onCancel = () async {
          await updates.cancel();
          await reads.cancel();
          await triggers.close();
        };
      });
}
