// Drift column `.check()` constraints reference the column getter in their own
// definition (the documented drift DSL pattern); drift analyses the AST and
// never executes the getter, so the recursive-getter lint is a false positive.
// ignore_for_file: recursive_getters
import 'package:drift/drift.dart';

import 'media_tables.dart';

// Season media catalog tables (added in schema v3, ADR 0032 D7).
//
// A season's catalog owns its link rows and its marker row only. It owns no
// asset: `media_assets` rows are shared by every season and every legacy owner,
// and are removed only by the orphan sweep once nothing references them. Each
// link's `mediaId` therefore references `media_assets` with `ON DELETE
// RESTRICT`, so SQLite itself refuses to delete an asset a season still uses.
//
// There are deliberately no foreign keys to sporting rows: season entries are
// replaced wholesale, and a cascade would silently drop links. Sporting ids are
// validated slugs instead, and a link whose subject is absent locally is simply
// inert (exact-key matching, ADR 0032 D1).

/// The portrait shown for a driver while driving for one constructor in one
/// season. A mid-season transfer yields two rows.
@DataClassName('SeasonDriverPortraitRow')
@TableIndex(name: 'idx_season_driver_portraits_media', columns: {#mediaId})
class SeasonDriverPortraits extends Table {
  IntColumn get season => integer().check(season.isBetweenValues(1950, 2100))();
  TextColumn get driverId => text()();
  TextColumn get constructorId => text()();
  TextColumn get mediaId =>
      text().references(MediaAssets, #id, onDelete: KeyAction.restrict)();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{
    season,
    driverId,
    constructorId,
  };
}

/// A constructor's car or logo for one season. `kind` is `car` or `logo`.
@DataClassName('SeasonConstructorMediaRow')
@TableIndex(name: 'idx_season_constructor_media_media', columns: {#mediaId})
class SeasonConstructorMedia extends Table {
  IntColumn get season => integer().check(season.isBetweenValues(1950, 2100))();
  TextColumn get constructorId => text()();
  TextColumn get kind => text().check(kind.isIn(<String>['car', 'logo']))();
  TextColumn get mediaId =>
      text().references(MediaAssets, #id, onDelete: KeyAction.restrict)();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{
    season,
    constructorId,
    kind,
  };
}

/// The circuit layout for one round of one season. `circuitId` is asserted: a
/// slot shows the layout only when it equals the round's circuit locally.
@DataClassName('SeasonGrandPrixLayoutRow')
@TableIndex(name: 'idx_season_grand_prix_layouts_media', columns: {#mediaId})
class SeasonGrandPrixLayouts extends Table {
  IntColumn get season => integer().check(season.isBetweenValues(1950, 2100))();
  IntColumn get round => integer().check(round.isBetweenValues(1, 30))();
  TextColumn get circuitId => text()();
  TextColumn get mediaId =>
      text().references(MediaAssets, #id, onDelete: KeyAction.restrict)();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{season, round};
}

/// The marker that a season's catalog was materialized, possibly empty. It is
/// the ADR 0012 "local representation" of `media:<year>`, so an explicitly
/// empty catalog is distinguishable from one never stored. `catalogVersion` is
/// null for a season with no curated catalog (state 2 in ADR 0032 D3).
@DataClassName('SeasonMediaCatalogRow')
class SeasonMediaCatalogs extends Table {
  IntColumn get season => integer().check(season.isBetweenValues(1950, 2100))();
  TextColumn get catalogVersion => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{season};
}
