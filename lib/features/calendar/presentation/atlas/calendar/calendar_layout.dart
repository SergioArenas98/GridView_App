import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../atlas_facts.dart';

/// The days of one weekend that fall in one row.
///
/// Columns count days from 1. In an overflow layout a column past the end of
/// its month is a day of the next month (column 32 of August is 1 September).
class Segment {
  const Segment({
    required this.row,
    required this.first,
    required this.last,
    this.main = true,
    this.cutBefore = false,
    this.cutAfter = false,
  });

  final int row, first, last;

  /// The part that carries the round's number when a weekend is split.
  final bool main;

  /// The weekend began in the row above, or carries on into the row below.
  final bool cutBefore, cutAfter;

  int get days => last - first + 1;
}

/// How a weekend that crosses a month boundary is placed.
enum MonthCrossing {
  /// Kept whole in its first month's row; the days after the month's end run
  /// into overflow columns, each one still its true date in the next month.
  overflow,

  /// Split at the boundary: each month's days in that month's row.
  split,
}

/// Months down, days across, sized so the whole season fits [area].
class CalendarLayout {
  CalendarLayout({
    required this.facts,
    required this.width,
    required this.area,
    required this.crossing,
    this.labelColumn = 34,
    this.axis = 0,
    this.margin = 16,
    this.maxRow = 46,
  }) {
    months = _months();
    for (final round in facts.rounds) {
      _segments[round.round] = _segmentsOf(round);
    }
    columns = crossing == MonthCrossing.split
        ? 31
        : math.max(
            31,
            _segments.values
                .expand((s) => s)
                .map((s) => s.last)
                .fold<int>(31, math.max),
          );
  }

  final AtlasFacts facts;
  final double width;
  final Rect area;
  final MonthCrossing crossing;

  /// Room for the month names, and above the rows for a day axis.
  final double labelColumn, axis, margin, maxRow;

  late final List<DateTime> months;
  late final int columns;
  final _segments = <int, List<Segment>>{};

  double get rowHeight =>
      math.min((area.height - axis) / months.length, maxRow);
  double get top =>
      area.top + axis + (area.height - axis - rowHeight * months.length) / 2;
  double get axisTop => top - axis;
  double get bottom => top + rowHeight * months.length;
  double get left => margin + labelColumn;
  double get right => width - margin;
  double get dayWidth => (right - left) / columns;

  double rowTop(int row) => top + row * rowHeight;
  double colX(int column) => left + (column - 1) * dayWidth;
  double colCentre(int column) => colX(column) + dayWidth / 2;

  int daysIn(int row) {
    final m = months[row];
    return DateTime.utc(m.year, m.month + 1, 0).day;
  }

  /// The true date of a column in a row; past the month's end, the next
  /// month's.
  DateTime dateAt(int row, int column) {
    final m = months[row];
    return DateTime.utc(m.year, m.month, column);
  }

  DateTime get today =>
      DateTime.utc(facts.clock.year, facts.clock.month, facts.clock.day);

  /// Days wholly before the replay clock's day.
  bool elapsed(int row, int column) => dateAt(row, column).isBefore(today);

  int? rowOf(DateTime day) {
    final i = months.indexOf(DateTime.utc(day.year, day.month));
    return i < 0 ? null : i;
  }

  /// The replay clock on its month's row, or null outside the season.
  (int row, double x)? get now {
    final clock = facts.clock;
    final row = rowOf(clock);
    if (row == null) return null;
    return (
      row,
      left + (clock.day - 1 + (clock.hour + clock.minute / 60) / 24) * dayWidth,
    );
  }

  List<Segment> segments(AtlasRound round) => _segments[round.round]!;
  Segment? main(AtlasRound round) =>
      segments(round).where((s) => s.main).firstOrNull;

  /// A segment's days, from [top] below its row's top, [height] tall.
  Rect span(Segment s, double top, double height, {double inset = 0}) =>
      Rect.fromLTRB(
        colX(s.first) + inset,
        rowTop(s.row) + top,
        colX(s.last + 1) - inset,
        rowTop(s.row) + top + height,
      );

  /// The whole row height over a segment's days: the touch target.
  Rect target(Segment s) => span(s, 0, rowHeight);

  /// The round under [at], or the nearest within reach.
  AtlasRound? hit(Offset at) {
    AtlasRound? best;
    var distance = 24.0;
    for (final round in facts.rounds) {
      for (final s in segments(round)) {
        final box = target(s).inflate(2);
        if (box.contains(at)) return round;
        final d = (box.center - at).distance - box.width / 2;
        if (d < distance) {
          distance = d;
          best = round;
        }
      }
    }
    return best;
  }

  List<DateTime> _months() {
    final starts = facts.rounds.map((r) => r.start).nonNulls.toList()..sort();
    if (starts.isEmpty) return const [];
    final first = starts.first;
    final ends = facts.rounds.map((r) => r.end).nonNulls.toList()..sort();
    final last = crossing == MonthCrossing.split ? ends.last : starts.last;
    final out = <DateTime>[];
    var m = DateTime.utc(first.year, first.month);
    final end = DateTime.utc(last.year, last.month);
    while (!m.isAfter(end)) {
      out.add(m);
      m = DateTime.utc(m.year, m.month + 1);
    }
    return out;
  }

  List<Segment> _segmentsOf(AtlasRound round) {
    final start = round.start, end = round.end;
    if (start == null || end == null) return const [];
    final startRow = rowOf(start)!;
    if (crossing == MonthCrossing.overflow ||
        (start.month == end.month && start.year == end.year)) {
      return [
        Segment(
          row: startRow,
          first: start.day,
          last: start.day + end.difference(start).inDays,
        ),
      ];
    }
    final parts = <(int, int, int)>[];
    var day = start;
    while (!day.isAfter(end)) {
      final row = rowOf(day)!;
      final monthEnd = DateTime.utc(day.year, day.month + 1, 0);
      final stop = monthEnd.isBefore(end) ? monthEnd : end;
      parts.add((row, day.day, stop.day));
      day = stop.add(const Duration(days: 1));
    }
    // The longest part carries the number; on a tie, the one with race day.
    var mainIndex = parts.length - 1;
    for (final (i, part) in parts.indexed) {
      final best = parts[mainIndex];
      if (part.$3 - part.$2 > best.$3 - best.$2) mainIndex = i;
    }
    return [
      for (final (i, part) in parts.indexed)
        Segment(
          row: part.$1,
          first: part.$2,
          last: part.$3,
          main: i == mainIndex,
          cutBefore: i > 0,
          cutAfter: i < parts.length - 1,
        ),
    ];
  }
}
