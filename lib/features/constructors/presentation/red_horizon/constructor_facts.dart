import 'package:flutter/material.dart';

import '../../../../core/theme/gv_team_accent.dart';
import '../../../../core/time/session_time.dart';
import '../../../shared/domain/entities/entity_profile.dart';
import '../../../shared/domain/entities/season_card.dart';
import '../../../shared/presentation/red_horizon/profile_parts.dart';
import '../../../shared/presentation/result_formatting.dart';

class ConstructorProfileFacts {
  ConstructorProfileFacts(this.profile, this.time, {this.round})
    : format = ResultFormatter(time.locale);

  final TeamProfile profile;
  final SessionTimePresenter time;
  final ResultFormatter format;
  final int? round;

  int get year => profile.season;
  String get name =>
      profile.seasonEntry?.shortName ??
      profile.seasonEntry?.fullName ??
      profile.constructor.shortName ??
      profile.constructor.name;
  String? get fullName => profile.seasonEntry?.fullName;
  String? get nationality => profile.constructor.nationality;
  String get flag => profileCountryFlag(profile.constructor.countryCode);
  Color? get color => GvTeamAccent.parse(
    profile.seasonEntry?.colorPrimary ?? profile.constructor.colorPrimary,
  );

  Iterable<TeamLineupMember> get drivers {
    final at = round;
    return at == null
        ? profile.lineup
        : profile.lineup.where(
            (member) =>
                (member.startRound ?? at) <= at &&
                (member.endRound ?? at) >= at,
          );
  }

  /// Verified stints can be listed before a calendar round is known. A link
  /// from an earlier, bounded stint keeps that context on the driver's page.
  int? driverRound(TeamLineupMember member) =>
      round ?? member.endRound ?? member.startRound;

  String resultDriverName(String driverId, int round, String? publishedName) =>
      profile.lineup
          .where(
            (member) =>
                member.driverId == driverId &&
                (member.startRound ?? round) <= round &&
                (member.endRound ?? round) >= round,
          )
          .singleOrNull
          ?.shortCode ??
      publishedName ??
      'Driver unavailable';

  String? raceDate(ConstructorPublishedResult result) =>
      time.formatDateRange(result.startDate, result.endDate) ??
      time
          .present(result.raceStart, eventTimeZone: result.timezone)
          ?.primary
          .dayMonth;

  late final Map<int, List<ConstructorPublishedResult>> resultGroups =
      _groupResults();
  Map<int, List<ConstructorPublishedResult>> _groupResults() {
    final groups = <int, List<ConstructorPublishedResult>>{};
    for (final entry in profile.recentResults) {
      (groups[entry.round] ??= []).add(entry);
    }
    return groups;
  }
}
