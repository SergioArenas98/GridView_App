import 'dart:async';

import 'package:gridview/features/shared/data/remote/remote_cancellation.dart';
import 'package:gridview/features/shared/domain/entities/season_media.dart';
import 'package:gridview/features/shared/domain/refresh_result.dart';
import 'package:gridview/features/shared/domain/repositories/season_media_repository.dart';

/// An in-memory [SeasonMediaRepository] for widget tests: no database, no
/// network. [emit] replaces the stored catalogs and re-emits them, as a media
/// commit would; [onDemandSeasons] records every historical on-demand check.
class FakeSeasonMediaRepository implements SeasonMediaRepository {
  FakeSeasonMediaRepository([
    Map<int, SeasonMediaCatalog> catalogs = const <int, SeasonMediaCatalog>{},
  ]) : _catalogs = catalogs;

  Map<int, SeasonMediaCatalog> _catalogs;
  final StreamController<Map<int, SeasonMediaCatalog>> _updates =
      StreamController<Map<int, SeasonMediaCatalog>>.broadcast();

  final List<int> onDemandSeasons = <int>[];

  void emit(Map<int, SeasonMediaCatalog> catalogs) {
    _catalogs = catalogs;
    _updates.add(catalogs);
  }

  @override
  Stream<Map<int, SeasonMediaCatalog>> watchAllSeasonCatalogs() async* {
    yield _catalogs;
    yield* _updates.stream;
  }

  @override
  Stream<SeasonMediaCatalog> watchSeasonCatalog(int season) =>
      watchAllSeasonCatalogs().map(
        (Map<int, SeasonMediaCatalog> all) =>
            all[season] ?? SeasonMediaCatalog.empty(season),
      );

  @override
  Future<RefreshResult> refreshSeasonMedia(
    int season, {
    bool bypassValidator = false,
    RemoteCancellation? cancellation,
  }) async => const RefreshSuccess();

  @override
  Future<RefreshResult?> refreshSeasonMediaIfDue(
    int season, {
    RemoteCancellation? cancellation,
  }) async {
    onDemandSeasons.add(season);
    return null;
  }
}
