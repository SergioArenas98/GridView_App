import 'package:flutter/material.dart';

import '../../../../../core/theme/gv_team_accent.dart';
import '../../../../shared/domain/entities/calendar_entry.dart';
import '../../../../shared/domain/entities/enums.dart';
import '../../../../shared/domain/entities/race_result.dart';
import '../../../../shared/domain/entities/season_card.dart';
import '../../../../shared/presentation/domain_status.dart';
import '../../../../shared/presentation/result_formatting.dart';
import '../../../application/home_state.dart';
import '../../home_formatting.dart';
import 'cover_facts.dart' show two;

/// Data for the Lab ticker, projected from the local published race and roster.
class LastRaceFacts {
  const LastRaceFacts({
    required this.module,
    required this.format,
    required this.drivers,
  });

  final HomeLatestResultModule module;
  final HomeFormatter format;
  final Map<String, SeasonDriverCard> drivers;

  CalendarEntry get event => module.event;
  String get round => two(event.round);
  String get contextLine => [
    ?format.compactWeekendDates(event.grandPrix)?.toUpperCase(),
    for (final status in statuses) status.toUpperCase(),
  ].join('  ·  ');
  List<String> get statuses => [
    if (event.grandPrix.status == EventStatus.cancelled ||
        event.grandPrix.status == EventStatus.postponed ||
        (event.grandPrix.status == EventStatus.completed &&
            module.resultStatus != ResultStatus.finalResult))
      requiredEventStatusLabel(format.l10n, event.grandPrix.status),
    if (module.resultStatus case final status?)
      resultStatusLabel(format.l10n, status),
  ];

  String get unavailable => module.resultStatus == ResultStatus.unavailable
      ? format.l10n.grandPrixResultsPending
      : event.grandPrix.hasResults
      ? format.l10n.grandPrixResultsUnavailableTitle
      : format.l10n.grandPrixResultsPending;

  List<RaceResultEntry> get entries {
    final result = module.classification;
    if (result == null ||
        result.sessionType != SessionType.race ||
        (result.status != ResultStatus.finalResult &&
            result.status != ResultStatus.provisional)) {
      return const [];
    }
    return result.entries;
  }

  List<RaceResultEntry> get finishers =>
      entries.where((row) => row.position != null).take(10).toList();
  int get classified => entries.where((row) => row.position != null).length;
  int get retired =>
      entries.where((row) => row.status == FinishStatus.dnf).length;

  String? name(RaceResultEntry row) =>
      row.driverName ?? drivers[row.driverId]?.name;
  String code(RaceResultEntry row) =>
      drivers[row.driverId]?.shortCode ??
      name(row)?.split(RegExp(r'\s+')).last ??
      (row.position == 1
          ? format.l10n.homeWinnerUnavailable
          : format.l10n.driverNameUnavailable);
  int? number(RaceResultEntry row) {
    final driver = drivers[row.driverId];
    final number = driver?.raceNumber;
    return driver?.spanCount == 1 &&
            driver?.constructorId == row.constructorId &&
            number != null &&
            number > 0
        ? number
        : null;
  }

  String? team(RaceResultEntry row) => row.constructorName;
  Color? color(RaceResultEntry row) => GvTeamAccent.parse(row.constructorColor);
  double? gapSeconds(RaceResultEntry row) =>
      row.gapToLeader == null ? null : row.gapToLeader!.inMilliseconds / 1000;

  String? value(RaceResultEntry row) {
    final numbers = ResultFormatter(format.time.locale);
    if (row.position == 1) return numbers.elapsed(row.elapsedTime);
    final laps = row.lapsBehind;
    if (laps != null && laps > 0) return format.l10n.resultLapsBehind(laps);
    return numbers.gap(row.gapToLeader) ??
        row.gapText ??
        numbers.elapsed(row.elapsedTime);
  }

  String describe(RaceResultEntry row) => [
    'Position ${row.position}',
    name(row) ?? code(row),
    ?team(row),
    ?value(row),
    if (row.points case final points?) format.points(points),
    finishStatusLabel(format.l10n, row.status),
  ].join(', ');
}

class LastRaceActions {
  const LastRaceActions({required this.openResult, required this.openDriver});

  final VoidCallback openResult;
  final ValueChanged<String> openDriver;
}
