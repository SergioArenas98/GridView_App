import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/entity_navigation.dart';
import '../../../app/router/route_paths.dart';
import '../../../core/media/media_image_loader.dart';
import '../../../core/preferences/preference_values.dart';
import '../../../core/preferences/preferences_providers.dart';
import '../../../core/preferences/preferences_repository.dart';
import '../../../core/theme/red_horizon/data_state.dart';
import '../../../core/theme/red_horizon/red_horizon.dart';
import '../../../core/theme/theme.dart';
import '../../../core/time/session_time_scope.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../calendar/application/atlas_selection.dart';
import '../../explore/application/explore_providers.dart'
    show exploreDriverCardsProvider;
import '../../shared/application/providers.dart';
import '../../shared/domain/entities/season_card.dart';
import '../../shared/domain/entities/season_media.dart';
import '../../shared/domain/media/media_variant_selector.dart';
import '../../shared/presentation/domain_status.dart';
import '../../shared/presentation/season_media_art.dart';
import '../../shared/presentation/widgets/mock_data_banner.dart';
import '../application/home_championship_summary.dart';
import '../application/home_providers.dart';
import '../application/home_state.dart';
import '../application/home_ui_state.dart';
import '../domain/home_module_availability.dart';
import '../domain/home_temporal_state.dart';
import 'home_formatting.dart';
import 'widgets/home_notices.dart';
import 'widgets/home_session_block.dart' show hasMatchingHomeSessionDetail;
import 'widgets/home_upcoming_list.dart';
import 'widgets/red_horizon/championship_grid.dart';
import 'widgets/red_horizon/cover_facts.dart';
import 'widgets/red_horizon/last_race_facts.dart';
import 'widgets/red_horizon/race_cover.dart';
import 'widgets/red_horizon/race_strip.dart';
import 'widgets/red_horizon/race_ticker.dart';
import 'widgets/red_horizon/route_facts.dart';
import 'widgets/red_horizon_cover.dart';

/// Home: the season-focused dashboard.
///
/// Every module reads a Drift-backed domain read model through
/// [homeStateProvider] — no DTO, Dio object or Drift row reaches this tree.
/// Cached content renders immediately, so the first frame never waits for the
/// network, and building or rebuilding the screen produces **no** request:
/// startup and foreground synchronization of the current-season core set belong
/// to the application coordinator (ADR 0015). Pull-to-refresh also uses its
/// single manual entry point.
///
/// The cover condenses while the dashboard scrolls under the floating Capsule.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late final ScrollController _controller;
  Timer? _boundaryTimer;
  DateTime? _sessionBoundary;

  @override
  void initState() {
    super.initState();
    _controller = ScrollController(
      initialScrollOffset: ref
          .read(homeUiStateProvider)
          .offsetFor(ref.read(currentSeasonProvider).value),
    )..addListener(_remember);
  }

  @override
  void dispose() {
    _boundaryTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _remember() {
    if (!_controller.hasClients) return;
    ref
        .read(homeUiStateProvider.notifier)
        .rememberOffset(
          season: ref.read(currentSeasonProvider).value,
          offset: _controller.offset,
        );
  }

  Future<void> _refresh() =>
      ref.read(homeControllerProvider.notifier).refresh();

  void _scheduleSessionBoundary(HomeState state) {
    final focus = state is HomeReady ? state.event.sessionFocus : null;
    final boundary = focus?.isNext == true ? focus?.session.startTime : null;
    if (_sessionBoundary == boundary) return;
    _sessionBoundary = boundary;
    _boundaryTimer?.cancel();
    if (boundary == null) return;
    final clock = ref.read(clockProvider);
    final delay = boundary.difference(clock()) + const Duration(seconds: 1);
    if (delay.isNegative) return;
    _boundaryTimer = Timer(delay, () {
      if (clock().isAfter(boundary)) ref.invalidate(homeStateProvider);
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final HomeState state = ref.watch(homeStateProvider);
    _scheduleSessionBoundary(state);
    Widget header({String? season}) => Builder(
      builder: (context) => ColoredBox(
        color: context.palette.film,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: HorizonHomeControls(
            subtitle: season,
            environment: _homeBuildLabel(ref),
            onSettings: () => context.openSettings(),
            onAppearance: () => _changeAppearance(context, ref),
          ),
        ),
      ),
    );

    final Widget body = switch (state) {
      HomeLoading() => _HomeSkeleton(header: header()),
      HomeSeasonContextUnavailable() => _HomeFailure(
        header: header(),
        title: l10n.homeSeasonUnavailableTitle,
        message: l10n.homeSeasonUnavailableMessage,
        onRetry: _refresh,
      ),
      HomeFirstLoadError(:final failure) => _HomeFailure(
        header: header(),
        title: l10n.homeErrorTitle,
        message: failureMessage(l10n, failure),
        onRetry: _refresh,
      ),
      HomeSeasonEmpty() => _HomeSeasonEmpty(
        header: header(season: l10n.seasonLabel('${state.seasonYear}')),
        state: state,
        controller: _controller,
        onRefresh: _refresh,
      ),
      HomeReady() => _HomeDashboard(
        state: state,
        controller: _controller,
        onRefresh: _refresh,
      ),
    };

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: RedHorizon(
        child: SafeArea(top: state is! HomeReady, bottom: false, child: body),
      ),
    );
  }
}

