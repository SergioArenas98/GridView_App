import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/gv_team_accent.dart';
import '../../../../core/time/session_time.dart';
import '../../../shared/domain/entities/detail_views.dart';
import '../../../shared/domain/entities/entity_profile.dart';
import '../../../shared/domain/entities/enums.dart';
import '../../../shared/domain/entities/season_entry.dart';
import '../../../shared/presentation/red_horizon/profile_parts.dart';
import '../../../shared/presentation/result_formatting.dart';

class DriverProfileFacts {
  DriverProfileFacts(this.profile, this.roster, this.time, {this.round})
    : format = ResultFormatter(time.locale);

  final DriverProfile profile;
  final List<SeasonDriver> roster;
  final SessionTimePresenter time;
  final ResultFormatter format;
  final int? round;

  int get season => profile.season;
  String get name => profile.driver.fullName;
  String get coverName {
    final given = profile.driver.givenName;
    final family = profile.driver.familyName;
    return given != null && family != null && '$given $family' == name
        ? '$given\n$family'
        : name.replaceFirst(' ', '\n');
  }

  /// A bounded assignment only applies when the referenced round is known.
  bool _includes(DriverSeasonEntry entry, int? at) => at == null
      ? entry.startRound == null && entry.endRound == null
      : (entry.startRound ?? at) <= at && (entry.endRound ?? at) >= at;

  DriverParticipation? get active => profile.participations
      .where((span) => _includes(span.entry, round))
      .singleOrNull;

  DriverParticipation? get affiliation {
    final entry = active;
    if (entry != null) return entry;
    final at = round;
    if (at == null) return null;
    final prior = profile.participations
        .where((span) => span.endRound != null && span.endRound! < at)
        .toList();
    prior.sort((a, b) => b.endRound!.compareTo(a.endRound!));
    return prior.firstOrNull;
  }

  int? get lineupRound => active != null ? round : affiliation?.endRound;
  String? get number => active?.raceNumber?.toString();
  String? get country => profile.driver.countryCode;
  String get flag => profileCountryFlag(country);
  Color? get teamColor => GvTeamAccent.parse(affiliation?.teamColor);

  List<SeasonDriver> get teammates {
    final team = affiliation?.constructorId;
    if (team == null) return const [];
    return roster
        .where(
          (candidate) =>
              candidate.driver.id != profile.driverId &&
              candidate.entry.constructorId == team &&
              candidate.entry.role == DriverRole.race &&
              _includes(candidate.entry, lineupRound),
        )
        .toList();
  }

  String? get birth {
    final date = DateTime.tryParse(profile.driver.dateOfBirth ?? '');
    return date == null ? null : DateFormat.yMMMd(time.locale).format(date);
  }

  String? raceDate(DriverPublishedResult result) =>
      time.formatDateRange(result.startDate, result.endDate) ??
      time
          .present(result.raceStart, eventTimeZone: result.timezone)
          ?.primary
          .dayMonth;

  late final Map<int, List<DriverPublishedResult>> resultGroups =
      _groupResults();
  Map<int, List<DriverPublishedResult>> _groupResults() {
    final groups = <int, List<DriverPublishedResult>>{};
    for (final entry in profile.recentResults) {
      (groups[entry.round] ??= []).add(entry);
    }
    return groups;
  }
}

String resultMark(DriverPublishedResult result) =>
    profileResultMark(result.row);

String roundNumber(int round) => round.toString().padLeft(2, '0');
