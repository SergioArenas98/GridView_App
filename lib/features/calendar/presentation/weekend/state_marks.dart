import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'nav_kit.dart';

// Presentation marks shared by the cover, Session Pass and holding sheet.

export 'nav_kit.dart';

// The marks of Adaptive Weekend States: a figure that counts without
// jitter, the session's day in both clocks, a session's scheduled window,
// a chequered band for a session that is over and a hatched band where the
// replay holds nothing. Plain painters; no packages, no assets.

/// One group of figures and its unit beneath: `14` over `MIN`.
class ClockSegment {
  const ClockSegment(this.digits, this.unit);
  final String digits, unit;
}

/// Down to the second, for the session sheet: `2 D 04 H 12 MIN` beyond a
/// day, `4:12:36` within it, `12:36` within the hour.
List<ClockSegment> preciseSegments(Duration d) {
  final span = d.isNegative ? Duration.zero : d;
  final h = span.inHours.remainder(24), m = span.inMinutes.remainder(60);
  final s = span.inSeconds.remainder(60);
  if (span.inDays >= 1) {
    return [
      ClockSegment('${span.inDays}', span.inDays == 1 ? 'DAY' : 'DAYS'),
      ClockSegment(two(h), 'H'),
      ClockSegment(two(m), 'MIN'),
    ];
  }
  if (span.inHours >= 1) {
    return [
      ClockSegment('${span.inHours}', 'H'),
      ClockSegment(two(m), 'MIN'),
      ClockSegment(two(s), 'S'),
    ];
  }
  return [ClockSegment(two(m), 'MIN'), ClockSegment(two(s), 'S')];
}

/// Whether [preciseSegments] reads as a clock (colons) or as a span.
bool clockLike(Duration d) => d.inDays < 1;

/// To the minute, for the cover: `11 DAYS 04 H`, `2 D 04 H`, `3 H 20 MIN`,
/// `20 MIN`. [unitTail] follows the last unit (`MIN IN`).
List<ClockSegment> coarseSegments(Duration d, {String unitTail = ''}) {
  final span = d.isNegative ? Duration.zero : d;
  final h = span.inHours.remainder(24), m = span.inMinutes.remainder(60);
  final out = span.inDays >= 7
      ? [ClockSegment('${span.inDays}', 'DAYS'), ClockSegment(two(h), 'H')]
      : span.inDays >= 1
      ? [
          ClockSegment('${span.inDays}', span.inDays == 1 ? 'DAY' : 'DAYS'),
          ClockSegment(two(h), 'H'),
          ClockSegment(two(m), 'MIN'),
        ]
      : span.inHours >= 1
      ? [ClockSegment('${span.inHours}', 'H'), ClockSegment(two(m), 'MIN')]
      : [ClockSegment('${span.inMinutes}', 'MIN')];
  if (unitTail.isEmpty) return out;
  final last = out.removeLast();
  return [...out, ClockSegment(last.digits, '${last.unit} $unitTail')];
}

/// Figures in fixed cells, so a counting clock never shifts sideways: each
/// digit sits in a cell as wide as the widest digit. Italic car-number
/// type, units in label caps beneath.
class ClockFigure extends StatelessWidget {
  const ClockFigure({
    super.key,
    required this.segments,
    required this.size,
    required this.color,
    required this.unitColor,
    this.colons = false,
    this.unitSize = 6.3,
  });

  final List<ClockSegment> segments;
  final double size, unitSize;
  final Color color, unitColor;

  /// `4:12:36` rather than `4 12 36`.
  final bool colons;

  static final _cells = <(double, double), double>{};

  double _cell(BuildContext context, TextStyle style) {
    final scaler = MediaQuery.textScalerOf(context);
    return _cells.putIfAbsent((size, scaler.scale(100)), () {
      var widest = 0.0;
      for (var i = 0; i < 10; i++) {
        final painter = TextPainter(
          text: TextSpan(text: '$i', style: style),
          textDirection: TextDirection.ltr,
          textScaler: scaler,
        )..layout();
        widest = math.max(widest, painter.width);
        painter.dispose();
      }
      return widest.ceilToDouble();
    });
  }

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final style = type.carNumber(size, color: color);
    final cell = _cell(context, style);
    final unit = type.label(unitSize, color: unitColor, tracking: 1);
    return ExcludeSemantics(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (i, s) in segments.indexed) ...[
              if (i > 0)
                colons
                    ? SizedBox(
                        width: size * .3,
                        child: Text(
                          ':',
                          textAlign: TextAlign.center,
                          style: style.copyWith(
                            color: color.withValues(alpha: .55),
                          ),
                        ),
                      )
                    : SizedBox(width: size * .26),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final digit in s.digits.split(''))
                        SizedBox(
                          width: cell,
                          child: Text(
                            digit,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            style: style,
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: size * .1),
                  Text(s.unit, maxLines: 1, softWrap: false, style: unit),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ChequerBand extends StatelessWidget {
  const ChequerBand({
    super.key,
    required this.confirmed,
    this.reveal = 1,
    this.height = 15,
  });

  final bool confirmed;
  final double reveal, height;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: CustomPaint(
      painter: _ChequerPainter(
        confirmed: confirmed,
        reveal: reveal,
        ink: context.palette.ink,
      ),
    ),
  );
}

class _ChequerPainter extends CustomPainter {
  const _ChequerPainter({
    required this.confirmed,
    required this.reveal,
    required this.ink,
  });

