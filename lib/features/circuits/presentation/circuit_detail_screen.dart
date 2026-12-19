import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router/entity_navigation.dart';
import '../../../app/router/route_paths.dart';
import '../../../core/api/errors/api_failure.dart';
import '../../../core/preferences/preference_values.dart';
import '../../../core/preferences/preferences_providers.dart';
import '../../../core/theme/red_horizon/data_state.dart';
import '../../../core/theme/red_horizon/red_horizon.dart';
import '../../../core/time/session_time_scope.dart';
import '../../../core/widgets/gv_primer_states.dart' show GvPrimerLoading;
import '../../../l10n/app_localizations.dart';
import '../../calendar/application/atlas_selection.dart';
import '../../calendar/application/calendar_providers.dart';
import '../../calendar/presentation/calendar_screen.dart'
    show atlasGeographyProvider;
import '../../shared/application/entity_detail_scope.dart';
import '../../shared/application/entity_detail_state.dart';
import '../../shared/application/providers.dart';
import '../../shared/domain/entities/calendar_entry.dart';
import '../../shared/domain/entities/entity_profile.dart';
import '../../shared/presentation/domain_status.dart';
import '../../shared/presentation/red_horizon/profile_screen.dart'
    show profileNotices;
import '../application/circuit_detail_providers.dart';
import '../application/circuit_event_association.dart';
import 'red_horizon/circuit_detail_facts.dart';
import 'red_horizon/layered_circuit.dart';

/// The approved 54 dp contextual bar height.
const double circuitBarHeight = 54;

/// The preserved circuit route, rendered as the approved Layered Circuit
/// Detail from the existing local profile, refresh state and saved calendar.
///
/// Circuit identity is stable and season-independent; the season calendar
/// and recorded winners are event facts read from local data. Opening the
/// screen requests only the existing `circuit:<circuitId>:<season>` detail.
class CircuitDetailScreen extends ConsumerWidget {
  const CircuitDetailScreen({
    super.key,
    required this.circuitId,
    this.originSeason,
  });

  final String circuitId;

  /// The season handed over by the originating screen, or `null` for a deep
  /// link.
  final int? originSeason;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      RedHorizon(child: Builder(builder: (context) => _build(context, ref)));

  Widget _build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final scope = EntityDetailScope(
      entityId: circuitId,
      originSeason: originSeason,
    );
    final state = ref.watch(circuitDetailStateProvider(scope));
    void retry() =>
        ref.read(circuitDetailControllerProvider(scope).notifier).retry();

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
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _CircuitBar(),
            Expanded(
              child: switch (state) {
                EntityDetailLoading<CircuitProfile>() => Padding(
                  padding: const EdgeInsets.all(16),
                  child: GvPrimerLoading(
                    semanticLabel: strings.a11yLoading,
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        HorizonSkeleton(height: circuitStageHeight - 32),
                        SizedBox(height: 12),
                        HorizonSkeleton(height: 112),
                      ],
                    ),
                  ),
                ),
                EntityDetailSeasonUnavailable<CircuitProfile>() => message(
                  Icons.info_outline,
                  strings.detailSeasonUnavailableTitle,
                  strings.detailSeasonUnavailableMessage,
                ),
                EntityDetailNotFound<CircuitProfile>() => message(
                  Icons.location_off_outlined,
                  strings.detailNotFoundTitle,
                  strings.detailNotFoundMessage,
                  canRetry: false,
                ),
                EntityDetailFirstLoadError<CircuitProfile>(:final failure) =>
                  message(
                    failure.failure?.kind == ApiFailureKind.networkUnavailable
                        ? Icons.cloud_off_outlined
                        : Icons.sync_problem,
                    strings.detailLoadErrorTitle,
                    failure.failure == null
                        ? strings.errorGeneric
                        : failureMessage(strings, failure.failure!),
                  ),
                final EntityDetailReady<CircuitProfile> ready => Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: _ready(context, ref, scope, ready, retry),
                  ),
                ),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _ready(
    BuildContext context,
    WidgetRef ref,
    EntityDetailScope scope,
    EntityDetailReady<CircuitProfile> ready,
    VoidCallback retry,
  ) {
    final season = ready.season;
    final profile = ready.profile;
    final calendar = ref.watch(calendarCacheProvider(season)).value;
    final geo = ref.watch(atlasGeographyProvider).value;
    final association = ref.watch(circuitEventAssociationProvider(scope));
    final atlasSeason = ref.watch(currentSeasonProvider).value;
    final facts = CircuitDetailFacts(
      profile: profile,
      locale: sessionTimePresenterOf(context, ref).locale,
      seasonEvents: [
        for (final entry in calendar ?? const <CalendarEntry>[])
          entry.grandPrix,
      ],
      layout: applicableCircuitLayout(
        geo,
        profile.circuitId,
        lengthMeters: profile.circuit.lengthMeters,
      ),
      layoutResolved: geo != null,
    );
    return LayeredCircuit(
      facts: facts,
      notices: profileNotices(context, ready, retry),
      noEventThisSeason:
          association == CircuitEventAssociation.confirmedNone &&
          facts.events.isEmpty,
      openWeekend: (event) => context.openEntity(
        RoutePaths.grandPrix(season: event.season, round: event.round),
        season: event.season,
      ),
      openDriver: (winner) => context.openEntity(
        RoutePaths.driver(winner.driverId),
        season: winner.season,
        round: winner.round,
      ),
      // Atlas presents the current season only; another season's round
      // cannot be selected there.
      openAtlas: atlasSeason != season
          ? null
          : (event) {
              ref
                  .read(atlasSelectionProvider.notifier)
                  .select(event.season, event.round);
              context.openBranchDestination(RoutePaths.calendar);
            },
    );
  }
}

/// Back, the Circuit Details title, the build identity and appearance.
class _CircuitBar extends ConsumerWidget {
  const _CircuitBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final environment = ref.watch(appEnvironmentProvider);
    final badge = [
      if (!environment.isProduction) environment.label,
      if (kDebugMode) 'DEBUG',
    ].join(' / ');
    final title = Localizations.localeOf(context).languageCode == 'es'
        ? 'Detalles del circuito'
        : 'Circuit Details';
    final height = (MediaQuery.textScalerOf(context).scale(18) * 1.1 + 18)
        .clamp(circuitBarHeight, double.infinity);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: p.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: SizedBox(
        height: height,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            children: [
              BackButton(
                key: const ValueKey<String>('circuit-detail-back'),
                color: p.ink,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.type
                        .display(DisplayRole.section)
                        .copyWith(
                          fontSize: 18,
                          height: 1.1,
                          letterSpacing: -.3,
                        ),
                  ),
                ),
              ),
              if (badge.isNotEmpty)
                Text(badge, style: context.type.label(7, tracking: .7)),
              IconButton(
                tooltip: 'Appearance',
                color: p.ink,
                icon: Icon(
                  p.isDark
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                ),
                onPressed: () => ref
                    .read(appPreferencesProvider.notifier)
                    .setTheme(
                      p.isDark
                          ? AppThemePreference.light
                          : AppThemePreference.dark,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
