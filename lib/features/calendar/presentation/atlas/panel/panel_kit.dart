import 'dart:math' as math;
import 'dart:ui' show ImageFilter, lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../../core/theme/red_horizon/red_horizon.dart';
import '../atlas_facts.dart';
import '../geo/geo_data.dart';
import '../kit.dart';

/// One change of round as the panels animate it: progress from 0 to 1, the
/// direction of travel through the season (+1 later, −1 earlier) and the
/// round it came from.
@immutable
class RoundChange {
  const RoundChange(this.t, this.direction, this.from, this.rail);
  final double t;
  final int direction;
  final int from;

  /// Where the round rail is, in round numbers, between the rounds. It carries
  /// on from wherever the rail was when a change interrupts another, so
  /// stepping quickly never snaps it back.
  final double rail;

  /// Progress through [begin]–[end] of the change, eased.
  double phase(double begin, double end, [Curve curve = Curves.easeOutCubic]) =>
      curve.transform(((t - begin) / (end - begin)).clamp(0.0, 1.0));
}

/// Runs a 0 → 1 change each time [round] changes, and nothing otherwise: the
/// panel does not restart when the view above it switches.
class RoundMotion extends StatefulWidget {
  const RoundMotion({
    super.key,
    required this.round,
    required this.builder,
    this.duration = const Duration(milliseconds: 640),
  });

  final int round;
  final Duration duration;
  final Widget Function(BuildContext context, RoundChange change) builder;

  @override
  State<RoundMotion> createState() => _RoundMotionState();
}

class _RoundMotionState extends State<RoundMotion>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: widget.duration,
    value: 1,
  );
  late int from = widget.round;
  int direction = 1;

  /// The rail's rest position before the current change began.
  late double _railFrom = widget.round.toDouble();

  /// A change that interrupts another runs a little quicker, so that stepping
  /// through the season keeps up with the finger.
  static const _interrupting = Duration(milliseconds: 560);

  double _railAt(double t, int to) => lerpDouble(
    _railFrom,
    to.toDouble(),
    Curves.easeOutCubic.transform((t / .7).clamp(0.0, 1.0)),
  )!;

  @override
  void didUpdateWidget(RoundMotion old) {
    super.didUpdateWidget(old);
    if (old.round == widget.round) return;
    final running = controller.isAnimating;
    _railFrom = _railAt(controller.value, old.round);
    from = old.round;
    direction = widget.round > old.round ? 1 : -1;
    if (MediaQuery.disableAnimationsOf(context)) {
      _railFrom = widget.round.toDouble();
      controller.value = 1;
    } else {
      controller.duration = running ? _interrupting : widget.duration;
      controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) => widget.builder(
      context,
      RoundChange(
        controller.value,
        direction,
        from,
        _railAt(controller.value, widget.round),
      ),
    ),
  );
}

/// Swaps its child when [value] changes: the new one arrives from the side of
/// travel, the old one leaves the other way, both fading.
class ShiftSwitcher extends StatelessWidget {
  const ShiftSwitcher({
    super.key,
    required this.value,
    required this.direction,
    required this.child,
    this.distance = const Offset(.18, 0),
    this.duration = const Duration(milliseconds: 380),
    this.alignment = Alignment.centerLeft,
    this.skew = 0,
  });

  final Object value;
  final int direction;
  final Widget child;

  /// Travel as a fraction of the child's size.
  final Offset distance;
  final Duration duration;
  final AlignmentGeometry alignment;

  /// A lean while travelling, in radians, for the more kinetic concepts.
  final double skew;

  @override
  Widget build(BuildContext context) {
    final key = ValueKey(value);
    return AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : duration,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (current, previous) => Stack(
        alignment: alignment,
        clipBehavior: Clip.none,
        children: [...previous, ?current],
      ),
      transitionBuilder: (child, animation) {
        final entering = child.key == key;
        final sign = (entering ? 1 : -1) * direction.toDouble();
        return AnimatedBuilder(
          animation: animation,
          child: child,
          builder: (context, child) {
            final away = 1 - animation.value;
            return FractionalTranslation(
              translation: distance * (sign * away),
              child: Transform(
                alignment: Alignment.bottomLeft,
                transform: Matrix4.skewX(-skew * sign * away),
                child: Opacity(opacity: animation.value, child: child),
              ),
            );
          },
        );
      },
      child: KeyedSubtree(key: key, child: child),
    );
  }
}

/// The panel's frosted surface: the Atlas's baseline glass, in any shape.
class PanelGlass extends StatelessWidget {
  const PanelGlass({
    super.key,
    required this.child,
    this.shape,
    this.color,
    this.edge,
    this.blur = 18,
  });

