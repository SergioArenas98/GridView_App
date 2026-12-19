import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../../core/theme/red_horizon/blade_border.dart';
import '../../../../../core/theme/red_horizon/red_horizon.dart';
import '../atlas_facts.dart';
import '../atlas_link.dart';
import '../geo/geo_data.dart';
import 'panel_kit.dart';

/// A panel cut at its top-left and bottom-right corners.
class CutBorder extends ShapeBorder {
  const CutBorder({this.cut = 20});
  final double cut;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  Path _path(Rect r) => Path()
    ..moveTo(r.left + cut, r.top)
    ..lineTo(r.right - 3, r.top)
    ..quadraticBezierTo(r.right, r.top, r.right, r.top + 3)
    ..lineTo(r.right, r.bottom - cut)
    ..lineTo(r.right - cut, r.bottom)
    ..lineTo(r.left + 3, r.bottom)
    ..quadraticBezierTo(r.left, r.bottom, r.left, r.bottom - 3)
    ..lineTo(r.left, r.top + cut)
    ..close();

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => CutBorder(cut: cut * t);

  @override
  bool operator ==(Object other) => other is CutBorder && other.cut == cut;

  @override
  int get hashCode => cut.hashCode;
}

/// A leaning bar in the brand's lean.
class SlashPainter extends CustomPainter {
  const SlashPainter(this.color, {this.width});
  final Color color;
  final double? width;

  @override
  void paint(Canvas canvas, Size size) {
    final w = width ?? size.width * .45;
    final path = Path()
      ..moveTo(size.width - w, 0)
      ..lineTo(size.width, 0)
      ..lineTo(w, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(SlashPainter old) =>
      old.color != color || old.width != width;
}

/// The round's numeral, huge, italic and outlined behind the circuit. On a
/// change it rolls: the old number leaves in the direction of travel, the
/// new one arrives behind it.
class GhostNumeral extends StatelessWidget {
  const GhostNumeral({
    super.key,
    required this.from,
    required this.to,
    required this.t,
    required this.direction,
    required this.color,
  });

  final String from, to;
  final double t;
  final int direction;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _GhostPainter(from, to, t, direction, color));
}

class _GhostPainter extends CustomPainter {
  const _GhostPainter(this.from, this.to, this.t, this.direction, this.color);
  final String from, to;
  final double t;
  final int direction;
  final Color color;

