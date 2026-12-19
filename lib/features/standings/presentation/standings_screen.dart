import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/entity_navigation.dart';
import '../../../app/router/route_paths.dart';
import '../../../core/api/errors/api_failure.dart';
import '../../../core/media/media_image_loader.dart';
import '../../../core/preferences/preference_values.dart';
import '../../../core/preferences/preferences_providers.dart';
import '../../../core/preferences/preferences_repository.dart';
import '../../../core/theme/red_horizon/data_state.dart';
import '../../../core/theme/red_horizon/red_horizon.dart';
import '../../../core/widgets/gv_primer_states.dart' show GvPrimerLoading;
import '../../../l10n/app_localizations.dart';
import '../../shared/application/providers.dart';
import '../../shared/domain/entities/detail_views.dart';
import '../../shared/domain/entities/standing_entry.dart';
import '../../shared/presentation/domain_status.dart';
import '../../shared/presentation/widgets/mock_data_banner.dart';
import '../application/standings_providers.dart';
import '../application/standings_state.dart';
import '../application/standings_ui_state.dart';
import 'standings_row_view.dart';
import 'tower/standings_classification.dart';
import 'tower/standings_kit.dart' show StandingsLink;
import 'tower/standings_page.dart';

/// The season-agnostic branch and the existing explicit season routes use the
/// same local standings streams and sync controller.
class StandingsScreen extends ConsumerWidget {
  const StandingsScreen({super.key, this.championship, this.season});

  final StandingsChampionship? championship;
  final int? season;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scope = StandingsScope(
      routeSeason: season,
      routeChampionship: championship,
    );
    final state = ref.watch(standingsStateProvider(scope));
    final selected = state.selected;
    final l10n = AppLocalizations.of(context);
    final format = StandingsFormatter(
      l10n,
      Localizations.localeOf(context).toLanguageTag(),
    );
    final environment = ref.watch(appEnvironmentProvider);
    final buildLabels = [
      if (!environment.isProduction) environment.label,
      if (kDebugMode) 'DEBUG',
    ];
    final ui = ref.read(standingsUiStateProvider.notifier);
    final mode = ref.watch(
      standingsUiStateProvider.select((state) => state.mode),
    );
    final teams = selected == StandingsChampionship.constructors;

    void select(StandingsChampionship value) {
      ui.select(value);
      final routeSeason = season;
      if (routeSeason == null || value == selected) return;
      context.go(
        value == StandingsChampionship.drivers
            ? RoutePaths.standingsDrivers(routeSeason)
            : RoutePaths.standingsConstructors(routeSeason),
      );
    }

    Future<void> refresh() =>
        ref.read(standingsControllerProvider(scope).notifier).refresh(selected);

    Future<void> appearance() async {
      final result = await ref
          .read(appPreferencesProvider.notifier)
          .setTheme(
            Theme.of(context).brightness == Brightness.dark
                ? AppThemePreference.light
                : AppThemePreference.dark,
          );
      if (result == PreferenceWriteOutcome.failed && context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.settingsSaveFailed)));
      }
    }

    final tableState = teams ? state.constructors : state.drivers;
    final table = switch (tableState) {
      StandingsReady<ConstructorStandingEntry>() =>
        StandingsClassification.constructors(tableState, format),
      StandingsReady<DriverStandingEntry>(:final season) =>
        StandingsClassification.drivers(
          tableState,
          ref.watch(_standingsDriverRoster(season)).value ?? const [],
          format,
        ),
      _ => null,
    };
    final placeholder = switch (tableState) {
      StandingsLoading() => GvPrimerLoading(
        semanticLabel: l10n.a11yLoading,
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HorizonSkeleton(height: 168),
            SizedBox(height: 28),
            HorizonSkeleton(height: 54),
            SizedBox(height: 4),
            HorizonSkeleton(height: 54),
            SizedBox(height: 4),
            HorizonSkeleton(height: 54),
          ],
        ),
      ),
      StandingsFirstLoadError(:final failure) => HorizonDataMessage(
        icon: _offline(failure) ? Icons.cloud_off_outlined : Icons.sync_problem,
        title: failure.cause == StandingsFailureCause.seasonUnresolved
            ? l10n.standingsSeasonUnavailableTitle
            : teams
            ? l10n.standingsConstructorsErrorTitle
            : l10n.standingsDriversErrorTitle,
        message: failure.failure == null
            ? l10n.standingsSeasonUnavailableMessage
            : failureMessage(l10n, failure.failure!),
        action: TextButton(onPressed: refresh, child: Text(l10n.retry)),
      ),
      StandingsEmpty() => HorizonDataMessage(
        icon: Icons.leaderboard_outlined,
        title: teams
            ? l10n.standingsConstructorsEmptyTitle
            : l10n.standingsDriversEmptyTitle,
        message: teams
            ? l10n.standingsConstructorsEmptyMessage
            : l10n.standingsDriversEmptyMessage,
      ),
      StandingsReady() => null,
    };

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: RedHorizon(
        child: _StandingsViewport(
          key: ValueKey((state.season, selected)),
          table: table,
          tableState: tableState,
          showMock: ref.watch(usesMockDataProvider),
          placeholder: placeholder,
          mode: mode,
          onMode: (value) {
            if (value == mode) return;
            HapticFeedback.selectionClick();
            ui.setMode(value);
          },
          link: StandingsLink(
            season: state.season,
            championship: selected,
            format: format,
            onChampionship: select,
            openProfile: (id) => context.openEntity(
              teams ? RoutePaths.constructor(id) : RoutePaths.driver(id),
              season: state.season,
            ),
            onTheme: appearance,
            onRefresh: refresh,
            buildLabel: buildLabels.isEmpty ? null : buildLabels.join(' / '),
          ),
        ),
      ),
    );
  }
}

