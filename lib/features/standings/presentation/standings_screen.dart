import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/entity_navigation.dart';
import '../../../app/router/route_paths.dart';
import '../../../core/media/media_image_loader.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../shared/application/providers.dart';
import '../../shared/domain/entities/season_media.dart';
import '../../shared/domain/entities/standing_entry.dart';
import '../../shared/domain/media/media_presentation.dart';
import '../../shared/domain/media/media_variant_selector.dart';
import '../../shared/presentation/domain_status.dart';
import '../../shared/presentation/season_media_art.dart';
import '../../shared/presentation/widgets/primer_pinned_header_layout.dart';
import '../application/standings_providers.dart';
import '../application/standings_state.dart';
import '../application/standings_ui_state.dart';
import 'standings_row_view.dart';
import 'widgets/constructor_classification_row.dart';
import 'widgets/constructor_standings_card.dart';
import 'widgets/driver_classification_row.dart';
import 'widgets/driver_standings_card.dart';
import 'widgets/standings_header.dart';
import 'widgets/standings_status_block.dart';
import 'widgets/standings_table.dart';

/// The Standings branch, in Primer V2 (Step 55C.5): the drivers' and
/// constructors' championship tables for the resolved season, read from Drift
/// in their delivered order, with a featured first card and compact livery cards.
///
/// The title row, the season row and the championship selector are pinned
/// above the selected table; that table's freshness caption, provisional
/// caption and notices scroll with its rows (see [StandingsHeader] for the
/// header budget, which is not applied).
///
/// The screen never launches a refresh of its own — neither when it is built nor
/// when the selector changes — because startup and foreground synchronization of
/// the current-season core set belong to the application coordinator (ADR 0015).
/// Pull-to-refresh and the header action go through the coordinator's manual
/// current-season entry point, or, on a historical season route, through one
/// focused refresh of exactly the selected championship's own resource.
///
/// [season] is absent at the branch root (`/standings`), which resolves the
/// locally current season; the explicit deep-link routes supply their own
/// validated season and the championship they encode.
class StandingsScreen extends ConsumerStatefulWidget {
  const StandingsScreen({super.key, this.championship, this.season});

  /// The championship encoded by an explicit route, or `null` at the
  /// season-agnostic branch root (which uses the session selection).
  final StandingsChampionship? championship;

  /// The exact validated route season, or `null` at the branch root.
  final int? season;

  @override
  ConsumerState<StandingsScreen> createState() => _StandingsScreenState();
}

class _StandingsScreenState extends ConsumerState<StandingsScreen> {
  late final StandingsScope _scope = StandingsScope(
    routeSeason: widget.season,
    routeChampionship: widget.championship,
  );

  /// One controller per table — never shared — so the two lists keep genuinely
  /// independent positions.
  late final Map<StandingsChampionship, ScrollController> _controllers;

  @override
  void initState() {
    super.initState();
    final StandingsUiState ui = ref.read(standingsUiStateProvider);
    _controllers = <StandingsChampionship, ScrollController>{
      for (final StandingsChampionship c in StandingsChampionship.values)
        c: ScrollController(initialScrollOffset: ui.offsetFor(c, widget.season))
          ..addListener(() => _remember(c)),
    };
  }

