import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../atlas_facts.dart';
import 'calendar_kit.dart';
import 'calendar_layout.dart';

/// Precision: the season engraved on an instrument face.
///
/// - A plate with a bevelled rim on the Red Horizon ground. Each month is a
///   fine scale: a tick a day, longer on Mondays and the 1st, darker over the
///   days already run.
/// - A weekend is a slim bar with an index under race day. A single verified
///   date is a diamond on its tick. Round numbers sit above them.
/// - The selection is a loupe. It slides across the plate and shows what
///   lies beneath it in detail: every date numbered, the bars heavier, the
///   number larger. It reveals the rows it passes over on the way.
/// - A weekend running past its month's end stays whole: the scale goes on
///   past the month's end stop as a dashed vernier, the next month's days.
class PrecisionPainter extends CalendarPainter {
  PrecisionPainter({
    required super.layout,
    required super.palette,
    required super.motion,
  });

  static CalendarLayout layoutFor(AtlasFacts facts, double width, Rect area) =>
      CalendarLayout(
        facts: facts,
        width: width,
        area: area,
        crossing: MonthCrossing.overflow,
        labelColumn: 38,
        axis: 13,
        margin: 19,
      );

  double baseline(int row) => layout.rowTop(row) + layout.rowHeight * .6;

  Rect barRect(Segment s, {double half = 1.7}) {
    final y = baseline(s.row);
    return Rect.fromLTRB(
      layout.colX(s.first) + 1.2,
      y - half,
      layout.colX(s.last + 1) - 1.2,
      y + half,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    _plate(canvas);
    _axis(canvas);
    for (var row = 0; row < layout.months.length; row++) {
      _scale(canvas, row, detail: false);
    }
    for (final round in facts.rounds) {
      _marker(canvas, round, detail: false);
    }
    _now(canvas);
    _loupe(canvas);
  }

  Rect get plate => Rect.fromLTRB(
    layout.margin - 7,
    layout.axisTop - 6,
    layout.right + 7,
    layout.bottom + 5,
  );

  void _plate(Canvas canvas) {
    final p = palette;
    final shape = platePath(plate, 7);
    canvas.drawPath(
      shape,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            p.rim.withValues(alpha: p.isDark ? .07 : .42),
            p.surface.withValues(alpha: p.isDark ? .22 : .28),
            p.film.withValues(alpha: p.isDark ? .18 : .035),
          ],
          stops: const [0, .55, 1],
        ).createShader(plate),
    );
    // The bevel: a lit upper rim, a shaded lower one.
    canvas.drawPath(
      shape,
      Paint()
        ..color = p.line.withValues(alpha: p.isDark ? .75 : .7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = .7,
    );
    final inner = platePath(plate.deflate(1.4), 6);
    canvas.save();
    canvas.clipRect(
      Rect.fromLTRB(plate.left, plate.top, plate.right, plate.top + 22),
    );
    canvas.drawPath(
      inner,
      Paint()
        ..color = p.rim.withValues(alpha: p.isDark ? .16 : .9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = .8,
    );
    canvas.restore();
    // Fine screws at the corners.
    for (final c in [
      plate.topLeft + const Offset(6, 6),
      plate.topRight + const Offset(-6, 6),
      plate.bottomLeft + const Offset(6, -6),
      plate.bottomRight + const Offset(-6, -6),
    ]) {
      canvas.drawCircle(c, 1.5, Paint()..color = p.ink.withValues(alpha: .14));
      canvas.drawLine(
        c + const Offset(-1, .6),
        c + const Offset(1, -.6),
        Paint()
          ..color = p.ink.withValues(alpha: .3)
          ..strokeWidth = .5,
      );
    }
  }

  void _axis(Canvas canvas) {
    final l = layout, p = palette;
    for (final c in [1, 5, 10, 15, 20, 25, 30]) {
      paintLabel(
        canvas,
        '$c',
        Offset(l.colCentre(c), l.axisTop + 1),
        size: 6,
        color: p.ink.withValues(alpha: .5),
        weight: 560,
        tracking: .2,
        align: Alignment.topCenter,
      );
    }
    if (l.columns > 31) {
      paintLabel(
        canvas,
        '+1',
        Offset(l.colCentre(32), l.axisTop + 1),
        size: 6,
        color: p.ink.withValues(alpha: .3),
        weight: 560,
        tracking: .2,
        align: Alignment.topCenter,
      );
    }
    canvas.drawLine(
      Offset(l.left, l.top - 2.5),
      Offset(l.right, l.top - 2.5),
      Paint()
        ..color = p.ink.withValues(alpha: .16)
        ..strokeWidth = .5,
    );
  }

  /// One month's scale. In [detail], as the loupe shows it: every date.
  void _scale(Canvas canvas, int row, {required bool detail}) {
    final l = layout, p = palette;
    final y = baseline(row);
    final days = l.daysIn(row);
    final endX = l.colX(days + 1);
    final now = l.now;
    final split = l.elapsed(row, days)
        ? endX
        : !l.elapsed(row, 1)
        ? l.left
        : (now?.$2 ?? l.left);
    canvas.drawLine(
      Offset(l.left, y),
      Offset(split, y),
      Paint()
        ..color = p.sea.withValues(alpha: .85)
        ..strokeWidth = 1.3,
    );
    canvas.drawLine(
      Offset(split, y),
      Offset(endX, y),
      Paint()
        ..color = p.ink.withValues(alpha: .24)
        ..strokeWidth = .6,
    );
    for (var c = 1; c <= l.columns; c++) {
      final x = l.colCentre(c);
      final date = l.dateAt(row, c);
      final over = c > days;
      final run = l.elapsed(row, c);
      final h = c == 1 || (over && c == days + 1)
          ? 6.5
          : date.weekday == DateTime.monday
          ? 4.4
          : 2.2;
      final tick = Paint()
        ..color = p.ink.withValues(
          alpha: over
              ? .16
              : run
              ? .62
              : .3,
        )
        ..strokeWidth = detail ? .7 : .55;
      if (over) {
        dashLine(canvas, Offset(x, y - h), Offset(x, y), tick, dash: 1, gap: 1);
      } else {
        canvas.drawLine(Offset(x, y - h), Offset(x, y), tick);
      }
      if (detail) {
        final weekend = date.weekday >= DateTime.friday;
        paintLabel(
          canvas,
          '${date.day}',
          Offset(x, y + 7.4),
          size: 6.4,
          color: p.ink.withValues(
            alpha: over
                ? .4
                : weekend
                ? .9
                : .55,
          ),
          weight: weekend ? 720 : 560,
          tracking: 0,
          align: Alignment.topCenter,
        );
      }
    }
    // The month's end stop.
    final stop = Paint()
      ..color = p.ink.withValues(alpha: .55)
      ..strokeWidth = .8;
    canvas.drawLine(Offset(endX, y - 8), Offset(endX, y + 2), stop);
    canvas.drawLine(Offset(endX, y - 8), Offset(endX + 2.2, y - 8), stop);
    if (!detail) {
      final month = l.months[row];
      final on = l.main(round(motion.to))?.row == row;
      paintLabel(
        canvas,
        two(month.month),
        Offset(l.margin, l.rowTop(row) + 2.5),
        size: 5.6,
        color: p.ink.withValues(alpha: .42),
        weight: 560,
        tracking: .5,
      );
      // Engraved: a lit edge under the letters on the light plate.
      if (!p.isDark) {
        paintLabel(
          canvas,
          monthName(month),
          Offset(l.margin, y - 5.4),
          size: 8.6,
          color: p.rim.withValues(alpha: .7),
          weight: 640,
          tracking: 1.8,
          align: Alignment.centerLeft,
        );
      }
      paintLabel(
        canvas,
        monthName(month),
        Offset(l.margin, y - 6),
        size: 8.6,
        color: on ? p.accent : p.ink.withValues(alpha: .8),
        weight: 640,
        tracking: 1.8,
        align: Alignment.centerLeft,
      );
    }
  }

  void _marker(Canvas canvas, AtlasRound round, {required bool detail}) {
    final l = layout, p = palette;
    final s = l.main(round);
    if (s == null) return;
    final ink = stateInk(p, round);
    final pressed = motion.pressed == round.round;
    final r = barRect(s, half: detail ? 2.8 : (pressed ? 2.8 : 2.1));
    if (round.live) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          r.inflate(2 + 2.5 * motion.breath),
          const Radius.circular(2),
        ),
        Paint()
          ..color = p.accent.withValues(alpha: .14 + .14 * (1 - motion.breath)),
      );
    }
    if (!round.hasWeekendRange) {
      final centre = r.center;
      final radius = detail ? 4.1 : 3.2;
      final point = Path()
        ..moveTo(centre.dx, centre.dy - radius)
        ..lineTo(centre.dx + radius, centre.dy)
        ..lineTo(centre.dx, centre.dy + radius)
        ..lineTo(centre.dx - radius, centre.dy)
        ..close();
      canvas.drawPath(
        point,
        Paint()..color = round.ahead ? p.surface.withValues(alpha: .85) : ink,
      );
      if (round.ahead) {
        canvas.drawPath(
          point,
          Paint()
            ..color = p.ink.withValues(alpha: .62)
            ..style = PaintingStyle.stroke
            ..strokeWidth = .8,
        );
      }
    } else if (round.ahead) {
      canvas.drawRect(r, Paint()..color = p.surface.withValues(alpha: .85));
      canvas.drawRect(
        r,
        Paint()
          ..color = p.ink.withValues(alpha: .62)
          ..style = PaintingStyle.stroke
          ..strokeWidth = .8,
      );
    } else {
      canvas.drawRect(r, Paint()..color = ink);
    }
    if (round.raceDay case final raceDay? when round.hasWeekendRange) {
      final col = s.first + raceDay.difference(round.start!).inDays;
      if (col >= s.first && col <= s.last) {
        final x = l.colCentre(col);
        canvas.drawPath(
          Path()
            ..moveTo(x, r.bottom + 1)
            ..lineTo(x + 2.4, r.bottom + 4.6)
            ..lineTo(x - 2.4, r.bottom + 4.6)
            ..close(),
          Paint()..color = round.ahead ? p.ink.withValues(alpha: .62) : ink,
        );
      }
    }
    final top = l.rowTop(s.row);
    final selected = motion.emphasis(round);
    final number = paintLabel(
      canvas,
      round.number,
      Offset(r.center.dx, top + (detail ? 1.5 : 2.5)),
      size: detail ? 12.5 : 9.8,
      color: round.ahead ? p.ink.withValues(alpha: .84 + .16 * selected) : ink,
      weight: detail ? 760 : 680,
      tracking: .2,
      align: Alignment.topCenter,
    );
    if (round.sprint) {
      paintLabel(
        canvas,
        'S',
        Offset(number.right + 1, number.top),
        size: detail ? 6.4 : 5.4,
        color: p.accent,
        weight: 800,
        tracking: 0,
      );
    }
    if (detail) {
      paintLabel(
        canvas,
        round.code,
        Offset(number.right + (round.sprint ? 7 : 3.5), number.center.dy + .5),
        size: 6.2,
        color: p.ink.withValues(alpha: .7),
        weight: 700,
        tracking: .9,
        align: Alignment.centerLeft,
      );
      return;
    }
    final code = paintLabel(
      canvas,
      round.code,
      Offset(r.center.dx, r.bottom + 5.6),
      size: 5.9,
      color: p.ink.withValues(alpha: .62 + .38 * selected),
      weight: 650,
      tracking: .9,
      align: Alignment.topCenter,
    );
    if (round.winner?.color case final color?) {
      canvas.drawRect(
        Rect.fromLTWH(code.left, code.bottom + .4, code.width - .9, 1.3),
        Paint()..color = color,
      );
    }
  }

  void _now(Canvas canvas) {
    final l = layout, p = palette;
    final now = l.now;
    if (now == null) return;
    final (row, x) = now;
    final top = l.rowTop(row);
    final y = baseline(row);
    canvas.drawLine(
      Offset(x, top + 5),
      Offset(x, y + 3),
      Paint()
        ..color = p.accent
        ..strokeWidth = .9,
    );
    canvas.drawPath(
      Path()
        ..moveTo(x - 2.6, top + 1.5)
        ..lineTo(x + 2.6, top + 1.5)
        ..lineTo(x, top + 5.5)
        ..close(),
      Paint()..color = p.accent,
    );
    paintLabel(
      canvas,
      'NOW',
      Offset(x + 3.4, y - 10.5),
      size: 5.4,
      color: p.accent,
      weight: 780,
      tracking: .8,
    );
  }

  /// The loupe: a raised lens that slides between rounds and shows what is
  /// under it in detail.
  void _loupe(Canvas canvas) {
    final l = layout, p = palette;
    Rect? lens(int number) {
      final entry = facts.byNumber(number);
      final s = entry == null ? null : l.main(entry);
      if (s == null) return null;
      final r = barRect(s);
      final w = math.max(r.width + l.dayWidth * 2.4, 58.0);
      return Rect.fromCenter(
        center: Offset(r.center.dx, l.rowTop(s.row) + l.rowHeight / 2 + 1),
        width: w,
        height: l.rowHeight + 5,
      );
    }

    final target = lens(motion.to);
    if (target == null) {
      motion.track?.rect = null;
      return;
    }
    var rect = lerpRect(
      motion.fromLens ?? lens(motion.from) ?? target,
      target,
      motion.t,
    );
    // Keep the lens on the plate.
    // Never over the month's name: the lens stops at the scale's first day.
    final dx = rect.left < l.left
        ? l.left - rect.left
        : rect.right > plate.right - 2
        ? plate.right - 2 - rect.right
        : 0.0;
    rect = rect.shift(Offset(dx, 0));
    motion.track?.rect = rect;
    final shape = platePath(rect, 4);
    canvas.drawShadow(shape, p.film, motion.moving ? 7 : 4.5, false);
    canvas.drawPath(
      shape,
      Paint()
        ..color = p.isDark
            ? Color.lerp(p.surface, p.ink, .05)!
            : Color.lerp(p.surface, Colors.white, .55)!,
    );
    canvas.save();
    canvas.clipPath(shape);
    // Glass: a soft highlight across the top.
    canvas.drawRect(
      Rect.fromLTRB(
        rect.left,
        rect.top,
        rect.right,
        rect.top + rect.height * .4,
      ),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            p.rim.withValues(alpha: p.isDark ? .08 : .35),
            p.rim.withValues(alpha: 0),
          ],
        ).createShader(rect),
    );
    for (var row = 0; row < l.months.length; row++) {
      final band = Rect.fromLTRB(
        rect.left,
        l.rowTop(row),
        rect.right,
        l.rowTop(row + 1),
      );
      if (!band.overlaps(rect)) continue;
      _scale(canvas, row, detail: true);
    }
    for (final round in facts.rounds) {
      final segment = l.main(round);
      if (segment == null) continue;
      final b = barRect(segment);
      if (b.right < rect.left || b.left > rect.right) continue;
      if (l.rowTop(segment.row + 1) < rect.top ||
          l.rowTop(segment.row) > rect.bottom) {
        continue;
      }
      _marker(canvas, round, detail: true);
    }
    canvas.restore();
    canvas.drawPath(
      shape,
      Paint()
        ..color = p.ink.withValues(alpha: p.isDark ? .55 : .7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = .8,
    );
    // The index: a red hairline across the lens's top edge.
    canvas.drawLine(
      Offset(rect.left + 6, rect.top + .4),
      Offset(rect.left + 6 + rect.width * .38, rect.top + .4),
      Paint()
        ..color = p.accent
        ..strokeWidth = 2,
    );
  }
}
