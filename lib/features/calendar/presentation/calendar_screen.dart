import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router/entity_navigation.dart';
import '../../../app/router/route_paths.dart';
import '../../../core/api/errors/api_failure.dart';
import '../../../core/media/media_image_loader.dart';
import '../../../core/preferences/preference_values.dart';
import '../../../core/preferences/preferences_providers.dart';
import '../../../core/preferences/preferences_repository.dart';
import '../../../core/theme/red_horizon/data_state.dart';
import '../../../core/theme/red_horizon/red_horizon.dart';
import '../../../core/time/session_time_scope.dart';
import '../../../core/widgets/gv_primer_states.dart' show GvPrimerLoading;
import '../../../l10n/app_localizations.dart';
import '../../home/application/home_providers.dart';
import '../../shared/application/providers.dart';
import '../../shared/domain/entities/enums.dart';
import '../../shared/domain/entities/race_result.dart';
import '../../shared/domain/relevant_event.dart';
import '../../shared/presentation/widgets/mock_data_banner.dart';
import '../application/atlas_selection.dart';
import '../application/calendar_providers.dart';
import '../application/calendar_state.dart';
import '../application/grand_prix_detail_providers.dart';
import 'atlas/atlas_facts.dart';
import 'atlas/atlas_link.dart';
import 'atlas/geo/geo_data.dart';
import 'atlas/kit.dart';
import 'atlas/season_atlas.dart';

final atlasGeographyProvider = FutureProvider<GeoData>((ref) => GeoData.load());
final _emptyGeography = GeoData.empty();

/// Existing review injection for edition-specific art in the entity routes.
final calendarCircuitArtProvider =
    Provider<
      Map<({int season, int round, String circuitId}), MediaImageRequest>
    >((ref) => const {});

/// Season Atlas lives at the existing Calendar branch root. All sporting
/// data comes from local streams; the only refresh action calls Calendar's
/// existing manual sync entry point.
class CalendarScreen extends ConsumerWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final calendar = ref.watch(calendarStateProvider);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: RedHorizon(child: _AtlasContent(calendar: calendar)),
    );
  }
}

class _AtlasContent extends ConsumerWidget {
  const _AtlasContent({required this.calendar});

