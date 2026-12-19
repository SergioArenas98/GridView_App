import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'weekend_kit.dart';

export 'weekend_kit.dart';

// The shared vocabulary of the Session Pass: state marks, tone, words and
// the strip for a weekend without a programme.

/// What a session is, as a mark: never colour alone, always a shape and a
/// word beside it.
enum Mark {
  upcoming('LATER'),
  next('NEXT'),
  live('LIVE'),
  published('RESULT'),
  pending('PENDING'),
  missing('NO DATA');

  const Mark(this.word);
  final String word;
}

Mark markOf(WeekendFacts f, WeekendSession s) => switch (f.resultState(s)) {
  ResultState.scheduled => s == f.next ? Mark.next : Mark.upcoming,
  ResultState.running => Mark.live,
  ResultState.published => Mark.published,
  ResultState.pending => Mark.pending,
  ResultState.elapsed ||
  ResultState.completed ||
  ResultState.unavailable => Mark.missing,
};

/// The colours of the navigation on the cover's ground: the film's in dark,
/// ink on Red Horizon daylight in light.
class DockTone {
  const DockTone({
    required this.light,
    required this.ink,
    required this.soft,
    required this.faint,
    required this.accent,
    required this.done,
    required this.plate,
    required this.plateInk,
    required this.raised,
  });

  factory DockTone.of(MeridianPalette p) => p.isDark
      ? DockTone(
          light: false,
          ink: coverWhite,
          soft: coverSoft,
          faint: coverWhite.withValues(alpha: .24),
          accent: p.filmAccent,
          done: p.sea,
          plate: coverWhite,
          plateInk: p.film,
          raised: const Color(0xff1d1a1e),
        )
      : DockTone(
          light: true,
          ink: p.ink,
          soft: p.muted,
          faint: p.ink.withValues(alpha: .26),
          accent: p.accent,
          done: p.sea,
          plate: p.ink,
          plateInk: p.surface,
          raised: const Color(0xfffbf7f8),
        );

  final bool light;
  final Color ink, soft, faint, accent, done, plate, plateInk, raised;

  Color markColour(Mark m) => switch (m) {
    Mark.live || Mark.next || Mark.pending => accent,
    Mark.published => done,
    _ => soft,
  };
}

/// The mark as a small leaning glyph: outline for later, an accent outline
/// with a pip for next, solid accent while under way, solid for a
/// published result, half-filled while it is awaited, hatched where the
/// replay has nothing.
class MarkGlyph extends StatelessWidget {
  const MarkGlyph(
    this.mark, {
    super.key,
    required this.tone,
    this.width = 13,
    this.height = 6,
    this.inverted = false,
  });

  final Mark mark;
  final DockTone tone;
  final double width, height;

  /// On the selected plate.
  final bool inverted;

