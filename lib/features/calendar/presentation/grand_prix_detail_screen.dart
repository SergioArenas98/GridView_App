import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/entity_navigation.dart';
import '../../../app/router/route_paths.dart';
import '../../../core/api/errors/api_failure.dart';
import '../../../core/preferences/preference_values.dart'
    show AppThemePreference;
import '../../../core/preferences/preferences_providers.dart';
import '../../../core/preferences/preferences_repository.dart';
import '../../../core/theme/red_horizon/data_state.dart';
import '../../../core/time/session_time_scope.dart';
import '../../../core/widgets/gv_primer_notice.dart';
import '../../../core/widgets/gv_primer_states.dart' show GvPrimerLoading;
import '../../../l10n/app_localizations.dart';
import '../../shared/application/providers.dart';
import '../../shared/domain/entities/detail_views.dart';
import '../../shared/presentation/domain_status.dart';
import '../../shared/presentation/widgets/mock_data_banner.dart';
import '../../shared/presentation/widgets/primer_detail_notices.dart'
    show DetailNoticeSpec;
import '../application/calendar_providers.dart';
import '../application/grand_prix_detail_providers.dart';
import '../application/grand_prix_detail_state.dart';
import '../application/grand_prix_results_state.dart';
import 'atlas/grand_prix_names.dart' show atlasLayoutKey;
import 'calendar_screen.dart' show atlasGeographyProvider;
import 'weekend/command_cover.dart';
import 'weekend/holding_sheet.dart';
import 'weekend/results_kit.dart';
import 'weekend/timing_sheet.dart';
import 'weekend/weekend_kit.dart';
import 'widgets/grand_prix_notices.dart';

final _weekendRoster = StreamProvider.autoDispose
    .family<List<SeasonDriver>, int>(
      (ref, season) =>
          ref.watch(driverRepositoryProvider).watchSeasonDrivers(season),
    );

/// The Race Weekend route reads the independently synchronized programme and
/// classifications. Session and timing selections belong to this route.
class GrandPrixDetailScreen extends ConsumerStatefulWidget {
  const GrandPrixDetailScreen({
    super.key,
    required this.season,
    required this.round,
    this.showResults = false,
    this.resultSession = SessionType.race,
  });

  final int season, round;
  final bool showResults;
  final SessionType resultSession;

  @override
  ConsumerState<GrandPrixDetailScreen> createState() =>
      _GrandPrixDetailScreenState();
}

