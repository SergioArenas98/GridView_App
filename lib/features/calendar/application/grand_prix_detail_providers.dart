import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/errors/api_failure.dart';
import '../../shared/application/providers.dart';
import '../../shared/application/refresh_status.dart';
import '../../shared/data/remote/remote_cancellation.dart';
import '../../shared/domain/entities/enums.dart';
import '../../shared/domain/entities/grand_prix.dart';
import '../../shared/domain/entities/grand_prix_view.dart';
import '../../shared/domain/entities/race_result.dart';
import '../../shared/domain/entities/resource_key.dart';
import '../../shared/domain/entities/session.dart';
import '../../shared/domain/entities/sync_state.dart';
import '../../shared/domain/refresh_result.dart';
import '../../shared/domain/repositories/result_repository.dart';
import 'grand_prix_detail_state.dart';
import 'grand_prix_results_state.dart';

/// The Drift-backed Grand Prix detail stream, per (season, round). Auto-disposed
/// when the detail screen is popped so controllers never accumulate; the cached
/// data itself survives in Drift.
final grandPrixCacheProvider = StreamProvider.autoDispose
    .family<GrandPrixDetailView?, GrandPrixKey>(
      (Ref ref, GrandPrixKey key) => ref
          .watch(grandPrixRepositoryProvider)
          .watchGrandPrix(season: key.season, round: key.round),
    );

/// The Drift-backed classification stream for the same (season, round). Sprint
/// and race documents arrive together and stay separate.
final grandPrixResultsCacheProvider = StreamProvider.autoDispose
    .family<List<RaceResult>, GrandPrixKey>(
      (Ref ref, GrandPrixKey key) => ref
          .watch(resultRepositoryProvider)
          .watchResults(season: key.season, round: key.round),
    );

/// Owns Grand Prix **detail** refresh for one (season, round).
///
/// Detail is an on-demand resource: opening a valid route requests it exactly
/// once, and a widget rebuild never produces a second request because the
/// notifier is built once per provider lifetime. Disposal cancels the in-flight
/// request, releasing the repository's per-key slot so a later visit can retry.
class GrandPrixController extends Notifier<RefreshStatus> {
  GrandPrixController(this.key);

  final GrandPrixKey key;

  RemoteCancellation? _cancellation;

  @override
  RefreshStatus build() {
    final RemoteCancellation cancellation = RemoteCancellation();
    _cancellation = cancellation;
    ref.onDispose(cancellation.cancel);
    // Exactly one automatic on-demand request per opened route. Rendering never
    // waits for it: the local stream is already subscribed.
    Future<void>.microtask(refresh);
    return RefreshStatus.idle;
  }

  Future<void> refresh() async {
    if (state.inProgress) return;
    state = RefreshStatus.running;
    final RefreshResult result = await ref
        .read(grandPrixRepositoryProvider)
        .refreshGrandPrix(
          season: key.season,
          round: key.round,
          cancellation: _cancellation,
        );
    // The screen may have been popped while the request was in flight; the
    // cancellation has already released the repository slot.
    if (!ref.mounted) return;
    state = switch (result) {
      RefreshSuccess() => RefreshStatus.idle,
      RefreshFailure(:final ApiFailure failure) => RefreshStatus.idle.failed(
        failure,
      ),
    };
  }
}

final grandPrixControllerProvider = NotifierProvider.autoDispose
    .family<GrandPrixController, RefreshStatus, GrandPrixKey>(
      GrandPrixController.new,
    );

/// Owns Grand Prix **result** refresh for one (season, round).
///
/// Eligibility, not a timer, drives it (ADR 0015 keeps lifecycle policy in the
/// application coordinator; detail and results stay feature-owned):
///
/// - stored classifications make the resource eligible, so entering the screen
///   revalidates them conditionally exactly once;
/// - with nothing stored, the event's own `hasResults` decides — an upcoming
///   event never asks for a classification that does not exist;
/// - a detail refresh that flips `hasResults` from false to true triggers
///   exactly one request, and no further local emission repeats it;
/// - the race and the sprint are tracked apart: a round opened from a calendar
///   row knows its race is due before the detail brings the sprint session;
/// - a failed automatic attempt is not retried automatically; the user's retry
///   calls [refresh] directly.
class GrandPrixResultsController extends Notifier<RefreshStatus> {
  GrandPrixResultsController(this.key);

