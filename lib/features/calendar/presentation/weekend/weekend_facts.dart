import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/preferences/preference_values.dart';
import '../../../../core/theme/gv_team_accent.dart';
import '../../../../core/time/session_time.dart';
import '../../../shared/domain/entities/circuit.dart';
import '../../../shared/domain/entities/enums.dart';
import '../../../shared/domain/entities/grand_prix.dart';
import '../../../shared/domain/entities/race_result.dart';
import '../../../shared/presentation/result_formatting.dart';
import '../atlas/geo/geo_data.dart';
import '../atlas/grand_prix_names.dart' show grandPrixPlace;

export '../../../../core/preferences/preference_values.dart'
    show TimeDisplayPreference;
export '../../../../core/time/session_time.dart' show SessionTimeZoneMode;

enum TimeContext {
  track('TRACK'),
  device('YOURS');

  const TimeContext(this.caps);
  final String caps;
}

enum ResultState {
  scheduled,
  running,
  published,
  pending,
  elapsed,
  completed,
  unavailable,
}

const _sessionLabels = {
  SessionType.practice1: ('FP1', 'Practice 1'),
  SessionType.practice2: ('FP2', 'Practice 2'),
  SessionType.practice3: ('FP3', 'Practice 3'),
  SessionType.sprintQualifying: ('SQ', 'Sprint Qualifying'),
  SessionType.sprint: ('SPR', 'Sprint'),
  SessionType.qualifying: ('Q', 'Qualifying'),
  SessionType.race: ('R', 'Race'),
};

class WeekendSession {
  const WeekendSession(
    this.id,
    this.type,
    this.name,
    this.start,
    this.end,
    this.status,
    this.index,
  );

  final String id;
  final SessionType type;
  final String name;
  final DateTime? start, end;
  final SessionStatus status;
  final int index;

  String get code => _sessionLabels[type]?.$1 ?? 'SESSION';
  bool get supportsClassification =>
      type == SessionType.race || type == SessionType.sprint;

  @override
  bool operator ==(Object other) => other is WeekendSession && id == other.id;
  @override
  int get hashCode => id.hashCode;
}

class WeekendDay {
  WeekendDay(this.date);
  final String date;
  final List<WeekendSession> sessions = [];
}

/// A manual choice follows a session identity through database updates.
class SessionChoice {
  const SessionChoice({this.id, this.type});

  final String? id;
  final SessionType? type;

  WeekendSession? resolve(WeekendFacts facts) {
    if (id == null && type == null) return facts.relevant;
    return facts.sessions.where((s) => s.id == id).firstOrNull ??
        facts.sessions.where((s) => s.type == type).firstOrNull;
  }

  bool divertedFrom(WeekendFacts facts) => id != null || type != null;
}

class WeekendFacts {
  WeekendFacts({
    required this.race,
    required this.clock,
    required this.presenter,
    required List<RaceResult> results,
    this.circuit,
    this.layout,
    this.layoutResolved = true,
    this.total,
    this.summaryRaceStart,
    this.liveStatusFresh = true,
  }) : documents = {
         for (final doc in results)
           if (doc.entries.isNotEmpty &&
               doc.status != ResultStatus.unavailable &&
               (doc.sessionType == SessionType.race ||
                   doc.sessionType == SessionType.sprint))
             doc.sessionType: doc,
       };

  final GrandPrix race;
  final Circuit? circuit;
  final CircuitLayout? layout;

  /// Whether the bundled circuit geometry has loaded, so a null [layout]
  /// means the venue has no verified outline rather than "not loaded yet".
  final bool layoutResolved;
  final int? total;
  final DateTime clock;
  final SessionTimePresenter presenter;
  final DateTime? summaryRaceStart;
  final bool liveStatusFresh;
  final Map<SessionType, RaceResult> documents;

  bool get hasProgramme => race.sessions.isNotEmpty;
  DateTime? get raceStart =>
      race.sessions
          .where((s) => s.type == SessionType.race)
          .firstOrNull
          ?.startTime ??
      race.raceStartTime ??
      summaryRaceStart;
  DateTime? get referenceTime =>
      raceStart ?? sessions.where((s) => s.start != null).firstOrNull?.start;

  late final List<WeekendSession> sessions = [
    for (final (index, s) in race.sessions.indexed)
      WeekendSession(
        s.id,
        s.type,
        _sessionLabels[s.type]?.$2 ?? nonBlank(s.name) ?? 'Session',
        s.startTime ?? (s.type == SessionType.race ? raceStart : null),
        s.endTime,
        s.status,
        index,
      ),
    for (final type in [SessionType.sprint, SessionType.race])
      if (race.sessions.every((s) => s.type != type) &&
          (documents.containsKey(type) ||
              (type == SessionType.race && raceStart != null)))
        WeekendSession(
          '${race.id}/${type.wire}',
          type,
          _sessionLabels[type]!.$2,
          type == SessionType.race ? raceStart : null,
          null,
          SessionStatus.unknown,
          race.sessions.length +
              (type == SessionType.race &&
                      race.sessions.every(
                        (s) => s.type != SessionType.sprint,
                      ) &&
                      documents.containsKey(SessionType.sprint)
                  ? 1
                  : 0),
        ),
  ];

