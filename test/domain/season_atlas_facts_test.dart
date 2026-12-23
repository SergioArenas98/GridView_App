import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/core/time/device_time_zone.dart';
import 'package:gridview/core/time/session_time.dart';
import 'package:gridview/features/calendar/presentation/atlas/atlas_facts.dart';
import 'package:gridview/features/calendar/presentation/atlas/calendar/calendar_layout.dart';
import 'package:gridview/features/calendar/presentation/atlas/geo/geo_data.dart';
import 'package:gridview/features/shared/domain/entities/calendar_entry.dart';
import 'package:gridview/features/shared/domain/entities/circuit.dart';
import 'package:gridview/features/shared/domain/entities/enums.dart';
import 'package:gridview/features/shared/domain/entities/grand_prix.dart';
import 'package:gridview/features/shared/domain/entities/race_result.dart';
import 'package:gridview/features/shared/domain/entities/session.dart';
import 'package:timezone/data/latest.dart' as tz;

import '../support/domain_fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(tz.initializeTimeZones);

  test(
    'Precision keeps the 31 January weekend intact over the true month boundary',
    () {
      final facts = AtlasFacts(
        events: [
          calendarEntry(
            round: 2,
            name: 'Miami Grand Prix',
            startDate: '2026-01-30',
            endDate: '2026-02-01',
          ),
          calendarEntry(
            round: 9,
            name: 'Undated Grand Prix',
            status: EventStatus.unknown,
          ),
          calendarEntry(
            round: 11,
            name: 'Monaco Grand Prix',
            startDate: '2026-03-15',
          ),
        ],
        geo: GeoData.empty(),
        clock: DateTime.utc(2026, 2, 20),
        time: const SessionTimePresenter(locale: 'en'),
        results: const {},
      );
      final layout = CalendarLayout(
        facts: facts,
        width: 411,
        area: const Rect.fromLTWH(0, 0, 411, 340),
        crossing: MonthCrossing.overflow,
      );
      final opening = facts.byNumber(2)!;
      expect(opening.hasWeekendRange, isTrue);
      final segment = layout.main(opening)!;
      expect((segment.first, segment.last), (30, 32));
      expect(layout.dateAt(segment.row, 32), DateTime.utc(2026, 2, 1));
      expect(layout.main(facts.byNumber(9)!), isNull);
      expect(opening.state, AtlasState.elapsed);
      expect(opening.done, isFalse);
      expect(facts.byNumber(9)!.state, AtlasState.unconfirmed);
      expect(facts.byNumber(9)!.where, isNull);
      expect(facts.byNumber(11)!.weekdays, 'Sun 15 Mar');
      expect(facts.byNumber(11)!.raceDateOnly, isFalse);
    },
  );

  test('a race start sets one venue day and never expands to a weekend', () {
    final race = Session(
      id: 'race',
      type: SessionType.race,
      status: SessionStatus.unknown,
      startTime: DateTime.utc(2026, 1, 31, 23, 30),
    );
    final practice = Session(
      id: 'practice',
      type: SessionType.practice1,
      status: SessionStatus.unknown,
      startTime: DateTime.utc(2026, 1, 30, 12),
    );
    CalendarEntry event(
      int round, {
      String? zone,
      String? start,
      String? end,
      required List<Session> sessions,
    }) => CalendarEntry(
      grandPrix: GrandPrix(
        id: 'event-$round',
        season: 2026,
        round: round,
        eventSlug: 'event-$round',
        name: 'Grand Prix $round',
        circuitId: 'spa-francorchamps',
        status: EventStatus.unknown,
        format: WeekendFormat.standard,
        timezone: zone,
        startDate: start,
        endDate: end,
        sessions: sessions,
        hasResults: false,
      ),
    );
    final facts = AtlasFacts(
      events: [
        event(1, zone: 'Europe/Brussels', sessions: [practice, race]),
        event(2, sessions: [race]),
        event(3, sessions: [practice]),
        event(4, start: '2026-01-30', sessions: [race]),
        event(5, start: '2026-02-01', end: '2026-01-30', sessions: [race]),
      ],
      geo: GeoData.empty(),
      clock: DateTime.utc(2026, 2, 20),
      time: const SessionTimePresenter(
        locale: 'en',
        deviceTimeZone: DeviceTimeZone.iana('America/New_York'),
      ),
      results: const {},
    );
    final layout = CalendarLayout(
      facts: facts,
      width: 411,
      area: const Rect.fromLTWH(0, 0, 411, 340),
      crossing: MonthCrossing.overflow,
    );
    final zoned = facts.byNumber(1)!;
    expect(zoned.raceDateOnly, isTrue);
    expect(zoned.start, DateTime.utc(2026, 2, 1));
    expect(zoned.end, zoned.start);
    expect(zoned.time?.primary.dayLabel, 'Sat Jan 31');
    expect(zoned.state, AtlasState.elapsed);
    final segment = layout.main(zoned)!;
    expect(segment.days, 1);
    expect(layout.dateAt(segment.row, segment.first), zoned.raceDay);
    for (final round in [2, 4, 5]) {
      final point = facts.byNumber(round)!;
      expect(point.raceDateOnly, isTrue);
      expect(point.start, DateTime.utc(2026, 1, 31));
      expect(point.end, point.start);
    }
    final practiceOnly = facts.byNumber(3)!;
    expect(practiceOnly.start, isNull);
    expect(practiceOnly.time, isNull);
    expect(layout.main(practiceOnly), isNull);
  });

  test('Sepang, Sakhir and Madring resolve by their own circuit IDs', () async {
    final facts = AtlasFacts(
      events: [
        calendarEntry(
          round: 1,
          name: 'Bahrain Grand Prix',
          circuitId: 'sepang',
        ),
        calendarEntry(
          round: 2,
          name: 'Bahrain Grand Prix',
          circuitId: 'bahrain-international',
        ),
        calendarEntry(
          round: 3,
          name: 'Spanish Grand Prix',
          circuitId: 'madrid',
        ),
        calendarEntry(
          round: 4,
          name: 'Bahrain Grand Prix',
          circuitId: 'unknown',
        ),
        calendarEntry(
          round: 5,
          name: 'Published Circuit Grand Prix',
          circuit: const Circuit(
            id: 'published-venue',
            name: 'Published Venue',
            latitude: 21,
            longitude: 30,
          ),
        ),
      ],
      geo: await GeoData.load(),
      clock: DateTime.utc(2026),
      time: const SessionTimePresenter(locale: 'en'),
      results: const {},
    );
    final sepang = facts.byNumber(1)!;
    expect((sepang.where!.lon, sepang.where!.lat), (101.738, 2.761));
    expect(sepang.layout, isNull);
    final sakhir = facts.byNumber(2)!;
    expect(sakhir.layout?.source, 'bh-2002');
    expect(sakhir.where!.lon, closeTo(50.51, .01));
    final madrid = facts.byNumber(3)!;
    expect((madrid.where!.lon, madrid.where!.lat), (-3.620, 40.471));
    expect(madrid.layout, isNull);
    expect(facts.byNumber(4)!.where, isNull);
    final published = facts.byNumber(5)!.where!;
    expect((published.lon, published.lat), (30, 21));
  });

  test(
    'the 2027 venues have a point, an outline, a place and a code',
    () async {
      // No circuit is stored yet, so everything comes from the bundled data.
      final facts = AtlasFacts(
        events: [
          for (final (index, (name, circuitId)) in const [
            ('Bahrain Grand Prix', 'bahrain-international'),
            ('Portuguese Grand Prix', 'portimao'),
            ('Turkish Grand Prix', 'istanbul-park'),
          ].indexed)
            calendarEntry(round: index + 1, name: name, circuitId: circuitId),
        ],
        geo: await GeoData.load(),
        clock: DateTime.utc(2027),
        time: const SessionTimePresenter(locale: 'en'),
        results: const {},
      );
      expect(facts.hasUnmapped, isFalse);
      expect(facts.headerFacts, startsWith('3 COUNTRIES'));
      for (final (round, source, lon, lat, code, en, es) in const [
        (1, 'bh-2002', 50.51, 26.03, 'BHR', 'Bahrain', 'Baréin'),
        (2, 'pt-2008', -8.63, 37.23, 'POR', 'Portugal', 'Portugal'),
        (3, 'tr-2005', 29.41, 40.96, 'TUR', 'Turkey', 'Turquía'),
      ]) {
        final event = facts.byNumber(round)!;
        expect(event.layout?.source, source);
        expect(event.where!.lon, closeTo(lon, .01));
        expect(event.where!.lat, closeTo(lat, .01));
        expect(event.code, code);
        expect(event.placeIn('en'), en);
        expect(event.placeIn('es'), es);
      }
    },
  );

  test('only the matching published race classification can name a winner', () {
    final event = calendarEntry(
      round: 12,
      name: 'Italian Grand Prix',
      hasResults: true,
      status: EventStatus.unknown,
    );
    AtlasRound withSession(SessionType type, {bool showWinners = true}) =>
        AtlasFacts(
          showWinners: showWinners,
          events: [event],
          geo: GeoData.empty(),
          clock: DateTime.utc(2026, 12, 20),
          time: const SessionTimePresenter(locale: 'en'),
          results: {
            12: RaceResult(
              id: 'classification',
              season: 2026,
              round: 12,
              grandPrixId: event.id,
              status: ResultStatus.finalResult,
              sessionType: type,
              entries: const [
                RaceResultEntry(
                  driverId: 'published-driver',
                  constructorId: 'published-team',
                  driverName: 'Published Driver',
                  position: 1,
                  status: FinishStatus.finished,
                ),
              ],
            ),
          },
        ).rounds.single;
    expect(withSession(SessionType.sprint).winner, isNull);
    final published = withSession(SessionType.race);
    expect(published.state, AtlasState.completed);
    expect(published.winner?.name, 'Published Driver');
    expect(published.winner?.color, isNull);
    // v1 names no round's winner: the cached classification still settles
    // the round, but the name would only exist for rounds opened earlier.
    expect(showAtlasRoundWinners, isFalse);
    final hidden = withSession(SessionType.race, showWinners: false);
    expect(hidden.state, AtlasState.completed);
    expect(hidden.winner, isNull);
  });
}
