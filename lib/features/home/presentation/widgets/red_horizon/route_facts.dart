import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../../core/theme/gv_team_accent.dart';
import '../../../../shared/domain/entities/calendar_entry.dart';
import '../../../../shared/domain/entities/enums.dart';
import '../../../../shared/domain/entities/grand_prix.dart';
import '../../../../shared/domain/relevant_event.dart';
import '../../../application/home_state.dart';
import '../../home_formatting.dart';
import 'cover_facts.dart' show grandPrixPlace;
import 'last_race_facts.dart';

typedef RoundWinner = ({String name, String code, Color? color});

/// One Lab blade backed by a published calendar entry and optional race result.
class RouteRound {
  const RouteRound({
    required this.event,
    required this.marker,
    required this.raceDay,
    required this.dates,
    required this.weeksAfterPrevious,
    required this.elapsed,
    this.winner,
  });

  final CalendarEntry event;
  final String marker;
  final DateTime? raceDay;
  final String? dates;
  final int? weeksAfterPrevious;
  final bool elapsed;
  final RoundWinner? winner;

  int get round => event.round;
  String get place => grandPrixPlace(event);
  // Informal venue marks, derived from the published display name.
  String get code => String.fromCharCodes(place.runes.take(3)).toUpperCase();
  bool get sprint => event.grandPrix.format == WeekendFormat.sprint;
  bool get done => isEventSettled(event.grandPrix) || winner != null;
  bool get awaitingResults =>
      event.grandPrix.status == EventStatus.completed &&
      !event.grandPrix.hasResults;
  bool get highlighted => marker.isNotEmpty;
}

/// Applies the same sporting chronology as the production calendar.
class SeasonRouteFacts {
  SeasonRouteFacts(
    HomeReady state,
    this.format,
    DateTime clock,
    LastRaceFacts? lastRace,
  ) : rounds = _rounds(state, format, clock, lastRace),
      seasonComplete =
          state.season?.status == SeasonStatus.completed ||
          (state.calendar.isNotEmpty &&
              (state.season?.roundCount ?? state.calendar.length) <=
                  state.calendar.length &&
              state.calendar.any((entry) => isEventSettled(entry.grandPrix)) &&
              state.calendar.every(
                (entry) =>
                    isEventSettled(entry.grandPrix) ||
                    entry.grandPrix.status == EventStatus.cancelled,
              )),
      upcoming = resolveUpcomingEvents(
        state.calendar.map((event) => event.grandPrix),
        clock,
        limit: state.calendar.length,
        seasonCurrentRound: state.season?.currentRound,
      ).where((event) => !hasElapsedRaceSchedule(event, clock)).toList();

  final HomeFormatter format;
  final List<RouteRound> rounds;
  final List<GrandPrix> upcoming;
  final bool seasonComplete;

  // Chronology may return a candidate based only on the season's round
  // horizon. The presentation reserves NEXT for a calendar or session date.
  late final confirmed = upcoming.where(hasRaceSchedule).toList();

  int get total => rounds.length;
  int get completed => rounds.where((round) => round.done).length;
  int get anchor {
    final highlight = rounds.indexWhere((round) => round.highlighted);
    final settled = rounds.lastIndexWhere((round) => round.done);
    return highlight >= 0
        ? (highlight > settled ? highlight - 1 : highlight)
        : settled;
  }

  int get sprintsLeft => rounds
      .where(
        (round) =>
            round.sprint &&
            confirmed.any((event) => event.round == round.round),
      )
      .length;

  String get remainingLabel {
    if (seasonComplete) return 'SEASON COMPLETE';
    if (upcoming.isEmpty) return format.l10n.homeNoUpcomingEvents.toUpperCase();
    if (confirmed.isEmpty) return 'SCHEDULE UNCONFIRMED';
    final count = confirmed.length == upcoming.length
        ? '${confirmed.length} TO GO'
        : '${confirmed.length} CONFIRMED';
    return '$count  ·  $sprintsLeft ${sprintsLeft == 1 ? 'SPRINT' : 'SPRINTS'}';
  }

  String get summary =>
      'Season route, $completed of $total rounds complete. $remainingLabel';

  static List<RouteRound> _rounds(
    HomeReady state,
    HomeFormatter format,
    DateTime clock,
    LastRaceFacts? lastRace,
  ) {
    final events = state.calendar;
    final relevant = resolveRelevantEvent(
      events.map((event) => event.grandPrix),
      clock,
      seasonCurrentRound: state.season?.currentRound,
      excludeElapsedSchedule: true,
    );
    final nextOrCurrent =
        relevant != null &&
            (relevant.inProgress || hasRaceSchedule(relevant.event))
        ? relevant
        : null;
    final latest = state.latestResult;
    final winner = latest?.winner;
    final winnerEntry = winner == null
        ? null
        : lastRace?.entries
              .where(
                (row) => row.position == 1 && row.driverId == winner.driverId,
              )
              .firstOrNull;
    final roundWinner = winnerEntry == null
        ? null
        : (
            name: winner!.name,
            code: lastRace!.code(winnerEntry),
            color: GvTeamAccent.parse(winnerEntry.constructorColor),
          );
    final iso = DateFormat('yyyy-MM-dd', 'en');
    DateTime? day(CalendarEntry entry) {
      final event = entry.grandPrix;
      final start = raceStartOf(event);
      return iso.tryParseStrict(event.endDate ?? '', true) ??
          (start == null
              ? null
              : DateTime.utc(start.year, start.month, start.day)) ??
          iso.tryParseStrict(event.startDate ?? '', true);
    }

    return [
      for (final (index, entry) in events.indexed)
        RouteRound(
          event: entry,
          elapsed: hasElapsedRaceSchedule(entry.grandPrix, clock),
          marker: nextOrCurrent?.event.round == entry.round
              ? nextOrCurrent!.inProgress
                    ? 'CURRENT'
                    : 'NEXT'
              : nextOrCurrent == null &&
                    state.event.round == entry.round &&
                    hasElapsedRaceSchedule(entry.grandPrix, clock)
              ? 'ELAPSED'
              : nextOrCurrent == null &&
                    latest?.showingEarlierClassification == false &&
                    latest?.round == entry.round
              ? 'LAST RACE'
              : '',
          raceDay: day(entry),
          dates: format.compactWeekendDates(entry.grandPrix),
          weeksAfterPrevious: index == 0
              ? null
              : _weeks(day(events[index - 1]), day(entry)),
          winner: entry.round == latest?.round ? roundWinner : null,
        ),
    ];
  }

  static int? _weeks(DateTime? from, DateTime? to) => from == null || to == null
      ? null
      : (to.difference(from).inDays / 7).round();
}