  final CalendarState calendar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final brightness = Theme.of(context).brightness;
    final environment = ref.watch(appEnvironmentProvider);
    final labels = [
      if (!environment.isProduction) environment.label,
      if (kDebugMode) 'DEBUG',
    ];
    final buildLabel = labels.isEmpty ? null : labels.join(' / ');
    Future<void> refresh() =>
        ref.read(calendarControllerProvider.notifier).refresh();
    Future<void> appearance() async {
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
        ).showSnackBar(SnackBar(content: Text(l10n.settingsSaveFailed)));
      }
    }

    Widget? notice({
      bool refreshing = false,
      CalendarFailure? failure,
      bool stale = false,
    }) {
      final offline =
          failure?.failure?.kind == ApiFailureKind.networkUnavailable;
      if (failure != null || stale || refreshing) {
        return HorizonDataNotice(
          icon: failure != null
              ? (offline ? Icons.cloud_off_outlined : Icons.sync_problem)
              : stale
              ? Icons.schedule
              : Icons.sync,
          message: failure != null
              ? (stale
                    ? l10n.refreshFailedStaleNotice
                    : l10n.refreshFailedNotice)
              : stale
              ? l10n.offlineStaleNotice
              : l10n.standingsRefreshingLabel,
          onRetry: refreshing ? null : refresh,
          retryLabel: refreshing
              ? null
              : (failure == null ? 'Refresh' : l10n.retry),
        );
      }
      return null;
    }

    Widget placeholder(Widget content, {Widget? status}) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Column(
          children: [
            // 64 dp at default text, taller when larger text needs it.
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Season atlas',
                          style: context.type
                              .display(DisplayRole.section)
                              .copyWith(fontSize: 18),
                        ),
                        if (buildLabel != null)
                          Text(buildLabel, style: context.type.label(7.5)),
                      ],
                    ),
                  ),
                  AtlasControl(onTheme: appearance),
                ],
              ),
            ),
            ?status,
            Expanded(child: Center(child: content)),
          ],
        ),
      ),
    );

    Widget loading() => placeholder(
      GvPrimerLoading(
        semanticLabel: l10n.a11yLoading,
        child: const HorizonSkeleton(height: 250),
      ),
    );

    switch (calendar) {
      case CalendarLoading():
        return loading();
      case CalendarFirstLoadError(:final failure):
        final offline =
            failure.failure?.kind == ApiFailureKind.networkUnavailable;
        return placeholder(
          HorizonDataMessage(
            icon: offline
                ? Icons.cloud_off_outlined
                : Icons.event_busy_outlined,
            title: failure.cause == CalendarFailureCause.seasonUnresolved
                ? l10n.calendarSeasonUnavailableTitle
                : l10n.calendarErrorTitle,
            message: offline
                ? l10n.errorOffline
                : failure.cause == CalendarFailureCause.seasonUnresolved
                ? l10n.calendarSeasonUnavailableMessage
                : l10n.errorGeneric,
            action: TextButton(onPressed: refresh, child: Text(l10n.retry)),
          ),
        );
      case CalendarEmpty(
        :final refreshing,
        :final refreshError,
        :final isStale,
      ):
        return placeholder(
          HorizonDataMessage(
            icon: Icons.event_available_outlined,
            title: l10n.calendarEmptyTitle,
            message: l10n.calendarEmptyMessage,
            action: TextButton(
              onPressed: refreshing ? null : refresh,
              child: const Text('Refresh'),
            ),
          ),
          status: notice(
            refreshing: refreshing,
            failure: refreshError,
            stale: isStale,
          ),
        );
      case final CalendarReady ready:
        final geography = ref.watch(atlasGeographyProvider);
        if (geography.isLoading && !geography.hasValue) {
          return loading();
        }
        final configuredRound = ref.watch(atlasSelectionProvider);
        final clock = ref.watch(clockProvider)();
        final events = ready.events;
        final preferred = configuredRound?.season == ready.season
            ? events
                  .where((entry) => entry.round == configuredRound?.round)
                  .firstOrNull
            : null;
        final candidate = ready.relevant?.event;
        final initial =
            preferred ??
            events
                .where(
                  (entry) =>
                      entry.id == candidate?.id &&
                      (candidate?.status == EventStatus.inProgress ||
                          (hasRaceSchedule(entry.grandPrix) &&
                              !hasElapsedRaceSchedule(entry.grandPrix, clock))),
                )
                .firstOrNull ??
            events
                .where(
                  (entry) =>
                      hasElapsedRaceSchedule(entry.grandPrix, clock) ||
                      isEventSettled(entry.grandPrix),
                )
                .lastOrNull ??
            events.first;
        final cached = ref
            .watch(
              grandPrixResultsCacheProvider((
                season: ready.season,
                round: initial.round,
              )),
            )
            .value;
        final home = ref.watch(homeDashboardProvider).value;
        final homeRace = home?.seasonYear == ready.season
            ? home?.latestRaceResult
            : null;
        final results = <int, RaceResult>{
          for (final race in cached ?? const <RaceResult>[])
            if (race.sessionType == SessionType.race) race.round: race,
        };
        if (homeRace != null) {
          results.putIfAbsent(homeRace.round, () => homeRace);
        }
        final geo = geography.value ?? _emptyGeography;
        final facts = AtlasFacts(
          events: events,
          geo: geo,
          clock: clock,
          time: sessionTimePresenterOf(context, ref),
          results: results,
          relevant: ready.relevant,
        );
        final selected = facts.byNumber(initial.round)!;
        final mock = ref.watch(usesMockDataProvider);
        final status = notice(
          refreshing: ready.refreshing,
          failure: ready.refreshError,
          stale: ready.isStale,
        );
        final atlas = SeasonAtlas(
          key: ValueKey(('season-atlas', ready.season)),
          link: AtlasLink(
            facts: facts,
            geo: geo,
            round: selected,
            selectRound: (round) => ref
                .read(atlasSelectionProvider.notifier)
                .select(ready.season, round.round),
            open: (round) {
              ref
                  .read(atlasSelectionProvider.notifier)
                  .select(ready.season, round.round);
              context.openEntity(
                RoutePaths.grandPrix(season: ready.season, round: round.round),
                season: ready.season,
              );
            },
            onTheme: appearance,
            buildLabel: buildLabel,
          ),
          onRefresh: refresh,
          notice: mock ? const MockDataBanner() : status,
        );
        return LayoutBuilder(
          builder: (context, constraints) {
            const minimumHeight = 530.0;
            if (constraints.maxHeight >= minimumHeight) return atlas;
            return SingleChildScrollView(
              child: SizedBox(height: minimumHeight, child: atlas),
            );
          },
        );
    }
  }
}
