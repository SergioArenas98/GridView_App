// ignore_for_file: prefer_initializing_formals
import 'dart:async';
import 'dart:math' as math;

import '../../../core/database/daos/sync_metadata_dao.dart';
import '../../../core/observability/performance_tracer.dart';
import '../../shared/data/remote/remote_cancellation.dart';
import '../../shared/domain/entities/enums.dart';
import '../../shared/domain/entities/home_dashboard.dart';
import '../../shared/domain/entities/season.dart';
import '../../shared/domain/entities/sync_state.dart';
import '../../shared/domain/refresh_result.dart';
import '../../shared/domain/repositories/bootstrap_repository.dart';
import '../../shared/domain/repositories/home_repository.dart';
import '../../shared/domain/repositories/season_repository.dart';
import '../data/resource_refresh_dispatcher.dart';
import '../domain/app_sync_state.dart';
import '../domain/first_screen_cache.dart';
import '../domain/resource_due_rule.dart';
import '../domain/sync_plan.dart';
import '../domain/sync_planner.dart';
import '../domain/sync_resource.dart';

/// The maximum number of resource refreshes a single stage runs at once.
///
/// Injected rather than hard-coded at the call site so tests can pin it, and
/// deliberately *not* a global HTTP lock: whole runs are serialised, but the
/// independent resources inside one stage overlap.
const int kDefaultSyncConcurrency = 4;

/// The one application-level synchronization boundary.
///
/// It owns cross-resource policy and application lifecycle orchestration:
/// first-use bootstrap policy, current-season resolution, due-resource planning,
/// the startup run, the foreground run, manual current-season refresh, stage
/// ordering, bounded concurrency, aggregate run state and run cancellation.
///
/// It owns none of the per-resource mechanics. DTO parsing, HTTP handling, ETag
/// persistence, the snapshot-conflict comparison and every domain write stay in
/// the Phase 6B1 repositories; this class only decides *what* to refresh and
/// *when*, then reports what happened.
///
/// There is exactly one automatic owner: [start] runs once after the first
/// render, [onForeground] runs on a genuine background → resumed transition, and
/// feature controllers never schedule their own lifecycle refreshes.
class AppSyncCoordinator {
  AppSyncCoordinator({
    required ResourceRefreshDispatcher dispatcher,
    required SeasonRepository seasons,
    required HomeRepository home,
    required BootstrapRepository bootstrap,
    required SyncMetadataDao metadata,
    required DateTime Function() now,
    int maxConcurrency = kDefaultSyncConcurrency,
    PerformanceTracer tracer = const NoopPerformanceTracer(),
  }) : _dispatcher = dispatcher,
       _seasons = seasons,
       _home = home,
       _bootstrap = bootstrap,
       _metadata = metadata,
       _now = now,
       _tracer = tracer,
       _maxConcurrency = math.max(1, maxConcurrency);

  final ResourceRefreshDispatcher _dispatcher;
  final SeasonRepository _seasons;
  final HomeRepository _home;
  final BootstrapRepository _bootstrap;
  final SyncMetadataDao _metadata;
  final DateTime Function() _now;
  final int _maxConcurrency;

  /// Measures a whole run. A run is bounded by lifecycle transitions — one at
  /// startup, one per genuine background→resumed, one per manual refresh — so
  /// this is a handful of traces per session, never one per resource, request,
  /// row or frame.
  final PerformanceTracer _tracer;

  final StreamController<AppSyncState> _states =
      StreamController<AppSyncState>.broadcast();

  AppSyncState _state = const AppSyncIdle();

  /// The active run, or null when idle. Whole runs are serialised.
  Future<void>? _active;

  /// At most one forced follow-up may be queued behind the active run, however
  /// many times the user taps refresh.
  bool _pendingManual = false;
  Completer<void>? _pendingManualDone;

  RemoteCancellation? _cancellation;
  bool _cancelled = false;
  bool _startupDone = false;
  bool _disposed = false;

  /// The current aggregate state.
  AppSyncState get state => _state;

  /// Aggregate state changes. Broadcast; the current value is available
  /// synchronously from [state].
  Stream<AppSyncState> get states => _states.stream;

