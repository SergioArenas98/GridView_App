import 'package:intl/intl.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../../core/time/device_time_zone.dart';
import '../../../calendar/presentation/atlas/geo/geo_data.dart';
import '../../../calendar/presentation/atlas/grand_prix_names.dart'
    show atlasLayoutKey;
import '../../../calendar/presentation/weekend/cover_art.dart'
    show CircuitShape;
import '../../../home/domain/home_race_winner.dart';
import '../../../shared/domain/entities/circuit.dart';
import '../../../shared/domain/entities/entity_profile.dart';
import '../../../shared/domain/entities/enums.dart';
import '../../../shared/domain/entities/grand_prix.dart';
import '../../../shared/domain/relevant_event.dart';
import '../../../shared/presentation/red_horizon/profile_parts.dart'
    show profileCountryFlag;
import '../../../shared/presentation/result_formatting.dart';

/// The largest relative difference between a bundled outline's perimeter and
/// the published lap length for the outline to describe that configuration.
///
/// The bundled outlines are simplified traces, so the 2026 venues with a
/// published length measure within 1 %. A reconfigured circuit differs by
/// more: Yas Marina's pre-2021 layout was 5 % longer than the current one.
const double layoutLengthTolerance = .025;

/// English names for the ISO country codes of the bundled outlines, used only
/// when the API publishes no country. It names the code the flag already
/// shows; it adds no geography of its own.
const Map<String, String> _outlineCountries = {
  'AE': 'United Arab Emirates',
  'AT': 'Austria',
  'AU': 'Australia',
  'AZ': 'Azerbaijan',
  'BE': 'Belgium',
  'BH': 'Bahrain',
  'BR': 'Brazil',
  'CA': 'Canada',
  'CN': 'China',
  'ES': 'Spain',
  'GB': 'United Kingdom',
  'HU': 'Hungary',
  'IT': 'Italy',
  'JP': 'Japan',
  'MC': 'Monaco',
  'MX': 'Mexico',
  'NL': 'Netherlands',
  'PT': 'Portugal',
  'QA': 'Qatar',
  'SA': 'Saudi Arabia',
  'SG': 'Singapore',
  'TR': 'Turkey',
  'US': 'United States',
};

/// The perimeter of a bundled outline, in metres.
double layoutPerimeter(CircuitLayout layout) {
  final points = layout.outline;
  var total = 0.0;
  for (var i = 0; i < points.length; i++) {
    total += (points[(i + 1) % points.length] - points[i]).distance;
  }
  return total;
}

/// The bundled outline for [circuitId] when it may represent the published
/// circuit: reached only through the verified identifier mapping, and, when a
/// lap length is published, matching it within [layoutLengthTolerance].
///
/// Without a published length the mapped outline is kept, as on Race Weekend
/// and Atlas. A venue without a mapped outline (Madring, Sepang) returns null.
CircuitLayout? applicableCircuitLayout(
  GeoData? geo,
  String circuitId, {
  int? lengthMeters,
}) {
  final layout = geo?.circuits[atlasLayoutKey(circuitId)];
  if (layout == null || layout.outline.length < 3) return null;
  if (lengthMeters == null || lengthMeters <= 0) return layout;
  final difference = (layoutPerimeter(layout) - lengthMeters).abs();
  return difference / lengthMeters <= layoutLengthTolerance ? layout : null;
}

/// One event at this circuit in the screen's season.
class CircuitSeasonEvent {
  const CircuitSeasonEvent({
    required this.season,
    required this.round,
    required this.name,
    this.when,
  });

  final int season, round;
  final String name;

  /// The round as the Lab prints it, two digits.
  String get number => '$round'.padLeft(2, '0');

  /// The published weekend dates, or the verified race day. Null when the
  /// event has neither.
  final String? when;
}

/// A cached published race winner at this circuit.
class CircuitWinner {
  const CircuitWinner({
    required this.season,
    required this.round,
    required this.driverId,
    required this.driverName,
    required this.provisional,
    this.laps,
  });

  final int season, round;
  final String driverId, driverName;
  final bool provisional;

  /// The winner's completed laps: an event fact from the classification.
  final int? laps;
}

/// Circuit Detail's presentation facts, derived only from saved data.
///
/// Permanent circuit properties ([metrics], [lines]) are kept apart from the
/// event-specific season calendar and recorded winners.
class CircuitDetailFacts {
  CircuitDetailFacts({
    required this.profile,
    required this.locale,
    required List<GrandPrix> seasonEvents,
    this.layout,
    this.layoutResolved = true,
  }) : events = _events(profile, seasonEvents, locale),
       winners = _winners(profile.publishedRaces);

  final CircuitProfile profile;
  final String locale;
  final CircuitLayout? layout;

  /// Whether the bundled circuit geometry has loaded, so a null [layout]
  /// means the venue has no verified outline rather than "not loaded yet".
  final bool layoutResolved;
  final List<CircuitSeasonEvent> events;
  final List<CircuitWinner> winners;

  Circuit get circuit => profile.circuit;
  int get season => profile.season;
  String get name => circuit.name;
  CircuitShape? get shape => CircuitShape.of(layout);

  /// The event this screen is anchored to in its season: the earliest.
  CircuitSeasonEvent? get event => events.firstOrNull;

  String get roundLabel => switch (event) {
    final event? => 'ROUND ${event.number}   /   $season',
    null => '$season',
  };

  /// The published country code's flag, else the mapped outline's country.
  String get flag => profileCountryFlag(_countryCode);

