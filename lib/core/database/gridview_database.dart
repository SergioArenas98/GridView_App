import 'package:drift/drift.dart';

import 'competitor_tables.dart';
import 'connection/open_connection.dart';
import 'daos/calendar_dao.dart';
import 'daos/competitor_dao.dart';
import 'daos/home_dashboard_dao.dart';
import 'daos/media_dao.dart';
import 'daos/results_dao.dart';
import 'daos/season_dao.dart';
import 'daos/season_media_dao.dart';
import 'daos/standings_dao.dart';
import 'daos/sync_metadata_dao.dart';
import 'daos/vertical_slice_dao.dart';
import 'media_tables.dart';
import 'result_tables.dart';
import 'season_media_tables.dart';
import 'standing_tables.dart';
import 'sync_tables.dart';
import 'tables.dart';

part 'gridview_database.g.dart';

/// The reconstructed local database.
///
/// **Schema version 3.** Instants are stored as ISO-8601 UTC text
/// (`storeDateTimeAsText`) so a `DateTime` column always round-trips in UTC.
/// Foreign keys are enabled for every connection in [beforeOpen], so all
/// cascades and references are enforced at runtime and under test.
///
/// Schema history:
/// - **v1** — the Phase 4 calendar spine: `seasons`, `circuits` (base columns),
///   `grand_prix`, `sessions`, `snapshots`.
/// - **v2** — the complete v1 domain persistence model. `circuits` gains its
///   physical/geographic columns (added non-destructively); new tables add
///   drivers, constructors, season entries + line-up, driver/constructor
///   standings, race results + entries, media assets + variants + the four
///   FK-backed media ownership associations, and resource sync metadata. The
///   1 -> 2 migration is purely additive: every existing v1 row is preserved.
/// - **v3** — the season media catalog (ADR 0032 D7): three contextual link
///   tables (`season_driver_portraits`, `season_constructor_media`,
///   `season_grand_prix_layouts`) whose `mediaId` references `media_assets`
///   with `ON DELETE RESTRICT`, and the `season_media_catalogs` marker. The
///   2 -> 3 migration only creates them: no existing row is touched.
@DriftDatabase(
  tables: <Type>[
    // v1 calendar spine.
    Seasons,
    Circuits,
    GrandPrixEvents,
    Sessions,
    Snapshots,
    // v2 competitors and participation.
    Drivers,
    Constructors,
    DriverSeasonEntries,
    ConstructorSeasonEntries,
    // v2 standings.
    DriverStandings,
    ConstructorStandings,
    // v2 results.
    RaceResults,
    RaceResultEntries,
    // v2 media.
    MediaAssets,
    MediaAssetVariants,
    DriverMedia,
    ConstructorMedia,
    CircuitMedia,
    GrandPrixMedia,
    // v2 synchronization metadata (provisioned for Phase 6B).
    ResourceSyncMetadata,
    // v3 season media catalog.
    SeasonDriverPortraits,
    SeasonConstructorMedia,
    SeasonGrandPrixLayouts,
    SeasonMediaCatalogs,
  ],
  daos: <Type>[
    VerticalSliceDao,
    HomeDashboardDao,
    MediaDao,
    StandingsDao,
    ResultsDao,
    CompetitorDao,
    CalendarDao,
    SeasonDao,
    SyncMetadataDao,
    SeasonMediaDao,
  ],
)
class GridViewDatabase extends _$GridViewDatabase {
  /// Opens the standard on-disk database, or an injected [connection].
  ///
  /// The connection is injectable so the composition root can supply a traced
  /// open without this class knowing anything about observability.
  GridViewDatabase({QueryExecutor? connection})
    : super(connection ?? openAppConnection());

  /// Test/alternate connection constructor (in-memory or temporary on-disk).
  GridViewDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 4;