  TextPainter _text(String value, double alpha) => TextPainter(
    text: TextSpan(
      text: value,
      style: TextStyle(
        fontFamily: PerformanceTypography.family,
        fontSize: 176,
        fontStyle: FontStyle.italic,
        fontVariations: const [FontVariation.weight(800)],
        letterSpacing: -6,
        height: 1,
        foreground: Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..color = color.withValues(alpha: color.a * alpha),
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final travel = size.height * .55;
    void draw(String value, double dy, double alpha) {
      if (alpha <= 0) return;
      final text = _text(value, alpha);
      text.paint(canvas, Offset(size.width - text.width, dy));
      text.dispose();
    }

    if (from != to && t < 1) {
      draw(from, -direction * travel * t, 1 - t);
      draw(to, direction * travel * (1 - t), t);
    } else {
      draw(to, 0, 1);
    }
  }

  @override
  bool shouldRepaint(_GhostPainter old) =>
      old.from != from ||
      old.to != to ||
      old.t != t ||
      old.direction != direction ||
      old.color != color;
}

/// The circuit, large: a ribbon in the round's colour under an ink
/// centreline, drawn on by a pen in the accent, with isoline echoes that
/// spread out once it is laid. The previous circuit shrinks away beneath.
class CommandCircuitPainter extends CustomPainter {
  const CommandCircuitPainter({
    required this.layout,
    required this.previous,
    required this.draw,
    required this.echo,
    required this.ghost,
    required this.palette,
    required this.tone,
  });

  final CircuitLayout? layout, previous;
  final double draw, echo, ghost;
  final MeridianPalette palette;
  final Color tone;

  @override
  void paint(Canvas canvas, Size size) {
    final p = palette;
    final box = (Offset.zero & size).deflate(14);
    if (previous case final old? when ghost < 1) {
      canvas.save();
      canvas.translate(box.center.dx, box.center.dy);
      canvas.scale(1 - .08 * ghost);
      canvas.translate(-box.center.dx, -box.center.dy);
      canvas.drawPath(
        circuitPath(old, box),
        Paint()
          ..color = p.ink.withValues(alpha: .45 * (1 - ghost))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.restore();
    }
    final data = layout;
    if (data == null) return;
    final path = circuitPath(data, box);
    _echoes(canvas, size, path);
    final laid = partialPath(path, draw);
    canvas.drawPath(
      laid,
      Paint()
        ..color = tone.withValues(alpha: p.isDark ? .26 : .2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      laid,
      Paint()
        ..color = p.ink.withValues(alpha: .92)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    if (draw < 1) {
      if (pointAlong(path, draw) case (final at, _)) {
        canvas.drawCircle(
          at,
          7.5,
          Paint()..color = p.accent.withValues(alpha: .22),
        );
        canvas.drawCircle(at, 3.4, Paint()..color = p.accent);
      }
    }
  }

  /// Rings at growing distances round the track, each a wide stroke with
  /// its inside cleared.
  void _echoes(Canvas canvas, Size size, Path path) {
    if (echo <= 0) return;
    final p = palette;
    canvas.saveLayer(Offset.zero & size, Paint());
    const widths = [54.0, 36.0, 22.0];
    for (final (i, full) in widths.indexed) {
      final w = lerpDouble(10, full, echo)!;
      final alpha = (p.isDark ? .2 : .16) * (.45 + i * .27) * echo;
      canvas.drawPath(
        path,
        Paint()
          ..color = p.ink.withValues(alpha: alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.drawPath(
        path,
        Paint()
          ..blendMode = BlendMode.clear
          ..style = PaintingStyle.stroke
          ..strokeWidth = w - 1.1
          ..strokeJoin = StrokeJoin.round,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(CommandCircuitPainter old) =>
      old.layout != layout ||
      old.previous != previous ||
      old.draw != draw ||
      old.echo != echo ||
      old.ghost != ghost ||
      old.palette != palette ||
      old.tone != tone;
}

/// A rail of round numbers centred on the selection, sliding as it changes.
/// Under each number its state: the winner's team colour once run, the
/// accent for the next race, a hairline ahead. Tap a number, or drag the
/// rail, to move through the season.
class RoundRail extends StatefulWidget {
  const RoundRail({super.key, required this.link, required this.change});
  final AtlasLink link;
  final RoundChange change;

  static const spacing = 31.0;

  @override
  State<RoundRail> createState() => _RoundRailState();
}

class _RoundRailState extends State<RoundRail> {
  double _dragged = 0;

  AtlasFacts get facts => widget.link.facts;

  void _go(int index) {
    final i = index.clamp(0, facts.total - 1);
    if (i == widget.link.round.index) return;
    HapticFeedback.selectionClick();
    widget.link.selectRound(facts.rounds[i]);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final link = widget.link;
    final round = link.round;
    Widget chevron(int by) => PanelStep(
      facts: facts,
      from: round,
      by: by,
      onSelect: link.selectRound,
      width: 40,
      height: 44,
      builder: (context, target) => Icon(
        by < 0 ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
        size: 22,
        color: p.ink.withValues(alpha: target == null ? .2 : .85),
      ),
    );
    final position = widget.change.rail;
    return Row(
      children: [
        chevron(-1),
        Expanded(
          child: SeasonScrub(
            facts: facts,
            selected: round,
            onSelect: link.selectRound,
            // What is under the finger is what is drawn there, also while the
            // rail is still sliding.
            nearest: (at, size) {
              final index =
                  (widget.change.rail +
                          (at.dx - size.width / 2) / RoundRail.spacing)
                      .round() -
                  1;
              return facts.rounds[index.clamp(0, facts.total - 1)];
            },
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: (_) => _dragged = 0,
              onHorizontalDragUpdate: (d) {
                _dragged += d.delta.dx;
                if (_dragged.abs() >= RoundRail.spacing * .8) {
                  _go(link.round.index - _dragged.sign.toInt());
                  _dragged = 0;
                }
              },
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (rect) => const LinearGradient(
                  colors: [
                    Color(0x00000000),
                    Color(0xff000000),
                    Color(0xff000000),
                    Color(0x00000000),
                  ],
                  stops: [0, .14, .86, 1],
                ).createShader(rect),
                child: CustomPaint(
                  size: Size.infinite,
                  painter: _RailPainter(
                    facts: facts,
                    position: position,
                    selected: round,
                    palette: p,
                  ),
                ),
              ),
            ),
          ),
        ),
        chevron(1),
      ],
    );
  }
}

class _RailPainter extends CustomPainter {
  const _RailPainter({
    required this.facts,
    required this.position,
    required this.selected,
    required this.palette,
  });

  final AtlasFacts facts;
  final double position;
  final AtlasRound selected;
  final MeridianPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final p = palette;
    final centre = size.width / 2;
    final mid = size.height / 2 - 2;
    final x0 = centre + (1 - position) * RoundRail.spacing;
    final xEnd = centre + (facts.total - position) * RoundRail.spacing;
    final xRun =
        centre +
        (facts.rounds.takeWhile((round) => round.done).length + .5 - position) *
            RoundRail.spacing;
    final base = size.height - 6;
    canvas.drawLine(
      Offset(x0, base),
      Offset(xEnd, base),
      Paint()
        ..color = p.ink.withValues(alpha: .18)
        ..strokeWidth = 1,
    );
    canvas.drawLine(
      Offset(x0, base),
      Offset(xRun, base),
      Paint()
        ..color = p.accent.withValues(alpha: .8)
        ..strokeWidth = 1.4,
    );
    for (final round in facts.rounds) {
      final x = centre + (round.index + 1 - position) * RoundRail.spacing;
      if (x < -20 || x > size.width + 20) continue;
      final near = (1 - (round.index + 1 - position).abs()).clamp(0.0, 1.0);
      final on = round.round == selected.round;
      final colour = round.isFocus
          ? p.accent
          : round.done
          ? p.sea
          : p.ink.withValues(alpha: .62);
      final text = TextPainter(
        text: TextSpan(
          text: round.number,
          style: TextStyle(
            fontFamily: PerformanceTypography.family,
            fontSize: lerpDouble(11.5, 18, near),
            fontStyle: FontStyle.italic,
            fontVariations: [FontVariation.weight(lerpDouble(650, 820, near)!)],
            fontFeatures: const [FontFeature.tabularFigures()],
            color: Color.lerp(colour, on ? p.ink : colour, near),
            height: 1,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(canvas, Offset(x - text.width / 2, mid - text.height / 2));
      text.dispose();
      final mark = switch (round.state) {
        AtlasState.completed =>
          round.winner == null ? p.sea : round.winner?.color ?? p.sea,
        AtlasState.live || AtlasState.next => p.accent,
        _ => p.ink.withValues(alpha: .3),
      };
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(x, base),
          width: round.ahead ? 1 : 9,
          height: 2.4,
        ),
        Paint()..color = mark,
      );
      if (round.sprint) {
        canvas.drawCircle(
          Offset(x + 9 + near * 3, mid - 7 - near * 3),
          1.3,
          Paint()..color = p.accent,
        );
      }
    }
    final frame = const HorizonBladeBorder(lean: .3).getOuterPath(
      Rect.fromCenter(center: Offset(centre, mid), width: 34, height: 24),
    );
    canvas.drawPath(
      frame,
      Paint()
        ..color = p.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(_RailPainter old) =>
      old.position != position ||
      old.selected != selected ||
      old.palette != palette ||
      old.facts != facts;
}
