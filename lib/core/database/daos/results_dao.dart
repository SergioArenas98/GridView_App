import 'package:drift/drift.dart';

import '../../../features/shared/domain/entities/entity_profile.dart';
import '../../../features/shared/domain/entities/enums.dart';
import '../../../features/shared/domain/entities/race_result.dart';
import '../competitor_tables.dart';
import '../entity_validation.dart';
import '../gridview_database.dart';
import '../result_tables.dart';
import '../tables.dart';
import '../unresolved_identity.dart';

part 'results_dao.g.dart';

/// Local data source for race/sprint classifications.
///
/// A [RaceResult] is written in one transaction: its row is upserted and its
/// classification entries are replaced wholesale (obsolete rows never linger),
/// preserving the classification order via an explicit index. Durations are
/// stored as whole milliseconds and reconstructed into [Duration]s on read.
/// The parent Grand Prix must already exist (results are synchronised after
/// their event); referenced drivers/constructors are ensured defensively.
@DriftAccessor(
  tables: <Type>[RaceResults, RaceResultEntries, Drivers, Constructors],
)
class ResultsDao extends DatabaseAccessor<GridViewDatabase>
    with _$ResultsDaoMixin {
  ResultsDao(super.db);

  // ---------------------------------------------------------------------------
  // Writes
  // ---------------------------------------------------------------------------

  Future<void> writeRaceResult(RaceResult result) {
    return transaction(() async {
      validateSlug(result.id, field: 'race result id');
      validateSlug(result.grandPrixId, field: 'grandPrixId');
      validateSeason(result.season, field: 'result season');
      validateRound(result.round, field: 'result round');

      // A result document is owned by its Grand Prix (FK). The event must be
      // synchronised first (via the calendar or the Grand Prix detail); we never
      // fabricate a placeholder event, so a missing parent is a typed rejection
      // that leaves the cache untouched.
      final GrandPrixRow? parent =
          await (select(attachedDatabase.grandPrixEvents)
                ..where((GrandPrixEvents g) => g.id.equals(result.grandPrixId)))
              .getSingleOrNull();
      if (parent == null) {
        throw InvalidEntityException(
          'Grand Prix "${result.grandPrixId}" is not present; synchronise the '
          'event before its results.',
        );
      }
      for (final RaceResultEntry e in result.entries) {
        validateSlug(e.driverId, field: 'driverId');
        validateSlug(e.constructorId, field: 'constructorId');
      }

      final String? fastestLapDriver = result.fastestLap?.driverId;
      if (fastestLapDriver != null) await _ensureDriver(fastestLapDriver);

      await into(raceResults).insertOnConflictUpdate(_resultCompanion(result));

      await (delete(
        raceResultEntries,
      )..where((RaceResultEntries e) => e.raceResultId.equals(result.id))).go();
      for (int i = 0; i < result.entries.length; i++) {
        final RaceResultEntry entry = result.entries[i];
        await _ensureDriver(entry.driverId);
        await _ensureConstructor(entry.constructorId);
        await into(
          raceResultEntries,
        ).insert(_entryCompanion(result.id, entry, i));
      }
    });
  }

  // ---------------------------------------------------------------------------
  // Reads
  // ---------------------------------------------------------------------------

  Future<RaceResult?> raceResult(String id) async {
    final RaceResultRow? row = await (select(
      raceResults,
    )..where((RaceResults r) => r.id.equals(id))).getSingleOrNull();
    if (row == null) return null;
    return _resultFrom(row, await _entriesFor(id, row.season));
  }

  Future<List<RaceResult>> resultsForGrandPrix(String grandPrixId) async {
    final List<RaceResultRow> rows =
        await (select(raceResults)
              ..where((RaceResults r) => r.grandPrixId.equals(grandPrixId))
              ..orderBy(<OrderClauseGenerator<RaceResults>>[
                (RaceResults r) => OrderingTerm(expression: r.sessionType),
              ]))
            .get();
    final List<RaceResult> results = <RaceResult>[];
    for (final RaceResultRow row in rows) {
      results.add(_resultFrom(row, await _entriesFor(row.id, row.season)));
    }
    return results;
  }

  /// All result documents for a (season, round) — a sprint weekend has both a
  /// sprint and a race document — ordered by session type.
  Future<List<RaceResult>> resultsForSeasonRound(int season, int round) async {
    final List<RaceResultRow> rows =
        await (select(raceResults)
              ..where(
                (RaceResults r) =>
                    r.season.equals(season) & r.round.equals(round),
              )
              ..orderBy(<OrderClauseGenerator<RaceResults>>[
                (RaceResults r) => OrderingTerm(expression: r.sessionType),
              ]))
            .get();
    final List<RaceResult> results = <RaceResult>[];
    for (final RaceResultRow row in rows) {
      results.add(_resultFrom(row, await _entriesFor(row.id, row.season)));
    }
    return results;
  }

  /// Recent rows already present in the local results cache.
  Future<List<DriverPublishedResult>> recentDriverResults(
    int season,
    String driverId,
  ) async {
    final events = attachedDatabase.grandPrixEvents;
    final query =
        select(raceResults).join([
            innerJoin(
              raceResultEntries,
              raceResultEntries.raceResultId.equalsExp(raceResults.id),
            ),
            innerJoin(events, events.id.equalsExp(raceResults.grandPrixId)),
          ])
          ..where(
            raceResults.season.equals(season) &
                raceResultEntries.driverId.equals(driverId) &
                raceResults.status.isIn([
                  ResultStatus.finalResult.wire,
                  ResultStatus.provisional.wire,
                ]) &
                raceResults.sessionType.isIn([
                  SessionType.race.wire,
                  SessionType.sprint.wire,
                ]),
          )
          ..orderBy([
            OrderingTerm.desc(raceResults.round),
            OrderingTerm.asc(raceResults.sessionType),
          ])
          ..limit(12);
    return [
      for (final record in await query.get())
        DriverPublishedResult(
          round: record.readTable(raceResults).round,
          eventName: record.readTable(events).name,
          session: SessionType.fromWire(
            record.readTable(raceResults).sessionType,
          ),
          status: ResultStatus.fromWire(record.readTable(raceResults).status),
          row: _entryFrom(record.readTable(raceResultEntries)),
          startDate: record.readTable(events).startDate,
          endDate: record.readTable(events).endDate,
          raceStart: record.readTable(events).summaryRaceStartTimeUtc,
          timezone: record.readTable(events).timezone,
        ),
    ];
  }

  /// Recent published sessions with a recorded entry for this constructor.
  /// The inner selection limits sessions before the outer query reads all
  /// matching rows from each session.
  Future<List<ConstructorPublishedResult>> recentConstructorResults(
    int season,
    String constructorId,
  ) async {
    final matchingEntries = selectOnly(raceResultEntries)
      ..addColumns([raceResultEntries.raceResultId])
      ..where(raceResultEntries.constructorId.equals(constructorId));
    final recent = selectOnly(raceResults)
      ..addColumns([raceResults.id])
      ..where(
        raceResults.season.equals(season) &
            raceResults.id.isInQuery(matchingEntries) &
            raceResults.status.isIn([
              ResultStatus.finalResult.wire,
              ResultStatus.provisional.wire,
            ]) &
            raceResults.sessionType.isIn([
              SessionType.race.wire,
              SessionType.sprint.wire,
            ]),
      )
      ..orderBy([
        OrderingTerm.desc(raceResults.round),
        OrderingTerm.asc(raceResults.sessionType),
      ])
      ..limit(12);
    final events = attachedDatabase.grandPrixEvents;
    final query =
        select(raceResults).join([
            innerJoin(events, events.id.equalsExp(raceResults.grandPrixId)),
            innerJoin(
              raceResultEntries,
              raceResultEntries.raceResultId.equalsExp(raceResults.id),
            ),
            innerJoin(
              drivers,
              drivers.id.equalsExp(raceResultEntries.driverId),
            ),
          ])
          ..where(
            raceResults.id.isInQuery(recent) &
                raceResultEntries.constructorId.equals(constructorId),
          )
          ..orderBy([
            OrderingTerm.desc(raceResults.round),
            OrderingTerm.asc(raceResults.sessionType),
            OrderingTerm.asc(raceResultEntries.orderIndex),
          ]);
    final sessions = <String, ConstructorPublishedResult>{};
    for (final record in await query.get()) {
      final result = record.readTable(raceResults);
      final event = record.readTable(events);
      final session = sessions.putIfAbsent(
        result.id,
        () => ConstructorPublishedResult(
          round: result.round,
          eventName: event.name,
          session: SessionType.fromWire(result.sessionType),
          status: ResultStatus.fromWire(result.status),
          startDate: event.startDate,
          endDate: event.endDate,
          raceStart: event.summaryRaceStartTimeUtc,
          timezone: event.timezone,
          entries: [],
        ),
      );
      session.entries.add(
        _entryFrom(
          record.readTable(raceResultEntries),
          driverName: resolvedDisplayName(record.readTable(drivers).fullName),
        ),
      );
    }
    return sessions.values.toList(growable: false);
  }

  Stream<List<RaceResult>> watchResultsForSeasonRound(int season, int round) =>
      _watch(<ResultSetImplementation<dynamic, dynamic>>[
        raceResults,
        raceResultEntries,
      ], () => resultsForSeasonRound(season, round));

  Future<int> countResultsForSeasonRound(int season, int round) async {
    final List<RaceResultRow> rows =
        await (select(raceResults)..where(
              (RaceResults r) =>
                  r.season.equals(season) & r.round.equals(round),
            ))
            .get();
    return rows.length;
  }

  Stream<T> _watch<T>(
    List<ResultSetImplementation<dynamic, dynamic>> tables,
    Future<T> Function() read,
  ) async* {
    yield await read();
    yield* attachedDatabase
        .tableUpdates(TableUpdateQuery.onAllTables(tables))
        .asyncMap((_) => read());
  }

  Future<List<RaceResultEntry>> _entriesFor(String resultId, int season) async {
    final List<RaceResultEntryRow> rows =
        await (select(raceResultEntries)
              ..where((RaceResultEntries e) => e.raceResultId.equals(resultId))
              ..orderBy(<OrderClauseGenerator<RaceResultEntries>>[
                (RaceResultEntries e) => OrderingTerm(expression: e.orderIndex),
              ]))
            .get();
    if (rows.isEmpty) return const <RaceResultEntry>[];

    // Resolve competitor display names from the locally stored profiles. A
    // classification carries identifiers only, so a name that has not been
    // synchronised yet simply stays null.
    final List<DriverRow> driverRows =
        await (select(drivers)..where(
              (Drivers d) => d.id.isIn(
                rows.map((RaceResultEntryRow r) => r.driverId).toSet(),
              ),
            ))
            .get();
    final List<ConstructorRow> constructorRows =
        await (select(constructors)..where(
              (Constructors c) => c.id.isIn(
                rows.map((RaceResultEntryRow r) => r.constructorId).toSet(),
              ),
            ))
            .get();
    // A referential stub carries no name, so it resolves to null exactly like a
    // missing row: the classification shows the identifier's entry without
    // inventing a display name for it.
    final Map<String, String> driverNames = <String, String>{
      for (final DriverRow d in driverRows)
        if (resolvedDisplayName(d.fullName) case final String name) d.id: name,
    };
    final Map<String, String> constructorNames = <String, String>{
      for (final ConstructorRow c in constructorRows)
        if (resolvedDisplayName(c.name) case final String name) c.id: name,
    };
    // The team colour of the classification's own season (its branding), with
    // the stable identity's colour as the fallback. Read-only, like the names.
    final Map<String, String?> seasonColors = <String, String?>{
      for (final ConstructorSeasonEntryRow e
          in await (select(attachedDatabase.constructorSeasonEntries)..where(
                (ConstructorSeasonEntries e) =>
                    e.season.equals(season) &
                    e.constructorId.isIn(constructorNames.keys.toSet()),
              ))
              .get())
        e.constructorId: e.colorPrimary,
    };
    final Map<String, String?> identityColors = <String, String?>{
      for (final ConstructorRow c in constructorRows) c.id: c.colorPrimary,
    };

    return rows
        .map(
          (RaceResultEntryRow r) => _entryFrom(
            r,
            driverName: driverNames[r.driverId],
            constructorName: constructorNames[r.constructorId],
            constructorColor:
                seasonColors[r.constructorId] ??
                identityColors[r.constructorId],
          ),
        )
        .toList(growable: false);
  }

  // ---------------------------------------------------------------------------
  // Reference ensuring
  // ---------------------------------------------------------------------------

  /// A classification can legitimately arrive before the competitor
  /// collections, so a missing identity is created as a **referential stub**
  /// through the single creation path in [CompetitorDao] — never as a name
  /// derived from the identifier, and never overwriting an identity that already
  /// synchronised.
  Future<void> _ensureDriver(String id) =>
      attachedDatabase.competitorDao.ensureDriverIdentity(id);

  Future<void> _ensureConstructor(String id) =>
      attachedDatabase.competitorDao.ensureConstructorIdentity(id);

  // ---------------------------------------------------------------------------
  // Mapping
  // ---------------------------------------------------------------------------

  RaceResultsCompanion _resultCompanion(RaceResult r) =>
      RaceResultsCompanion.insert(
        id: r.id,
        season: r.season,
        round: r.round,
        grandPrixId: r.grandPrixId,
        sessionType: r.sessionType.wire,
        status: r.status.wire,
        fastestLapDriverId: Value<String?>(r.fastestLap?.driverId),
        fastestLapTimeMillis: Value<int?>(r.fastestLap?.time?.inMilliseconds),
        fastestLapLap: Value<int?>(r.fastestLap?.lap),
      );

  RaceResultEntriesCompanion _entryCompanion(
    String resultId,
    RaceResultEntry e,
    int order,
  ) => RaceResultEntriesCompanion.insert(
    raceResultId: resultId,
    driverId: e.driverId,
    constructorId: e.constructorId,
    position: Value<int?>(e.position),
    gridPosition: Value<int?>(e.gridPosition),
    points: Value<double?>(e.points),
    status: e.status.wire,
    laps: Value<int?>(e.laps),
    elapsedTimeMillis: Value<int?>(e.elapsedTime?.inMilliseconds),
    gapToLeaderMillis: Value<int?>(e.gapToLeader?.inMilliseconds),
    lapsBehind: Value<int?>(e.lapsBehind),
    fastestLap: Value<bool?>(e.fastestLap),
    dnfReason: Value<String?>(e.dnfReason),
    gapText: Value<String?>(e.gapText),
    orderIndex: order,
  );

  RaceResult _resultFrom(RaceResultRow r, List<RaceResultEntry> entries) =>
      RaceResult(
        id: r.id,
        season: r.season,
        round: r.round,
        grandPrixId: r.grandPrixId,
        sessionType: SessionType.fromWire(r.sessionType),
        status: ResultStatus.fromWire(r.status),
        entries: entries,
        fastestLap: _fastestLapFrom(r),
      );

  FastestLap? _fastestLapFrom(RaceResultRow r) {
    if (r.fastestLapDriverId == null &&
        r.fastestLapTimeMillis == null &&
        r.fastestLapLap == null) {
      return null;
    }
    return FastestLap(
      driverId: r.fastestLapDriverId,
      time: _durationOrNull(r.fastestLapTimeMillis),
      lap: r.fastestLapLap,
    );
  }

  RaceResultEntry _entryFrom(
    RaceResultEntryRow r, {
    String? driverName,
    String? constructorName,
    String? constructorColor,
  }) => RaceResultEntry(
    driverId: r.driverId,
    constructorId: r.constructorId,
    driverName: driverName,
    constructorName: constructorName,
    constructorColor: constructorColor,
    position: r.position,
    gridPosition: r.gridPosition,
    points: r.points,
    status: FinishStatus.fromWire(r.status),
    laps: r.laps,
    elapsedTime: _durationOrNull(r.elapsedTimeMillis),
    gapToLeader: _durationOrNull(r.gapToLeaderMillis),
    lapsBehind: r.lapsBehind,
    fastestLap: r.fastestLap,
    dnfReason: r.dnfReason,
    gapText: r.gapText,
  );

  Duration? _durationOrNull(int? millis) =>
      millis == null ? null : Duration(milliseconds: millis);
}
