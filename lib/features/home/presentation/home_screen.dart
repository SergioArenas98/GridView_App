import 'dart:async';
import 'dart:math' as math;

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
import '../../shared/application/providers.dart';
import '../../shared/domain/entities/calendar_entry.dart';
import '../../shared/domain/entities/enums.dart';
import '../../shared/domain/entities/season_media.dart';
import '../../shared/domain/media/media_variant_selector.dart';
import '../../shared/presentation/domain_status.dart';
import '../../shared/presentation/season_media_art.dart';
import '../../shared/presentation/widgets/mock_data_banner.dart';
import '../../standings/presentation/standings_screen.dart'
    show constructorStandingsArtProvider, driverStandingsPortraitsProvider;
import '../application/home_championship_summary.dart';
import '../application/home_providers.dart';
import '../application/home_state.dart';
import '../application/home_ui_state.dart';
import '../domain/home_leader.dart';
import '../domain/home_module_availability.dart';
import '../domain/home_temporal_state.dart';
import 'home_formatting.dart';
import 'widgets/home_explore_strip.dart';
import 'widgets/home_latest_result_card.dart';
import 'widgets/home_leader_card.dart';
import 'widgets/home_notices.dart';
import 'widgets/home_session_block.dart';
import 'widgets/home_upcoming_list.dart';
import 'widgets/red_horizon_cover.dart';
import 'widgets/red_horizon_sections.dart';

/// Home: the season-focused dashboard.
///
/// Every module reads a Drift-backed domain read model through
/// [homeStateProvider] — no DTO, Dio object or Drift row reaches this tree.
/// Cached content renders immediately, so the first frame never waits for the
/// network, and building or rebuilding the screen produces **no** request:
/// startup and foreground synchronization of the current-season core set belong
/// to the application coordinator (ADR 0015). Pull-to-refresh and the header
/// action go through that coordinator's single manual entry point, and Home
/// never synchronises a Grand Prix, result or entity detail.
///
/// The header scrolls with the content. The global bottom navigation stays the
/// shell's; content scrolls clear of it because the shell reserves its space.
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
    final GvPrimerRoles roles = context.gvPrimer;

    Widget header({String? season}) => Builder(
      builder: (context) => ColoredBox(
        color: context.palette.film,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: HorizonHomeControls(
            subtitle: season,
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
      backgroundColor: GvAppSurfaces.page(roles),
      body: RedHorizon(
        child: state is HomeReady
            ? SafeArea(top: false, child: body)
            : SafeArea(child: body),
      ),
    );
  }
}

const double _sectionGap = 20;