  @override
  DriftDatabaseOptions get options =>
      const DriftDatabaseOptions(storeDateTimeAsText: true);

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      // A fresh install is created directly at the current schema.
      await m.createAll();
    },
    onUpgrade: (Migrator m, int from, int to) async {
      // Foreign keys are OFF during migrations (they are only turned ON in
      // beforeOpen, which runs afterwards), so additive DDL is safe here.
      if (from < 2) {
        await _upgradeToV2(m);
      }
      if (from < 3) {
        await _upgradeToV3(m);
      }
      if (from < 4) {
        await m.addColumn(
          grandPrixEvents,
          grandPrixEvents.summaryRaceStartTimeUtc,
        );
        // A v1 database has no sync metadata. The v2 creation step above
        // already created it with the current columns and no saved validators.
        if (from >= 2) {
          await m.addColumn(
            resourceSyncMetadata,
            resourceSyncMetadata.needsRematerialization,
          );
          // An older app may have validated a calendar it could not fully
          // persist. Retain the cached data and provenance pending a body read.
          await customStatement(
            'UPDATE resource_sync_metadata SET needs_rematerialization = 1 '
            "WHERE resource_key LIKE 'calendar:%' AND last_success_at IS NOT NULL",
          );
        }
      }
    },
    beforeOpen: (OpeningDetails details) async {
      // SQLite defaults foreign keys off; enable them on every open.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// Non-destructive 1 -> 2 migration.
  ///
  /// Adds the new nullable `circuits` columns and creates every v2 table. It
  /// never touches, rewrites or drops an existing v1 row: the Phase 4 calendar
  /// spine survives the upgrade intact.
  Future<void> _upgradeToV2(Migrator m) async {
    // Extend circuits with the full physical/geographic identity (all nullable).
    await m.addColumn(circuits, circuits.latitude);
    await m.addColumn(circuits, circuits.longitude);
    await m.addColumn(circuits, circuits.lengthMeters);
    await m.addColumn(circuits, circuits.cornerCount);
    await m.addColumn(circuits, circuits.direction);
    await m.addColumn(circuits, circuits.firstGrandPrixYear);
    await m.addColumn(circuits, circuits.lapRecordDriverId);
    await m.addColumn(circuits, circuits.lapRecordTimeMillis);
    await m.addColumn(circuits, circuits.lapRecordYear);

    // Create the new v2 tables (empty; parents before children for clarity).
    await m.createTable(drivers);
    await m.createTable(constructors);
    await m.createTable(driverSeasonEntries);
    await m.createTable(constructorSeasonEntries);
    await m.createTable(driverStandings);
    await m.createTable(constructorStandings);
    await m.createTable(raceResults);
    await m.createTable(raceResultEntries);
    await m.createTable(mediaAssets);
    await m.createTable(mediaAssetVariants);
    await m.createTable(driverMedia);
    await m.createTable(constructorMedia);
    await m.createTable(circuitMedia);
    await m.createTable(grandPrixMedia);
    await m.createTable(resourceSyncMetadata);

    // Create every v2 index. v1 defined no standalone indexes, so this creates
    // the new ones (on both the v1 spine tables and the new tables). Indexes of
    // later versions are excluded: their tables do not exist yet, and their own
    // upgrade step creates them.
    for (final DatabaseSchemaEntity entity in allSchemaEntities) {
      if (entity is Index && !_v3Indexes.contains(entity.entityName)) {
        await m.create(entity);
      }
    }
  }

  /// The indexes schema v3 adds; created by [_upgradeToV3] only.
  static const Set<String> _v3Indexes = <String>{
    'idx_season_driver_portraits_media',
    'idx_season_constructor_media_media',
    'idx_season_grand_prix_layouts_media',
  };

  /// Non-destructive 2 -> 3 migration (ADR 0032 D7).
  ///
  /// Creates the season media catalog tables and their indexes. There is no
  /// data migration: no existing row of any table is read, rewritten or
  /// dropped, so user preferences, sporting data, sync metadata and any legacy
  /// media rows survive unchanged.
  Future<void> _upgradeToV3(Migrator m) async {
    await m.createTable(seasonDriverPortraits);
    await m.createTable(seasonConstructorMedia);
    await m.createTable(seasonGrandPrixLayouts);
    await m.createTable(seasonMediaCatalogs);
    for (final DatabaseSchemaEntity entity in allSchemaEntities) {
      if (entity is Index && _v3Indexes.contains(entity.entityName)) {
        await m.create(entity);
      }
    }
  }
}