  final bool confirmed;
  final double reveal;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    const rows = 3;
    final cell = size.height / rows;
    final lean = cell * .45;
    final columns = (size.width / cell).ceil();
    final shown = size.width * reveal.clamp(0.0, 1.0);
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, -1, shown, size.height + 2));
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8;
    for (var c = 0; c < columns; c++) {
      final t = c / math.max(1, columns - 1);
      final alpha = (1 - Curves.easeIn.transform(t)) * .9 + .06;
      for (var r = 0; r < rows; r++) {
        if ((c + r).isOdd) continue;
        final y = r * cell;
        // Lean: each row steps right as it rises.
        final shift = (rows - 1 - r) * lean;
        final x = c * cell + shift;
        final square = Path()
          ..moveTo(x + lean, y)
          ..lineTo(x + cell + lean, y)
          ..lineTo(x + cell, y + cell)
          ..lineTo(x, y + cell)
          ..close();
        // Unconfirmed, the same flag ghosted: a finish line, not yet a fact.
        canvas.drawPath(
          square,
          Paint()..color = ink.withValues(alpha: alpha * (confirmed ? 1 : .2)),
        );
        if (!confirmed) {
          canvas.drawPath(
            square,
            stroke..color = ink.withValues(alpha: alpha * .35),
          );
        }
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ChequerPainter old) =>
      old.confirmed != confirmed || old.reveal != reveal || old.ink != ink;
}

/// Where the session has no classification: a hatched plate cut on the brand corner
/// with a short statement on it.
class HatchBand extends StatelessWidget {
  const HatchBand({super.key, required this.text, this.height = 30});

  final String text;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return CustomPaint(
      painter: _HatchPlate(p.ink),
      child: Container(
        constraints: BoxConstraints(minHeight: height),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: DecoratedBox(
          decoration: BoxDecoration(color: p.surface.withValues(alpha: .92)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: context.type.label(6.8, color: p.ink, tracking: 1.1),
            ),
          ),
        ),
      ),
    );
  }
}

class _HatchPlate extends CustomPainter {
  const _HatchPlate(this.ink);
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final path = cutPlate(Offset.zero & size, 8);
    canvas.save();
    canvas.clipPath(path);
    final line = Paint()
      ..color = ink.withValues(alpha: .16)
      ..strokeWidth = .8;
    for (double x = -size.height; x < size.width; x += 5) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), line);
    }
    canvas.restore();
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .8
        ..color = ink.withValues(alpha: .3),
    );
  }

  @override
  bool shouldRepaint(_HatchPlate old) => old.ink != ink;
}

/// The final hour as twelve five-minute pips, lit as the start nears.
class ApproachPips extends StatelessWidget {
  const ApproachPips({
    super.key,
    required this.left,
    required this.ink,
    required this.accent,
  });

  final Duration left;
  final Color ink, accent;

  @override
  Widget build(BuildContext context) {
    final lit = (12 - (left.inSeconds / 300).ceil()).clamp(0, 12);
    return ExcludeSemantics(
      child: CustomPaint(
        size: const Size(12 * 9.0, 6),
        painter: _PipsPainter(lit: lit, ink: ink, accent: accent),
      ),
    );
  }
}

class _PipsPainter extends CustomPainter {
  const _PipsPainter({
    required this.lit,
    required this.ink,
    required this.accent,
  });