  @override
  Widget build(BuildContext context) {
    final ink = inverted ? tone.plateInk : tone.ink;
    final glyph = CustomPaint(
      size: Size(width, height),
      painter: _GlyphPainter(
        mark: mark,
        ink: ink,
        accent: inverted ? tone.plateInk : tone.accent,
        done: inverted ? tone.plateInk : tone.done,
        pulse: 0,
      ),
    );
    if (mark != Mark.live) return glyph;
    return Pulse(
      builder: (context, t) => CustomPaint(
        size: Size(width, height),
        painter: _GlyphPainter(
          mark: mark,
          ink: ink,
          accent: inverted ? tone.plateInk : tone.accent,
          done: tone.done,
          pulse: t,
        ),
      ),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter({
    required this.mark,
    required this.ink,
    required this.accent,
    required this.done,
    required this.pulse,
  });

  final Mark mark;
  final Color ink, accent, done;
  final double pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final run = size.height * .6;
    final path = Path()
      ..moveTo(run, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width - run, size.height)
      ..lineTo(0, size.height)
      ..close();
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    switch (mark) {
      case Mark.upcoming:
        canvas.drawPath(path, stroke..color = ink.withValues(alpha: .55));
      case Mark.next:
        canvas.drawPath(
          path,
          stroke
            ..color = accent
            ..strokeWidth = 1.3,
        );
        canvas.drawCircle(
          Offset(size.width / 2, size.height / 2),
          size.height * .22,
          Paint()..color = accent,
        );
      case Mark.live:
        canvas.drawPath(
          path,
          Paint()..color = accent.withValues(alpha: 1 - pulse * .45),
        );
      case Mark.published:
        canvas.drawPath(path, Paint()..color = done);
      case Mark.pending:
        canvas.drawPath(path, stroke..color = accent);
        canvas.save();
        canvas.clipRect(Rect.fromLTWH(0, 0, size.width / 2, size.height));
        canvas.drawPath(path, Paint()..color = accent);
        canvas.restore();
      case Mark.missing:
        canvas.save();
        canvas.clipPath(path);
        paintHatch(
          canvas,
          Offset.zero & size,
          ink.withValues(alpha: .5),
          spacing: 2.6,
          width: .8,
        );
        canvas.restore();
        canvas.drawPath(path, stroke..color = ink.withValues(alpha: .4));
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.mark != mark ||
      old.ink != ink ||
      old.accent != accent ||
      old.done != done ||
      old.pulse != pulse;
}

// Behaviour.

/// A tap on a session: selects it, or, for the session that matters now
/// while the user has moved away from it, follows the weekend again.
void chooseSession(WeekendLink link, WeekendSession s) {
  HapticFeedback.selectionClick();
  final f = link.facts;
  if (s == f.relevant && link.choice.divertedFrom(f)) {
    link.follow();
  } else {
    link.select(s);
  }
}

// Words.

TimeContext otherClock(TimeContext time) =>
    time == TimeContext.track ? TimeContext.device : TimeContext.track;

String spanOf(WeekendFacts f, WeekendSession s, TimeContext time) {
  if (s.start == null) return 'Time unavailable';
  final start = f.time(s.start, time);
  return s.end == null ? start : '$start–${f.time(s.end, time)}';
}

String lengthOf(WeekendSession s) {
  final (start, end) = (s.start, s.end);
  return start == null || end == null ? '' : lengthWords(end.difference(start));
}

String otherLine(WeekendFacts f, WeekendSession s, TimeContext time) =>
    f.when(s.start, otherClock(time));

String stateSentence(WeekendFacts f, WeekendSession s) => switch (f.resultState(
  s,
)) {
  ResultState.scheduled => s.start == null ? 'Scheduled' : f.countdown(s.start),
  ResultState.running => 'Under way',
  ResultState.published => switch (f.leader(s)) {
    final winner? =>
      '${f.classification(s)?.status == ResultStatus.provisional ? "Provisional leader" : "Winner"} · ${driverName(winner)}',
    _ => 'Classification published',
  },
  ResultState.pending => 'Classification pending',
  ResultState.elapsed => 'Scheduled start elapsed',
  ResultState.completed => 'Session completed',
  ResultState.unavailable => switch (s.status) {
    SessionStatus.cancelled => 'Cancelled',
    SessionStatus.postponed => 'Postponed',
    _ => 'Session status unavailable',
  },
};

String shortState(WeekendFacts f, WeekendSession s, TimeContext time) =>
    switch (f.resultState(s)) {
      ResultState.scheduled => s == f.next ? 'NEXT' : f.time(s.start, time),
      ResultState.elapsed => 'ELAPSED',
      ResultState.completed => 'ENDED',
      _ => markOf(f, s).word,
    };

// Geometry.

double lerp(double a, double b, double t) => lerpDouble(a, b, t)!;

double fade(double t, double from, double to) =>
    ((t - from) / (to - from)).clamp(0.0, 1.0);

/// An angular plate cut on the brand corner (top right and bottom left).
Path cutPlate(Rect r, double cut) => Path()
  ..moveTo(r.left, r.top)
  ..lineTo(r.right - cut, r.top)
  ..lineTo(r.right, r.top + cut)
  ..lineTo(r.right, r.bottom)
  ..lineTo(r.left + cut, r.bottom)
  ..lineTo(r.left, r.bottom - cut)
  ..close();

class NoProgrammeDock extends StatelessWidget {
  const NoProgrammeDock({super.key, required this.link, required this.t});

  final WeekendLink link;
  final double t;

  static const expanded = 76.0, collapsed = 40.0;

  @override
  Widget build(BuildContext context) {
    final tone = DockTone.of(context.palette);
    final type = context.type;
    final f = link.facts;
    final days = f.confirmedDays;
    return Semantics(
      label: 'Programme unavailable. ${f.weekdays}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRect(
              child: Align(
                alignment: Alignment.bottomLeft,
                heightFactor: 1 - t,
                child: Opacity(
                  opacity: 1 - fade(t, 0, .5),
                  child: Padding(
                    padding: const EdgeInsets.only(left: 2, bottom: 6),
                    child: Text(
                      'PROGRAMME UNAVAILABLE',
                      maxLines: 1,
                      overflow: TextOverflow.fade,
                      softWrap: false,
                      style: type.label(7.5, color: tone.accent, tracking: 1.2),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(
              height: lerp(40, 28, t),
              child: Row(
                children: [
                  if (days.isEmpty)
                    Expanded(
                      child: CustomPaint(
                        painter: _EmptySlot(tone.faint),
                        child: const Center(child: Text('Dates unavailable')),
                      ),
                    ),
                  for (final (i, d) in days.indexed) ...[
                    if (i > 0) const SizedBox(width: 6),
                    Expanded(
                      child: CustomPaint(
                        painter: _EmptySlot(tone.faint),
                        child: Center(
                          child: Text(
                            '${f.hasRaceDateOnly ? 'RACE · ' : ''}'
                            '${const ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'][d.weekday - 1]} ${d.day}',
                            style: type.label(
                              7.5,
                              color: tone.soft,
                              tracking: 1.1,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptySlot extends CustomPainter {
  const _EmptySlot(this.colour);
  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    final path = cutPlate(Offset.zero & size, 8);
    canvas.save();
    canvas.clipPath(path);
    paintHatch(
      canvas,
      Offset.zero & size,
      colour.withValues(alpha: colour.a * .6),
      spacing: 6,
    );
    canvas.restore();
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = colour,
    );
  }

  @override
  bool shouldRepaint(_EmptySlot old) => old.colour != colour;
}

void paintHatch(
  Canvas canvas,
  Rect rect,
  Color color, {
  required double spacing,
  double width = .8,
}) {
  final paint = Paint()
    ..color = color
    ..strokeWidth = width;
  canvas.save();
  canvas.clipRect(rect);
  for (var x = rect.left - rect.height; x < rect.right; x += spacing) {
    canvas.drawLine(
      Offset(x, rect.bottom),
      Offset(x + rect.height, rect.top),
      paint,
    );
  }
  canvas.restore();
}
