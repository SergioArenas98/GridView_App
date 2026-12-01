import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/entities/season_media.dart';
import '../domain/refresh_result.dart';
import 'providers.dart';

/// Every stored season media catalog, keyed by season (ADR 0032 D7/D8).
///
/// The single production read behind every redesigned media slot: one
/// batched local read, re-emitted after every media commit, so a correction
/// or withdrawal reaches visible slots on its own. It never triggers a
/// request.
final StreamProvider<Map<int, SeasonMediaCatalog>> seasonMediaCatalogsProvider =
    StreamProvider<Map<int, SeasonMediaCatalog>>(
      (Ref ref) =>
          ref.watch(seasonMediaRepositoryProvider).watchAllSeasonCatalogs(),
    );

/// The on-demand refresh of a **historical** season's catalog (ADR 0032 D3).
///
/// The first slot showing [season] starts it; it then stays alive for the
/// session, so a historical season costs at most one `media:<year>` check per
/// launch, however often its rows scroll in and out or its screens reopen
/// (an older release with no `media` document keeps answering 404, and must
/// not be re-requested on every visit). The refresh runs only when that
/// catalog is missing or due. The current season is owned by the application
/// coordinator, so nothing is requested for it here. A failure never
/// surfaces: the slot keeps whatever is stored, or its placeholder.
// The family type is not exported by flutter_riverpod's show-list, so the
// provider is declared without an explicit type annotation.
final seasonMediaDemandProvider = FutureProvider.family<RefreshResult?, int>((
  Ref ref,
  int season,
) async {
  try {
    // Re-evaluated when the locally resolved current season changes.
    final int? current = await ref.watch(currentSeasonProvider.future);
    if (current == null || current == season) return null;
    return await ref
        .read(seasonMediaRepositoryProvider)
        .refreshSeasonMediaIfDue(season);
  } catch (_) {
    return null;
  }
});