/// Adds verified numbers and names using just the already persisted roster.
final _standingsDriverRoster = StreamProvider.autoDispose
    .family<List<SeasonDriver>, int>(
      (ref, season) =>
          ref.watch(driverRepositoryProvider).watchSeasonDrivers(season),
    );

class _StandingsViewport extends ConsumerStatefulWidget {
  const _StandingsViewport({
    super.key,
    required this.link,
    required this.table,
    required this.tableState,
    required this.placeholder,
    required this.showMock,
    required this.mode,
    required this.onMode,
  });

  final StandingsLink link;
  final StandingsClassification? table;
  final StandingsTableState<Object?> tableState;
  final Widget? placeholder;
  final bool showMock;
  final StandingsMode mode;
  final ValueChanged<StandingsMode> onMode;

  @override
  ConsumerState<_StandingsViewport> createState() => _StandingsViewportState();
}

class _StandingsViewportState extends ConsumerState<_StandingsViewport> {
  late final ScrollController _scroll;

  @override
  void initState() {
    super.initState();
    final link = widget.link;
    _scroll = ScrollController(
      initialScrollOffset: ref
          .read(standingsUiStateProvider)
          .offsetFor(link.championship, link.season),
      keepScrollOffset: false,
    )..addListener(_rememberOffset);
  }

  void _rememberOffset() {
    final link = widget.link;
    ref
        .read(standingsUiStateProvider.notifier)
        .rememberOffset(
          championship: link.championship,
          season: link.season,
          offset: _scroll.offset,
        );
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (
      stale,
      refreshing,
      failure,
      provisional,
    ) = switch (widget.tableState) {
      StandingsReady(
        :final isStale,
        :final refreshing,
        :final refreshError,
        :final provisional,
      ) =>
        (
          isStale,
          refreshing,
          refreshError,
          provisional == StandingsProvisionalSummary.provisional,
        ),
      StandingsEmpty(:final isStale, :final refreshing, :final refreshError) =>
        (isStale, refreshing, refreshError, false),
      _ => (false, false, null, false),
    };
    final message = switch ((failure, stale, refreshing)) {
      (StandingsFailure(), true, _) => l10n.refreshFailedStaleNotice,
      (StandingsFailure(), false, _) => l10n.refreshFailedNotice,
      (null, _, true) => l10n.standingsRefreshingLabel,
      (null, true, false) => l10n.offlineStaleNotice,
      _ => null,
    };
    final partial =
        widget.table?.entries.any((entry) => entry.view.nameIsFallback) ??
        false;
    final notices = [
      if (message != null)
        HorizonDataNotice(
          icon: failure != null
              ? (_offline(failure)
                    ? Icons.cloud_off_outlined
                    : Icons.sync_problem)
              : refreshing
              ? Icons.sync
              : Icons.schedule,
          message: _offline(failure)
              ? '${l10n.errorOffline} $message'
              : message,
          onRetry: failure == null ? null : widget.link.onRefresh,
          retryLabel: l10n.retry,
        ),
      if (partial)
        HorizonDataNotice(
          icon: Icons.info_outline,
          message: 'Some competitor names are unavailable.',
        ),
      if (provisional)
        HorizonDataNotice(
          icon: Icons.flag_outlined,
          message: l10n.standingsProvisionalNotice,
        ),
      if (widget.showMock) const MockDataBanner(),
    ];
    return StandingsPage(
      link: widget.link,
      controller: _scroll,
      mode: widget.mode,
      onMode: widget.onMode,
      table: widget.table,
      placeholder: widget.placeholder,
      status: notices.isEmpty
          ? null
          : Column(
              children: [
                for (final (index, notice) in notices.indexed) ...[
                  if (index > 0) const SizedBox(height: 4),
                  notice,
                ],
              ],
            ),
    );
  }
}

bool _offline(StandingsFailure? failure) =>
    failure?.failure?.kind == ApiFailureKind.networkUnavailable;

/// Existing season-matched media overrides for the other entity surfaces.
typedef DriverStandingPortraitKey = ({
  int season,
  String driverId,
  String constructorId,
});

final driverStandingsPortraitsProvider =
    Provider<Map<DriverStandingPortraitKey, MediaImageRequest>>(
      (ref) => const {},
    );

final constructorStandingsArtProvider =
    Provider<Map<({int season, String constructorId}), MediaImageRequest>>(
      (ref) => const {},
    );
