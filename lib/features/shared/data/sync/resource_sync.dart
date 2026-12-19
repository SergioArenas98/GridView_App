// ignore_for_file: prefer_initializing_formals
import '../../../../core/database/daos/sync_metadata_dao.dart';
import '../../../../core/database/gridview_database.dart';
import '../../domain/entities/sync_state.dart';
import '../../domain/snapshot_conflict.dart';
import 'resource_snapshot.dart';

/// Notified when an error escapes [ResourceSync.applySnapshot], with the
/// canonical resource key and the error. The error is always rethrown; the
/// observer only watches.
typedef SnapshotApplyObserver = void Function(String key, Object error);

/// Safe, provider-agnostic `lastFailureCategory` values. Never a raw message.
abstract final class SyncFailureCategory {
  /// The incoming snapshot's source data was older than the cached one.
  static const String conflictOlder = 'conflict_older';

  /// The incoming snapshot was contract-invalid (no sourceUpdatedAt).
  static const String invalidSnapshot = 'invalid_snapshot';

  /// A 304 was received but the local domain data is absent, and the
  /// unconditional retry did not recover it.
  static const String invalidCache = 'invalid_cache';

  /// A media descriptor arrived at the version already stored, with different
  /// content (ADR 0032 D2). The whole response was rejected, nothing applied.
  static const String mediaVersionConflict = 'media_version_conflict';
}

/// The transactional writer for `resource_sync_metadata` and its owning domain
/// rows. It is the single place that applies the [SnapshotConflict] rule to a
/// modified snapshot and keeps the resource's freshness/validator metadata in
/// step with the domain write (§4, §5, §10): a domain write and its success
/// metadata are committed together, and a metadata failure rolls the domain
/// write back.
///
/// It owns no HTTP concerns and makes no refresh-policy decisions (that is the
/// repository's / Phase 6B2's job); it only persists outcomes.
class ResourceSync {
  ResourceSync(this._db, {SnapshotApplyObserver? onApplyError})
    : _onApplyError = onApplyError;

  final GridViewDatabase _db;

  /// Observes an error that escaped [applySnapshot]'s transaction.
  ///
  /// A plain callback, deliberately not an observability type: this class stays
  /// ignorant of what an observer does. It is the single place in the
  /// application where "the transport succeeded but the write did not" is
  /// visible, which is why the materialization report is raised here rather
  /// than in each repository.
  final SnapshotApplyObserver? _onApplyError;

  SyncMetadataDao get _meta => _db.syncMetadataDao;

  /// Applies a modified snapshot for [key] atomically.
  ///
  /// Reads the stored metadata, decides via the centralized conflict rule, and:
  /// - **apply** → runs [writeDomain] and commits full success metadata (ETag,
  ///   provenance, `lastSuccessAt`, cleared failure) in the same transaction;
  /// - **skippedUpToDate** → no domain write; records a successful validation
  ///   (refreshes ETag, `lastSuccessAt`, clears failure) so no domain stream
  ///   re-emits. When the server re-issued the same content in a later
  ///   publication (strictly later `generatedAt`), the publication fields
  ///   (`generatedAt`, `staleAfter`, `serverStale`) are taken from it too
  ///   (ADR 0005, 2026-10-14 amendment);
  /// - **rejectedOlder** / **rejectedInvalid** → no domain write; records a safe
  ///   conflict category and preserves the cached ETag, provenance and the
  ///   stored scope (a rejected payload never re-scopes a record).
  ///
  /// [orderedWithinSeason] marks a record scoped to the season it was
  /// accepted under (the content manifest), whose revisions are ordered only
  /// within that season. When the accepted [scope] names another season than
  /// the stored record, a null included, the stored revision orders nothing:
  /// the snapshot is decided as a first record, so its instants and the new
  /// season are applied together.
  ///
  /// Returns the conflict outcome. If [writeDomain] throws, the whole
  /// transaction rolls back and no success metadata is left behind.
  Future<SnapshotConflictOutcome> applySnapshot({
    required String key,
    required ResourceScope scope,
    required RemoteSnapshotMeta incoming,
    required DateTime at,
    required Future<void> Function() writeDomain,
    bool orderedWithinSeason = false,
  }) async {
    try {
      return await _applySnapshot(
        key: key,
        scope: scope,
        incoming: incoming,
        at: at,
        writeDomain: writeDomain,
        orderedWithinSeason: orderedWithinSeason,
      );
    } catch (error) {
      // Observe, then rethrow untouched: the caller's rollback handling and the
      // typed failure it returns are unchanged by the fact that anyone watched.
      _observeApplyError(key, error);
      rethrow;
    }
  }

