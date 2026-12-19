import 'package:flutter/material.dart';

import '../../../../core/theme/red_horizon/data_state.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../shared/domain/entities/home_dashboard.dart';
import '../../application/home_state.dart';

/// One Home notice: its cause (which picks the VS-4 icon) and its words.
@immutable
class HomeNoticeSpec {
  const HomeNoticeSpec(this.cause, this.message);

  final GvPrimerNoticeCause cause;
  final String message;

  @override
  bool operator ==(Object other) =>
      other is HomeNoticeSpec &&
      other.cause == cause &&
      other.message == message;

  @override
  int get hashCode => Object.hash(cause, message);

  @override
  String toString() => 'HomeNoticeSpec($cause, $message)';
}

/// The notices a ready Home shows, in order (N-1, N-2, N-3, N-7, VS-4).
///
/// Presentation only, derived from the existing state; nothing here changes
/// how failure, freshness or availability are computed.
///
/// - **Outcome, then freshness** (N-1): a refresh failure never hides stale
///   data; at most one notice of each.
/// - **Combined (N-2)** only when the failure and the staleness concern the
///   same content: the Home resource failed and every stale section is Home's
///   own (its snapshot, or the featured event it supplied). Staleness of any
///   other resource is an aggregate, so the two notices stay separate.
/// - **Completeness (N-3, rule 4):** each unavailable module states it in
///   place; the aggregate "Some information is unavailable" (help icon, O-2)
///   appears only when no other notice does.
/// - Per-standings-table failures add no notice (N-7); a stale table is
///   still covered by the aggregate stale notice.
List<HomeNoticeSpec> homeReadyNotices(HomeReady state, AppLocalizations l10n) {
  final bool failed = state.refreshError != null || state.sportingRefreshFailed;
  final bool eventIsHome =
      state.event.focus.source == HomeFocusSource.homeSnapshot;
  final bool homeStale =
      state.homeProvenance.isStale ||
      (eventIsHome && state.event.provenance.isStale);
  final bool otherStale = <HomeSectionFreshness?>[
    if (!eventIsHome) state.event.provenance,
    state.event.programmeProvenance,
    state.driverLeader.provenance,
    state.teamLeader.provenance,
    state.latestResult?.provenance,
    state.latestResult?.resultProvenance,
    state.upcoming.provenance,
  ].any((HomeSectionFreshness? s) => s?.isStale ?? false);
  final bool stale = state.hasStaleSection;

  if (state.refreshError != null &&
      !state.sportingRefreshFailed &&
      stale &&
      homeStale &&
      !otherStale) {
    return <HomeNoticeSpec>[
      HomeNoticeSpec(GvPrimerNoticeCause.failure, l10n.homeUpdateFailedStale),
    ];
  }
  final List<HomeNoticeSpec> notices = <HomeNoticeSpec>[
    if (failed)
      HomeNoticeSpec(GvPrimerNoticeCause.failure, l10n.homeUpdateFailed),
    if (stale)
      HomeNoticeSpec(
        GvPrimerNoticeCause.stale,
        l10n.homeSomeInformationOutdated,
      ),
  ];
  if (notices.isEmpty && state.isPartial) {
    notices.add(
      HomeNoticeSpec(
        GvPrimerNoticeCause.incomplete,
        l10n.homeSomeInformationUnavailable,
      ),
    );
  }
  return notices;
}

/// The notices of a valid season with no events. Both facts concern the one
/// Home resource, so a failure over stale data is the combined notice (N-2).
List<HomeNoticeSpec> homeSeasonEmptyNotices(
  HomeSeasonEmpty state,
  AppLocalizations l10n,
) {
  final bool failed = state.refreshError != null;
  final bool stale = state.provenance.isStale;
  if (failed && stale) {
    return <HomeNoticeSpec>[
      HomeNoticeSpec(GvPrimerNoticeCause.failure, l10n.homeUpdateFailedStale),
    ];
  }
  return <HomeNoticeSpec>[
    if (failed)
      HomeNoticeSpec(GvPrimerNoticeCause.failure, l10n.homeUpdateFailed),
    if (stale) HomeNoticeSpec(GvPrimerNoticeCause.stale, l10n.homeCachedNotice),
  ];
}

/// Stacked notices, each its own polite live region.
class HomeNotices extends StatelessWidget {
  const HomeNotices({
    super.key,
    required this.notices,
    this.onRetry,
    this.freshness = const [],
  });

  final List<HomeNoticeSpec> notices;
  final VoidCallback? onRetry;
  final List<(String, HomeSectionFreshness)> freshness;

  void _details(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final dates = MaterialLocalizations.of(context);
    String instant(DateTime value) {
      final local = value.toLocal();
      return '${dates.formatMediumDate(local)} · '
          '${dates.formatTimeOfDay(TimeOfDay.fromDateTime(local))}';
    }

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final (label, record) in freshness)
              if (record.lastSuccessAt != null ||
                  record.sourceUpdatedAt != null) ...[
                ListTile(title: Text(label)),
                if (record.sourceUpdatedAt case final value?)
                  ListTile(
                    title: Text(l10n.horizonSourceUpdated),
                    subtitle: Text(instant(value)),
                  ),
                if (record.lastSuccessAt case final value?)
                  ListTile(
                    title: Text(l10n.horizonLastCheck),
                    subtitle: Text(instant(value)),
                  ),
              ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    key: const ValueKey<String>('home-notice'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      for (int i = 0; i < notices.length; i++) ...<Widget>[
        if (i > 0) const SizedBox(height: 12),
        HorizonDataNotice(
          key: ValueKey<String>('home-notice-${notices[i].cause.name}'),
          icon: switch (notices[i].cause) {
            GvPrimerNoticeCause.failure => Icons.sync_problem,
            GvPrimerNoticeCause.stale => Icons.schedule,
            GvPrimerNoticeCause.incomplete => Icons.help_outline,
          },
          message: notices[i].message,
          onRetry: notices[i].cause == GvPrimerNoticeCause.failure
              ? onRetry
              : null,
          retryLabel: AppLocalizations.of(context).retry,
          onDetails:
              i == 0 &&
                  freshness.any(
                    (section) =>
                        section.$2.lastSuccessAt != null ||
                        section.$2.sourceUpdatedAt != null,
                  )
              ? () => _details(context)
              : null,
          detailsLabel: AppLocalizations.of(context).horizonDataDetails,
        ),
      ],
    ],
  );
}
