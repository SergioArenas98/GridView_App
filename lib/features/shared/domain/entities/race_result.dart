import 'enums.dart';

class FastestLap {
  const FastestLap({this.driverId, this.time, this.lap});

  final String? driverId;
  final Duration? time;
  final int? lap;
}

/// One classification row. Timing is structured: [elapsedTime]/[gapToLeader] are
/// durations and [lapsBehind] is a whole-lap count. [gapText] is an optional
/// display fallback only.
class RaceResultEntry {
  const RaceResultEntry({
    required this.driverId,
    required this.constructorId,
    this.driverName,
    this.constructorName,
    this.constructorColor,
    this.position,
    this.gridPosition,
    this.points,
    required this.status,
    this.laps,
    this.elapsedTime,
    this.gapToLeader,
    this.lapsBehind,
    this.fastestLap,
    this.dnfReason,
    this.gapText,
  });

  final String driverId;
  final String constructorId;

  /// Display names resolved from the locally stored competitor profiles.
  ///
  /// A classification carries identifiers only, so these are **read-only
  /// projections** filled in by the local read and left null by the remote
  /// mapper. Null simply means the competitor has not been synchronised yet;
  /// the caller falls back to the stable identifier rather than inventing a
  /// name.
  final String? driverName;
  final String? constructorName;

  /// The team colour (`#RRGGBB`) of this competitor's constructor for the
  /// classification's season, projected like the names above: the season's
  /// branding colour, else the stable identity's, else null.
  final String? constructorColor;

  final int? position;
  final int? gridPosition;
  final double? points;
  final FinishStatus status;
  final int? laps;
  final Duration? elapsedTime;
  final Duration? gapToLeader;
  final int? lapsBehind;
  final bool? fastestLap;
  final String? dnfReason;
  final String? gapText;
}

/// The classification for a points-awarding session (race or sprint). A
/// not-yet-run session is [ResultStatus.unavailable] with empty [entries].
class RaceResult {
  const RaceResult({
    required this.id,
    required this.season,
    required this.round,
    required this.grandPrixId,
    required this.sessionType,
    required this.status,
    required this.entries,
    this.fastestLap,
  });

  final String id;
  final int season;
  final int round;
  final String grandPrixId;
  final SessionType sessionType;
  final ResultStatus status;
  final List<RaceResultEntry> entries;
  final FastestLap? fastestLap;

  /// Whether [entry] is known to have started from the pit lane.
  ///
  /// Jolpica numbers a pit-lane starter after the last grid slot, and the slot
  /// they left stays empty, so a number beyond the count of classified cars is
  /// a pit-lane start (22 cars, grid 23). It cannot tell when the pit-lane
  /// start was set before the final grid: the slots close up and the number is
  /// an ordinary last place. Jolpica's explicit flag is only in its alpha API,
  /// which GridView does not read.
  bool startedFromPitLane(RaceResultEntry entry) =>
      (entry.gridPosition ?? 0) > entries.length;
}