  WeekendSession? get raceSession =>
      sessions.where((s) => s.type == SessionType.race).firstOrNull;
  WeekendSession? get live =>
      sessions.where((s) => resultState(s) == ResultState.running).firstOrNull;
  WeekendSession? get next {
    if (raceCompleted) return null;
    WeekendSession? first;
    for (final s in sessions) {
      final time = s.start;
      if (time == null ||
          !time.isAfter(clock) ||
          resultState(s) != ResultState.scheduled) {
        continue;
      }
      if (first == null || time.isBefore(first.start!)) first = s;
    }
    return first;
  }

  WeekendSession? get relevant => raceCompleted
      ? raceSession ?? sessions.lastOrNull
      : live ?? next ?? raceSession ?? sessions.lastOrNull;

  bool get raceCompleted =>
      race.status == EventStatus.completed ||
      raceSession?.status == SessionStatus.completed ||
      switch (documents[SessionType.race]?.status) {
        ResultStatus.finalResult || ResultStatus.provisional => true,
        _ => false,
      };

  RaceResult? classification(WeekendSession s) => documents[s.type];

  RaceResultEntry? leader(WeekendSession s) {
    final leaders = classification(
      s,
    )?.entries.where((entry) => entry.position == 1);
    final first = leaders?.singleOrNull;
    return first?.status == FinishStatus.dsq ? null : first;
  }

  ResultState resultState(WeekendSession s) {
    if (classification(s) != null) return ResultState.published;
    if (s.status == SessionStatus.cancelled ||
        s.status == SessionStatus.postponed ||
        race.status == EventStatus.cancelled ||
        race.status == EventStatus.postponed) {
      return ResultState.unavailable;
    }
    if (s.status == SessionStatus.completed ||
        (s.type == SessionType.race && raceCompleted)) {
      return s.supportsClassification
          ? ResultState.pending
          : ResultState.completed;
    }
    if (s.status == SessionStatus.live && liveStatusFresh) {
      return ResultState.running;
    }
    final start = s.start;
    if (start != null) {
      return start.isAfter(clock) ? ResultState.scheduled : ResultState.elapsed;
    }
    return s.status == SessionStatus.scheduled
        ? ResultState.scheduled
        : ResultState.unavailable;
  }

  String get number => two(race.round);
  String get roundLabel => total == null || total! < race.round
      ? 'ROUND $number'
      : 'ROUND $number / $total';
  String get place => grandPrixPlace(race, language: presenter.locale);
  String get formatCaps => switch (race.format) {
    WeekendFormat.standard => 'STANDARD WEEKEND',
    WeekendFormat.sprint => 'SPRINT WEEKEND',
    WeekendFormat.unknown => '',
  };
  String? get venueLocation {
    final parts = [
      nonBlank(circuit?.locality),
      nonBlank(circuit?.country) ?? GeoData.venueCountries[race.circuitId],
    ];
    final label = parts.whereType<String>().join(', ');
    return nonBlank(label);
  }

  String? get circuitLabel {
    final name = nonBlank(circuit?.name);
    if (name == null) return null;
    final country = GeoData.venueCountries[race.circuitId];
    return country == null
        ? name
        : '$name · ${nonBlank(circuit?.country) ?? country}';
  }

  double? get lengthKm =>
      circuit?.lengthMeters == null ? null : circuit!.lengthMeters! / 1000;
  int? get firstGrandPrix => circuit?.firstGrandPrixYear;
  String? get lapRecord =>
      ResultFormatter(presenter.locale).elapsed(circuit?.lapRecord?.time);

  bool get hasRaceDateOnly =>
      race.startDate == null && race.endDate == null && raceStart != null;

  List<DateTime> get confirmedDays {
    if (raceStart case final instant? when hasRaceDateOnly) {
      final local = wallTime(instant, defaultTime);
      return [DateTime.utc(local.year, local.month, local.day)];
    }
    final start = DateTime.tryParse(race.startDate ?? '');
    final end = DateTime.tryParse(race.endDate ?? '');
    if (start != null && end != null && !end.isBefore(start)) {
      final count = end.difference(start).inDays + 1;
      if (count <= 7) {
        return [for (var i = 0; i < count; i++) start.add(Duration(days: i))];
      }
    }
    return {start, end}.whereType<DateTime>().toList();
  }

  String get weekdays {
    final dates = presenter.formatDateRange(race.startDate, race.endDate);
    if (dates != null) return dates;
    final start = displayTime(raceStart, defaultTime);
    return start == null ? '' : 'Race · ${start.dayLabel}';
  }