  String? get _countryCode {
    final published = circuit.countryCode;
    if (profileCountryFlag(published).isNotEmpty) return published;
    return layout?.source.split('-').first.toUpperCase();
  }

  /// Locality and country as published. The Bahrain-branded edition keeps
  /// its published Sepang venue, so its host country comes from the venue.
  /// When neither names the country, the code behind the flag does.
  String get location => [
    _text(circuit.locality),
    _text(circuit.country) ??
        GeoData.venueCountries[circuit.id] ??
        _outlineCountries[_countryCode],
  ].whereType<String>().join(', ');

  /// The permanent figures of the circuit file, in the Lab's metric style.
  List<(String, String)> get metrics => [
    if (circuit.lengthMeters case final metres? when metres > 0)
      ((metres / 1000).toStringAsFixed(3), 'Lap length \u00b7 km'),
    if (circuit.cornerCount case final corners? when corners > 0)
      ('$corners', 'Corners'),
    if (circuit.firstGrandPrixYear case final year?)
      ('$year', 'First Grand Prix'),
  ];

  /// The permanent labelled facts of the circuit file.
  List<(String, String)> get lines => [
    if (lapRecord case final record?) ('Race lap record', record),
    if (switch (circuit.direction) {
          CircuitDirection.clockwise => 'Clockwise',
          CircuitDirection.counterClockwise => 'Anticlockwise',
          _ => null,
        }
        case final direction?)
      ('Direction', direction),
    if (coordinates case final position?) ('Coordinates', position),
  ];

  bool get hasCircuitFile => metrics.isNotEmpty || lines.isNotEmpty;

  /// The published circuit lap record. A race's fastest lap is never used.
  String? get lapRecord {
    final record = circuit.lapRecord;
    final time = ResultFormatter(locale).elapsed(record?.time);
    if (record == null || time == null) return null;
    return [
      time,
      if (record.driverId != null) ?_text(profile.lapRecordDriverName),
      if (record.year case final year?) '$year',
    ].join(' \u00b7 ');
  }

  /// The published coordinates, only when both are valid.
  String? get coordinates {
    final lat = circuit.latitude, lon = circuit.longitude;
    if (lat == null ||
        lon == null ||
        !lat.isFinite ||
        !lon.isFinite ||
        lat.abs() > 90 ||
        lon.abs() > 180) {
      return null;
    }
    return '${_degrees(lat, 'N', 'S')}  \u00b7  ${_degrees(lon, 'E', 'W')}';
  }

  static String _degrees(double value, String plus, String minus) =>
      '${value.abs().toStringAsFixed(4)}\u00b0 ${value < 0 ? minus : plus}';

  static String? _text(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  static List<CircuitSeasonEvent> _events(
    CircuitProfile profile,
    List<GrandPrix> seasonEvents,
    String locale,
  ) {
    final held = [
      for (final event in seasonEvents)
        if (event.circuitId == profile.circuitId &&
            event.season == profile.season)
          event,
    ]..sort((a, b) => a.round.compareTo(b.round));
    if (held.isNotEmpty) {
      return [
        for (final event in held)
          CircuitSeasonEvent(
            season: event.season,
            round: event.round,
            name: event.name,
            when: _when(
              locale,
              startDate: event.startDate,
              endDate: event.endDate,
              raceStart: raceStartOf(event),
              timezone: event.timezone,
            ),
          ),
      ];
    }
    // The circuit's own stored summary when the calendar is not cached.
    final related = profile.relatedGrandPrix;
    if (related == null || related.season != profile.season) return const [];
    final name = _text(related.name);
    if (name == null) return const [];
    return [
      CircuitSeasonEvent(
        season: related.season,
        round: related.round,
        name: name,
        when: _when(
          locale,
          startDate: related.startDate,
          endDate: related.endDate,
        ),
      ),
    ];
  }

  /// Published weekend bounds, else the verified race day in the event's
  /// zone (UTC when the zone is unpublished), else a lone published date.
  static String? _when(
    String locale, {
    String? startDate,
    String? endDate,
    DateTime? raceStart,
    String? timezone,
  }) {
    final start = _date(startDate), end = _date(endDate);
    final day = DateFormat('d MMM y', locale);
    if (start != null && end != null && start.isBefore(end)) {
      final sameMonth = start.year == end.year && start.month == end.month;
      return sameMonth
          ? '${start.day}\u2013${day.format(end)}'
          : '${DateFormat('d MMM', locale).format(start)} \u2013 '
                '${day.format(end)}';
    }
    if (raceStart != null) {
      final location = tryLocation(timezone);
      final local = location == null
          ? raceStart.toUtc()
          : tz.TZDateTime.from(raceStart, location);
      return 'Race ${day.format(local)}';
    }
    final lone = start ?? end;
    return lone == null ? null : day.format(lone);
  }

  static DateTime? _date(String? value) => value == null
      ? null
      : DateFormat('yyyy-MM-dd', 'en').tryParseStrict(value, true);

  static List<CircuitWinner> _winners(List<CircuitPublishedRace> races) => [
    for (final race in races)
      if (resolveHomeRaceWinner(race.result) case final winner?)
        CircuitWinner(
          season: race.season,
          round: race.round,
          driverId: winner.driverId,
          driverName: winner.name,
          provisional: race.result.status == ResultStatus.provisional,
          laps: switch (race.result.entries
              .where((row) => row.position == 1)
              .firstOrNull
              ?.laps) {
            final laps? when laps > 0 => laps,
            _ => null,
          },
        ),
  ];
}
