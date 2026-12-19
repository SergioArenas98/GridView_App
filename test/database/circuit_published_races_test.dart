import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/core/database/gridview_database.dart';
import 'package:gridview/features/shared/domain/entities/entity_profile.dart';
import 'package:gridview/features/shared/domain/entities/enums.dart';
import 'package:gridview/features/shared/domain/entities/race_result.dart';

void main() {
  late GridViewDatabase db;

  Future<void> event(int season, int round, String circuitId) async {
    await db
        .into(db.seasons)
        .insert(
          SeasonsCompanion.insert(year: Value<int>(season), status: 'active'),
          mode: InsertMode.insertOrIgnore,
        );
    await db
        .into(db.grandPrixEvents)
        .insert(
          GrandPrixEventsCompanion.insert(
            id: '$season-r$round',
            season: season,
            round: round,
            eventSlug: 'r$round',
            name: 'Event $round',
            circuitId: circuitId,
            status: 'completed',
            format: 'standard',
          ),
        );
  }

  RaceResult result(
    int season,
    int round, {
    SessionType type = SessionType.race,
    ResultStatus status = ResultStatus.finalResult,
  }) => RaceResult(
    id: '$season-r$round-${type.wire}',
    season: season,
    round: round,
    grandPrixId: '$season-r$round',
    sessionType: type,
    status: status,
    entries: const [
      RaceResultEntry(
        driverId: 'winner',
        constructorId: 'team',
        position: 1,
        laps: 44,
        status: FinishStatus.finished,
      ),
    ],
  );

  setUp(() async {
    db = GridViewDatabase.forTesting(NativeDatabase.memory());
    await db
        .into(db.circuits)
        .insert(CircuitsCompanion.insert(id: 'spa', name: 'Spa'));
    await db
        .into(db.circuits)
        .insert(CircuitsCompanion.insert(id: 'monza', name: 'Monza'));
    await db
        .into(db.drivers)
        .insert(DriversCompanion.insert(id: 'winner', fullName: 'Winner'));
  });
  tearDown(() => db.close());

  test(
    'the circuit profile carries only its own cached race results',
    () async {
      await event(2025, 13, 'spa');
      await event(2026, 13, 'spa');
      await event(2026, 14, 'monza');
      await db.resultsDao.writeRaceResult(result(2025, 13));
      await db.resultsDao.writeRaceResult(
        result(2026, 13, status: ResultStatus.provisional),
      );
      await db.resultsDao.writeRaceResult(
        result(2026, 13, type: SessionType.sprint),
      );
      await db.resultsDao.writeRaceResult(result(2026, 14));

      final CircuitProfile? profile = await db.calendarDao.circuitProfile(
        2026,
        'spa',
      );
      expect(profile!.publishedRaces.map((race) => (race.season, race.round)), [
        (2026, 13),
        (2025, 13),
      ]);
      expect(
        profile.publishedRaces.map((race) => race.result.sessionType).toSet(),
        {SessionType.race},
      );
      expect(
        profile.publishedRaces.first.result.status,
        ResultStatus.provisional,
      );
      expect(
        profile.publishedRaces.first.result.entries.single.driverName,
        'Winner',
      );
      expect(profile.publishedRaces.first.eventName, 'Event 13');
    },
  );

  test('a newly cached classification reaches the watched profile', () async {
    await event(2026, 13, 'spa');
    final stream = db.calendarDao.watchCircuitProfile(2026, 'spa');
    final seen = <int>[];
    final sub = stream.listen((p) => seen.add(p!.publishedRaces.length));
    await pumpEventQueue();
    await db.resultsDao.writeRaceResult(result(2026, 13));
    await pumpEventQueue();
    await sub.cancel();
    expect(seen.first, 0);
    expect(seen.last, 1);
  });
}