  final GrandPrixKey key;

  RemoteCancellation? _cancellation;

  /// What the automatic on-demand request has already asked for, once each.
  _Wanted _requested = (race: false, sprint: false);

  @override
  RefreshStatus build() {
    final RemoteCancellation cancellation = RemoteCancellation();
    _cancellation = cancellation;
    ref.onDispose(cancellation.cancel);

    ref.listen<AsyncValue<GrandPrixDetailView?>>(
      grandPrixCacheProvider(key),
      (
        AsyncValue<GrandPrixDetailView?>? _,
        AsyncValue<GrandPrixDetailView?> _,
      ) => _evaluate(),
    );
    ref.listen<AsyncValue<List<RaceResult>>>(
      grandPrixResultsCacheProvider(key),
      (AsyncValue<List<RaceResult>>? _, AsyncValue<List<RaceResult>> _) =>
          _evaluate(),
    );
    Future<void>.microtask(_evaluate);
    return RefreshStatus.idle;
  }

  void _evaluate() {
    // A refresh in flight evaluates again when it ends.
    if (state.inProgress || (_requested.race && _requested.sprint)) return;
    final AsyncValue<List<RaceResult>> results = ref.read(
      grandPrixResultsCacheProvider(key),
    );
    final AsyncValue<GrandPrixDetailView?> detail = ref.read(
      grandPrixCacheProvider(key),
    );
    // Wait until both local reads have produced a value, so eligibility is
    // decided on real local state rather than on "not loaded yet".
    if (!results.hasValue || !detail.hasValue) return;

    final _Wanted wanted = _wanted();
    final _Wanted missing = (
      race: wanted.race && !_requested.race,
      sprint: wanted.sprint && !_requested.sprint,
    );
    if (!missing.race && !missing.sprint) return;

    // An automatic follow-up does not retry what failed before it, so that
    // failure stays reported.
    unawaited(_refresh(missing, earlierFailure: state.lastFailure));
  }

  /// Which classifications this round can ask for now.
  ///
  /// - The race: once one is stored, or the event advertises `hasResults`.
  /// - The sprint: only on a sprint weekend, once one is stored or its sprint
  ///   session has started. A standard weekend never asks for a sprint, and a
  ///   sprint weekend never asks before its sprint.
  _Wanted _wanted() {
    final List<RaceResult> stored =
        ref.read(grandPrixResultsCacheProvider(key)).value ??
        const <RaceResult>[];
    bool storedOf(SessionType type) => stored.any(
      (RaceResult r) => r.sessionType == type && r.entries.isNotEmpty,
    );
    final GrandPrix? grandPrix = ref
        .read(grandPrixCacheProvider(key))
        .value
        ?.grandPrix;
    final bool race =
        storedOf(SessionType.race) || (grandPrix?.hasResults ?? false);
    final bool sprint =
        grandPrix?.format == WeekendFormat.sprint &&
        (storedOf(SessionType.sprint) ||
            sprintStarted(grandPrix!, ref.read(clockProvider)()));
    return (race: race, sprint: sprint);
  }

  Future<void> refresh() async {
    if (state.inProgress) return;
    final _Wanted wanted = _wanted();
    // A direct retry with nothing eligible still asks for the race, exactly as
    // before sprint results existed.
    await _refresh((
      race: wanted.race || !wanted.sprint,
      sprint: wanted.sprint,
    ));
  }

