// ignore_for_file: prefer_initializing_formals
import '../../../../core/api/dto/season_media_dto.dart';
import '../../../../core/api/errors/api_failure.dart';
import '../../../../core/database/daos/season_media_dao.dart';
import '../../../sync/domain/resource_due_rule.dart';
import '../../domain/entities/resource_key.dart';
import '../../domain/entities/season_media.dart';
import '../../domain/refresh_result.dart';
import '../../domain/repositories/season_media_repository.dart';
import '../mappers/season_media_mapper.dart';
import '../remote/remote_cancellation.dart';
import '../remote/remote_result.dart';
import '../remote/season_media_contract.dart';
import '../sync/resource_snapshot.dart';
import 'synced_repository.dart';

/// Synchronizes `media:<year>` (ADR 0032 D3) through the shared conditional
/// pipeline: ETag, `304`, ADR 0012 recovery, the snapshot conflict rule and
/// per-key deduplication all come from [SyncedRepository] and `ResourceSync`.
///
/// The five catalog states:
///
/// - `404` (a release with no `media` document) and every transport failure
///   are ordinary failures: the stored catalog and metadata stay as they are;
/// - a `200` with `catalogVersion: null` or an explicit empty catalog replaces
///   the season with empty and records the marker;
/// - a populated `200` replaces the season's links transactionally;
/// - a contract-invalid `200` (wrong season, unknown asset, bad version...) is
///   refused before the database is touched, and an equal-version descriptor
///   conflict rolls the whole transaction back
///   (`SyncFailureCategory.mediaVersionConflict`).
///
/// The marker row is the local representation, so a `304` without one is
/// recovered by one unconditional refetch.
class SeasonMediaRepositoryImpl extends SyncedRepository
    implements SeasonMediaRepository {
  SeasonMediaRepositoryImpl({
    required super.remote,
    required super.sync,
    required super.coordinator,
    required super.now,
    required SeasonMediaDao local,
  }) : _local = local;

  final SeasonMediaDao _local;

  @override
  Stream<SeasonMediaCatalog> watchSeasonCatalog(int season) =>
      _local.watchSeasonCatalog(season);

  @override
  Stream<Map<int, SeasonMediaCatalog>> watchAllSeasonCatalogs() =>
      _local.watchAllSeasonCatalogs();

  @override
  Future<RefreshResult> refreshSeasonMedia(
    int season, {
    bool bypassValidator = false,
    RemoteCancellation? cancellation,
  }) {
    return refreshResource<SeasonMediaCatalogDto>(
      key: ResourceKey.seasonMedia(season),
      scope: ResourceScope(season: season),
      fetch: ({String? etag, RemoteCancellation? cancellation}) =>
          _fetchChecked(season, etag: etag, cancellation: cancellation),
      metaOf: (RemoteModified<SeasonMediaCatalogDto> m) =>
          RemoteSnapshotMeta.fromMeta(m.meta, etag: m.etag),
      writeDomain: (RemoteModified<SeasonMediaCatalogDto> m) =>
          _local.replaceSeasonCatalog(seasonMediaCatalogFromDto(m.data)),
      hasLocalRepresentation: entityRepresentation(
        () => _local.hasSeasonCatalog(season),
      ),
      bypassValidator: bypassValidator,
      cancellation: cancellation,
    );
  }

  @override
  Future<RefreshResult?> refreshSeasonMediaIfDue(
    int season, {
    RemoteCancellation? cancellation,
  }) async {
    final bool due = isResourceDue(
      await sync.read(ResourceKey.seasonMedia(season)),
      now().toUtc(),
    );
    if (!due) return null;
    return refreshSeasonMedia(season, cancellation: cancellation);
  }

  /// The remote read plus the catalog's semantic contract check. A `200`
  /// with any problem becomes an invalid-response failure, so it can never be
  /// partly applied and the stored catalog survives.
  Future<RemoteResult<SeasonMediaCatalogDto>> _fetchChecked(
    int season, {
    String? etag,
    RemoteCancellation? cancellation,
  }) async {
    final RemoteResult<SeasonMediaCatalogDto> result = await remote
        .fetchSeasonMedia(
          season: season,
          etag: etag,
          cancellation: cancellation,
        );
    if (result is RemoteModified<SeasonMediaCatalogDto> &&
        seasonMediaCatalogProblems(result.data, season: season).isNotEmpty) {
      return RemoteFailure<SeasonMediaCatalogDto>(
        ApiFailure(
          kind: ApiFailureKind.invalidResponse,
          requestId: result.requestId,
        ),
      );
    }
    return result;
  }
}