  TimeContext get defaultTime =>
      presenter.preference == TimeDisplayPreference.device
      ? TimeContext.device
      : TimeContext.track;

  SessionTimePresenter _using(TimeDisplayPreference preference) =>
      SessionTimePresenter(
        locale: presenter.locale,
        preference: preference,
        deviceTimeZone: presenter.deviceTimeZone,
      );

  DisplayedTime? displayTime(DateTime? t, TimeContext time) => _using(
    time == TimeContext.track
        ? TimeDisplayPreference.event
        : TimeDisplayPreference.device,
  ).present(t, eventTimeZone: race.timezone)?.primary;

  DateTime wallTime(DateTime t, TimeContext view) => _using(
    view == TimeContext.track
        ? TimeDisplayPreference.event
        : TimeDisplayPreference.device,
  ).primaryLocalTime(t, eventTimeZone: race.timezone);

  bool showsBoth(DateTime? t) =>
      _using(
        TimeDisplayPreference.both,
      ).present(t, eventTimeZone: race.timezone)?.hasBoth ??
      false;
  bool crossesDay(DateTime? t) =>
      _using(
        TimeDisplayPreference.both,
      ).present(t, eventTimeZone: race.timezone)?.crossesDay ??
      false;
  bool get hasDistinctClocks => sessions.any((s) => showsBoth(s.start));

  /// Whether the reader asked for the circuit's clock but this event has no
  /// usable zone, so every time on the weekend is the device's and says so.
  bool get trackTimeUnavailable =>
      sessions.any((s) => s.start != null) &&
      presenter.trackTimeUnavailable(race.timezone);

  String weekday(DateTime? t, TimeContext time) =>
      displayTime(t, time)?.weekday ?? '';
  String dayBand(DateTime? t, TimeContext view) => t == null
      ? 'Undated'
      : DateFormat('EEE d', presenter.locale).format(wallTime(t, view));
  String day(DateTime? t, TimeContext time) =>
      displayTime(t, time)?.dayLabel ?? 'Date unavailable';
  String time(DateTime? t, TimeContext time) =>
      displayTime(t, time)?.time ?? '—';
  String zoneName(DateTime? t, TimeContext time) =>
      displayTime(t, time)?.zoneLabel ?? '';
  String when(DateTime? t, TimeContext time) {
    final stamp = displayTime(t, time);
    return stamp == null
        ? 'Time unavailable'
        : '${stamp.dayLabel} · ${stamp.time} ${stamp.zoneLabel}';
  }

  String utcOffset(TimeContext time) {
    final t = referenceTime;
    final stamp = displayTime(t, time);
    if (t == null || stamp?.mode != SessionTimeZoneMode.event) return '';
    final offset = _using(
      TimeDisplayPreference.event,
    ).primaryLocalTime(t, eventTimeZone: race.timezone).timeZoneOffset;
    final abs = offset.abs();
    return 'UTC${offset.isNegative ? '−' : '+'}${abs.inHours}'
        '${abs.inMinutes % 60 == 0 ? '' : ':${two(abs.inMinutes % 60)}'}';
  }

  List<WeekendDay> days(TimeContext time) {
    final groups = <WeekendDay>[];
    for (final s in sessions) {
      final date = day(s.start, time);
      if (groups.isEmpty || groups.last.date != date) {
        groups.add(WeekendDay(date));
      }
      groups.last.sessions.add(s);
    }
    return groups;
  }

  String countdown(DateTime? start) {
    if (start == null) return 'Time unavailable';
    final remaining = start.difference(clock);
    return remaining.isNegative
        ? 'Scheduled start elapsed'
        : 'In ${lengthWords(remaining)}';
  }
}

String? nonBlank(String? value) =>
    (value?.trim().isNotEmpty ?? false) ? value!.trim() : null;
String driverName(RaceResultEntry entry) =>
    nonBlank(entry.driverName) ?? entry.driverId;
String teamName(RaceResultEntry entry) =>
    nonBlank(entry.constructorName) ?? entry.constructorId;
Color? teamColor(RaceResultEntry entry) =>
    GvTeamAccent.parse(entry.constructorColor);

String two(int value) => value.toString().padLeft(2, '0');

String lengthWords(Duration span) {
  if (span.inDays > 0) return '${span.inDays} d ${two(span.inHours % 24)} h';
  if (span.inHours > 0) {
    return '${span.inHours} h ${two(span.inMinutes % 60)} min';
  }
  if (span.inMinutes > 0) return '${span.inMinutes} min';
  return span.inSeconds > 0 ? '${span.inSeconds} s' : '< 1 min';
}

Duration? sessionGap(DateTime? from, DateTime? to) =>
    from != null && to != null && to.isAfter(from) ? to.difference(from) : null;
