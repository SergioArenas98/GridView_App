import 'package:flutter/foundation.dart';

import '../../../shared/domain/entities/detail_views.dart';
import '../../../shared/domain/entities/standing_entry.dart';
import '../../application/standings_state.dart';
import '../standings_row_view.dart';

/// One published row, with the local identity needed by the Tower.
@immutable
class TowerEntry {
  const TowerEntry({
    required this.view,
    required this.points,
    required this.rank,
    required this.wins,
    this.code,
    this.givenName,
    this.familyName,
    this.teamName,
    this.raceNumber,
    this.permanentNumber,
  });

  final StandingsRowView view;
  final double points;
  final int? rank, wins;
  final String? code, givenName, familyName, teamName;
  final int? raceNumber, permanentNumber;

  String get id => view.entityId;
  String get name => view.name;
  String get mark => code ?? familyName ?? name;
}

class StandingsClassification {
  StandingsClassification(this.entries)
    : leaderIndex = entries.indexWhere((entry) => entry.rank == 1);

  factory StandingsClassification.drivers(
    StandingsReady<DriverStandingEntry> state,
    Iterable<SeasonDriver> roster,
    StandingsFormatter format,
  ) {
    final byDriver = <String, List<SeasonDriver>>{};
    for (final driver in roster) {
      (byDriver[driver.driver.id] ??= []).add(driver);
    }
    final tied = hasTiedLeaders(state.rows.map((row) => row.position));
    return StandingsClassification([
      for (final row in state.rows)
        _driverEntry(
          row,
          byDriver[row.driverId] ?? const [],
          format,
          state,
          tied,
        ),
    ]);
  }

  factory StandingsClassification.constructors(
    StandingsReady<ConstructorStandingEntry> state,
    StandingsFormatter format,
  ) {
    final tied = hasTiedLeaders(state.rows.map((row) => row.position));
    return StandingsClassification([
      for (final row in state.rows)
        TowerEntry(
          view: constructorRowView(
            row,
            format: format,
            markProvisional: marksRowsProvisional(state.provisional),
            tiedLeaders: tied,
          ),
          rank: row.position,
          points: row.points,
          wins: row.wins,
        ),
    ]);
  }

  final List<TowerEntry> entries;
  final int leaderIndex;

  // A leading row in the payload is only featured when it actually holds P1.
  TowerEntry? get featured => leaderIndex == 0 ? entries.first : null;
  Iterable<TowerEntry> get classification =>
      featured == null ? entries : entries.skip(1);

  double? gap(int index) {
    if (leaderIndex < 0 || entries[index].rank == null) return null;
    return entries[leaderIndex].points - entries[index].points;
  }

  double? interval(int index) {
    if (index == 0 ||
        entries[index].rank == null ||
        entries[index - 1].rank == null) {
      return null;
    }
    return entries[index - 1].points - entries[index].points;
  }
}

TowerEntry _driverEntry(
  DriverStandingEntry row,
  List<SeasonDriver> roster,
  StandingsFormatter format,
  StandingsReady<DriverStandingEntry> state,
  bool tied,
) {
  final identity = roster.firstOrNull?.driver;
  // Without a standings source round, use a race number only when every
  // matching season participation agrees. The permanent number is a separate
  // identity fact and is labelled separately when used.
  final numbers = {
    for (final driver in roster)
      if (driver.entry.constructorId == row.constructorId)
        driver.entry.raceNumber,
  };
  final raceNumber = numbers.length == 1 ? numbers.single : null;
  final seasonCodes = {
    for (final driver in roster)
      if (driver.entry.constructorId == row.constructorId &&
          (driver.entry.shortCode?.trim().isNotEmpty ?? false))
        driver.entry.shortCode!.trim(),
  };
  return TowerEntry(
    view: driverRowView(
      row,
      format: format,
      markProvisional: marksRowsProvisional(state.provisional),
      tiedLeaders: tied,
    ),
    rank: row.position,
    points: row.points,
    wins: row.wins,
    code: seasonCodes.singleOrNull ?? row.driverShortCode,
    givenName: identity?.givenName,
    familyName: identity?.familyName,
    teamName: row.constructorName,
    raceNumber: raceNumber,
    permanentNumber: numbers.every((number) => number == null)
        ? identity?.permanentNumber
        : null,
  );
}