  /// Runs the observer without letting it affect the failure being reported.
  void _observeApplyError(String key, Object error) {
    final SnapshotApplyObserver? observe = _onApplyError;
    if (observe == null) return;
    try {
      observe(key, error);
    } catch (_) {
      // Observation never changes an outcome.
    }
  }

  Future<SnapshotConflictOutcome> _applySnapshot({
    required String key,
    required ResourceScope scope,
    required RemoteSnapshotMeta incoming,
    required DateTime at,
    required Future<void> Function() writeDomain,
    required bool orderedWithinSeason,
  }) {
    return _db.transaction(() async {
      final ResourceSyncState? stored = await _meta.read(key);
      final bool otherSeason =
          orderedWithinSeason &&
          stored != null &&
          stored.season != scope.season;
      final decision = SnapshotConflict.decide(
        incoming.revision,
        otherSeason ? null : _storedRevision(stored),
      );
      final outcome =
          decision == SnapshotConflictOutcome.skippedUpToDate &&
              (stored?.needsRematerialization ?? false) &&
              !incoming.generatedAt.isBefore(stored!.generatedAt!)
          ? SnapshotConflictOutcome.apply
          : decision;

      switch (outcome) {
        case SnapshotConflictOutcome.apply:
          await writeDomain();
          await _meta.upsert(_applied(stored, key, scope, incoming, at));
        case SnapshotConflictOutcome.skippedUpToDate:
          final ResourceSyncState validated = _validated(
            stored,
            key,
            scope,
            at,
            newEtag: incoming.etag,
          );
          await _meta.upsert(
            _isRepublication(stored, incoming)
                ? _republished(validated, incoming)
                : validated,
          );
        case SnapshotConflictOutcome.rejectedOlder:
          await _meta.upsert(
            _rejected(
              stored,
              key,
              scope,
              at,
              SyncFailureCategory.conflictOlder,
            ),
          );
        case SnapshotConflictOutcome.rejectedInvalid:
          await _meta.upsert(
            _rejected(
              stored,
              key,
              scope,
              at,
              SyncFailureCategory.invalidSnapshot,
            ),
          );
      }
      return outcome;
    });
  }

  /// Records a `304 Not Modified` validation: bumps `lastAttemptAt` and
  /// `lastSuccessAt`, clears the last failure, and updates the ETag only when the
  /// server supplied a replacement. Snapshot provenance is preserved unchanged —
  /// no new snapshot metadata is invented from the current clock. No domain rows
  /// are touched.
  Future<void> recordNotModified(
    String key,
    ResourceScope scope,
    DateTime at, {
    String? newEtag,
  }) async {
    final ResourceSyncState? stored = await _meta.read(key);
    await _meta.upsert(_validated(stored, key, scope, at, newEtag: newEtag));
  }

  /// Records a failed attempt: bumps `lastAttemptAt`, sets a safe
  /// [category], and preserves the ETag, provenance and `lastSuccessAt` so
  /// valid cached data survives. Never treats the attempt as a success.
  Future<void> recordFailure(
    String key,
    ResourceScope scope,
    String category,
    DateTime at,
  ) async {
    final ResourceSyncState? stored = await _meta.read(key);
    await _meta.upsert(_failed(stored, key, scope, at, category));
  }

  /// Reads the stored metadata (for its ETag) or null when never synced.
  Future<ResourceSyncState?> read(String key) => _meta.read(key);

  // --- Metadata builders (immutable merges) -------------------------------