EdgeInsets get _gutter => const EdgeInsets.symmetric(horizontal: horizonGutter);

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
    // A leader card is half the championship band; its art never exceeds it.
    final double leaderArtWidth = MediaQuery.sizeOf(context).width / 2;
    final MediaImageRequest? driverPortrait =
        switch (state.driverLeader.leader) {
          HomeSingleLeader(:final entityId, constructorId: final String team) =>
            ref.watch(driverStandingsPortraitsProvider)[(
                  season: season,
                  driverId: entityId,
                  constructorId: team,
                )] ??
                seasonArtRequest(
                  context,
                  catalogDriverPortrait(
                    catalog,
                    driverId: entityId,
                    constructorId: team,
                  ),
                  role: MediaDisplayRole.thumbnail,
                  logicalWidth: leaderArtWidth,
                ),
          _ => null,
        };
    // The same portrait, resolved at the width the framed slot needs.
    final GvPortraitResolver? driverPortraitResolver =
        switch (state.driverLeader.leader) {
          HomeSingleLeader(:final entityId, constructorId: final String team)
              when driverPortrait != null =>
            (double width) =>
                ref.read(driverStandingsPortraitsProvider)[(
                  season: season,
                  driverId: entityId,
                  constructorId: team,
                )] ??
                seasonArtRequest(
                  context,
                  catalogDriverPortrait(
                    catalog,
                    driverId: entityId,
                    constructorId: team,
                  ),
                  role: width > 200
                      ? MediaDisplayRole.detail
                      : MediaDisplayRole.card,
                  logicalWidth: width,
                ),
          _ => null,
        };
    final MediaImageRequest? constructorArt = switch (state.teamLeader.leader) {
      HomeSingleLeader(:final entityId) =>
        ref.watch(constructorStandingsArtProvider)[(
              season: season,
              constructorId: entityId,
            )] ??
            seasonArtRequest(
              context,
              catalogConstructorArt(catalog, constructorId: entityId),
              role: MediaDisplayRole.thumbnail,
              logicalWidth: leaderArtWidth,
            ),
      _ => null,
    };

    void openConstructors() =>
        _goToBranch(context, RoutePaths.standingsConstructors(season));

    void openGrandPrix(int round) =>
        context.openEntity(RoutePaths.grandPrix(season: season, round: round));

    // HM-01: under "Next Grand Prix", a calendar that answered "no races
    // left" makes the secondary section redundant. Both conditions are
    // required; an empty list alone never hides it.
    final bool omitUpcoming =
        state.phase == HomeTemporalPhase.preEvent &&
        state.upcoming.availability == HomeModuleAvailability.availableEmpty;

    final clock = ref.watch(clockProvider);
    final classification = state.latestResult?.classification;
    final hasTicker =
        classification != null &&
        classification.sessionType == SessionType.race &&
        classification.entries.isNotEmpty &&
        (classification.status == ResultStatus.finalResult ||
            classification.status == ResultStatus.provisional);
    final selected = state.event.sessionFocus;
    final unconfirmedNext =
        selected != null &&
        selected.isNext &&
        state.event.focus.sessions.length == 1 &&
        !hasMatchingHomeSessionDetail(ref, state.event, selected.session);
    return _HomeRefresh(
      onRefresh: onRefresh,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxHeight <= 0 || constraints.maxWidth <= 0) {
            return const SizedBox.shrink();
          }
          final safeTop = MediaQuery.paddingOf(context).top;
          final scale = MediaQuery.textScalerOf(context).scale(1);
          final compact = math.max(120.0, safeTop + 72 * scale);
          final expanded = math.max(
            constraints.maxHeight * .5,
            safeTop +
                322 * scale +
                (state.event.focus.sessions.length > 1 ? 35 : 0),
          );
          return CustomScrollView(
            controller: controller,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPersistentHeader(
                pinned: true,
                delegate: RedHorizonCover(
                  state: state,
                  format: format,
                  top: safeTop,
                  expanded: expanded,
                  compact: compact,
                  clock: clock,
                  unconfirmedNext: unconfirmedNext,
                  artwork: coverArt,
                  onOpen: () => openGrandPrix(state.event.round),
                  onSettings: () => context.openSettings(),
                  onAppearance: () => _changeAppearance(context, ref),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 14, bottom: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (showMock)
                        Padding(
                          padding: _gutter,
                          child: const MockDataBanner(),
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
                        Padding(
                          padding: _gutter,
                          child: HorizonRaceStrip(
                            key: ValueKey<int>(season),
                            state: state,
                            format: format,
                            onRound: openGrandPrix,
                            onCalendar: () =>
                                _goToBranch(context, RoutePaths.calendar),
                          ),
                        ),
                        if (!omitUpcoming &&
                            state.upcoming.availability ==
                                HomeModuleAvailability.availableEmpty)
                          Padding(
                            padding: _gutter.copyWith(top: 6),
                            child: Text(
                              l10n.homeNoUpcomingEvents,
                              style: context.type.label(11),
                            ),
                          ),
                        const SizedBox(height: _sectionGap),
                      ],
                      if (state.latestResult case final latest?) ...[
                        Padding(
                          padding: _gutter,
                          child: HomeLatestResultCard(
                            module: latest,
                            format: format,
                            hasTicker: hasTicker,
                            onOpen: () => openGrandPrix(latest.round),
                          ),
                        ),
                        if (hasTicker)
                          Padding(
                            padding: _gutter.copyWith(top: 8),
                            child: HorizonRaceTicker(
                              result: classification,
                              winnerId: latest.winner?.driverId,
                              format: format,
                              onOpen: () => openGrandPrix(latest.round),
                            ),
                          ),
                        const SizedBox(height: _sectionGap),
                      ],
                      Padding(
                        padding: _gutter,
                        child: HorizonChampionshipGrid(
                          format: format,
                          drivers: HomeChampionshipSummary([
                            for (final row in state.driverStandings)
                              (
                                id: row.driverId,
                                position: row.position,
                                points: row.points,
                                name: row.driverShortCode ?? row.driverName,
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
                          onDrivers: () => _goToBranch(
                            context,
                            RoutePaths.standingsDrivers(season),
                          ),
                          onConstructors: openConstructors,
                          onDriver: (id) => context.openEntity(
                            RoutePaths.driver(id),
                            season: season,
                          ),
                          onConstructor: (id) => context.openEntity(
                            RoutePaths.constructor(id),
                            season: season,
                          ),
                          driverFallback: HomeLeaderCard(
                            cardKey: 'home-driver-leader',
                            championshipLabel: l10n.homeDriversLeaderTitle,
                            standingsLabel: l10n.driverViewStandings,
                            module: state.driverLeader,
                            format: format,
                            illustration: HomeLeaderIllustration.portrait,
                            artwork: driverPortrait,
                            portrait: driverPortraitResolver,
                            onOpenStandings: () => _goToBranch(
                              context,
                              RoutePaths.standingsDrivers(season),
                            ),
                            onOpenEntity: (String id) => context.openEntity(
                              RoutePaths.driver(id),
                              season: season,
                            ),
                            openEntitySemanticLabel: l10n.homeOpenDriver,
                          ),
                          constructorFallback: HomeLeaderCard(
                            cardKey: 'home-team-leader',
                            championshipLabel: l10n.homeTeamsLeaderTitle,
                            standingsLabel: l10n.teamViewStandings,
                            module: state.teamLeader,
                            format: format,
                            illustration: HomeLeaderIllustration.car,
                            artwork: constructorArt,
                            onOpenStandings: openConstructors,
                            onOpenEntity: (String id) => context.openEntity(
                              RoutePaths.constructor(id),
                              season: season,
                            ),
                            openEntitySemanticLabel: l10n.homeOpenTeam,
                          ),
                        ),
                      ),
                      const SizedBox(height: _sectionGap),

                      // --- Upcoming events ----------------------------------------------
                      if (state.calendar.isEmpty && !omitUpcoming) ...<Widget>[
                        HomeUpcomingSection(
                          module: state.upcoming,
                          format: format,
                          onOpen: (CalendarEntry entry) =>
                              openGrandPrix(entry.round),
                          onOpenCalendar: () =>
                              _goToBranch(context, RoutePaths.calendar),
                        ),
                        const SizedBox(height: _sectionGap),
                      ],

                      Padding(padding: _gutter, child: const _HomeQuickLinks()),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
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
        padding: const EdgeInsets.only(bottom: 24),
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
          const SizedBox(height: 8),
          Padding(padding: _gutter, child: const _HomeQuickLinks()),
        ],
      ),
    );
  }
}

/// Shortcuts to the Explore categories. They stay useful in an empty or partial
/// season; each destination owns its own loading and empty states.
class _HomeQuickLinks extends StatelessWidget {
  const _HomeQuickLinks();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return HomeExploreStrip(
      links: <HomeExploreLink>[
        HomeExploreLink(
          key: 'home-quick-drivers',
          label: l10n.exploreDrivers,
          semanticLabel: l10n.homeOpenDrivers,
          glyph: GvPrimerGlyph.driver,
          onOpen: () => _goToBranch(context, RoutePaths.exploreDrivers()),
        ),
        HomeExploreLink(
          key: 'home-quick-teams',
          label: l10n.exploreTeams,
          semanticLabel: l10n.homeOpenTeams,
          glyph: GvPrimerGlyph.team,
          onOpen: () => _goToBranch(context, RoutePaths.exploreTeams()),
        ),
        HomeExploreLink(
          key: 'home-quick-circuits',
          label: l10n.exploreCircuits,
          semanticLabel: l10n.homeOpenCircuits,
          glyph: GvPrimerGlyph.circuit,
          onOpen: () => _goToBranch(context, RoutePaths.exploreCircuits()),
        ),
      ],
    );
  }
}

/// Pull-to-refresh in Primer roles: the accent spinner on the band.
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
      padding: const EdgeInsets.only(bottom: 24),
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
      padding: const EdgeInsets.only(bottom: 24),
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
                SizedBox(height: _sectionGap),
                HorizonSkeleton(width: 180, height: 24),
                SizedBox(height: 14),
                HorizonSkeleton(height: 96),
                SizedBox(height: _sectionGap),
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
/// Calendar, Standings and Explore live **inside** the bottom-navigation shell,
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
