import 'package:intl/intl.dart';

import '../../../../../core/time/session_time.dart';
import '../../../../shared/domain/entities/calendar_entry.dart';
import '../../../../shared/domain/entities/enums.dart';
import '../../../../shared/domain/entities/grand_prix.dart';
import '../../../../shared/domain/entities/session.dart';
import '../../../../shared/domain/relevant_event.dart';
import '../../../../shared/presentation/domain_status.dart';
import '../../../application/home_state.dart';
import '../../../domain/home_temporal_state.dart';
import '../../home_formatting.dart';

/// Maps production event and time policy to the Lab cover's readout.
class CoverFacts {
  CoverFacts({
    required this.dashboard,
    required this.format,
    required this.clock,
    required this.unconfirmedNext,
  });

  final HomeReady dashboard;
  final HomeFormatter format;
  final DateTime clock;
  final bool unconfirmedNext;

  final _grandPrixSuffix = RegExp(r'\s+Grand Prix$', caseSensitive: false);

  HomeEventModule get event => dashboard.event;
  GrandPrix get race => event.focus.grandPrix;
  String get locale => format.time.locale;
  String get place => race.name.replaceFirst(_grandPrixSuffix, '');
  bool get hasGrandPrixSuffix => _grandPrixSuffix.hasMatch(race.name);
  String get details => [
    ?event.focus.circuit?.name,
    ?format.compactWeekendDates(race),
  ].join('  ·  ');

  late final sessions = [
    for (final session in event.focus.sessions)
      if (session.startTime != null) session,
  ]..sort((a, b) => a.startTime!.compareTo(b.startTime!));

  Session? get focus => switch (race.status) {
    EventStatus.cancelled || EventStatus.postponed => null,
    EventStatus.completed when !race.hasResults => null,
    _ => event.sessionFocus?.session,
  };

  /// Whether [session] is still ahead, so a countdown to it is true.
  bool _isUpcoming(Session session) {
    if (session.status == SessionStatus.completed ||
        session.status == SessionStatus.cancelled ||
        session.status == SessionStatus.postponed ||
        session.status == SessionStatus.live ||
        race.status == EventStatus.cancelled ||
        race.status == EventStatus.postponed ||
        (session.type == SessionType.race && isEventSettled(race))) {
      return false;
    }
    final start = session.startTime;
    return start != null &&
        start.isAfter(clock) &&
        event.phase != HomeTemporalPhase.postRace &&
        !hasElapsedRaceSchedule(race, clock) &&
        !unconfirmedNext;
  }

  String name(Session session) => sessionDisplayName(format.l10n, session);

  String get headline => [
    if (dashboard.calendar.isNotEmpty)
      'ROUND ${two(race.round)} / ${two(dashboard.calendar.length)}'
    else
      'ROUND ${two(race.round)}',
    if (race.format != WeekendFormat.unknown)
      weekendFormatLabel(format.l10n, race.format).toUpperCase(),
  ].join('  ·  ');

  DateTime sessionDate(DateTime utc) =>
      format.time.primaryLocalTime(utc, eventTimeZone: race.timezone);
  String date(DateTime utc, String pattern) =>
      DateFormat(pattern, locale).format(sessionDate(utc));

  /// Whether the reader asked for the circuit's clock but this event has no
  /// usable zone, so the cover shows device times and says so.
  bool get trackTimeUnavailable =>
      sessions.isNotEmpty && format.time.trackTimeUnavailable(race.timezone);

  PresentedTime? _shown(Session? session) =>
      format.time.present(session?.startTime, eventTimeZone: race.timezone);
  String day(Session session) {
    final shown = _shown(session);
    return shown?.crossesDay == true
        ? shown!.primary.dayLabel
        : shown?.primary.weekday ?? '';
  }

  String time(Session session) => _shown(session)?.primary.time ?? '';
  String zone(Session session) => _shown(session)?.primary.zoneLabel ?? '';
  String? secondTime(Session? session) {
    final shown = _shown(session);
    final secondary = shown?.secondary;
    if (secondary == null) return null;
    final day = shown!.crossesDay ? secondary.dayLabel : secondary.weekday;
    return '$day ${secondary.time} ${secondary.zoneLabel}';
  }

  String when(Session? session) {
    if (session == null) {
      return switch (race.status) {
        // The only sign on the cover that the event is not going ahead.
        EventStatus.cancelled || EventStatus.postponed =>
          requiredEventStatusLabel(format.l10n, race.status),
        EventStatus.completed when !race.hasResults =>
          format.l10n.grandPrixResultsPending,
        _ when event.phase == HomeTemporalPhase.postRace => '',
        _ => format.l10n.homeSessionUnavailable,
      };
    }
    final primary = [
      day(session),
      time(session),
      zone(session),
    ].where((part) => part.isNotEmpty).join(' ');
    if (primary.isEmpty) return format.l10n.homeSessionUnavailable;
    return [primary, ?secondTime(session)].join('  ·  ');
  }

  String get countdown {
    final session = focus;
    if (session == null || !_isUpcoming(session)) return '';
    final left = session.startTime!.difference(clock);
    if (left.inDays >= 2) return 'In ${left.inDays} days';
    if (left.inHours >= 1) {
      return 'In ${left.inHours} h ${two(left.inMinutes.remainder(60))} min';
    }
    return 'In ${left.inMinutes} min';
  }
}

String two(int value) => value.toString().padLeft(2, '0');

String grandPrixPlace(CalendarEntry entry) => entry.grandPrix.name.replaceFirst(
  RegExp(r'\s+Grand Prix$', caseSensitive: false),
  '',
);
