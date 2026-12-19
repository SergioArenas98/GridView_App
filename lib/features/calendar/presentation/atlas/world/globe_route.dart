import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../../core/theme/red_horizon/red_horizon.dart';
import '../atlas_facts.dart';
import '../geo/projection.dart';
import 'globe_painter.dart' show GlobeLayers;

/// Everything a globe treatment draws with, for one frame.
class GlobeScene {
  GlobeScene({
    required this.canvas,
    required this.size,
    required this.globe,
    required this.palette,
    required this.facts,
    required this.layers,
    required this.selected,
    required this.reveal,
  });

  final Canvas canvas;
  final Size size;
  final Globe globe;
  final MeridianPalette palette;
  final AtlasFacts facts;
  final GlobeLayers layers;
  final AtlasRound selected;

  /// How much of the route is drawn, 0 to 1.
  final double reveal;

  bool get dark => palette.isDark;
  double get reach => globe.visibleReach(size) + .05;

  /// 1:50m detail, from close to the pinch-in limit, as the hybrid had it.
  bool get fine => globe.radius > 420;
}

/// One leg of the season's route as it falls on the screen.
class RouteLeg {
  RouteLeg(this.from, this.to, this.near, this.far, this.ground);

  final AtlasRound from, to;

  /// The lifted arc where it faces the viewer, in runs.
  final List<List<Offset>> near;

  /// The arc behind the globe, as it would show through it.
  final List<List<Offset>> far;

  /// The arc's ground track on the near side, unlifted.
  final List<List<Offset>> ground;

  bool get done => to.done;
  bool get focus => to.isFocus;
  bool get ahead => !done && !focus;
}

/// The season's route, leg by leg, up to [GlobeScene.reveal]; with [only],
/// just the leg into that round. Arcs are great circles lifted off the
/// surface by up to [lift] times the leg's angle (the hybrid's lift at 1), so
/// long legs stand clear of the planet.
List<RouteLeg> routeLegs(GlobeScene s, {double lift = 1, AtlasRound? only}) {
  final rounds = s.facts.rounds;
  final shown = s.reveal * (rounds.length - 1);
  final legs = <RouteLeg>[];
  for (var i = 1; i < rounds.length; i++) {
    final portion = (shown - (i - 1)).clamp(0.0, 1.0);
    if (portion <= 0) break;
    if (only != null && rounds[i].round != only.round) continue;
    final a = rounds[i - 1], b = rounds[i];
    final from = a.where, to = b.where;
    if (from == null || to == null) continue;
    final angle = centralAngle(from, to);
    final steps = math.max(6, (angle / .03).ceil());
    final height = math.min(.10 * lift, angle * .07 * lift);
    final near = <List<Offset>>[],
        far = <List<Offset>>[],
        ground = <List<Offset>>[];
    var nearRun = <Offset>[], farRun = <Offset>[], groundRun = <Offset>[];
    final last = steps * portion;
    for (var k = 0; k <= last.ceil(); k++) {
      final t = math.min(k.toDouble(), last) / steps;
      final point = slerp(from, to, t);
      final r = 1 + height * math.sin(math.pi * t);
      final v = s.globe.view(unitVector(point));
      final outside = (v.x * v.x + v.y * v.y) * r * r > 1;
      final at = s.globe.screen(v.x * r, v.y * r);
      if (v.z > 0 || outside) {
        nearRun.add(at);
        if (farRun.length > 1) far.add(farRun);
        farRun = [];
      } else {
        farRun.add(at);
        if (nearRun.length > 1) near.add(nearRun);
        nearRun = [];
      }
      if (v.z > 0) {
        groundRun.add(s.globe.screen(v.x, v.y));
      } else {
        if (groundRun.length > 1) ground.add(groundRun);
        groundRun = [];
      }
    }
    if (nearRun.length > 1) near.add(nearRun);
    if (farRun.length > 1) far.add(farRun);
    if (groundRun.length > 1) ground.add(groundRun);
    legs.add(RouteLeg(a, b, near, far, ground));
  }
  return legs;
}

Path polyline(List<List<Offset>> runs) {
  final path = Path();
  for (final run in runs) {
    path.moveTo(run.first.dx, run.first.dy);
    for (final p in run.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
  }
  return path;
}

Paint stroke(Color color, double width, {double blur = 0}) {
  final paint = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  if (blur > 0) paint.maskFilter = MaskFilter.blur(BlurStyle.normal, blur);
  return paint;
}

/// The route: only the leg into the selected round, from the venue before it,
/// as a solid arc standing off the planet over a faint ground track. The
/// rest of the season is not connected; the marks carry it.
void paintSelectedLeg(GlobeScene s) {
  final p = s.palette;
  for (final leg in routeLegs(s, lift: 1.7, only: s.selected)) {
    s.canvas.drawPath(
      polyline(leg.ground),
      stroke(
        s.dark
            ? Colors.black.withValues(alpha: .5)
            : const Color(0xff2a2030).withValues(alpha: .2),
        1.2,
        blur: .8,
      ),
    );
    final path = polyline(leg.near);
    s.canvas.drawPath(
      path,
      stroke(
        s.dark
            ? p.accent.withValues(alpha: .3)
            : Colors.white.withValues(alpha: .75),
        4.6,
        blur: s.dark ? 2.6 : 1.4,
      ),
    );
    s.canvas.drawPath(path, stroke(p.accent, 1.8));
  }
}

/// The wash behind unselected labels, so they read over the photograph.
Color labelHalo(MeridianPalette p) => p.isDark
    ? const Color(0xff0b0a10).withValues(alpha: .62)
    : const Color(0xfff4f0f2).withValues(alpha: .78);

/// A soft ground under each mark.
Color markGround(MeridianPalette p) => p.isDark
    ? Colors.black.withValues(alpha: .45)
    : Colors.white.withValues(alpha: .6);