const _gutter = EdgeInsets.symmetric(horizontal: 19);

/// Allows review tooling to supply a verified layout for an exact edition.
final homeCircuitArtProvider =
    Provider<
      Map<({int season, int round, String circuitId}), MediaImageRequest>
    >((ref) => const {});

/// The complete dashboard: one primary vertical scrollable, no nested scroll
/// views, and no provider or controller per module.
class _HomeDashboard extends ConsumerWidget {
  const _HomeDashboard({
    required this.state,
    required this.controller,
    required this.onRefresh,
  });

  final HomeReady state;
  final ScrollController controller;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final HomeFormatter format = _formatter(context, ref);
    final int season = state.seasonYear;
    final bool showMock = ref.watch(usesMockDataProvider);
    final List<HomeNoticeSpec> notices = homeReadyNotices(state, l10n);
    final SeasonMediaCatalog? catalog = watchSeasonMediaCatalog(ref, season);
    final event = state.event.focus.grandPrix;
    final coverArt =
        ref.watch(homeCircuitArtProvider)[(
          season: event.season,
          round: event.round,
          circuitId: event.circuitId,
        )] ??
        seasonArtRequest(
          context,
          catalogGrandPrixLayout(
            event.season == season ? catalog : null,
            round: event.round,
            circuitId: event.circuitId,
          ),
          role: MediaDisplayRole.thumbnail,
          logicalWidth: 224,
        );
    void openGrandPrix(int round) =>
        context.openEntity(RoutePaths.grandPrix(season: season, round: round));

    // HM-01: under "Next Grand Prix", a calendar that answered "no races
    // left" makes the secondary section redundant. Both conditions are
    // required; an empty list alone never hides it.
    final bool omitUpcoming =
        state.phase == HomeTemporalPhase.preEvent &&
        state.upcoming.availability == HomeModuleAvailability.availableEmpty;

    final clock = ref.watch(clockProvider)();
    final selected = state.event.sessionFocus;
    final unconfirmedNext =
        selected != null &&
        selected.isNext &&
        state.event.focus.sessions.length == 1 &&
        !hasMatchingHomeSessionDetail(ref, state.event, selected.session);
    final roster = ref.watch(exploreDriverCardsProvider(season)).value;
    final drivers = <String, SeasonDriverCard>{
      for (final driver in roster ?? const <SeasonDriverCard>[])
        driver.driverId: driver,
    };
    final lastRace = switch (state.latestResult) {
      final latest? => LastRaceFacts(
        module: latest,
        format: format,
        drivers: drivers,
      ),
      null => null,
    };
    void openDriver(String id) =>
        context.openEntity(RoutePaths.driver(id), season: season);
    void openCalendar() => _goToBranch(context, RoutePaths.calendar);
    void openAtlasRound(int round) {
      ref.read(atlasSelectionProvider.notifier).select(season, round);
      openCalendar();
    }

    void openStandings(bool constructors) => _goToBranch(
      context,
      constructors
          ? RoutePaths.standingsConstructors(season)
          : RoutePaths.standingsDrivers(season),
    );
    String? emptyChampionship(HomeLeaderModule module) =>
        switch (module.availability) {
          HomeModuleAvailability.availableEmpty => l10n.homeNoLeaderYet,
          HomeModuleAvailability.resolving => null,
          _ => l10n.homeLeaderUnavailable,
        };

