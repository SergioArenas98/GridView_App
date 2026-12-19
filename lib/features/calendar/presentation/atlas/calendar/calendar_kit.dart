import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart' show Listenable;
import 'package:flutter/rendering.dart';

import '../../../../../core/theme/red_horizon/red_horizon.dart';
import '../atlas_facts.dart';
import '../kit.dart';
import 'calendar_layout.dart';

/// What moves in a calendar: the selection travelling from one round to
/// another, a press under the finger, and a slow ambient cycle for live and
/// next-race emphasis. Painters read the animations as they paint, so a
/// change repaints without rebuilding.
class CalendarMotion {
  const CalendarMotion({
    required this.from,
    required this.to,
    required this.select,
    required this.ambient,
    this.pressed,
    this.fromLens,
    this.track,
  });

  /// Where the selection's lens was when this change began, if it interrupted
  /// another: the lens carries on from there instead of from [from]'s place.
  final Rect? fromLens;

  /// Where the painter reports the lens as it draws it.
  final LensTrack? track;

  /// Round numbers: where the selection was, and where it is going.
  final int from, to;
  final Animation<double> select, ambient;
  final int? pressed;

  Listenable get repaint => Listenable.merge([select, ambient]);

  /// Selection progress, eased.
  double get t => Curves.easeOutCubic.transform(select.value);

  /// Raw selection progress, for curves of a painter's own.
  double get raw => select.value;

  /// 0 to 1 and back over the ambient cycle.
  double get breath => .5 - .5 * math.cos(ambient.value * 2 * math.pi);

  bool get moving => from != to && select.value < 1;

  /// How selected [round] is right now: 1 when chosen, easing in or out
  /// while the selection travels.
  double emphasis(AtlasRound round) {
    if (round.round == to) return from == to ? 1 : t;
    if (round.round == from) return 1 - t;
    return 0;
  }

  bool same(CalendarMotion other) =>
      from == other.from &&
      to == other.to &&
      pressed == other.pressed &&
      fromLens == other.fromLens &&
      select == other.select &&
      ambient == other.ambient;
}

/// The lens's last drawn rectangle, so the next change can start from it.
class LensTrack {
  Rect? rect;
}

/// The base of every concept's painter.
abstract class CalendarPainter extends CustomPainter {
  CalendarPainter({
    required this.layout,
    required this.palette,
    required this.motion,
  }) : super(repaint: motion.repaint);

  final CalendarLayout layout;
  final MeridianPalette palette;
  final CalendarMotion motion;

  AtlasFacts get facts => layout.facts;
  AtlasRound round(int number) => facts.byNumber(number)!;

  @override
  bool shouldRepaint(CalendarPainter old) =>
      old.runtimeType != runtimeType ||
      old.layout.width != layout.width ||
      old.layout.area != layout.area ||
      old.facts != facts ||
      old.palette != palette ||
      !old.motion.same(motion);
}

/// The colour that says a round's state, as the globe's marks say it:
/// completed in the sea ink, the live or next round in the accent, upcoming
/// in plain ink.
Color stateInk(MeridianPalette p, AtlasRound round) => switch (round.state) {
  AtlasState.completed => p.sea,
  AtlasState.live || AtlasState.next => p.accent,
  _ => p.ink,
};

/// Paints [text] with its [align] point at [at]: (-1, -1) is the top left,
/// (0, 0) the centre. Returns the painted box.
Rect paintLabel(
  Canvas canvas,
  String text,
  Offset at, {
  required double size,
  required Color color,
  double weight = 650,
  double tracking = .5,
  bool italic = false,
  Alignment align = Alignment.topLeft,
}) {
  final painter = labelPainter(
    text,
    size: size,
    color: color,
    weight: weight,
    tracking: tracking,
    italic: italic,
  );
  final box = Rect.fromLTWH(
    at.dx - painter.width * (align.x + 1) / 2,
    at.dy - painter.height * (align.y + 1) / 2,
    painter.width,
    painter.height,
  );
  painter.paint(canvas, box.topLeft);
  painter.dispose();
  return box;
}

/// The width [text] would take.
double labelWidth(
  String text,
  double size, {
  double tracking = .5,
  double weight = 650,
}) {
  final painter = labelPainter(
    text,
    size: size,
    color: const Color(0xff000000),
    tracking: tracking,
    weight: weight,
  );
  final w = painter.width;
  painter.dispose();
  return w;
}

/// A rectangle with its top-right corner cut, the timing slab's silhouette.
Path chamferPath(Rect r, double cut) {
  final c = math.min(cut, math.min(r.width, r.height) / 2);
  return Path()
    ..moveTo(r.left, r.top)
    ..lineTo(r.right - c, r.top)
    ..lineTo(r.right, r.top + c)
    ..lineTo(r.right, r.bottom)
    ..lineTo(r.left, r.bottom)
    ..close();
}

/// A rectangle with all four corners cut: the Angular plate.
Path platePath(Rect r, double cut) => Path()
  ..moveTo(r.left + cut, r.top)
  ..lineTo(r.right - cut, r.top)
  ..lineTo(r.right, r.top + cut)
  ..lineTo(r.right, r.bottom - cut)
  ..lineTo(r.right - cut, r.bottom)
  ..lineTo(r.left + cut, r.bottom)
  ..lineTo(r.left, r.bottom - cut)
  ..lineTo(r.left, r.top + cut)
  ..close();

/// A dashed horizontal or vertical line.
void dashLine(
  Canvas canvas,
  Offset a,
  Offset b,
  Paint paint, {
  double dash = 2,
  double gap = 2,
}) {
  final length = (b - a).distance;
  if (length <= 0) return;
  final dir = (b - a) / length;
  for (var d = 0.0; d < length; d += dash + gap) {
    canvas.drawLine(a + dir * d, a + dir * math.min(d + dash, length), paint);
  }
}

Rect lerpRect(Rect a, Rect b, double t) => Rect.fromLTRB(
  lerpDouble(a.left, b.left, t)!,
  lerpDouble(a.top, b.top, t)!,
  lerpDouble(a.right, b.right, t)!,
  lerpDouble(a.bottom, b.bottom, t)!,
);

/// The month's name in capitals, `MAR`.
String monthName(DateTime m) => const [
  'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', //
  'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC',
][m.month - 1];