  /// Whether a run is in flight (diagnostics and tests).
  bool get isRunning => _active != null;

  /// The one automatic run that follows the first render. Idempotent: calling it
  /// again after the first launch does nothing, so the initial `resumed`
  /// lifecycle notification can never duplicate it.
  Future<void> start() {
    if (_disposed || _startupDone) return _active ?? Future<void>.value();
    _startupDone = true;
    return _trigger(SyncTrigger.startup);
  }

  /// A genuine background → resumed transition. Freshness is evaluated at the
  /// moment the run begins. Duplicate automatic triggers while a run is active
  /// join it instead of queueing a second one.
  Future<void> onForeground() {
    if (_disposed) return Future<void>.value();
    if (!_startupDone) {
      // The first resumed notification of the process is the startup run.
      return start();
    }
    return _trigger(SyncTrigger.foreground);
  }

  /// The user-initiated refresh of the current-season core set.
  ///
  /// It forces **eligibility** — resources that are not due are refreshed
  /// anyway — while keeping conditional requests and persisted ETags. It never
  /// bypasses validators; that is a separate low-level repository option.
  /// Callable without a `BuildContext`.
  Future<void> refreshNow() {
    if (_disposed) return Future<void>.value();
    final Future<void>? active = _active;
    if (active != null) {
      _pendingManual = true;
      final Completer<void> done = _pendingManualDone ??=
          Completer<void>.sync();
      return done.future;
    }
    return _trigger(SyncTrigger.manual);
  }

  /// Cancels the active run: no further resource commands are scheduled, every
  /// in-flight request is aborted (releasing each repository's in-flight slot),
  /// and any queued follow-up is resolved rather than left dangling. A later
  /// resume or manual refresh starts a fresh run normally.
  void cancel() {
    _cancelled = true;
    _cancellation?.cancel();
    _resolvePendingManual();
  }

