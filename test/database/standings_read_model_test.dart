import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/core/database/daos/competitor_dao.dart';
import 'package:gridview/core/database/daos/standings_dao.dart';
import 'package:gridview/core/database/gridview_database.dart';
import 'package:gridview/features/shared/domain/entities/constructor.dart';
import 'package:gridview/features/shared/domain/entities/driver.dart';
import 'package:gridview/features/shared/domain/entities/season_entry.dart';
import 'package:gridview/features/shared/domain/entities/standing.dart';
import 'package:gridview/features/shared/domain/entities/standing_entry.dart';

/// The Standings presentation read models, read from a real database.
///
/// These prove what the championship tables are allowed to say about their rows:
/// the delivered order is authoritative, the team comes from the standing's own
/// `constructorId` (else the driver's latest season participation) and nothing
/// optional is ever turned into a false value.
void main() {
  late GridViewDatabase db;
  late StandingsDao dao;
  late CompetitorDao competitors;

  setUp(() {
    db = GridViewDatabase.forTesting(NativeDatabase.memory());
    dao = db.standingsDao;
    competitors = db.competitorDao;
  });
  tearDown(() => db.close());

  Future<void> seedCompetitors() async {
    await competitors.upsertDrivers(<Driver>[
      const Driver(
        id: 'max-verstappen',
        fullName: 'Max Verstappen',
        shortCode: 'VER',
      ),
      const Driver(
        id: 'lando-norris',
        fullName: 'Lando Norris',
        shortCode: 'NOR',
      ),
    ]);
    await competitors.upsertConstructors(<Constructor>[
      const Constructor(
        id: 'red-bull',
        name: 'Red Bull Racing',
        colorPrimary: '#1E41FF',
      ),
      const Constructor(id: 'mclaren', name: 'McLaren'),
    ]);
    await competitors
        .replaceConstructorSeasonEntries(2026, <ConstructorSeasonEntry>[
          const ConstructorSeasonEntry(
            id: 'cse-mclaren-2026',
            season: 2026,
            constructorId: 'mclaren',
            fullName: 'McLaren Formula 1 Team',
            colorPrimary: '#FF8000',
          ),
        ]);
  }

  group('drivers read model', () {
    test(
      'joins the stable driver identity and the season team branding',
      () async {
        await seedCompetitors();
        await dao.replaceDriverStandings(2026, <DriverStanding>[
          const DriverStanding(
            season: 2026,
            driverId: 'lando-norris',
            constructorId: 'mclaren',
            position: 1,
            points: 232.5,
            wins: 5,
            podiums: 10,
          ),
          const DriverStanding(
            season: 2026,
            driverId: 'max-verstappen',
            constructorId: 'red-bull',
            position: 2,
            points: 241,
          ),
        ]);

        final List<DriverStandingEntry> rows = await dao.driverStandingEntries(
          2026,
        );

        expect(rows.first.driverName, 'Lando Norris');
        expect(rows.first.driverShortCode, 'NOR');
        // Season branding wins over the stable constructor name.
        expect(rows.first.constructorName, 'McLaren Formula 1 Team');
        expect(rows.first.teamColor, '#FF8000');
        expect(rows.first.points, 232.5);
        expect(rows.first.wins, 5);
        expect(rows.first.podiums, 10);

        // No season entry stored for Red Bull: the stable identity is the
        // fallback, never an invented name.
        expect(rows.last.constructorName, 'Red Bull Racing');
        expect(rows.last.teamColor, '#1E41FF');
        // Optional statistics the contract omitted stay null — never a zero.
        expect(rows.last.wins, isNull);
        expect(rows.last.podiums, isNull);
      },
    );

    test(
      'a null constructorId shows the latest season team (ADR 0033 D8)',
      () async {
        await seedCompetitors();
        // Two stints: McLaren first, Red Bull from round 15. The standing
        // names no constructor because the driver raced for both (S-3).
        await competitors.replaceDriverSeasonEntries(2026, <DriverSeasonEntry>[
          const DriverSeasonEntry(
            id: 'dse-ver-2026-1',
            season: 2026,
            driverId: 'max-verstappen',
            constructorId: 'mclaren',
            startRound: 1,
            endRound: 14,
          ),
          const DriverSeasonEntry(
            id: 'dse-ver-2026-15',
            season: 2026,
            driverId: 'max-verstappen',
            constructorId: 'red-bull',
            startRound: 15,
          ),
        ]);
        await dao.replaceDriverStandings(2026, <DriverStanding>[
          const DriverStanding(
            season: 2026,
            driverId: 'max-verstappen',
            position: 1,
            points: 10,
          ),
        ]);

        final List<DriverStandingEntry> rows = await dao.driverStandingEntries(
          2026,
        );
        // The standing itself is unchanged: no team identity is invented.
        expect(rows.single.constructorId, isNull);
        // The shown team is the latest participation's.
        expect(rows.single.constructorName, 'Red Bull Racing');
        expect(rows.single.teamColor, '#1E41FF');
        expect(rows.single.driverName, 'Max Verstappen');
      },
    );

    test('a single open participation is the latest team', () async {
      await seedCompetitors();
      await competitors.replaceDriverSeasonEntries(2026, <DriverSeasonEntry>[
        const DriverSeasonEntry(
          id: 'dse-nor-2026',
          season: 2026,
          driverId: 'lando-norris',
          constructorId: 'mclaren',
        ),
      ]);
      await dao.replaceDriverStandings(2026, <DriverStanding>[
        const DriverStanding(
          season: 2026,
          driverId: 'lando-norris',
          position: 1,
          points: 10,
        ),
      ]);

      final List<DriverStandingEntry> rows = await dao.driverStandingEntries(
        2026,
      );
      // Season branding still wins over the stable name.
      expect(rows.single.constructorName, 'McLaren Formula 1 Team');
      expect(rows.single.teamColor, '#FF8000');
    });

    test(
      'a named standing team is never replaced by a participation',
      () async {
        await seedCompetitors();
        await competitors.replaceDriverSeasonEntries(2026, <DriverSeasonEntry>[
          const DriverSeasonEntry(
            id: 'dse-ver-2026',
            season: 2026,
            driverId: 'max-verstappen',
            constructorId: 'mclaren',
            startRound: 20,
          ),
        ]);
        await dao.replaceDriverStandings(2026, <DriverStanding>[
          const DriverStanding(
            season: 2026,
            driverId: 'max-verstappen',
            constructorId: 'red-bull',
            position: 1,
            points: 10,
          ),
        ]);

        final List<DriverStandingEntry> rows = await dao.driverStandingEntries(
          2026,
        );
        expect(rows.single.constructorId, 'red-bull');
        expect(rows.single.constructorName, 'Red Bull Racing');
      },
    );

    test('another season\'s participation is never used', () async {
      await seedCompetitors();
      await competitors.replaceDriverSeasonEntries(2025, <DriverSeasonEntry>[
        const DriverSeasonEntry(
          id: 'dse-ver-2025',
          season: 2025,
          driverId: 'max-verstappen',
          constructorId: 'red-bull',
        ),
      ]);
      await dao.replaceDriverStandings(2026, <DriverStanding>[
        const DriverStanding(
          season: 2026,
          driverId: 'max-verstappen',
          position: 1,
          points: 10,
        ),
      ]);

      final List<DriverStandingEntry> rows = await dao.driverStandingEntries(
        2026,
      );
      expect(rows.single.constructorName, isNull);
    });

    test(
      'mid-season stints never duplicate or re-team a standing row',
      () async {
        await seedCompetitors();
        // Two participation entries for one driver in one season.
        await competitors.replaceDriverSeasonEntries(2026, <DriverSeasonEntry>[
          const DriverSeasonEntry(
            id: 'dse-nor-a',
            season: 2026,
            driverId: 'lando-norris',
            constructorId: 'mclaren',
            startRound: 1,
            endRound: 10,
          ),
          const DriverSeasonEntry(
            id: 'dse-nor-b',
            season: 2026,
            driverId: 'lando-norris',
            constructorId: 'red-bull',
            startRound: 11,
          ),
        ]);
        await dao.replaceDriverStandings(2026, <DriverStanding>[
          const DriverStanding(
            season: 2026,
            driverId: 'lando-norris',
            constructorId: 'mclaren',
            position: 1,
            points: 100,
          ),
        ]);

        final List<DriverStandingEntry> rows = await dao.driverStandingEntries(
          2026,
        );
        expect(rows, hasLength(1));
        // Exactly the constructor the standing names — not the later stint.
        expect(rows.single.constructorName, 'McLaren Formula 1 Team');
      },
    );

    test('a read model with no stored identity reports no name', () async {
      // The read model never derives a name from an identifier.
      const DriverStandingEntry entry = DriverStandingEntry(
        standing: DriverStanding(
          season: 2026,
          driverId: 'ghost-driver',
          points: 0,
        ),
        orderIndex: 0,
      );
      expect(entry.driverName, isNull);
      expect(entry.driverId, 'ghost-driver');
    });
  });

  group('constructors read model', () {
    test('prefers season branding, then the stable identity', () async {
      await seedCompetitors();
      await dao.replaceConstructorStandings(2026, <ConstructorStanding>[
        const ConstructorStanding(
          season: 2026,
          constructorId: 'mclaren',
          position: 1,
          points: 460.5,
          wins: 9,
        ),
        const ConstructorStanding(
          season: 2026,
          constructorId: 'red-bull',
          position: 2,
          points: 331,
        ),
      ]);

      final List<ConstructorStandingEntry> rows = await dao
          .constructorStandingEntries(2026);

      expect(rows.first.seasonName, 'McLaren Formula 1 Team');
      expect(rows.first.stableName, 'McLaren');
      expect(rows.first.displayName, 'McLaren Formula 1 Team');
      expect(rows.first.teamColor, '#FF8000');
      expect(rows.first.points, 460.5);
      expect(rows.first.wins, 9);

      expect(rows.last.seasonName, isNull);
      expect(rows.last.displayName, 'Red Bull Racing');
      expect(rows.last.wins, isNull);
      // A display name is never identity.
      expect(rows.last.constructorId, 'red-bull');
    });
  });

  group('delivered order', () {
    test(
      'order_index wins over null, duplicated and non-monotonic positions',
      () async {
        await dao.replaceDriverStandings(2026, <DriverStanding>[
          const DriverStanding(
            season: 2026,
            driverId: 'd-a',
            position: 4,
            points: 10,
          ),
          const DriverStanding(season: 2026, driverId: 'd-b', points: 99),
          const DriverStanding(
            season: 2026,
            driverId: 'd-c',
            position: 1,
            points: 0,
          ),
          const DriverStanding(
            season: 2026,
            driverId: 'd-d',
            position: 1,
            points: 0.5,
          ),
        ]);

        final List<DriverStandingEntry> rows = await dao.driverStandingEntries(
          2026,
        );
        // Exactly as delivered: not by position, not by points, not by name.
        expect(rows.map((DriverStandingEntry r) => r.driverId), <String>[
          'd-a',
          'd-b',
          'd-c',
          'd-d',
        ]);
        expect(rows.map((DriverStandingEntry r) => r.orderIndex), <int>[
          0,
          1,
          2,
          3,
        ]);
        // Duplicated and null positions survive; a confirmed zero stays zero.
        expect(rows[1].position, isNull);
        expect(rows[2].position, 1);
        expect(rows[3].position, 1);
        expect(rows[2].points, 0);
        expect(rows[3].points, 0.5);
      },
    );

    test('constructor rows keep their delivered order too', () async {
      await dao.replaceConstructorStandings(2026, <ConstructorStanding>[
        const ConstructorStanding(
          season: 2026,
          constructorId: 't-low',
          position: 9,
          points: 1,
        ),
        const ConstructorStanding(
          season: 2026,
          constructorId: 't-high',
          position: 1,
          points: 500,
        ),
      ]);
      final List<ConstructorStandingEntry> rows = await dao
          .constructorStandingEntries(2026);
      expect(
        rows.map((ConstructorStandingEntry r) => r.constructorId),
        <String>['t-low', 't-high'],
      );
    });
  });

  group('season isolation', () {
    test(
      'another season is excluded and its stable identities are kept',
      () async {
        await seedCompetitors();
        await dao.replaceDriverStandings(2025, <DriverStanding>[
          const DriverStanding(
            season: 2025,
            driverId: 'max-verstappen',
            constructorId: 'red-bull',
            position: 1,
            points: 400,
          ),
        ]);
        await dao.replaceDriverStandings(2026, <DriverStanding>[
          const DriverStanding(
            season: 2026,
            driverId: 'lando-norris',
            constructorId: 'mclaren',
            position: 1,
            points: 100,
          ),
        ]);

        expect(
          (await dao.driverStandingEntries(
            2026,
          )).map((DriverStandingEntry r) => r.driverId),
          <String>['lando-norris'],
        );
        // The previous season's rows stay on disk, simply unwatched.
        expect(
          (await dao.driverStandingEntries(
            2025,
          )).map((DriverStandingEntry r) => r.driverId),
          <String>['max-verstappen'],
        );
        // Replacing a season's table never deletes competitor identities.
        expect(await competitors.countDriver('max-verstappen'), 1);
        expect(await competitors.countConstructor('red-bull'), 1);
      },
    );

    test('season branding is scoped to the read season', () async {
      await seedCompetitors();
      await competitors
          .replaceConstructorSeasonEntries(2025, <ConstructorSeasonEntry>[
            const ConstructorSeasonEntry(
              id: 'cse-mclaren-2025',
              season: 2025,
              constructorId: 'mclaren',
              fullName: 'McLaren 2025 Team',
            ),
          ]);
      await dao.replaceConstructorStandings(2026, <ConstructorStanding>[
        const ConstructorStanding(
          season: 2026,
          constructorId: 'mclaren',
          position: 1,
          points: 1,
        ),
      ]);

      final List<ConstructorStandingEntry> rows = await dao
          .constructorStandingEntries(2026);
      expect(rows.single.seasonName, 'McLaren Formula 1 Team');
    });
  });

  test('an empty season yields an empty table, not an error', () async {
    expect(await dao.driverStandingEntries(2026), isEmpty);
    expect(await dao.constructorStandingEntries(2026), isEmpty);
  });
}