  Future<void> _refresh(_Wanted wanted, {ApiFailure? earlierFailure}) async {
    state = RefreshStatus.running;
    _requested = (
      race: _requested.race || wanted.race,
      sprint: _requested.sprint || wanted.sprint,
    );
    final ResultRepository repository = ref.read(resultRepositoryProvider);
    final List<RefreshResult> outcomes = <RefreshResult>[
      if (wanted.race)
        await repository.refreshResults(
          season: key.season,
          round: key.round,
          cancellation: _cancellation,
        ),
      if (wanted.sprint && ref.mounted)
        await repository.refreshSprintResults(
          season: key.season,
          round: key.round,
          cancellation: _cancellation,
        ),
    ];
    if (!ref.mounted) return;
    final ApiFailure? failure =
        outcomes
            .whereType<RefreshFailure>()
            .map((RefreshFailure f) => f.failure)
            .firstOrNull ??
        earlierFailure;
    state = failure == null
        ? RefreshStatus.idle
        : RefreshStatus.idle.failed(failure);
    _evaluate();
  }
}

typedef _Wanted = ({bool race, bool sprint});

/// Whether a sprint weekend's sprint session has started at [now]. A weekend
/// with no timed sprint session has none to ask for.
bool sprintStarted(GrandPrix grandPrix, DateTime now) {
  for (final Session session in grandPrix.sessions) {
    final DateTime? start = session.startTime;
    if (session.type == SessionType.sprint &&
        start != null &&
        !now.isBefore(start)) {
      return true;
    }
  }
  return false;
}

final grandPrixResultsControllerProvider = NotifierProvider.autoDispose
    .family<GrandPrixResultsController, RefreshStatus, GrandPrixKey>(
      GrandPrixResultsController.new,
    );

/// The derived, typed Grand Prix detail presentation state.
final grandPrixStateProvider = Provider.autoDispose
    .family<GrandPrixDetailState, GrandPrixKey>((Ref ref, GrandPrixKey key) {
      final AsyncValue<GrandPrixDetailView?> cache = ref.watch(
        grandPrixCacheProvider(key),
      );
      final RefreshStatus status = ref.watch(grandPrixControllerProvider(key));
      final AsyncValue<ResourceSyncState?> metadata = ref.watch(
        resourceSyncStateProvider(ResourceKey.grandPrix(key.season, key.round)),
      );
      final DateTime now = ref.watch(clockProvider)();
      return computeGrandPrixState(
        cache: cache.value,
        metadata: metadata.value,
        streamReady: cache.hasValue,
        refreshing: status.inProgress,
        lastFailure: status.lastFailure,
        now: now,
      );
    });

/// The derived, typed result-section state — independent of the detail state.
final grandPrixResultsStateProvider = Provider.autoDispose
    .family<GrandPrixResultsState, GrandPrixKey>((Ref ref, GrandPrixKey key) {
      final AsyncValue<List<RaceResult>> cache = ref.watch(
        grandPrixResultsCacheProvider(key),
      );
      final AsyncValue<GrandPrixDetailView?> detail = ref.watch(
        grandPrixCacheProvider(key),
      );
      final RefreshStatus status = ref.watch(
        grandPrixResultsControllerProvider(key),
      );
      final AsyncValue<ResourceSyncState?> raceMetadata = ref.watch(
        resourceSyncStateProvider(
          ResourceKey.grandPrixResults(key.season, key.round),
        ),
      );
      final AsyncValue<ResourceSyncState?> sprintMetadata = ref.watch(
        resourceSyncStateProvider(
          ResourceKey.grandPrixSprintResults(key.season, key.round),
        ),
      );
      final DateTime now = ref.watch(clockProvider)();
      return computeGrandPrixResultsState(
        results: cache.value,
        streamReady: cache.hasValue,
        expected: detail.value?.grandPrix.hasResults ?? false,
        // The race's freshness once the race has been synced; before that (a
        // sprint weekend's Saturday) the sprint's, which is what is shown.
        metadata: raceMetadata.value ?? sprintMetadata.value,
        refreshing: status.inProgress,
        lastFailure: status.lastFailure,
        now: now,
      );
    });
