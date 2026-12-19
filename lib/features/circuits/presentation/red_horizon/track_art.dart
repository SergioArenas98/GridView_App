import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/red_horizon/red_horizon.dart';
import '../../../calendar/presentation/weekend/cover_art.dart'
    show CircuitShape;

Paint _inkStroke(Color c, double width) => Paint()
  ..color = c
  ..strokeWidth = width
  ..style = PaintingStyle.stroke
  ..strokeJoin = StrokeJoin.round
  ..strokeCap = StrokeCap.round;

Path _polygon(List<Offset> pts) => Path()..addPolygon(pts, true);

Color _shade(int value) => Color(0xff000000 | value);

/// The round label's ink over the Layered stage, as approved in the Lab.
Color layeredStageInk(MeridianPalette p) =>
    p.isDark ? Colors.white : _shade(0x392937);

/// The title blade's surface below the stage.
Color layeredBladeSurface(MeridianPalette p) =>
    p.isDark ? _shade(0x35323b) : _shade(0xfff8ea);

/// The approved Layered circuit stage: a cut plane, a separate glass blade,
/// an illuminated 7:11 rim and the circuit with its shadow.
///
/// Ported unchanged from the Lab's `TrackArt`. A venue without an applicable
/// bundled outline keeps the planes and omits the track, as the Lab does for
/// an unmapped layout; no other geometry stands in for it.
class LayeredTrackArt extends CustomPainter {
  LayeredTrackArt(this.shape, this.p, {this.travel = 0});

  final CircuitShape? shape;
  final MeridianPalette p;
  final double travel;

  @override
  void paint(Canvas c, Size s) {
    c.save();
    c.clipRect(Offset.zero & s);
    _layered(c, s);
    c.restore();
  }

  void _layered(Canvas c, Size s) {
    final w = s.width, h = s.height, d = p.isDark, box = Offset.zero & s;
    c.drawRect(
      box,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: d
              ? [_shade(0x171820), _shade(0x4d2536), _shade(0x191b29)]
              : [_shade(0xfff0da), _shade(0xeab6aa), _shade(0xc3acb0)],
        ).createShader(box),
    );
    final offset = math.min(travel, 240) * .24;
    c.save();
    c.translate(0, offset);
    final far = _polygon([
      Offset(w * .62, -30),
      Offset(w + 20, -30),
      Offset(w + 20, h),
      Offset(w * .62 - (h + 30) * 7 / 11, h),
    ]);
    c.drawPath(
      far,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: d
              ? [_shade(0xcc513e), _shade(0x68283b), _shade(0x312030)]
              : [_shade(0xaa3340), _shade(0xde6655), _shade(0xf19e72)],
        ).createShader(box),
    );
    c.drawPath(
      far,
      _inkStroke(
        (d ? Colors.orange.shade100 : Colors.white).withValues(alpha: .58),
        1.2,
      ),
    );
    for (var i = 0; i < 5; i++) {
      final x = w * .18 + i * 5;
      c.drawLine(
        Offset(x, 0),
        Offset(x - h * 7 / 11, h),
        _inkStroke(p.ink.withValues(alpha: .16), .7),
      );
    }
    c.restore();
    final shape = this.shape;
    if (shape == null) return;
    final path = CircuitShape.pathOf(
      shape.placed(
        Rect.fromLTWH(w * .085, h * .17 + offset * .52, w * .82, h * .65),
        rotation: -shape.principalAngle - .25,
      ),
    );
    c.drawPath(
      path.shift(const Offset(5, 11)),
      _inkStroke(Colors.black.withValues(alpha: .35), 9)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    c.drawPath(path, _inkStroke(_shade(0x462c39), 7));
    c.drawPath(path, _inkStroke(_shade(0xffeddb), 3.7));
    final front = _polygon([
      Offset(0, h * .72),
      Offset(w * .61, h * .72),
      Offset(w * .61 - (h * .28 * 7 / 11), h),
      Offset(0, h),
    ]);
    c.drawPath(
      front,
      Paint()
        ..color = (d ? _shade(0x292635) : _shade(0xfff8ec)).withValues(
          alpha: .31,
        ),
    );
    c.drawPath(front, _inkStroke(p.surface.withValues(alpha: .42), .75));
  }

  @override
  bool shouldRepaint(LayeredTrackArt old) =>
      shape != old.shape || p != old.p || travel != old.travel;
}
