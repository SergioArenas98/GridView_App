import '../../data/remote/remote_cancellation.dart';
import '../entities/season_media.dart';
import '../refresh_result.dart';

/// Domain-facing repository for the season media catalogs (ADR 0032).
///
/// Reads are pure local reads of the persisted catalog; widgets never trigger
/// a request. Refreshes are one request per season (`media:<year>`), never one
/// per entity.
abstract interface class SeasonMediaRepository {
  /// [season]'s stored catalog, empty when none is stored, re-emitted after
  /// every media commit.
  Stream<SeasonMediaCatalog> watchSeasonCatalog(int season);

  /// Every stored season's catalog, keyed by season, re-emitted after every
  /// media commit. Seasons never materialized are absent.
  Stream<Map<int, SeasonMediaCatalog>> watchAllSeasonCatalogs();

  /// The conditional refresh of `media:<year>`. A failure (network, 5xx,
  /// 404, contract-invalid payload, equal-version conflict) preserves the
  /// stored catalog and metadata.
  Future<RefreshResult> refreshSeasonMedia(
    int season, {
    bool bypassValidator = false,
    RemoteCancellation? cancellation,
  });

  /// The on-demand path for a season the automatic run does not cover (a
  /// historical season): refreshes only when `media:<year>` is missing or due
  /// under the ordinary rules, and otherwise does nothing. Returns null when
  /// no request was needed.
  Future<RefreshResult?> refreshSeasonMediaIfDue(
    int season, {
    RemoteCancellation? cancellation,
  });
}
