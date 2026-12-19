import 'package:flutter/material.dart' show Color;
import 'package:intl/intl.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../../core/theme/gv_team_accent.dart';
import '../../../../core/time/device_time_zone.dart';
import '../../../../core/time/session_time.dart';
import '../../../home/domain/home_race_winner.dart';
import '../../../shared/domain/entities/calendar_entry.dart';
import '../../../shared/domain/entities/enums.dart';
import '../../../shared/domain/entities/grand_prix.dart';
import '../../../shared/domain/entities/race_result.dart';
import '../../../shared/domain/relevant_event.dart';
import 'geo/geo_data.dart';
import 'geo/projection.dart';
import 'grand_prix_names.dart';

enum AtlasState {
  completed('Completed'),
  live('Live'),
  next('Next'),
  upcoming('Upcoming'),
  elapsed('Schedule elapsed'),
  unconfirmed('Schedule unconfirmed'),
  postponed('Postponed'),
  cancelled('Cancelled');

  const AtlasState(this.label);
  final String label;
}

typedef AtlasWinner = ({String name, Color? color});

/// Presentation facts for a production calendar entry. Calendar dates and
/// known session days stay separate from sporting status.
class AtlasRound {
  const AtlasRound({
    required this.entry,
    required this.index,
    required this.state,
    required this.start,
    required this.end,
    required this.raceDay,
    required this.layout,
    required this.where,
    required this.winner,
    required this.resultStatus,
    required this.time,
  });

  final CalendarEntry entry;
  final int index;
  final AtlasState state;
  final DateTime? start, end, raceDay;
  final CircuitLayout? layout;
  final GeoPoint? where;
  final AtlasWinner? winner;
  final ResultStatus? resultStatus;
  final PresentedTime? time;

  GrandPrix get race => entry.grandPrix;
  int get round => entry.round;
  String get number => two(round);
  String get code => atlasEventCode(race);
  String get locale => [
    ?entry.locality,
    ?(entry.country ?? GeoData.venueCountries[race.circuitId]),
  ].join(', ');
  String placeIn(String language) => grandPrixPlace(race, language: language);
  bool get sprint => race.format == WeekendFormat.sprint;
  bool get done => state == AtlasState.completed;
  bool get live => state == AtlasState.live;
  bool get isFocus => live || state == AtlasState.next;
  bool get ahead => !done && !isFocus;
  bool get hasWeekendRange => start != end;
  bool get raceDateOnly =>
      raceDay != null && start == raceDay && end == raceDay;

  String? get format => switch (race.format) {
    WeekendFormat.sprint => 'Sprint weekend',
    WeekendFormat.standard => 'Standard weekend',
    WeekendFormat.unknown => null,
  };

  /// A single supplied day stays a single day.
  String? get weekdays {
    final s = start, e = end;
    if (s == null) return null;
    final day = DateFormat('EEE d', 'en');
    final month = DateFormat.MMM('en');
    if (e == null || e == s) return '${day.format(s)} ${month.format(s)}';
    final first = s.month == e.month
        ? day.format(s)
        : '${day.format(s)} ${month.format(s)}';
    return '$first – ${day.format(e)} ${month.format(e)}';
  }
}

/// Whether Season Atlas and the Calendar name each finished round's winner.
///
/// Off: calendar summaries carry no winner, so a name could only come from a
/// race result the device happened to have cached (one opened earlier), and
/// the Atlas would name the winner of some finished rounds and not others.
/// Fetching every round's result to fill the gaps would break the sync
/// policy (ADR 0015). A cached classification still marks its round as
/// completed. Turn this on once the summaries publish a winner.
const bool showAtlasRoundWinners = false;

/// One projection for the globe, dates and the shared information panel.
class AtlasFacts {
  AtlasFacts({
    required List<CalendarEntry> events,
    required GeoData geo,
    required this.clock,
    required SessionTimePresenter time,
    required Map<int, RaceResult> results,
    RelevantEvent? relevant,
    bool showWinners = showAtlasRoundWinners,
  }) : rounds = List.unmodifiable([
         for (final (index, entry) in events.indexed)
           _round(
             entry,
             index,
             clock,
             geo,
             time,
             results[entry.round],
             relevant,
             showWinners,
           ),
       ]);

  final List<AtlasRound> rounds;
  final DateTime clock;

  int get total => rounds.length;
  bool get hasUnmapped => rounds.any((round) => round.where == null);
  AtlasRound? get focus => rounds.where((round) => round.isFocus).firstOrNull;
  AtlasRound? get latest => rounds.where((round) => round.done).lastOrNull;
  AtlasRound? byNumber(int number) =>
      rounds.where((round) => round.round == number).firstOrNull;