  final Widget child;
  final ShapeBorder? shape;
  final Color? color;
  final Color? edge;
  final double blur;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final outline =
        shape ??
        RoundedRectangleBorder(borderRadius: SurfaceCorner.panel.circular);
    return ClipPath(
      clipper: ShapeBorderClipper(shape: outline),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: color ?? p.surface.withValues(alpha: p.isDark ? .62 : .74),
            shape: outline,
          ),
          position: DecorationPosition.background,
          child: CustomPaint(
            foregroundPainter: _EdgePainter(
              outline,
              edge ?? p.line.withValues(alpha: .8),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _EdgePainter extends CustomPainter {
  const _EdgePainter(this.shape, this.color);
  final ShapeBorder shape;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    shape.getOuterPath((Offset.zero & size).deflate(.35)),
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = .7,
  );

  @override
  bool shouldRepaint(_EdgePainter old) =>
      old.color != color || old.shape != shape;
}

/// A previous or next control: a 48 dp target around whatever it draws.
class PanelStep extends StatelessWidget {
  const PanelStep({
    super.key,
    required this.facts,
    required this.from,
    required this.by,
    required this.onSelect,
    required this.builder,
    this.width = 48,
    this.height = 48,
  });

  final AtlasFacts facts;
  final AtlasRound from;
  final int by;
  final ValueChanged<AtlasRound> onSelect;
  final double width, height;

  /// Draws the control; the round is null at either end of the season.
  final Widget Function(BuildContext context, AtlasRound? target) builder;

  @override
  Widget build(BuildContext context) {
    final index = from.index + by;
    final target = index < 0 || index >= facts.total
        ? null
        : facts.rounds[index];
    final label = target == null
        ? (by < 0 ? 'No earlier round' : 'No later round')
        : '${by < 0 ? 'Previous' : 'Next'} round, ${target.race.name}';
    void go() {
      HapticFeedback.selectionClick();
      onSelect(target!);
    }

    return Semantics(
      container: true,
      button: true,
      enabled: target != null,
      label: label,
      onTap: target == null ? null : go,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: target == null ? null : go,
        child: SizedBox(
          width: width,
          height: height,
          child: builder(context, target),
        ),
      ),
    );
  }
}

/// A season timeline's touch and semantics: tap or drag picks the round
/// [nearest] the finger; assistive technology reads one adjustable control.
class SeasonScrub extends StatelessWidget {
  const SeasonScrub({
    super.key,
    required this.facts,
    required this.selected,
    required this.onSelect,
    required this.nearest,
    required this.child,
  });

  final AtlasFacts facts;
  final AtlasRound selected;
  final ValueChanged<AtlasRound> onSelect;
  final AtlasRound Function(Offset at, Size size) nearest;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    AtlasRound? step(int by) {
      final i = selected.index + by;
      return i < 0 || i >= facts.total ? null : facts.rounds[i];
    }

    final next = step(1), previous = step(-1);
    String value(AtlasRound r) => facts.rounds.last.round == facts.total
        ? 'Round ${r.round} of ${facts.total}, ${r.race.name}'
        : 'Round ${r.round}, ${r.race.name}';
    return Semantics(
      container: true,
      slider: true,
      label: 'Season',
      value: value(selected),
      increasedValue: next == null ? null : value(next),
      decreasedValue: previous == null ? null : value(previous),
      onIncrease: next == null ? null : () => onSelect(next),
      onDecrease: previous == null ? null : () => onSelect(previous),
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, box) {
          void pick(Offset at) {
            final round = nearest(at, box.biggest);
            if (round.round != selected.round) {
              HapticFeedback.selectionClick();
              onSelect(round);
            }
          }

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) => pick(d.localPosition),
            onHorizontalDragUpdate: (d) => pick(d.localPosition),
            child: child,
          );
        },
      ),
    );
  }
}

/// The round nearest [x] when round centres sit at [xOf].
AtlasRound nearestRound(
  AtlasFacts facts,
  double x,
  double Function(AtlasRound round) xOf,
) {
  var best = facts.rounds.first;
  var distance = double.infinity;
  for (final round in facts.rounds) {
    final d = (xOf(round) - x).abs();
    if (d < distance) {
      distance = d;
      best = round;
    }
  }
  return best;
}

/// The colour a round's state wears in timelines: run in the sea ink, the
/// focus in the accent, upcoming in a soft ink.
Color stateColor(AtlasRound round, MeridianPalette p) => switch (round.state) {
  AtlasState.completed => p.sea,
  AtlasState.live || AtlasState.next => p.accent,
  _ => p.ink.withValues(alpha: .5),
};

/// A circuit outline fitted into [box], north up, from the bundled geometry.
Path circuitPath(CircuitLayout layout, Rect box) =>
    CircuitPainter.outline(layout, box);

/// The first [fraction] of every contour in [path].
Path partialPath(Path path, double fraction) {
  if (fraction >= 1) return path;
  final drawn = Path();
  for (final metric in path.computeMetrics()) {
    drawn.addPath(metric.extractPath(0, metric.length * fraction), Offset.zero);
  }
  return drawn;
}

/// The point [fraction] of the way round [path]'s first contour, with its
/// heading in radians.
(Offset, double)? pointAlong(Path path, double fraction) {
  for (final metric in path.computeMetrics()) {
    final tangent = metric.getTangentForOffset(
      metric.length * fraction.clamp(0.0, 1.0),
    );
    if (tangent == null) return null;
    return (tangent.position, -tangent.angle);
  }
  return null;
}

/// A diamond around [at], half-diagonal [r].
Path diamondPath(Offset at, double r) => Path()
  ..moveTo(at.dx, at.dy - r)
  ..lineTo(at.dx + r, at.dy)
  ..lineTo(at.dx, at.dy + r)
  ..lineTo(at.dx - r, at.dy)
  ..close();

/// Degrees to radians.
double radians(double degrees) => degrees * math.pi / 180;
