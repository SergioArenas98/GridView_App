import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router/entity_navigation.dart';
import '../../../app/router/route_paths.dart';
import '../../../core/time/session_time_scope.dart';
import '../../shared/application/entity_detail_scope.dart';
import '../../shared/domain/entities/entity_profile.dart';
import '../../shared/presentation/red_horizon/profile_screen.dart';
import '../application/team_detail_providers.dart';
import 'red_horizon/baseline_constructor_profile.dart';
import 'red_horizon/constructor_facts.dart';

/// The preserved constructor route, rendered from the existing local profile
/// and refresh state for the season selected by the origin.
class ConstructorDetailScreen extends ConsumerWidget {
  const ConstructorDetailScreen({
    super.key,
    required this.constructorId,
    this.originSeason,
    this.originRound,
  });

  final String constructorId;
  final int? originSeason, originRound;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scope = EntityDetailScope(
      entityId: constructorId,
      originSeason: originSeason,
    );
    final state = ref.watch(teamDetailStateProvider(scope));
    void retry() =>
        ref.read(teamDetailControllerProvider(scope).notifier).retry();

    return ProfileScreen<TeamProfile>(
      title: Localizations.localeOf(context).languageCode == 'es'
          ? 'Perfil de la escudería'
          : 'Team Details',
      backKey: const ValueKey<String>('team-detail-back'),
      state: state,
      retry: retry,
      ready: (context, loaded) {
        final season = loaded.season;
        final facts = ConstructorProfileFacts(
          loaded.profile,
          sessionTimePresenterOf(context, ref),
          round: profileContextRound(ref, season, originRound),
        );
        return BaselineConstructorProfile(
          facts: facts,
          notices: profileNotices(context, loaded, retry),
          openStandings: () => context.openBranchDestination(
            RoutePaths.standingsConstructors(season),
          ),
          openDriver: (driver) => context.openEntity(
            RoutePaths.driver(driver.driverId),
            season: season,
            round: facts.driverRound(driver),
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
      },
    );
  }
}