  @override
  void dispose() {
    for (final ScrollController c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// Records a table's offset without rebuilding anything: the screen reads the
  /// remembered offsets once, and a Drift emission or a background refresh never
  /// resets a list.
  void _remember(StandingsChampionship championship) {
    final ScrollController controller = _controllers[championship]!;
    if (!controller.hasClients) return;
    ref
        .read(standingsUiStateProvider.notifier)
        .rememberOffset(
          championship: championship,
          season: ref.read(standingsStateProvider(_scope)).season,
          offset: controller.offset,
        );
  }

  /// A selector change is presentation only: it never produces a request.
  ///
  /// At the branch root the season-agnostic location is preserved. On an explicit
  /// season route the sibling route replaces the current page, so repeated
  /// switching can never build a Drivers → Constructors → Drivers stack.
  void _select(StandingsChampionship championship) {
    ref.read(standingsUiStateProvider.notifier).select(championship);
    final int? season = widget.season;
    if (season == null) return;
    if (widget.championship == championship) return;
    context.go(
      championship == StandingsChampionship.drivers
          ? RoutePaths.standingsDrivers(season)
          : RoutePaths.standingsConstructors(season),
    );
  }

  Future<void> _refresh(StandingsChampionship selected) =>
      ref.read(standingsControllerProvider(_scope).notifier).refresh(selected);

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StandingsScreenState state = ref.watch(
      standingsStateProvider(_scope),
    );
    final StandingsChampionship selected = state.selected;
    final int? season = state.season;
    final bool showMock = ref.watch(usesMockDataProvider);
    return Scaffold(
      backgroundColor: GvAppSurfaces.page(context.gvPrimer),
      body: SafeArea(
        // Step 55C.15R: the header stays pinned unless it would leave the
        // list less than two targets (a short viewport at large text with the
        // strip and the 2 x 2 navigation); then it scrolls with the page.
        child: PrimerPinnedHeaderLayout(
          header: StandingsHeader(
            season: season == null ? null : l10n.seasonLabel('$season'),
            selected: selected,
            onSelect: _select,
            onOpenSettings: () => context.openSettings(),
          ),
          body: switch (selected) {
            StandingsChampionship.drivers => _DriversTable(
              state: state.drivers,
              controller: _controllers[StandingsChampionship.drivers]!,
              showMock: showMock,
              onRefresh: () => _refresh(StandingsChampionship.drivers),
            ),
            StandingsChampionship.constructors => _ConstructorsTable(
              state: state.constructors,
              controller: _controllers[StandingsChampionship.constructors]!,
              showMock: showMock,
              onRefresh: () => _refresh(StandingsChampionship.constructors),
            ),
          },
        ),
      ),
    );
  }
}

typedef DriverStandingPortraitKey = ({
  int season,
  String driverId,
  String constructorId,
});

/// Review overrides for season- and team-matched driver portraits. Production
/// slots fall back to the persisted season media catalog (ADR 0032 D8).
final driverStandingsPortraitsProvider =
    Provider<Map<DriverStandingPortraitKey, MediaImageRequest>>(
      (Ref ref) => const {},
    );

class _DriversTable extends ConsumerWidget {
  const _DriversTable({
    required this.state,
    required this.controller,
    required this.showMock,
    required this.onRefresh,
  });

  final StandingsTableState<DriverStandingEntry> state;
  final ScrollController controller;
  final bool showMock;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StandingsFormatter format = _formatter(context);
    final String pointsUnit = format.pointsUnit;
    final portraits = ref.watch(driverStandingsPortraitsProvider);
    final SeasonMediaCatalog? catalog = switch (state) {
      StandingsReady<DriverStandingEntry>(:final int season) =>
        watchSeasonMediaCatalog(ref, season),
      _ => null,
    };
    return switch (state) {
      StandingsLoading<DriverStandingEntry>() => const StandingsSkeleton(),
      StandingsFirstLoadError<DriverStandingEntry>(
        :final StandingsFailure failure,
      ) =>
        _firstLoadError(
          l10n,
          failure,
          resourceTitle: l10n.standingsDriversErrorTitle,
          onRetry: onRefresh,
        ),
      StandingsEmpty<DriverStandingEntry>(
        :final bool isStale,
        :final bool refreshing,
        :final StandingsFailure? refreshError,
      ) =>
        StandingsEmptyTable(
          title: l10n.standingsDriversEmptyTitle,
          message: l10n.standingsDriversEmptyMessage,
          status: StandingsStatusBlock(
            stale: isStale,
            refreshing: refreshing,
            failed: refreshError != null,
            showMock: showMock,
          ),
          onRefresh: onRefresh,
        ),
      StandingsReady<DriverStandingEntry>(
        :final int season,
        :final List<DriverStandingEntry> rows,
        :final StandingsProvisionalSummary provisional,
        :final bool isStale,
        :final bool refreshing,
        :final StandingsFailure? refreshError,
      ) =>
        StandingsList(
          keyPrefix: 'driver-standing',
          storageKey: 'standings-drivers',
          controller: controller,
          onRefresh: onRefresh,
          status: StandingsStatusBlock(
            stale: isStale,
            refreshing: refreshing,
            failed: refreshError != null,
            showMock: showMock,
            provisional: provisional == StandingsProvisionalSummary.provisional,
          ),
          rows: _driverRowViews(format, rows, provisional),
          // The leader card, then one neutral classification panel.
          gapBefore: (int index) => switch (index) {
            0 => 2,
            1 => 14,
            _ => 0,
          },
          cardBuilder: (int index, StandingsRowView row, VoidCallback open) {
            final DriverStandingEntry entry = rows[index];
            final GvPortraitResolver? portrait = _portraitResolver(
              context,
              review: portraits,
              catalog: catalog,
              season: season,
              entry: entry,
            );
            return index == 0
                ? DriverStandingsCard(
                    row: row,
                    team: entry.constructorName,
                    wins: format.wins(entry.wins),
                    pointsUnit: pointsUnit,
                    onOpen: open,
                    portrait: portrait,
                  )
                : DriverClassificationRow(
                    row: row,
                    team: entry.constructorName,
                    pointsUnit: pointsUnit,
                    onOpen: open,
                    first: index == 1,
                    last: index == rows.length - 1,
                    portrait: portrait,
                  );
          },
          // The table's exact season travels with the entity, so a historical
          // route opens that season's profile rather than the current one.
          onOpen: (String id) =>
              context.openEntity(RoutePaths.driver(id), season: season),
        ),
    };
  }
}