  /// Cancels any work and closes the state stream.
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    cancel();
    await _states.close();
  }

  // --- Run orchestration ---------------------------------------------------

  Future<void> _trigger(SyncTrigger trigger) {
    final Future<void>? active = _active;
    // An automatic trigger during an active run joins it: one run at a time,
    // no queued reruns.
    if (active != null) return active;

    final Future<void> run = _run(trigger);
    _active = run;
    unawaited(
      run
          .whenComplete(() {
            if (identical(_active, run)) _active = null;
            _startPendingManual();
          })
          .catchError((Object _) {}),
    );
    return run;
  }

  void _startPendingManual() {
    if (!_pendingManual) return;
    _pendingManual = false;
    final Completer<void>? done = _pendingManualDone;
    _pendingManualDone = null;
    if (_disposed || _cancelled) {
      done?.complete();
      return;
    }
    final Future<void> followUp = _trigger(SyncTrigger.manual);
    if (done != null) {
      unawaited(followUp.whenComplete(done.complete).catchError((Object _) {}));
    }
  }

  void _resolvePendingManual() {
    _pendingManual = false;
    final Completer<void>? done = _pendingManualDone;
    _pendingManualDone = null;
    if (done != null && !done.isCompleted) done.complete();
  }

  Future<void> _run(SyncTrigger trigger) =>
      _tracer.trace(TraceName.syncRun, () => _runTraced(trigger));

  Future<void> _runTraced(SyncTrigger trigger) async {
    _cancelled = false;
    final RemoteCancellation cancellation = RemoteCancellation();
    _cancellation = cancellation;

    final List<ResourceSyncOutcome> outcomes = <ResourceSyncOutcome>[];
    _emit(AppSyncRunning(trigger: trigger));

    bool bootstrapAttempted = false;
    final Map<String, SyncResource> deferredMedia = <String, SyncResource>{};
    bool seasonRePlanned = false;
    SyncPlan plan = await _plan(
      trigger,
      bootstrapAttempted: false,
      attempted: outcomes,
    );

    while (true) {
      if (_cancelled) break;

      if (_isBootstrapPlan(plan)) {
        await _executeStage(plan.stages.first, outcomes, cancellation);
        bootstrapAttempted = true;
        final ResourceSyncOutcome? result = outcomes.isEmpty
            ? null
            : outcomes.last;
        // A successful bootstrap (200 or a valid 304) settles the first screen.
        // Individual core endpoints keep their own metadata for later runs.
        // Only the Home sporting resources and the season catalog follow.
        if (_cancelled || result == null) break;
        if (result.isSuccess) {
          // Settle the run on bootstrap's own result first, so no screen
          // shows a blocking refresh while the follow-up resources load.
          _finish(
            trigger,
            outcomes,
            seasonResolved: await _localSeason() != null,
          );
          final beforeFollowUps = outcomes.length;
          await _followHomeSporting(trigger, outcomes, cancellation);
          await _followSeasonMedia(outcomes, cancellation);
          if (outcomes.length != beforeFollowUps) break;
          return;
        }
        // Bootstrap failed. The shell stays usable and every partial cache is
        // preserved; recover with the minimal first-screen plan, never a
        // compensating fan-out of all collections.
        plan = await _plan(
          trigger,
          bootstrapAttempted: true,
          attempted: outcomes,
        );
        continue;
      }

      // Stage 1 first: a changed current season must be resolved before any
      // season-scoped command is built.
      final SyncPlanStage? seasonStage = _stageOf(
        plan,
        SyncStage.seasonContext,
      );
      if (seasonStage != null) {
        await _executeStage(seasonStage, outcomes, cancellation);
      }
      if (_cancelled) break;

      final int? resolvedSeason = await _localSeason();
      if (!seasonRePlanned && resolvedSeason != plan.season) {
        // The season changed under us (a season transition, or the very first
        // successful current-season sync). Re-plan against it: previous-season
        // data stays exactly where it is, and a new season with no usable Home
        // cache legitimately prefers bootstrap.
        seasonRePlanned = true;
        plan = await _plan(
          trigger,
          bootstrapAttempted: bootstrapAttempted,
          attempted: outcomes,
        );
        continue;
      }

      for (final SyncPlanStage stage in plan.stages) {
        if (stage.stage == SyncStage.seasonContext) continue;
        if (_cancelled) break;
        final SyncPlanStage sporting = _deferMedia(stage, deferredMedia);
        if (sporting.isEmpty) continue;
        await _executeStage(sporting, outcomes, cancellation);
      }
      await _followRelease(
        trigger,
        bootstrapAttempted: bootstrapAttempted,
        outcomes: outcomes,
        cancellation: cancellation,
        deferredMedia: deferredMedia,
      );
      // Not after a failed bootstrap: its recovery plan is the minimum first
      // screen and nothing else.
      if (!bootstrapAttempted) {
        await _followHomeSporting(trigger, outcomes, cancellation);
      }
      break;
    }

    // Season context is judged on the state the run actually left behind: a
    // successful bootstrap establishes the season even though the plan was
    // built before one existed.
    final bool seasonResolved = await _localSeason() != null;
    _finish(trigger, outcomes, seasonResolved: seasonResolved);
    // The season media catalog runs only after the sporting result is
    // published, and emits no running state, so a media request never holds a
    // screen in a refreshing state (ADR 0032 D3).
    if (await _runDeferredMedia(deferredMedia, outcomes, cancellation)) {
      _finish(trigger, outcomes, seasonResolved: seasonResolved);
    }
  }

  /// [stage] without its season media resources, which are collected into
  /// [deferred] to run after the run has settled.
  SyncPlanStage _deferMedia(
    SyncPlanStage stage,
    Map<String, SyncResource> deferred,
  ) {
    final List<SyncResource> sporting = <SyncResource>[];
    for (final SyncResource resource in stage.resources) {
      if (resource is SeasonMediaSyncResource) {
        deferred[resource.key] = resource;
      } else {
        sporting.add(resource);
      }
    }
    return SyncPlanStage(stage.stage, sporting);
  }

  /// Refreshes the deferred season media resources one at a time, skipping any
  /// key the run already attempted. Emits no running state. Returns whether a
  /// request ran.
  Future<bool> _runDeferredMedia(
    Map<String, SyncResource> deferred,
    List<ResourceSyncOutcome> outcomes,
    RemoteCancellation cancellation,
  ) async {
    bool ran = false;
    for (final SyncResource resource in deferred.values) {
      if (_cancelled) break;
      if (outcomes.any(
        (ResourceSyncOutcome o) => o.resourceKey == resource.key,
      )) {
        continue;
      }
      outcomes.add(await _refresh(resource, cancellation));
      ran = true;
    }
    return ran;
  }

  /// The release check's follow-up (Synchronization §11.7).
  ///
  /// The content manifest is the client's check for a newer publication. Once
  /// it has answered in this run, the run re-plans once and refreshes every
  /// core resource that is now due and that this run has not yet attempted:
  /// in practice the resources whose stored copy is behind the release the
  /// manifest just reported. A new batch is therefore adopted by the run that
  /// discovers it, not by the next launch or resume. Home's cached latest race
  /// programme and latest result follow afterwards ([_followHomeSporting]).
  ///
  /// Bounded: it runs at most once per run, only after a successful manifest
  /// answer, and never repeats a key the run already attempted, so a cache
  /// that keeps serving an older release costs one attempt per key per run.
  Future<void> _followRelease(
    SyncTrigger trigger, {
    required bool bootstrapAttempted,
    required List<ResourceSyncOutcome> outcomes,
    required RemoteCancellation cancellation,
    required Map<String, SyncResource> deferredMedia,
  }) async {
    if (_cancelled || !_checkedRelease(outcomes)) return;
    final SyncPlan followUp = await _plan(
      trigger,
      bootstrapAttempted: bootstrapAttempted,
      attempted: outcomes,
    );
    if (_isBootstrapPlan(followUp)) return;
    final Set<String> attempted = <String>{
      for (final ResourceSyncOutcome outcome in outcomes) outcome.resourceKey,
    };
    for (final SyncPlanStage stage in followUp.stages) {
      if (_cancelled) return;
      final SyncPlanStage remaining = SyncPlanStage(stage.stage, <SyncResource>[
        for (final SyncResource resource in stage.resources)
          if (!attempted.contains(resource.key)) resource,
      ]);
      final SyncPlanStage sporting = _deferMedia(remaining, deferredMedia);
      if (sporting.isEmpty) continue;
      await _executeStage(sporting, outcomes, cancellation);
    }
  }

  /// Checks at most one featured programme and one race classification per
  /// run. Both use the normal detail repositories and their validators.
  Future<void> _followHomeSporting(
    SyncTrigger trigger,
    List<ResourceSyncOutcome> outcomes,
    RemoteCancellation cancellation,
  ) async {
    if (_cancelled) return;
    final int? season = await _localSeason();
    if (season == null) return;
    HomeDashboardView? view = await _home.watchHomeDashboard().first;
    if (view == null || view.seasonYear != season) return;
    final checkedCalendarOrPublication = outcomes.any(
      (outcome) =>
          outcome.isSuccess &&
          (outcome.resourceKey == CalendarSyncResource(season).key ||
              outcome.resourceKey == const ContentManifestSyncResource().key),
    );
    final retryAllowed =
        checkedCalendarOrPublication || trigger == SyncTrigger.manual;
    final manifest = await _metadata.read(
      const ContentManifestSyncResource().key,
    );

    final focus = view.focus;
    if (focus != null && focus.grandPrix.status != EventStatus.cancelled) {
      final programme = GrandPrixSyncResource(season, focus.round);
      final record = await _metadata.read(programme.key);
      final due =
          (record?.lastAttemptAt == null || retryAllowed) &&
          isResourceDue(record, _now().toUtc());
      final behind = isBehindManifestRelease(
        record,
        manifest,
        currentSeason: season,
      );
      if ((due || behind) &&
          !_cancelled &&
          !outcomes.any((outcome) => outcome.resourceKey == programme.key)) {
        outcomes.add(await _refresh(programme, cancellation));
        // The programme can move the cover to a known upcoming round or
        // announce a result. Read the updated projection without following
        // another programme in the same run.
        view = await _home.watchHomeDashboard().first;
        if (view == null || view.seasonYear != season) return;
      }
    }

    if (_cancelled) return;
    final cached = view.latestRaceResultEvent ?? view.latestCompleted;
    final published = view.latestPublishedRaceEvent;
    final event =
        published != null &&
            (cached == null ||
                view.latestRaceResult == null ||
                published.round > cached.round)
        ? published
        : cached;
    if (event == null || event.season != season) return;
    final shown = GrandPrixResultsSyncResource(season, event.round);
    final attempted = outcomes.map((outcome) => outcome.resourceKey).toSet();
    if (attempted.contains(shown.key)) return;

    final result = await _metadata.read(shown.key);
    final needsInitialResult =
        view.latestRaceResult?.round != event.round &&
        event.grandPrix.hasResults &&
        result?.lastSuccessAt == null &&
        (result?.lastAttemptAt == null || retryAllowed);
    final behind = SyncPlanner.isLatestResultBehindRelease(
      shown: shown,
      currentSeason: season,
      result: result,
      manifest: manifest,
      attemptedKeys: attempted,
    );
    if ((!needsInitialResult && !behind) || _cancelled) return;
    outcomes.add(await _refresh(shown, cancellation));
  }

  /// Refreshes the season media catalog once after a successful bootstrap
  /// (ADR 0032 D3).
  ///
  /// Bootstrap has committed and the UI already renders from it; this step
  /// only adds media. It builds `media:<year>` for the season bootstrap just
  /// materialized and runs that single resource when it is due and not yet
  /// attempted in this run. It never re-plans the run, never adds another
  /// resource and respects cancellation. A failure is an outcome for
  /// `media:<year>` only, retried by the next run's ordinary core-set plan.
  ///
  /// The run has already published its completed state, and this step emits
  /// no running state, so nothing a screen shows waits on media. Returns
  /// whether a request ran (the caller then publishes the final state).
  Future<bool> _followSeasonMedia(
    List<ResourceSyncOutcome> outcomes,
    RemoteCancellation cancellation,
  ) async {
    if (_cancelled) return false;
    final int? season = await _localSeason();
    if (season == null) return false;
    final SeasonMediaSyncResource media = SeasonMediaSyncResource(season);
    if (outcomes.any((ResourceSyncOutcome o) => o.resourceKey == media.key)) {
      return false;
    }
    if (!isResourceDue(await _metadata.read(media.key), _now().toUtc())) {
      return false;
    }
    if (_cancelled) return false;
    outcomes.add(await _refresh(media, cancellation));
    return true;
  }

  bool _checkedRelease(List<ResourceSyncOutcome> outcomes) {
    final String manifest = const ContentManifestSyncResource().key;
    return outcomes.any(
      (ResourceSyncOutcome outcome) =>
          outcome.resourceKey == manifest && outcome.isSuccess,
    );
  }

  void _finish(
    SyncTrigger trigger,
    List<ResourceSyncOutcome> runOutcomes, {
    required bool seasonResolved,
  }) {
    // A snapshot: the run may append the media follow-up's outcome after a
    // first completed state was published.
    final List<ResourceSyncOutcome> outcomes =
        List<ResourceSyncOutcome>.unmodifiable(runOutcomes);
    if (_cancelled) {
      _emit(AppSyncCancelled(trigger: trigger, outcomes: outcomes));
      return;
    }
    if (!seasonResolved) {
      _emit(
        AppSyncSeasonContextUnavailable(trigger: trigger, outcomes: outcomes),
      );
      return;
    }
    _emit(AppSyncCompleted(trigger: trigger, outcomes: outcomes));
  }

  SyncPlanStage? _stageOf(SyncPlan plan, SyncStage stage) {
    for (final SyncPlanStage s in plan.stages) {
      if (s.stage == stage) return s;
    }
    return null;
  }

  bool _isBootstrapPlan(SyncPlan plan) =>
      plan.stages.length == 1 && plan.stages.first.stage == SyncStage.bootstrap;

  // --- Planning inputs -----------------------------------------------------

  Future<SyncPlan> _plan(
    SyncTrigger trigger, {
    required bool bootstrapAttempted,
    required List<ResourceSyncOutcome> attempted,
  }) async {
    final DateTime now = _now().toUtc();
    final int? season = await _localSeason();
    // The persisted materialization signal — never "does Home have a featured
    // event". A season with nothing scheduled is materialized and usable.
    final int? materializedHomeSeason = await _home.materializedSeason();
    final List<ResourceSyncState> due = await _metadata.readDueResources(now);

    final Map<String, ResourceSyncState?> metadata =
        <String, ResourceSyncState?>{};
    for (final String key in SyncPlanner.expectedCoreKeys(season)) {
      metadata[key] = await _metadata.read(key);
    }

    return SyncPlanner.plan(
      SyncPlanInput(
        trigger: trigger,
        now: now,
        currentSeason: season,
        hasUsableFirstScreenCache: hasUsableFirstScreenCache(
          currentSeason: season,
          materializedHomeSeason: materializedHomeSeason,
        ),
        bootstrapMaterialized: await _bootstrap.isMaterialized(),
        metadata: metadata,
        dueKeys: due.map((ResourceSyncState s) => s.resourceKey).toSet(),
        bootstrapAttempted: bootstrapAttempted,
        attemptedKeys: <String>{
          for (final ResourceSyncOutcome outcome in attempted)
            outcome.resourceKey,
        },
      ),
    );
  }

  Future<int?> _localSeason() async {
    final Season? season = await _seasons.readCurrentSeason();
    return season?.year;
  }

  // --- Bounded stage execution ---------------------------------------------

  /// Runs one stage's resources concurrently, never more than [_maxConcurrency]
  /// at a time, appending outcomes in deterministic plan order.
  ///
  /// A failure never stops the stage: independent resources continue, and no
  /// transaction spans more than one resource.
  Future<void> _executeStage(
    SyncPlanStage stage,
    List<ResourceSyncOutcome> outcomes,
    RemoteCancellation cancellation,
  ) async {
    _emit(AppSyncRunning(trigger: _triggerOf(_state), stage: stage.stage));

    final List<SyncResource> resources = stage.resources;
    final List<ResourceSyncOutcome?> slots = List<ResourceSyncOutcome?>.filled(
      resources.length,
      null,
    );
    int next = 0;

    Future<void> worker() async {
      while (true) {
        if (_cancelled) return;
        final int index = next;
        if (index >= resources.length) return;
        next = index + 1;
        slots[index] = await _refresh(resources[index], cancellation);
      }
    }

    final int workers = math.min(_maxConcurrency, resources.length);
    await Future.wait<void>(<Future<void>>[
      for (int i = 0; i < workers; i++) worker(),
    ]);

    for (int i = 0; i < resources.length; i++) {
      outcomes.add(slots[i] ?? ResourceSyncOutcome.skipped(resources[i].key));
    }
  }

  Future<ResourceSyncOutcome> _refresh(
    SyncResource resource,
    RemoteCancellation cancellation,
  ) async {
    final Future<RefreshResult>? refresh = _dispatcher.refresh(
      resource,
      cancellation: cancellation,
    );
    // A key this build cannot dispatch: record a safe skip, leave its metadata
    // row untouched and carry on.
    if (refresh == null) return ResourceSyncOutcome.skipped(resource.key);
    final RefreshResult result = await refresh;
    return ResourceSyncOutcome.fromRefresh(resource.key, result);
  }

  SyncTrigger _triggerOf(AppSyncState state) => switch (state) {
    AppSyncRunning(:final SyncTrigger trigger) => trigger,
    AppSyncCompleted(:final SyncTrigger trigger) => trigger,
    AppSyncCancelled(:final SyncTrigger trigger) => trigger,
    AppSyncSeasonContextUnavailable(:final SyncTrigger trigger) => trigger,
    AppSyncIdle() => SyncTrigger.startup,
  };

  void _emit(AppSyncState state) {
    _state = state;
    if (!_states.isClosed) _states.add(state);
  }
}