  final int lit;
  final Color ink, accent;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 12; i++) {
      final x = i * 9.0;
      final path = Path()
        ..moveTo(x + 2.4, 0)
        ..lineTo(x + 7, 0)
        ..lineTo(x + 4.6, size.height)
        ..lineTo(x, size.height)
        ..close();
      canvas.drawPath(
        path,
        i < lit
            ? (Paint()..color = accent)
            : (Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = .8
                ..color = ink.withValues(alpha: .4)),
      );
    }
  }

  @override
  bool shouldRepaint(_PipsPainter old) =>
      old.lit != lit || old.ink != ink || old.accent != accent;
}

class RailRow {
  const RailRow({
    required this.caps,
    required this.day,
    required this.start,
    required this.end,
    required this.now,
    required this.primary,
  });

  /// `TRACK · CST`, `YOURS · IST`.
  final String caps;

  /// `SAT 20`.
  final String day;
  final double start, end;

  /// Where the current clock falls on this row's day, if it does.
  final double? now;
  final bool primary;
}

/// The rows for [s]: the chosen clock first, the other beneath; one row
/// when both clocks read the same.
List<RailRow> railRows(WeekendLink link, DateTime start, DateTime end) {
  final facts = link.facts;
  RailRow row(TimeContext time, bool primary) {
    double hours(DateTime t) {
      final local = facts.wallTime(t, time);
      final day = facts.wallTime(start, time);
      return DateTime.utc(
            local.year,
            local.month,
            local.day,
            local.hour,
            local.minute,
          ).difference(DateTime.utc(day.year, day.month, day.day)).inMinutes /
          60;
    }

    final now = hours(facts.clock);
    return RailRow(
      caps:
          '${facts.displayTime(start, time)?.mode == SessionTimeZoneMode.event ? "TRACK" : "YOURS"} · ${facts.zoneName(start, time)}',
      day: facts.day(start, time).toUpperCase(),
      start: hours(start),
      end: hours(end),
      now: now >= 0 && now < 24 ? now : null,
      primary: primary,
    );
  }

  return [
    row(link.time, true),
    if (link.showsOther(start)) row(otherClock(link.time), false),
  ];
}

/// The session's day as a rail in each clock: hour ticks, the session's
/// window as an angular block (hatched when the end is unavailable), the
/// current clock as NOW with a lead-in to the start, and a link joining the
/// same instant in both clocks.
class DayRail extends StatelessWidget {
  const DayRail({super.key, required this.rows, this.lead = true});

  final List<RailRow> rows;

  /// Draws the lead-in from NOW to the start.
  final bool lead;

  static const rowHeight = 38.0, gap = 12.0;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final type = context.type;
    return SizedBox(
      height: rows.length * rowHeight + (rows.length - 1) * gap,
      child: CustomPaint(
        painter: _RailPainter(
          rows: rows,
          lead: lead,
          ink: p.ink,
          soft: p.muted,
          accent: p.accent,
          label: type.label(6, color: p.ink, tracking: .9),
          time: type.timing(8.5, color: p.ink),
          scaler: MediaQuery.textScalerOf(context),
        ),
      ),
    );
  }
}

class _RailPainter extends CustomPainter {
  const _RailPainter({
    required this.rows,
    required this.lead,
    required this.ink,
    required this.soft,
    required this.accent,
    required this.label,
    required this.time,
    required this.scaler,
  });

  final List<RailRow> rows;
  final bool lead;
  final Color ink, soft, accent;
  final TextStyle label, time;
  final TextScaler scaler;

  static const gutter = 62.0;