/// The portrait of [entry]'s exact (season, driver, team), resolved at the
/// width its frame needs: a review override first, then the season catalog.
/// `null` when the standing names no team or no image exists.
GvPortraitResolver? _portraitResolver(
  BuildContext context, {
  required Map<DriverStandingPortraitKey, MediaImageRequest> review,
  required SeasonMediaCatalog? catalog,
  required int season,
  required DriverStandingEntry entry,
}) {
  final String? constructorId = entry.constructorId;
  if (constructorId == null) return null;
  final MediaImageRequest? override =
      review[(
        season: season,
        driverId: entry.driverId,
        constructorId: constructorId,
      )];
  final MediaPresentation? asset = catalogDriverPortrait(
    catalog,
    driverId: entry.driverId,
    constructorId: constructorId,
  );
  if (override == null && asset == null) return null;
  return (double width) =>
      override ??
      seasonArtRequest(
        context,
        asset,
        role: width > 200 ? MediaDisplayRole.detail : MediaDisplayRole.card,
        logicalWidth: width,
      );
}

/// Artwork requests must match both the constructor and the standings season.
/// The review harness supplies local art through an override; production slots
/// fall back to the persisted season media catalog (ADR 0032 D8), and to the
/// livery surface alone when the season has no car.
final constructorStandingsArtProvider =
    Provider<Map<({int season, String constructorId}), MediaImageRequest>>(
      (Ref ref) => const {},
    );

class _ConstructorsTable extends ConsumerWidget {
  const _ConstructorsTable({
    required this.state,
    required this.controller,
    required this.showMock,
    required this.onRefresh,
  });