  String get headerFacts {
    final countries = {
      for (final round in rounds)
        ?(round.entry.circuit?.countryCode ??
            round.layout?.source.split('-').first.toUpperCase()),
    };
    if (hasUnmapped ||
        rounds.any(
          (r) => r.entry.circuit?.countryCode == null && r.layout == null,
        )) {
      return '$total ROUNDS';
    }
    var distance = 0.0;
    for (var index = 1; index < rounds.length; index++) {
      distance += greatCircleKm(rounds[index - 1].where!, rounds[index].where!);
    }
    return '${countries.length} COUNTRIES  ·  ${km(distance)} KM';
  }

  String countdown(AtlasRound round) {
    if (round.done) {
      if (round.winner case final winner?) {
        return round.resultStatus == ResultStatus.provisional
            ? '${winner.name} · Provisional'
            : winner.name;
      }
      return round.race.hasResults ? 'Result published' : 'Results pending';
    }
    if (round.live) return 'This weekend';
    if (round.state != AtlasState.next && round.state != AtlasState.upcoming) {
      return '';
    }
    final start = round.start;
    if (start == null) return '';
    final days = start.difference(_day(clock.toUtc())).inDays;
    return switch (days) {
      <= 0 => 'This weekend',
      1 => 'Tomorrow',
      _ => 'In $days days',
    };
  }

  static AtlasRound _round(
    CalendarEntry entry,
    int index,
    DateTime now,
    GeoData geo,
    SessionTimePresenter time,
    RaceResult? result,
    RelevantEvent? relevant,
    bool showWinner,
  ) {
    final event = entry.grandPrix;
    final circuit = entry.circuit?.id == event.circuitId ? entry.circuit : null;
    final layout = geo.circuits[atlasLayoutKey(event.circuitId)];
    final longitude = circuit?.longitude, latitude = circuit?.latitude;
    final position =
        longitude != null &&
            latitude != null &&
            longitude.isFinite &&
            latitude.isFinite &&
            longitude.abs() <= 180 &&
            latitude.abs() <= 90
        ? GeoPoint(longitude, latitude)
        : layout?.centre ?? GeoData.venuePoints[event.circuitId];

    final raceStart = raceStartOf(event);
    final raceDay = raceStart == null
        ? null
        : _raceDay(raceStart, event.timezone);
    final start = _date(event.startDate), end = _date(event.endDate);
    final hasRange = start != null && end != null && start.isBefore(end);
    // Session starts establish dates for individual sessions. Only a published
    // pair of date bounds establishes the full weekend.
    final publishedDay = start == null || end == null || start == end
        ? start ?? end
        : null;
    final date = hasRange ? start : raceDay ?? publishedDay;
    final dayEnd = hasRange ? end : date;
    final classification =
        result != null &&
            result.grandPrixId == event.id &&
            result.sessionType == SessionType.race &&
            (result.status == ResultStatus.finalResult ||
                result.status == ResultStatus.provisional) &&
            result.entries.any((row) => row.position != null)
        ? result
        : null;
    final namedWinner = resolveHomeRaceWinner(classification);
    final winnerRow = classification?.entries
        .where((row) => row.driverId == namedWinner?.driverId)
        .firstOrNull;
    final state = switch (event.status) {
      EventStatus.cancelled => AtlasState.cancelled,
      EventStatus.postponed => AtlasState.postponed,
      _ when isEventSettled(event) || classification != null =>
        AtlasState.completed,
      EventStatus.inProgress => AtlasState.live,
      _
          when event.sessions.any(
            (session) => session.status == SessionStatus.live,
          ) =>
        AtlasState.live,
      _ when hasElapsedRaceSchedule(event, now) => AtlasState.elapsed,
      _ when date == null => AtlasState.unconfirmed,
      _ when relevant?.event.id == entry.id => AtlasState.next,
      _ => AtlasState.upcoming,
    };
    return AtlasRound(
      entry: entry,
      index: index,
      state: state,
      start: date,
      end: dayEnd,
      raceDay: raceDay,
      layout: layout,
      where: position,
      winner: !showWinner || namedWinner == null
          ? null
          : (
              name: namedWinner.name,
              color: GvTeamAccent.parse(winnerRow?.constructorColor),
            ),
      resultStatus: classification?.status,
      time: time.present(raceStart, eventTimeZone: event.timezone),
    );
  }

  static DateTime _day(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day);

  static DateTime _raceDay(DateTime raceStart, String? timezone) {
    final location = tryLocation(timezone);
    return _day(
      location == null
          ? raceStart.toUtc()
          : tz.TZDateTime.from(raceStart, location),
    );
  }

  static DateTime? _date(String? value) => value == null
      ? null
      : DateFormat('yyyy-MM-dd', 'en').tryParseStrict(value, true);
}

String two(int value) => value.toString().padLeft(2, '0');

String km(double value) => NumberFormat.decimalPattern(
  'en',
).format(value.round()).replaceAll(',', ' ');
