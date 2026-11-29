// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'season_media_dao.dart';

// ignore_for_file: type=lint
mixin _$SeasonMediaDaoMixin on DatabaseAccessor<GridViewDatabase> {
  $MediaAssetsTable get mediaAssets => attachedDatabase.mediaAssets;
  $MediaAssetVariantsTable get mediaAssetVariants =>
      attachedDatabase.mediaAssetVariants;
  $SeasonDriverPortraitsTable get seasonDriverPortraits =>
      attachedDatabase.seasonDriverPortraits;
  $SeasonConstructorMediaTable get seasonConstructorMedia =>
      attachedDatabase.seasonConstructorMedia;
  $SeasonGrandPrixLayoutsTable get seasonGrandPrixLayouts =>
      attachedDatabase.seasonGrandPrixLayouts;
  $SeasonMediaCatalogsTable get seasonMediaCatalogs =>
      attachedDatabase.seasonMediaCatalogs;
  SeasonMediaDaoManager get managers => SeasonMediaDaoManager(this);
}

class SeasonMediaDaoManager {
  final _$SeasonMediaDaoMixin _db;
  SeasonMediaDaoManager(this._db);
  $$MediaAssetsTableTableManager get mediaAssets =>
      $$MediaAssetsTableTableManager(_db.attachedDatabase, _db.mediaAssets);
  $$MediaAssetVariantsTableTableManager get mediaAssetVariants =>
      $$MediaAssetVariantsTableTableManager(
        _db.attachedDatabase,
        _db.mediaAssetVariants,
      );
  $$SeasonDriverPortraitsTableTableManager get seasonDriverPortraits =>
      $$SeasonDriverPortraitsTableTableManager(
        _db.attachedDatabase,
        _db.seasonDriverPortraits,
      );
  $$SeasonConstructorMediaTableTableManager get seasonConstructorMedia =>
      $$SeasonConstructorMediaTableTableManager(
        _db.attachedDatabase,
        _db.seasonConstructorMedia,
      );
  $$SeasonGrandPrixLayoutsTableTableManager get seasonGrandPrixLayouts =>
      $$SeasonGrandPrixLayoutsTableTableManager(
        _db.attachedDatabase,
        _db.seasonGrandPrixLayouts,
      );
  $$SeasonMediaCatalogsTableTableManager get seasonMediaCatalogs =>
      $$SeasonMediaCatalogsTableTableManager(
        _db.attachedDatabase,
        _db.seasonMediaCatalogs,
      );
}