  final StandingsTableState<ConstructorStandingEntry> state;
  final ScrollController controller;
  final bool showMock;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final artwork = ref.watch(constructorStandingsArtProvider);
    final SeasonMediaCatalog? catalog = switch (state) {
      StandingsReady<ConstructorStandingEntry>(:final int season) =>
        watchSeasonMediaCatalog(ref, season),
      _ => null,
    };
    final String pointsUnit = _formatter(context).pointsUnit;
    bool? reserveCarSlot;
    List<StandingsRowView>? classification;
    return switch (state) {
      StandingsLoading<ConstructorStandingEntry>() => const StandingsSkeleton(),
      StandingsFirstLoadError<ConstructorStandingEntry>(
        :final StandingsFailure failure,
      ) =>
        _firstLoadError(
          l10n,
          failure,
          resourceTitle: l10n.standingsConstructorsErrorTitle,
          onRetry: onRefresh,
        ),
      StandingsEmpty<ConstructorStandingEntry>(
        :final bool isStale,
        :final bool refreshing,
        :final StandingsFailure? refreshError,
      ) =>
        StandingsEmptyTable(
          title: l10n.standingsConstructorsEmptyTitle,
          message: l10n.standingsConstructorsEmptyMessage,
          status: StandingsStatusBlock(
            stale: isStale,
            refreshing: refreshing,
            failed: refreshError != null,
            showMock: showMock,
          ),
          onRefresh: onRefresh,
        ),
      StandingsReady<ConstructorStandingEntry>(
        :final int season,
        :final List<ConstructorStandingEntry> rows,
        :final StandingsProvisionalSummary provisional,
        :final bool isStale,
        :final bool refreshing,
        :final StandingsFailure? refreshError,
      ) =>
        StandingsList(
          keyPrefix: 'constructor-standing',
          storageKey: 'standings-constructors',
          controller: controller,
          onRefresh: onRefresh,
          status: StandingsStatusBlock(
            stale: isStale,
            refreshing: refreshing,
            failed: refreshError != null,
            showMock: showMock,
            provisional: provisional == StandingsProvisionalSummary.provisional,
          ),
          rows: _constructorRowViews(context, rows, provisional),
          // The leader card, then one neutral classification panel.
          gapBefore: (int index) => switch (index) {
            0 => 2,
            1 => 14,
            _ => 0,
          },
          cardBuilder: (int index, StandingsRowView row, VoidCallback open) {
            MediaImageRequest? carFor(String constructorId, bool leader) =>
                artwork[(season: season, constructorId: constructorId)] ??
                seasonArtRequest(
                  context,
                  catalogConstructorArt(catalog, constructorId: constructorId),
                  role: leader
                      ? MediaDisplayRole.card
                      : MediaDisplayRole.thumbnail,
                  logicalWidth: leader
                      ? ConstructorStandingsCard.carMaxWidth
                      : ConstructorClassificationRow.carMaxWidth,
                );
            final MediaImageRequest? car = carFor(row.entityId, index == 0);
            if (index == 0) {
              return ConstructorStandingsCard(
                row: row,
                pointsUnit: pointsUnit,
                artwork: car,
                onOpen: open,
              );
            }
            // One slot decision for the whole classification, so names and
            // figures align whether or not a given team has a car.
            final bool reserveCar = reserveCarSlot ??= rows
                .skip(1)
                .any(
                  (ConstructorStandingEntry e) =>
                      carFor(e.constructorId, false) != null,
                );
            final List<StandingsRowView> table = classification ??=
                _constructorRowViews(
                  context,
                  rows,
                  provisional,
                ).skip(1).toList(growable: false);
            return ConstructorClassificationRow(
              row: row,
              tableNames: <String>[
                for (final StandingsRowView r in table) r.name,
              ],
              tablePoints: <String>[
                for (final StandingsRowView r in table) r.points,
              ],
              pointsUnit: pointsUnit,
              car: car,
              reserveCar: reserveCar,
              first: index == 1,
              last: index == rows.length - 1,
              onOpen: open,
            );
          },
          onOpen: (String id) =>
              context.openEntity(RoutePaths.constructor(id), season: season),
        ),
    };
  }
}

/// The first-load error of one table: an unresolved season, or this table's
/// own resource failing, with the retry targeting exactly that table.
Widget _firstLoadError(
  AppLocalizations l10n,
  StandingsFailure failure, {
  required String resourceTitle,
  required Future<void> Function() onRetry,
}) => StandingsErrorTable(
  title: switch (failure.cause) {
    StandingsFailureCause.seasonUnresolved =>
      l10n.standingsSeasonUnavailableTitle,
    StandingsFailureCause.resourceFailed => resourceTitle,
  },
  message: failure.failure == null
      ? l10n.standingsSeasonUnavailableMessage
      : failureMessage(l10n, failure.failure!),
  onRetry: onRetry,
);

List<StandingsRowView> _driverRowViews(
  StandingsFormatter format,
  List<DriverStandingEntry> rows,
  StandingsProvisionalSummary provisional,
) {
  final bool tied = hasTiedLeaders(
    rows.map((DriverStandingEntry r) => r.position),
  );
  final bool mark = marksRowsProvisional(provisional);
  return rows
      .map(
        (DriverStandingEntry r) => driverRowView(
          r,
          format: format,
          markProvisional: mark,
          tiedLeaders: tied,
        ),
      )
      .toList(growable: false);
}

List<StandingsRowView> _constructorRowViews(
  BuildContext context,
  List<ConstructorStandingEntry> rows,
  StandingsProvisionalSummary provisional,
) {
  final StandingsFormatter format = _formatter(context);
  final bool tied = hasTiedLeaders(
    rows.map((ConstructorStandingEntry r) => r.position),
  );
  final bool mark = marksRowsProvisional(provisional);
  return rows
      .map(
        (ConstructorStandingEntry r) => constructorRowView(
          r,
          format: format,
          markProvisional: mark,
          tiedLeaders: tied,
        ),
      )
      .toList(growable: false);
}

StandingsFormatter _formatter(BuildContext context) => StandingsFormatter(
  AppLocalizations.of(context),
  Localizations.localeOf(context).toLanguageTag(),
);
