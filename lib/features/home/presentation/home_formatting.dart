import 'package:intl/intl.dart';

import '../../../core/time/session_time.dart';
import '../../../l10n/app_localizations.dart';
import '../../shared/domain/entities/calendar_entry.dart';
import '../../shared/domain/entities/grand_prix.dart';
import '../../shared/domain/entities/session.dart';
import '../../shared/presentation/result_formatting.dart';
import '../domain/home_session_focus.dart';
import '../domain/home_temporal_state.dart';

/// Presentation helpers shared by the Home modules.
///
/// Everything here is a pure mapping from an already-composed read model to
/// plain, already-formatted strings. Nothing is invented: a value the contract
/// did not supply stays `null` and is simply not rendered, and no identifier is
/// ever humanised into a display name.
class HomeFormatter {
  /// [time] is the one application-wide presentation-time policy, supplied by
  /// the caller rather than constructed here, so Home cannot end up applying a
  /// different Device/Event/Both policy from Calendar or Grand Prix.
  HomeFormatter(this.l10n, this._locale, SessionTimePresenter time)
    : _numbers = ResultFormatter(_locale),
      _time = time;

  final AppLocalizations l10n;
  final String _locale;
  final ResultFormatter _numbers;
  final SessionTimePresenter _time;

  SessionTimePresenter get time => _time;

  /// A championship points total for display, locale-formatted and never
  /// rounded. Points are required by the contract, so a confirmed zero renders
  /// as zero.
  String points(double value) => l10n.homePointsValue(pointsNumber(value));

  /// The bare locale-formatted points number, without the compact unit.
  ///
  /// Screen readers get the spoken form ("241 points") rather than the compact
  /// visual one ("241 pts"), so the two are deliberately separate.
  String pointsNumber(double value) => _numbers.points(value)!;

  /// The hero's section title for the current temporal phase.
  String heroTitle(HomeTemporalPhase phase) => switch (phase) {
    HomeTemporalPhase.preEvent => l10n.homeNextGrandPrix,
    HomeTemporalPhase.raceWeekend => l10n.homeCurrentGrandPrix,
    HomeTemporalPhase.postRace => l10n.homeLatestGrandPrix,
  };

  /// The label introducing the focused session.
  String? sessionFocusLabel(HomeSessionFocus focus) =>
      switch (focus.relevance) {
        HomeSessionRelevance.live => l10n.homeCurrentSession,
        HomeSessionRelevance.next => l10n.homeNextSession,
        HomeSessionRelevance.latest => null,
      };

  /// The hero's compact calendar dates. Keep the locale's month/day order.
  String? compactDateRange(String? startDate, String? endDate) {
    final DateFormat iso = DateFormat('yyyy-MM-dd', 'en');
    final DateTime? start = iso.tryParseStrict(startDate ?? '', true);
    final DateTime? end = iso.tryParseStrict(endDate ?? '', true);
    final DateFormat monthDay = DateFormat.MMMd(_locale);
    if (start == null) return end == null ? null : monthDay.format(end);
    if (end == null || start == end) return monthDay.format(start);
    if (start.year != end.year) {
      final DateFormat full = DateFormat.yMMMd(_locale);
      return '${full.format(start)} – ${full.format(end)}';
    }

    final String first = monthDay.format(start);
    if (start.month == end.month) {
      final DateFormat day = DateFormat.d(_locale);
      final String firstDay = day.format(start);
      if (first.contains(firstDay)) {
        return first.replaceFirst(firstDay, '$firstDay–${day.format(end)}');
      }
    }
    return '$first – ${monthDay.format(end)}';
  }

  /// Use published weekend dates when present. The fallback describes only
  /// the dates spanned by the session starts that are available locally.
  String? compactWeekendDates(GrandPrix event, {Iterable<Session>? sessions}) {
    final dates = compactDateRange(event.startDate, event.endDate);
    if (dates != null) return dates;
    final instants =
        (sessions ?? event.sessions)
            .map((session) => session.startTime)
            .nonNulls
            .toList()
          ..sort();
    if (instants.isEmpty) return null;
    final iso = DateFormat('yyyy-MM-dd', 'en');
    String day(DateTime instant) => iso.format(
      time.primaryLocalTime(instant, eventTimeZone: event.timezone),
    );
    return compactDateRange(day(instants.first), day(instants.last));
  }

  /// The circuit / location line for an event, built only from values that
  /// exist. An unresolved circuit contributes nothing rather than an identifier.
  String? locationLine(CalendarEntry entry) {
    final List<String> parts = <String>[
      ?entry.circuitName,
      ?_place(entry.locality, entry.country),
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  /// The weekend's calendar-only date range, with no timezone conversion, so the
  /// shown dates never shift.
  String? dateRange(String? startDate, String? endDate) =>
      _time.formatDateRange(startDate, endDate);

  String? _place(String? locality, String? country) {
    final List<String> parts = <String>[?locality, ?country];
    return parts.isEmpty ? null : parts.join(', ');
  }
}