  TextPainter _text(String text, TextStyle style) => TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    textScaler: scaler,
    maxLines: 1,
  )..layout();

  static String _hm(double hours) {
    final minutes = (hours * 60).round() % (24 * 60);
    return '${two(minutes ~/ 60)}:${two(minutes % 60)}';
  }

  @override
  void paint(Canvas canvas, Size size) {
    final span = size.width - gutter - 4;
    double x(double h) => gutter + span * (h.clamp(0, 24) / 24);
    final starts = <Offset>[];
    final nows = <Offset>[];
    for (final (i, r) in rows.indexed) {
      final top = i * (DayRail.rowHeight + DayRail.gap);
      final base = top + 22;
      final colour = r.primary ? ink : soft;
      // The clock, its zone and the day, in the gutter.
      final caps = _text(r.caps, label.copyWith(color: colour));
      caps.paint(canvas, Offset(0, base - 12));
      final day = _text(r.day, label.copyWith(color: soft));
      day.paint(canvas, Offset(0, base + 2));
      // Axis and hour ticks.
      canvas.drawLine(
        Offset(x(0), base),
        Offset(x(24), base),
        Paint()
          ..color = colour.withValues(alpha: .5)
          ..strokeWidth = .8,
      );
      final tick = Paint()
        ..color = colour.withValues(alpha: .55)
        ..strokeWidth = .8;
      final nowX = r.now == null ? null : x(r.now!);
      for (var h = 0; h <= 24; h++) {
        final major = h % 6 == 0;
        canvas.drawLine(
          Offset(x(h.toDouble()), base),
          Offset(x(h.toDouble()), base + (major ? 5 : 2.5)),
          tick,
        );
        if (!major) continue;
        final hour = _text(two(h), label.copyWith(color: soft));
        final hx = h == 0
            ? x(0)
            : h == 24
            ? x(24) - hour.width
            : x(h.toDouble()) - hour.width / 2;
        if (nowX != null && (hx + hour.width / 2 - nowX).abs() < 16) continue;
        hour.paint(canvas, Offset(hx, base + 7));
      }
      // The session's window.
      final xs = x(r.start), xe = math.max(x(r.end), xs + 4);
      const lean = 2.6, high = 8.0;
      final block = Path()
        ..moveTo(xs + lean, base - high)
        ..lineTo(xe + lean, base - high)
        ..lineTo(xe, base)
        ..lineTo(xs, base)
        ..close();
      final fill = r.primary ? accent : ink.withValues(alpha: .5);
      canvas.drawPath(block, Paint()..color = fill);
      if (r.end > 24) {
        _text(
          '›',
          time.copyWith(color: fill),
        ).paint(canvas, Offset(x(24) + 1, base - high - 3));
      }
      // Start and end above the block.
      final timeStyle = time.copyWith(color: r.primary ? ink : soft);
      final from = _text(_hm(r.start), timeStyle);
      final to = _text(_hm(r.end), timeStyle);
      final labelY = base - high - from.height - 1;
      final fromX = math.min(xs, size.width - from.width);
      from.paint(canvas, Offset(fromX, labelY));
      final toX = math.min(xe + lean - to.width, size.width - to.width);
      if (toX > fromX + from.width + 5) {
        to.paint(canvas, Offset(toX, labelY));
      } else if (fromX + from.width + 4 + to.width <= size.width) {
        _text(
          '–',
          timeStyle,
        ).paint(canvas, Offset(fromX + from.width + .5, labelY));
        to.paint(canvas, Offset(fromX + from.width + 4, labelY));
      }
      starts.add(Offset(xs, base));
      // The current clock on this row.
      if (nowX != null) {
        if (lead && r.primary && r.now! < r.start) {
          canvas.drawLine(
            Offset(nowX, base),
            Offset(xs, base),
            Paint()
              ..color = accent
              ..strokeWidth = 2,
          );
        }
        final mark = Path()
          ..moveTo(nowX, base + 1)
          ..lineTo(nowX + 3.4, base + 6.5)
          ..lineTo(nowX - 3.4, base + 6.5)
          ..close();
        canvas.drawPath(mark, Paint()..color = r.primary ? accent : soft);
        final word = _text(
          'NOW',
          label.copyWith(color: r.primary ? accent : soft),
        );
        word.paint(canvas, Offset(nowX - word.width / 2, base + 7.5));
        nows.add(Offset(nowX, base));
      }
    }
    // The same instants joined across the clocks.
    if (starts.length == 2) {
      _dashed(
        canvas,
        starts[0] + const Offset(0, 1),
        starts[1] - const Offset(0, 9),
        soft.withValues(alpha: .7),
      );
    }
    if (nows.length == 2) {
      _dashed(
        canvas,
        nows[0] + const Offset(0, 16),
        nows[1] - const Offset(0, 2),
        accent.withValues(alpha: .5),
      );
    }
  }

  void _dashed(Canvas canvas, Offset a, Offset b, Color colour) {
    final paint = Paint()
      ..color = colour
      ..strokeWidth = .8;
    final length = (b - a).distance;
    if (length <= 0) return;
    final step = (b - a) / length;
    for (var d = 0.0; d < length; d += 4) {
      canvas.drawLine(a + step * d, a + step * math.min(d + 2, length), paint);
    }
  }

  @override
  bool shouldRepaint(_RailPainter old) =>
      old.lead != lead ||
      old.ink != ink ||
      old.accent != accent ||
      old.scaler != scaler ||
      !_sameRows(old.rows, rows);

  static bool _sameRows(List<RailRow> a, List<RailRow> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      final x = a[i], y = b[i];
      if (x.caps != y.caps ||
          x.day != y.day ||
          x.start != y.start ||
          x.end != y.end ||
          x.now != y.now) {
        return false;
      }
    }
    return true;
  }
}
