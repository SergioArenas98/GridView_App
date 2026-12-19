import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'weekend_kit.dart';

double _fade(double t, double from, double to) =>
    ((t - from) / (to - from)).clamp(0.0, 1.0);

/// The surface the collapsed bar stands on: the page's own surface,
/// frosted, rising from [from] of the collapse.
class FrostGround extends StatelessWidget {
  const FrostGround({
    super.key,
    required this.progress,
    this.from = .55,
    this.color,
  });

  final double progress, from;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Curves.easeIn.transform(_fade(progress, from, 1));
    if (t == 0) return const SizedBox.expand();
    final ground = color ?? p.surface;
    return ClipRect(
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 18 * t, sigmaY: 18 * t),
        child: ColoredBox(
          color: ground.withValues(alpha: (p.isDark ? .8 : .82) * t),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

/// The bundled outline in screen orientation (y down), centred on the
/// origin, with measures derived from it. Derived, not official: the
/// principal axis and the longest straight are read off the outline.
class CircuitShape {
  CircuitShape._(this.points);

  static final _cache = Expando<CircuitShape>();

  static CircuitShape? of(CircuitLayout? layout) {
    if (layout == null || layout.outline.length < 3) return null;
    return _cache[layout] ??= () {
      final c = layout.bounds.center;
      return CircuitShape._([
        for (final p in layout.outline) Offset(p.dx - c.dx, -(p.dy - c.dy)),
      ]);
    }();
  }

  final List<Offset> points;

  /// The direction of the outline's longest dimension, in radians.
  late final double principalAngle = () {
    var xx = 0.0, yy = 0.0, xy = 0.0;
    for (final p in points) {
      xx += p.dx * p.dx;
      yy += p.dy * p.dy;
      xy += p.dx * p.dy;
    }
    return .5 * math.atan2(2 * xy, xx - yy);
  }();

  /// The longest run of the outline that stays within a hair of its chord:
  /// its two ends, in the shape's own units.
  late final (Offset, Offset) longestStraight = () {
    final extent = _extent;
    final tolerance = extent * .006;
    var best = (points.first, points[1]);
    var bestLength = 0.0;
    final n = points.length;
    for (var s = 0; s < n; s++) {
      var end = s + 1;
      while (end + 1 < s + n) {
        final next = end + 1;
        final a = points[s % n], b = points[next % n];
        if (!_straight(a, b, s, next, tolerance)) break;
        end = next;
      }
      final a = points[s % n], b = points[end % n];
      final length = (b - a).distance;
      if (length > bestLength) {
        bestLength = length;
        best = (a, b);
      }
    }
    return best;
  }();

  /// The longest straight's direction, in radians.
  double get straightAngle {
    final (a, b) = longestStraight;
    return (b - a).direction;
  }

  late final double _extent = () {
    var r = 0.0;
    for (final p in points) {
      r = math.max(r, p.distance);
    }
    return r * 2;
  }();

  bool _straight(Offset a, Offset b, int from, int to, double tolerance) {
    final chord = b - a;
    final length = chord.distance;
    if (length == 0) return true;
    for (var i = from + 1; i < to; i++) {
      final p = points[i % points.length] - a;
      final cross = (p.dx * chord.dy - p.dy * chord.dx).abs() / length;
      if (cross > tolerance) return false;
    }
    return true;
  }

  /// The outline rotated by [rotation], its height multiplied by [squash]
  /// (a plan seen at an angle), fitted into [box] and centred.
  List<Offset> placed(Rect box, {double rotation = 0, double squash = 1}) {
    final cosR = math.cos(rotation), sinR = math.sin(rotation);
    final turned = [
      for (final p in points)
        Offset(p.dx * cosR - p.dy * sinR, (p.dx * sinR + p.dy * cosR) * squash),
    ];
    var left = double.infinity, top = double.infinity;
    var right = -double.infinity, bottom = -double.infinity;
    for (final p in turned) {
      left = math.min(left, p.dx);
      right = math.max(right, p.dx);
      top = math.min(top, p.dy);
      bottom = math.max(bottom, p.dy);
    }
    final w = math.max(1e-6, right - left), h = math.max(1e-6, bottom - top);
    final scale = math.min(box.width / w, box.height / h);
    final cx = (left + right) / 2, cy = (top + bottom) / 2;
    return [
      for (final p in turned)
        Offset(
          box.center.dx + (p.dx - cx) * scale,
          box.center.dy + (p.dy - cy) * scale,
        ),
    ];
  }

  /// A closed path through [points].
  static Path pathOf(List<Offset> points) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }
}

/// The point [fraction] of the way along [path], with its direction.
ui.Tangent? tangentAt(Path path, double fraction) {
  for (final metric in path.computeMetrics()) {
    return metric.getTangentForOffset(metric.length * fraction.clamp(0, 1));
  }
  return null;
}
