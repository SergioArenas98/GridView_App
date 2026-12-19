import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../../../core/theme/red_horizon/red_horizon.dart';
import '../../../home/presentation/widgets/red_horizon/cover_kit.dart'
    show coverSoft;
import '../../../home/presentation/widgets/red_horizon/last_race_kit.dart'
    show BladePainter;
import 'atlas_facts.dart';
import 'geo/geo_data.dart';

/// The appearance control in an Atlas header: a 44 dp frosted tile in a 48 dp
/// target.
class AtlasControl extends StatelessWidget {
  const AtlasControl({super.key, required this.onTheme});

  final VoidCallback onTheme;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final ink = p.ink;
    final label = p.isDark
        ? 'Switch to light appearance'
        : 'Switch to dark appearance';
    return Tooltip(
      message: label,
      triggerMode: TooltipTriggerMode.manual,
      child: SizedBox.square(
        dimension: 48,
        child: Center(
          child: ClipRRect(
            borderRadius: SurfaceCorner.button.circular,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 13, sigmaY: 13),
              child: Material(
                color: p.surface.withValues(alpha: p.isDark ? .42 : .55),
                shape: RoundedRectangleBorder(
                  borderRadius: SurfaceCorner.button.circular,
                  side: BorderSide(color: p.line.withValues(alpha: .7)),
                ),
                child: InkWell(
                  onTap: onTheme,

                  child: SizedBox.square(
                    dimension: 44,
                    child: Icon(
                      p.isDark
                          ? Icons.light_mode_outlined
                          : Icons.dark_mode_outlined,
                      size: 20,
                      color: ink,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A round's state in words, on a small blade: `NEXT`, `LIVE`, `COMPLETED`
/// or `UPCOMING`. Never colour alone.
class StateTag extends StatelessWidget {
  const StateTag({super.key, required this.round, this.film = false});

  final AtlasRound round;

  /// On a film ground.
  final bool film;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final (Color fill, Color ink, Color? edge) = switch (round.state) {
      AtlasState.live => (p.accent, p.surface, null),
      AtlasState.next => (
        film ? p.filmAccent : p.film,
        film ? p.film : p.filmAccent,
        null,
      ),
      AtlasState.completed => (
        Colors.transparent,
        film ? coverSoft : p.sea,
        film ? coverSoft.withValues(alpha: .5) : p.sea.withValues(alpha: .55),
      ),
      _ => (
        Colors.transparent,
        film ? coverSoft : p.muted,
        film ? coverSoft.withValues(alpha: .4) : p.line,
      ),
    };
    return CustomPaint(
      painter: _TagPainter(fill: fill, edge: edge),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 3, 8, 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (round.live) ...[
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(color: ink, shape: BoxShape.circle),
              ),
              const SizedBox(width: 5),
            ],
            Text(
              round.state.label.toUpperCase(),
              style: context.type.label(7.5, color: ink, tracking: 1.1),
            ),
          ],
        ),
      ),
    );
  }
}

class _TagPainter extends CustomPainter {
  const _TagPainter({required this.fill, this.edge});
  final Color fill;
  final Color? edge;

  @override
  void paint(Canvas canvas, Size size) {
    final path = BladePainter.path(size, .3);
    canvas.drawPath(path, Paint()..color = fill);
    if (edge case final color?) {
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }
  }

  @override
  bool shouldRepaint(_TagPainter old) => fill != old.fill || edge != old.edge;
}

/// A circuit's outline from the bundled geodata, fitted north-up into the
/// paint area. It can show a scale bar in kilometres.
class CircuitPainter extends CustomPainter {
  CircuitPainter({
    required this.layout,
    required this.color,
    this.stroke = 2,
    this.halo,
    this.scaleBar,
    this.inset = 0,
    this.progress = 1,
  });

  final CircuitLayout? layout;

  /// How much of the lap is drawn, for the outline's draw-on.
  final double progress;
  final Color color;
  final double stroke;
  final Color? halo;

  /// Colour of the scale bar; none when null.
  final Color? scaleBar;
  final double inset;

  /// Metres per logical pixel when [layout] is fitted into [size].
  static double fit(CircuitLayout layout, Size size, double inset) {
    final b = layout.bounds;
    final w = math.max(1.0, size.width - inset * 2);
    final h = math.max(1.0, size.height - inset * 2);
    return math.max(b.width / w, b.height / h);
  }

  static Path outline(CircuitLayout layout, Rect box) {
    final scale = fit(layout, box.size, 0);
    final b = layout.bounds;
    final cx = box.center.dx, cy = box.center.dy;
    final path = Path();
    for (final (i, p) in layout.outline.indexed) {
      final x = cx + (p.dx - b.center.dx) / scale;
      final y = cy - (p.dy - b.center.dy) / scale;
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final data = layout;
    if (data == null) return;
    final box = (Offset.zero & size).deflate(inset);
    var path = outline(data, box);
    if (progress < 1) {
      final drawn = Path();
      for (final metric in path.computeMetrics()) {
        drawn.addPath(
          metric.extractPath(0, metric.length * progress),
          Offset.zero,
        );
      }
      path = drawn;
    }
    if (halo case final glow?) {
      canvas.drawPath(
        path,
        Paint()
          ..color = glow
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke * 3.2
          ..strokeJoin = StrokeJoin.round,
      );
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    if (scaleBar case final barColor?) {
      final metresPerDp = fit(data, box.size, 0);
      final metres = metresPerDp * size.width * .28;
      final nice = metres >= 1000
          ? 1000.0
          : metres >= 500
          ? 500.0
          : 250.0;
      final length = nice / metresPerDp;
      final y = size.height - 2;
      final bar = Paint()
        ..color = barColor
        ..strokeWidth = 1.2;
      canvas.drawLine(Offset(0, y), Offset(length, y), bar);
      canvas.drawLine(Offset(0, y - 4), Offset(0, y), bar);
      canvas.drawLine(Offset(length, y - 4), Offset(length, y), bar);
      final text = TextPainter(
        text: TextSpan(
          text: nice >= 1000 ? '1 KM' : '${nice.round()} M',
          style: TextStyle(
            fontFamily: PerformanceTypography.family,
            fontSize: 8,
            fontVariations: const [FontVariation.weight(600)],
            letterSpacing: .8,
            color: barColor,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(canvas, Offset(length + 5, y - text.height + 1.5));
      text.dispose();
    }
  }

  @override
  bool shouldRepaint(CircuitPainter old) =>
      layout != old.layout ||
      color != old.color ||
      stroke != old.stroke ||
      halo != old.halo ||
      scaleBar != old.scaleBar ||
      progress != old.progress;
}

/// The diamond that marks a round on maps and routes, by state: completed
/// filled, the focus in the accent with a ring, upcoming hollow.
void paintRoundMark(
  Canvas canvas,
  Offset at,
  AtlasRound round,
  MeridianPalette p, {
  double size = 7,
  bool selected = false,
  double pulse = 0,
}) {
  Path diamond(double r) => Path()
    ..moveTo(at.dx, at.dy - r)
    ..lineTo(at.dx + r, at.dy)
    ..lineTo(at.dx, at.dy + r)
    ..lineTo(at.dx - r, at.dy)
    ..close();
  final r = size / 2 * (round.isFocus ? 1.3 : 1) * (selected ? 1.25 : 1);
  if (round.isFocus) {
    canvas.drawPath(
      diamond(r + 4 + pulse * 5),
      Paint()
        ..color = p.accent.withValues(alpha: .22 * (1 - pulse * .8))
        ..style = PaintingStyle.fill,
    );
  }
  if (selected) {
    canvas.drawPath(
      diamond(r + 2.6),
      Paint()..color = p.surface.withValues(alpha: .92),
    );
  }
  switch (round.state) {
    case AtlasState.completed:
      canvas.drawPath(diamond(r), Paint()..color = p.sea);
    case AtlasState.live || AtlasState.next:
      canvas.drawPath(diamond(r), Paint()..color = p.accent);
    default:
      canvas.drawPath(
        diamond(r * .92),
        Paint()..color = p.surface.withValues(alpha: .9),
      );
      canvas.drawPath(
        diamond(r * .92),
        Paint()
          ..color = p.ink.withValues(alpha: .62)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
  }
  if (selected) {
    final bracket = Paint()
      ..color = p.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    final o = r + 7.0, l = 4.0;
    for (final (sx, sy) in [
      (-1.0, -1.0),
      (1.0, -1.0),
      (1.0, 1.0),
      (-1.0, 1.0),
    ]) {
      final corner = at + Offset(sx * o, sy * o);
      canvas.drawLine(corner, corner - Offset(sx * l, 0), bracket);
      canvas.drawLine(corner, corner - Offset(0, sy * l), bracket);
    }
  }
}

/// Text painted on a canvas in the study's type.
TextPainter labelPainter(
  String text, {
  required double size,
  required Color color,
  double weight = 600,
  double tracking = .6,
  bool italic = false,
}) => TextPainter(
  text: TextSpan(
    text: text,
    style: TextStyle(
      fontFamily: PerformanceTypography.family,
      fontSize: size,
      fontStyle: italic ? FontStyle.italic : FontStyle.normal,
      fontVariations: [FontVariation.weight(weight)],
      fontFeatures: const [FontFeature.tabularFigures()],
      letterSpacing: tracking,
      color: color,
      height: 1.1,
    ),
  ),
  textDirection: TextDirection.ltr,
  maxLines: 1,
)..layout();

/// The spoken description of a round, shared by every concept.
String spokenRound(AtlasFacts facts, AtlasRound round) {
  final parts = <String>[
    'Round ${round.round}, ${round.race.name}',
    ?round.entry.circuitName,
    if (round.locale.isNotEmpty) round.locale,
    if (round.weekdays case final dates?)
      round.raceDateOnly ? 'race date $dates' : dates,
    if (round.sprint) 'sprint weekend',
    switch (round.state) {
      AtlasState.completed =>
        round.winner == null
            ? 'completed'
            : 'completed, won by ${round.winner!.name}',
      AtlasState.live => 'live this weekend',
      AtlasState.next => 'next race, ${facts.countdown(round).toLowerCase()}',
      _ => round.state.label.toLowerCase(),
    },
  ];
  return parts.join(', ');
}
