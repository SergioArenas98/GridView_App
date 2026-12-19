import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/errors/api_failure.dart';
import '../../../../core/preferences/preference_values.dart';
import '../../../../core/preferences/preferences_providers.dart';
import '../../../../core/theme/red_horizon/data_state.dart';
import '../../../../core/theme/red_horizon/red_horizon.dart';
import '../../../../core/widgets/gv_primer_notice.dart';
import '../../../../core/widgets/gv_primer_states.dart' show GvPrimerLoading;
import '../../../../l10n/app_localizations.dart';
import '../../../calendar/application/calendar_providers.dart';
import '../../application/entity_detail_state.dart';
import '../../application/providers.dart';
import '../../domain/entities/enums.dart';
import '../domain_status.dart';
import '../widgets/primer_detail_notices.dart';

/// Shared Red Horizon profile chrome and resource states, for drivers and teams.
class ProfileScreen<P> extends ConsumerWidget {
  const ProfileScreen({
    super.key,
    required this.title,
    required this.backKey,
    required this.state,
    required this.retry,
    required this.ready,
  });

  final String title;
  final Key backKey;
  final EntityDetailState<P> state;
  final VoidCallback retry;
  final Widget Function(BuildContext, EntityDetailReady<P>) ready;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      RedHorizon(child: Builder(builder: (context) => _build(context, ref)));

  Widget _build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final strings = AppLocalizations.of(context);
    final environment = ref.watch(appEnvironmentProvider);
    final badge = [
      if (!environment.isProduction) environment.label,
      if (kDebugMode) 'DEBUG',
    ].join(' / ');
    Widget message(
      IconData icon,
      String title,
      String body, {
      bool canRetry = true,
    }) => Padding(
      padding: const EdgeInsets.all(19),
      child: HorizonDataMessage(
        icon: icon,
        title: title,
        message: body,
        action: canRetry
            ? TextButton(onPressed: retry, child: Text(strings.retry))
            : null,
      ),
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        leading: BackButton(key: backKey),
        titleSpacing: 4,
        excludeHeaderSemantics: true,
        toolbarHeight: (MediaQuery.textScalerOf(context).scale(18) * 1.1 + 20)
            .clamp(kToolbarHeight, double.infinity),
        title: Semantics(
          header: true,
          child: Text(
            title,
            style: context.type
                .display(DisplayRole.section)
                .copyWith(fontSize: 18, height: 1.1, letterSpacing: -.3),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        actions: [
          if (badge.isNotEmpty)
            Center(
              child: Text(badge, style: context.type.label(7, tracking: .7)),
            ),
          IconButton(
            tooltip: 'Appearance',
            icon: Icon(
              p.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
            onPressed: () => ref
                .read(appPreferencesProvider.notifier)
                .setTheme(
                  p.isDark ? AppThemePreference.light : AppThemePreference.dark,
                ),
          ),
        ],
        backgroundColor: Colors.transparent,
        foregroundColor: p.ink,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        systemOverlayStyle: p.isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),
      body: SafeArea(
        top: false,
        child: switch (state) {
          EntityDetailLoading<P>() => Padding(
            padding: const EdgeInsets.all(19),
            child: GvPrimerLoading(
              semanticLabel: strings.a11yLoading,
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  HorizonSkeleton(height: 182),
                  SizedBox(height: 12),
                  HorizonSkeleton(height: 112),
                ],
              ),
            ),
          ),
          EntityDetailSeasonUnavailable<P>() => message(
            Icons.info_outline,
            strings.detailSeasonUnavailableTitle,
            strings.detailSeasonUnavailableMessage,
          ),
          EntityDetailNotFound<P>() => message(
            Icons.person_off_outlined,
            strings.detailNotFoundTitle,
            strings.detailNotFoundMessage,
            canRetry: false,
          ),
          EntityDetailFirstLoadError<P>(:final failure) => message(
            failure.failure?.kind == ApiFailureKind.networkUnavailable
                ? Icons.cloud_off_outlined
                : Icons.sync_problem,
            strings.detailLoadErrorTitle,
            failure.failure == null
                ? strings.errorGeneric
                : failureMessage(strings, failure.failure!),
          ),
          final EntityDetailReady<P> loaded => ready(context, loaded),
        },
      ),
    );
  }
}

List<Widget> profileNotices<P>(
  BuildContext context,
  EntityDetailReady<P> ready,
  VoidCallback retry,
) {
  final strings = AppLocalizations.of(context);
  return [
    for (final notice in detailNotices(ready, strings))
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: HorizonDataNotice(
          icon: switch (notice.cause) {
            GvPrimerNoticeCause.failure =>
              ready.refreshError?.failure?.kind ==
                      ApiFailureKind.networkUnavailable
                  ? Icons.cloud_off_outlined
                  : Icons.sync_problem,
            GvPrimerNoticeCause.stale => Icons.history,
            GvPrimerNoticeCause.incomplete => Icons.info_outline,
          },
          message: notice.message,
          onRetry: notice.cause == GvPrimerNoticeCause.failure ? retry : null,
          retryLabel: strings.retry,
        ),
      ),
  ];
}

int? profileContextRound(WidgetRef ref, int season, int? explicitRound) {
  if (explicitRound != null) return explicitRound;
  final seasonRow = ref.watch(calendarSeasonProvider(season)).value;
  final calendar = ref.watch(calendarCacheProvider(season)).value;
  return (seasonRow?.currentRound == 0 ? null : seasonRow?.currentRound) ??
      calendar
          ?.where(
            (entry) =>
                entry.grandPrix.hasResults ||
                entry.grandPrix.status == EventStatus.completed,
          )
          .lastOrNull
          ?.round;
}