class _GrandPrixDetailScreenState extends ConsumerState<GrandPrixDetailScreen>
    with WidgetsBindingObserver {
  final _scroll = ScrollController();
  final _coverBottom = GlobalKey(debugLabel: 'Race Command');
  final _heading = GlobalKey(debugLabel: 'Timing Sheet headings');
  final _travel = SessionTravel();
  late SessionChoice _choice = _initialChoice;
  bool _resultsRevealed = false;
  final _timingModes = <SessionType, TimingMode>{};
  (String, String)? _expanded;
  TimeContext? _manualTime;
  Timer? _timer;
  DateTime? _wakeAt;

  SessionChoice get _initialChoice => widget.showResults
      ? SessionChoice(type: widget.resultSession)
      : const SessionChoice();
  GrandPrixKey get _gpKey => (season: widget.season, round: widget.round);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didUpdateWidget(GrandPrixDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.round != widget.round ||
        oldWidget.season != widget.season ||
        oldWidget.showResults != widget.showResults ||
        oldWidget.resultSession != widget.resultSession) {
      _choice = _initialChoice;
      _resultsRevealed = false;
      _expanded = null;
      _timingModes.clear();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) setState(() {});
  }

  void _updateClockAtNextBoundary(WeekendFacts facts) {
    final start = facts.next?.start;
    final remaining = start?.difference(facts.clock);
    final interval = switch (remaining) {
      null => null,
      final d when d <= const Duration(seconds: 1) => d,
      final d when d <= const Duration(days: 1) => const Duration(seconds: 1),
      final d when d < const Duration(days: 1, minutes: 1) =>
        d - const Duration(days: 1),
      _ => const Duration(minutes: 1),
    };
    final next = interval == null ? null : facts.clock.add(interval);
    if (_wakeAt == next ||
        (_wakeAt != null &&
            next != null &&
            _wakeAt!.isAfter(facts.clock) &&
            !_wakeAt!.isAfter(next))) {
      return;
    }
    _timer?.cancel();
    _wakeAt = next;
    if (interval != null) {
      _timer = Timer(interval, () {
        _wakeAt = null;
        if (mounted) setState(() {});
      });
    }
  }

  Future<void> _refreshProgramme() =>
      ref.read(grandPrixControllerProvider(_gpKey).notifier).refresh();

  Future<void> _refreshResults() =>
      ref.read(grandPrixResultsControllerProvider(_gpKey).notifier).refresh();

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(RoutePaths.calendar);
    }
  }

  void _select(WeekendSession? session) {
    final moveToSession =
        _scroll.hasClients && _scroll.offset > _collapseOffset(context);
    setState(() {
      _choice = session == null
          ? const SessionChoice()
          : SessionChoice(id: session.id, type: session.type);
      _expanded = null;
    });
    if (moveToSession) _alignSession(animate: true);
  }

  double _collapseOffset(BuildContext context) {
    final state = ref.read(grandPrixStateProvider(_gpKey));
    return CommandCover.collapseDistance(
      context,
      state is GrandPrixReady && state.view.grandPrix.sessions.isNotEmpty,
    );
  }

  void _alignSession({bool animate = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final offset = math.min(
        _collapseOffset(context),
        _scroll.position.maxScrollExtent,
      );
      if (animate && !MediaQuery.disableAnimationsOf(context)) {
        unawaited(
          _scroll.animateTo(
            offset,
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
          ),
        );
      } else {
        _scroll.jumpTo(offset);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(grandPrixStateProvider(_gpKey));
    ref.watch(grandPrixResultsControllerProvider(_gpKey));
    return RedHorizon(
      child: Builder(
        builder: (context) => Scaffold(
          backgroundColor: Colors.transparent,
          body: state is GrandPrixReady
              ? _ready(context, state)
              : _initial(context, state),
        ),
      ),
    );
  }

  Widget _initial(BuildContext context, GrandPrixDetailState state) {
    final strings = AppLocalizations.of(context);
    final buildLabel = _buildLabel();
    final (message, action) = switch (state) {
      GrandPrixNotFound() => (
        strings.grandPrixNotFoundMessage,
        () => context.go(RoutePaths.home),
      ),
      GrandPrixFirstLoadError(:final failure) => (
        failureMessage(strings, failure),
        _refreshProgramme,
      ),
      _ => ('', null),
    };
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                key: const ValueKey('gp-detail-back'),
                onPressed: _back,
                tooltip: 'Back',
                icon: const Icon(Icons.arrow_back),
              ),
              const Expanded(child: WeekendTitle()),
              if (buildLabel != null)
                Padding(
                  padding: const EdgeInsets.only(right: 14),
                  child: Text(
                    buildLabel,
                    style: context.type.label(7, tracking: 1),
                  ),
                ),
            ],
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(14),
              children: [
                if (state is GrandPrixLoading)
                  GvPrimerLoading(
                    semanticLabel: strings.a11yLoading,
                    child: const HorizonSkeleton(height: 236),
                  )
                else
                  HorizonDataMessage(
                    icon: state is GrandPrixNotFound
                        ? Icons.event_busy_outlined
                        : Icons.sync_problem,
                    title: state is GrandPrixNotFound
                        ? strings.grandPrixNotFoundTitle
                        : strings.grandPrixErrorTitle,
                    message: message,
                    action: TextButton(
                      onPressed: action,
                      child: Text(
                        state is GrandPrixNotFound
                            ? strings.notFoundGoHome
                            : strings.retry,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String? _buildLabel() {
    final environment = ref.watch(appEnvironmentProvider);
    final badges = [
      if (!environment.isProduction) environment.label,
      if (kDebugMode) 'DEBUG',
    ];
    return badges.isEmpty ? null : badges.join(' / ');
  }

  Widget _ready(BuildContext context, GrandPrixReady state) {
    final strings = AppLocalizations.of(context);
    final buildLabel = _buildLabel();
    final gp = state.view.grandPrix;
    final results = ref.watch(grandPrixResultsStateProvider(_gpKey));
    final ready = results is GrandPrixResultsReady ? results : null;
    final season = ref.watch(calendarSeasonProvider(gp.season)).value;
    final summary = gp.raceStartTime == null
        ? ref
              .watch(calendarCacheProvider(gp.season))
              .value
              ?.where((entry) => entry.grandPrix.id == gp.id)
              .firstOrNull
              ?.grandPrix
              .raceStartTime
        : null;
    final geo = ref.watch(atlasGeographyProvider).value;
    final timePresenter = sessionTimePresenterOf(context, ref);
    final facts = WeekendFacts(
      race: gp,
      circuit: state.view.circuit,
      layout: geo?.circuits[atlasLayoutKey(gp.circuitId)],
      layoutResolved: geo != null,
      clock: ref.watch(clockProvider)(),
      presenter: timePresenter,
      summaryRaceStart: summary,
      results: ready?.documents ?? const [],
      total: season?.roundCount,
      liveStatusFresh: !state.isStale,
    );
    _updateClockAtNextBoundary(facts);
    final brightness = Theme.of(context).brightness;
    final link = WeekendLink(
      facts: facts,
      choice: _choice,
      select: _select,
      follow: () => _select(null),
      backAction: _back,
      time: _manualTime ?? facts.defaultTime,
      display: _manualTime == null ? timePresenter.preference : null,
      setTime: (value) => setState(() => _manualTime = value),
      onTheme: () async {
        final result = await ref
            .read(appPreferencesProvider.notifier)
            .setTheme(
              brightness == Brightness.dark
                  ? AppThemePreference.light
                  : AppThemePreference.dark,
            );
        if (result == PreferenceWriteOutcome.failed && context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(strings.settingsSaveFailed)));
        }
      },
      openDriver: (id) => context.openEntity(
        RoutePaths.driver(id),
        season: gp.season,
        round: gp.round,
      ),
      openTeam: (id) => context.openEntity(
        RoutePaths.constructor(id),
        season: gp.season,
        round: gp.round,
      ),
      openCircuit: gp.circuitId.isEmpty
          ? null
          : () => context.openEntity(
              RoutePaths.circuit(gp.circuitId),
              season: gp.season,
            ),
      moment: gp.id,
    );
    final session = link.session;
    _travel.note(session);
    final result = session == null ? null : facts.classification(session);
    final sheet = result == null
        ? null
        : TimingSheet(
            result,
            timePresenter.locale,
            roster: ref.watch(_weekendRoster(gp.season)).value ?? const [],
          );
    if (widget.showResults && !_resultsRevealed) {
      final needsPublication =
          session?.type != widget.resultSession &&
          (state.refreshing || results is GrandPrixResultsLoading);
      if (!needsPublication) {
        _resultsRevealed = true;
        _alignSession();
      }
    }
    final mode = sheet?.hasIntervals == true
        ? _timingModes[session?.type] ?? TimingMode.gap
        : TimingMode.gap;
    final headings = sheet == null
        ? null
        : TimingHeading(
            sheet: sheet,
            mode: mode,
            onMode: (value) =>
                setState(() => _timingModes[session!.type] = value),
          );
    final selectedResultSupported = session?.supportsClassification ?? false;
    final resultError =
        results is GrandPrixResultsError && selectedResultSupported;
    final remoteFreshness = ref.watch(remoteFreshnessNoticesProvider);
    final eventNotices = grandPrixEventNotices(
      detail: state,
      results: results,
      remoteFreshness: remoteFreshness,
      l10n: strings,
    );
    final resultNotices = ready == null
        ? const <DetailNoticeSpec>[]
        : grandPrixResultsNotices(
            results: ready,
            remoteFreshness: remoteFreshness,
            l10n: strings,
          );
    Widget notice(
      DetailNoticeSpec spec,
      ApiFailure? failure,
      VoidCallback retry,
    ) {
      final failed = spec.cause == GvPrimerNoticeCause.failure;
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: HorizonDataNotice(
          icon: failed
              ? failure?.kind == ApiFailureKind.networkUnavailable
                    ? Icons.cloud_off_outlined
                    : Icons.sync_problem
              : Icons.history,
          message: spec.message,
          onRetry: failed ? retry : null,
          retryLabel: strings.retry,
        ),
      );
    }

    final missingRequestedSession =
        session == null && _choice.divertedFrom(facts);
    Widget part(Widget child, {double top = 0}) => SessionSwipe(
      link: link,
      child: Padding(
        padding: EdgeInsets.fromLTRB(14, top, 14, 0),
        child: child,
      ),
    );

    return RefreshIndicator(
      key: const ValueKey('gp-detail-refresh'),
      onRefresh: _refreshProgramme,
      child: CustomScrollView(
        key: const ValueKey('gp-detail-list'),
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          CommandCover(
            link: link,
            bottomAnchor: _coverBottom,
            buildLabel: buildLabel,
          ),
          SliverMainAxisGroup(
            slivers: [
              SliverToBoxAdapter(
                child: ClipBeneath(
                  anchor: _coverBottom,
                  child: part(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (ref.watch(usesMockDataProvider))
                          const MockDataBanner(),
                        for (final spec in eventNotices)
                          notice(spec, state.refreshError, _refreshProgramme),
                        if (state.refreshing)
                          const LinearProgressIndicator(minHeight: 2),
                        if (facts.trackTimeUnavailable) const TrackTimeNote(),
                        if (selectedResultSupported) ...[
                          for (final spec in resultNotices)
                            notice(spec, ready?.refreshError, _refreshResults),
                          if (ready?.refreshing == true)
                            const LinearProgressIndicator(minHeight: 2),
                        ],
                        StateSwap(
                          state: (session?.id, result?.id),
                          travel: Offset(.045 * _travel.direction, 0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (missingRequestedSession)
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: NowButton(link: link),
                                ),
                              if (session != null) ...[
                                SlimHead(link: link, session: session),
                                const SizedBox(height: 8),
                              ],
                              if (sheet != null)
                                SheetMasthead(
                                  key: ValueKey('results-head-${result!.id}'),
                                  link: link,
                                  sheet: sheet,
                                )
                              else
                                HoldingSheet(
                                  link: link,
                                  session: session,
                                  availabilityTitle: missingRequestedSession
                                      ? 'Selected session unavailable'
                                      : resultError
                                      ? strings.grandPrixResultsErrorTitle
                                      : selectedResultSupported &&
                                            results is GrandPrixResultsLoading
                                      ? 'Loading classification'
                                      : null,
                                  availabilityMessage: resultError
                                      ? failureMessage(strings, results.failure)
                                      : null,
                                  onRetry: resultError ? _refreshResults : null,
                                ),
                              const SizedBox(height: 4),
                            ],
                          ),
                        ),
                      ],
                    ),
                    top: 12,
                  ),
                ),
              ),
              if (headings != null)
                PinnedHeaderSliver(
                  child: KeyedSubtree(
                    key: _heading,
                    child: SizedBox(
                      height: headings.heightFor(
                        MediaQuery.textScalerOf(context),
                      ),
                      child: ClipBeneath(
                        anchor: _coverBottom,
                        child: part(headings),
                      ),
                    ),
                  ),
                ),
              if (sheet != null)
                SliverList.builder(
                  itemCount: sheet.entries.length,
                  itemBuilder: (context, index) {
                    final entry = sheet.entries[index];
                    final identity = (result!.id, entry.driverId);
                    return ClipBeneath(
                      anchor: _heading,
                      alsoBelow: _coverBottom,
                      child: part(
                        TimingRow(
                          sheet: sheet,
                          index: index,
                          mode: mode,
                          link: link,
                          open: _expanded == identity,
                          onTap: () => setState(
                            () => _expanded = _expanded == identity
                                ? null
                                : identity,
                          ),
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
          if (link.openCircuit != null)
            SliverToBoxAdapter(
              child: ClipBeneath(
                anchor: _coverBottom,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    14,
                    30,
                    14,
                    96 + MediaQuery.paddingOf(context).bottom,
                  ),
                  child: InkWell(
                    key: const ValueKey('gp-circuit-link'),
                    onTap: link.openCircuit,
                    child: CircuitCard(link: link),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