    return _HomeRefresh(
      onRefresh: onRefresh,
      child: CoverScrollView(
        controller: controller,
        facts: CoverFacts(
          dashboard: state,
          format: format,
          clock: clock,
          unconfirmedNext: unconfirmedNext,
        ),
        artwork: coverArt,
        bottomInset: MediaQuery.paddingOf(context).bottom,
        environment: _homeBuildLabel(ref),
        onOpen: () => openGrandPrix(state.event.round),
        onSettings: () => context.openSettings(),
        onTheme: () => _changeAppearance(context, ref),
        slivers: [
          SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: Padding(
                  padding: EdgeInsets.only(
                    top: 12,
                    bottom: 24 + MediaQuery.paddingOf(context).bottom,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (showMock)
                        const Padding(
                          padding: _gutter,
                          child: MockDataBanner(),
                        ),
                      if (state.refreshing)
                        Padding(
                          padding: _gutter,
                          child: HorizonDataNotice(
                            icon: Icons.sync,
                            message: l10n.standingsRefreshingLabel,
                          ),
                        ),
                      if (notices.isNotEmpty)
                        Padding(
                          padding: _gutter.copyWith(bottom: 12),
                          child: HomeNotices(
                            notices: notices,
                            onRetry: onRefresh,
                            freshness: [
                              (
                                l10n.homeCurrentGrandPrix,
                                state.event.provenance,
                              ),
                              if (state.event.programmeProvenance
                                  case final record?)
                                (l10n.homeSessions, record),
                              (l10n.calendarTitle, state.upcoming.provenance),
                              (
                                l10n.standingsDrivers,
                                state.driverLeader.provenance,
                              ),
                              (
                                l10n.standingsConstructors,
                                state.teamLeader.provenance,
                              ),
                              if (state.latestResult?.resultProvenance
                                  case final record?)
                                (l10n.homeLatestResult, record),
                            ],
                          ),
                        ),
                      if (state.calendar.isNotEmpty) ...[
                        RaceStrip(
                          key: PageStorageKey(('home-season-route', season)),
                          facts: SeasonRouteFacts(
                            state,
                            format,
                            clock,
                            lastRace,
                          ),
                          openRound: openAtlasRound,
                          openCalendar: openCalendar,
                        ),
                        const SizedBox(height: 14),
                      ],
                      if (lastRace != null) ...[
                        RaceTicker(
                          facts: lastRace,
                          actions: LastRaceActions(
                            openResult: () => context.openEntity(
                              RoutePaths.grandPrixResults(
                                season: lastRace.event.season,
                                round: lastRace.event.round,
                              ),
                            ),
                            openDriver: openDriver,
                          ),
                          margin: 19,
                        ),
                        const SizedBox(height: 12),
                      ],
                      Padding(
                        padding: _gutter,
                        child: GridChampionship(
                          season: season,
                          format: format,
                          drivers: HomeChampionshipSummary([
                            for (final row in state.driverStandings)
                              (
                                id: row.driverId,
                                position: row.position,
                                points: row.points,
                                name:
                                    row.driverShortCode ??
                                    drivers[row.driverId]?.shortCode ??
                                    row.driverName?.split(RegExp(r'\s+')).last,
                                color: row.teamColor,
                                provisional: row.provisional,
                              ),
                          ]),
                          constructors: HomeChampionshipSummary([
                            for (final row in state.constructorStandings)
                              (
                                id: row.constructorId,
                                position: row.position,
                                points: row.points,
                                name: row.shortDisplayName,
                                color: row.teamColor,
                                provisional: row.provisional,
                              ),
                          ]),
                          openStandings: openStandings,
                          onDriver: openDriver,
                          onConstructor: (id) => context.openEntity(
                            RoutePaths.constructor(id),
                            season: season,
                          ),
                          driverEmpty: emptyChampionship(state.driverLeader),
                          constructorEmpty: emptyChampionship(state.teamLeader),
                        ),
                      ),
                      if (state.calendar.isEmpty && !omitUpcoming) ...[
                        const SizedBox(height: 14),
                        HomeUpcomingSection(
                          module: state.upcoming,
                          format: format,
                          onOpen: (entry) => openGrandPrix(entry.round),
                          onOpenCalendar: openCalendar,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A valid season with no known events: a real state, never a loader and never
/// an error. The shell, Settings and every other destination stay usable.
class _HomeSeasonEmpty extends ConsumerWidget {
  const _HomeSeasonEmpty({
    required this.header,
    required this.state,
    required this.controller,
    required this.onRefresh,
  });

  final Widget header;
  final HomeSeasonEmpty state;
  final ScrollController controller;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool showMock = ref.watch(usesMockDataProvider);
    final List<HomeNoticeSpec> notices = homeSeasonEmptyNotices(state, l10n);

    return _HomeRefresh(
      onRefresh: onRefresh,
      child: ListView(
        controller: controller,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(
          bottom: 24 + MediaQuery.paddingOf(context).bottom,
        ),
        children: <Widget>[
          header,
          if (state.refreshing)
            Padding(
              padding: _gutter.copyWith(top: 14),
              child: HorizonDataNotice(
                icon: Icons.sync,
                message: l10n.standingsRefreshingLabel,
              ),
            ),
          if (showMock)
            Padding(
              padding: _gutter.copyWith(top: 12),
              child: const MockDataBanner(),
            ),
          if (notices.isNotEmpty)
            Padding(
              padding: _gutter.copyWith(top: 16),
              child: HomeNotices(
                notices: notices,
                onRetry: onRefresh,
                freshness: [(l10n.calendarTitle, state.provenance)],
              ),
            ),
          Padding(
            padding: _gutter.copyWith(top: 14),
            child: HorizonDataMessage(
              key: const ValueKey<String>('home-season-empty'),
              icon: Icons.event_busy_outlined,
              title: l10n.homeCalendarUnavailableTitle,
              message: l10n.homeCalendarUnavailableMessage,
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeRefresh extends StatelessWidget {
  const _HomeRefresh({required this.onRefresh, required this.child});

  final Future<void> Function() onRefresh;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = context.gvPrimer;
    return RefreshIndicator(
      onRefresh: onRefresh,
      color: roles.text.accent,
      backgroundColor: roles.surface.band,
      child: child,
    );
  }
}

/// A first-load failure. The header (Refresh, Settings), the bottom navigation
/// and every other destination stay usable — the user is never trapped.
class _HomeFailure extends StatelessWidget {
  const _HomeFailure({
    required this.header,
    required this.title,
    required this.message,
    required this.onRetry,
  });

  final Widget header;
  final String title;
  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return ListView(
      padding: EdgeInsets.only(
        bottom: 24 + MediaQuery.paddingOf(context).bottom,
      ),
      children: <Widget>[
        header,
        Padding(
          padding: _gutter.copyWith(top: 14),
          child: HorizonDataMessage(
            icon: Icons.sync_problem,
            title: title,
            message: message,
            action: TextButton(onPressed: onRetry, child: Text(l10n.retry)),
          ),
        ),
      ],
    );
  }
}

/// The static first-load frame, shown only while no Home representation has
/// been materialized for the resolved season: the real header, then
/// placeholders in the shapes of the hero, the sessions band and the
/// championship band (LT-16 theme placeholders, no animation), announced once.
class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton({required this.header});

  final Widget header;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.only(
        bottom: 24 + MediaQuery.paddingOf(context).bottom,
      ),
      children: <Widget>[
        header,
        const SizedBox(height: 16),
        GvPrimerLoading(
          semanticLabel: AppLocalizations.of(context).a11yLoading,
          child: Padding(
            padding: _gutter,
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                HorizonSkeleton(
                  key: ValueKey<String>('home-skeleton'),
                  height: 220,
                ),
                SizedBox(height: 20),
                HorizonSkeleton(width: 180, height: 24),
                SizedBox(height: 14),
                HorizonSkeleton(height: 96),
                SizedBox(height: 20),
                HorizonSkeleton(height: 240),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Switches the shell to another primary branch.
///
/// Atlas and Standings live **inside** the bottom-navigation shell,
/// so Home reaches them by changing the active branch rather than by pushing a
/// page on top of Home's own branch. `go` also replaces rather than stacks, so a
/// repeated tap can never build a duplicate route. Only go_router's public API
/// is used.
void _goToBranch(BuildContext context, String location) => context.go(location);

HomeFormatter _formatter(BuildContext context, WidgetRef ref) => HomeFormatter(
  AppLocalizations.of(context),
  Localizations.localeOf(context).toLanguageTag(),
  sessionTimePresenterOf(context, ref),
);

Future<void> _changeAppearance(BuildContext context, WidgetRef ref) async {
  final target = Theme.of(context).brightness == Brightness.dark
      ? AppThemePreference.light
      : AppThemePreference.dark;
  final outcome = await ref
      .read(appPreferencesProvider.notifier)
      .setTheme(target);
  if (outcome == PreferenceWriteOutcome.failed && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).settingsSaveFailed)),
    );
  }
}

String? _homeBuildLabel(WidgetRef ref) {
  final environment = ref.watch(appEnvironmentProvider);
  final parts = [
    if (!environment.isProduction) environment.label,
    if (kDebugMode) 'DEBUG',
  ];
  return parts.isEmpty ? null : parts.join(' / ');
}
