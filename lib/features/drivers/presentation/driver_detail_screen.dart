import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router/entity_navigation.dart';
import '../../../app/router/route_paths.dart';
import '../../../core/time/session_time_scope.dart';
import '../../shared/application/entity_detail_scope.dart';
import '../../shared/application/entity_detail_state.dart';
import '../../shared/application/providers.dart';
import '../../shared/domain/entities/detail_views.dart';
import '../../shared/domain/entities/entity_profile.dart';
import '../../shared/presentation/red_horizon/profile_screen.dart';
import '../application/driver_detail_providers.dart';
import 'red_horizon/baseline_driver_profile.dart';
import 'red_horizon/profile_facts.dart';

final _rosterProvider = StreamProvider.autoDispose
    .family<List<SeasonDriver>, int>(
      (ref, season) =>
          ref.watch(driverRepositoryProvider).watchSeasonDrivers(season),
    );

class DriverDetailScreen extends ConsumerWidget {
  const DriverDetailScreen({
    super.key,
    required this.driverId,
    this.originSeason,
    this.originRound,
  });

  final String driverId;
  final int? originSeason, originRound;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scope = EntityDetailScope(
      entityId: driverId,
      originSeason: originSeason,
    );
    final state = ref.watch(driverDetailStateProvider(scope));
    void retry() =>
        ref.read(driverDetailControllerProvider(scope).notifier).retry();
    return ProfileScreen<DriverProfile>(
      title: Localizations.localeOf(context).languageCode == 'es'
          ? 'Perfil del piloto'
          : 'Driver Details',
      backKey: const ValueKey<String>('driver-detail-back'),
      state: state,
      retry: retry,
      ready: (context, loaded) => _profile(context, ref, loaded, retry),
    );
  }

  Widget _profile(
    BuildContext context,
    WidgetRef ref,
    EntityDetailReady<DriverProfile> ready,
    VoidCallback retry,
  ) {
    final season = ready.season;
    final round = profileContextRound(ref, season, originRound);
    final facts = DriverProfileFacts(
      ready.profile,
      ref.watch(_rosterProvider(season)).value ?? const [],
      sessionTimePresenterOf(context, ref),
      round: round,
    );
    return BaselineDriverProfile(
      facts: facts,
      notices: profileNotices(context, ready, retry),
      openStandings: () =>
          context.openBranchDestination(RoutePaths.standingsDrivers(season)),
      openConstructor: facts.affiliation == null
          ? null
          : () => context.openEntity(
              RoutePaths.constructor(facts.affiliation!.constructorId),
              season: season,
              round: facts.lineupRound,
            ),
      openDriver: (id) => context.openEntity(
        RoutePaths.driver(id),
        season: season,
        round: facts.lineupRound,
      ),
      openWeekend: (result) => context.openEntity(
        RoutePaths.grandPrixResults(
          season: season,
          round: result.round,
          session: result.session,
        ),
        season: season,
      ),
    );
  }
}