  SnapshotRevision? _storedRevision(ResourceSyncState? s) {
    if (s == null || s.generatedAt == null) return null;
    return SnapshotRevision(
      generatedAt: s.generatedAt!,
      sourceUpdatedAt: s.sourceUpdatedAt,
      contentVersion: s.contentVersion,
    );
  }

  ResourceSyncState _base(
    ResourceSyncState? stored,
    String key,
    ResourceScope scope,
  ) => (stored ?? ResourceSyncState(resourceKey: key)).copyWith(
    resourceKey: key,
    season: scope.season,
    entityId: scope.entityId,
    round: scope.round,
  );

  ResourceSyncState _applied(
    ResourceSyncState? stored,
    String key,
    ResourceScope scope,
    RemoteSnapshotMeta m,
    DateTime at,
  ) => ResourceSyncState(
    // A modified snapshot fully replaces the provenance; only the scope carries
    // over. Null values (e.g. an absent serverStale) are set, not preserved.
    resourceKey: key,
    season: scope.season,
    entityId: scope.entityId,
    round: scope.round,
    etag: m.etag ?? stored?.etag,
    generatedAt: m.generatedAt,
    sourceUpdatedAt: m.sourceUpdatedAt,
    staleAfter: m.staleAfter,
    contentVersion: m.contentVersion,
    serverStale: m.serverStale,
    lastAttemptAt: at,
    lastSuccessAt: at,
    lastFailureCategory: null,
  );

  ResourceSyncState _validated(
    ResourceSyncState? stored,
    String key,
    ResourceScope scope,
    DateTime at, {
    String? newEtag,
  }) => _base(stored, key, scope).copyWith(
    etag: newEtag,
    lastAttemptAt: at,
    lastSuccessAt: at,
    lastFailureCategory: null,
  );

  /// Whether an identical-content snapshot comes from a later publication than
  /// the stored one. Only a strictly later `generatedAt` counts: a re-fetch of
  /// the same publication carries an equal value, and an older cached copy an
  /// earlier one, and neither may move the stored publication fields.
  bool _isRepublication(ResourceSyncState? stored, RemoteSnapshotMeta m) {
    final DateTime? storedGeneratedAt = stored?.generatedAt;
    return storedGeneratedAt != null &&
        m.generatedAt.isAfter(storedGeneratedAt);
  }

  /// Takes the publication fields of a later publication of identical content:
  /// `generatedAt`, `staleAfter` and `serverStale` are replaced verbatim (a null
  /// is set, not preserved, as in [_applied]). `sourceUpdatedAt` and
  /// `contentVersion` are equal by the conflict rule and stay as stored. These
  /// are the fields the snapshot revision excludes (ADR 0020 D1.7): they
  /// describe the publication, not the content, so no domain row is touched.
  ResourceSyncState _republished(
    ResourceSyncState validated,
    RemoteSnapshotMeta m,
  ) => ResourceSyncState(
    resourceKey: validated.resourceKey,
    season: validated.season,
    entityId: validated.entityId,
    round: validated.round,
    etag: validated.etag,
    generatedAt: m.generatedAt,
    sourceUpdatedAt: validated.sourceUpdatedAt,
    staleAfter: m.staleAfter,
    contentVersion: validated.contentVersion,
    serverStale: m.serverStale,
    lastAttemptAt: validated.lastAttemptAt,
    lastSuccessAt: validated.lastSuccessAt,
    lastFailureCategory: validated.lastFailureCategory,
    needsRematerialization: validated.needsRematerialization,
  );

  /// A rejection keeps a stored record's scope: the scope a response would
  /// have given it describes content that was not accepted. Only a first
  /// record, with nothing stored, takes [scope].
  ResourceSyncState _rejected(
    ResourceSyncState? stored,
    String key,
    ResourceScope scope,
    DateTime at,
    String category,
  ) => _base(
    stored,
    key,
    stored == null ? scope : ResourceScope.none,
  ).copyWith(lastAttemptAt: at, lastFailureCategory: category);

  ResourceSyncState _failed(
    ResourceSyncState? stored,
    String key,
    ResourceScope scope,
    DateTime at,
    String category,
  ) => _base(
    stored,
    key,
    scope,
  ).copyWith(lastAttemptAt: at, lastFailureCategory: category);
}
