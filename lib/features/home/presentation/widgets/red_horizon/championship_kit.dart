import 'package:flutter/material.dart';

import '../../../../../core/theme/red_horizon/red_horizon.dart';
import 'last_race_kit.dart' show BladePainter;

export 'last_race_kit.dart' show BladePainter, phase;

/// Plays once per app session, the first time [id] is scrolled into view:
/// [builder] receives 0 to 1. Home's Championship sits below the fold at
/// rest, so an entrance that started on launch would play unseen. Returning
/// later shows it complete; with Android animations off it starts complete.
class ViewEntrance extends StatefulWidget {
  const ViewEntrance({
    super.key,
    required this.id,
    required this.builder,
    this.length = 900,
    this.reveal = 96,
  });

  final String id;
  final Widget Function(BuildContext context, double t) builder;
  final int length;

  /// How much of the widget, in dp, must be in view before it plays.
  final double reveal;

  static final Set<String> _played = {};

  /// Lets every entrance play again, as on a fresh app session.
  @visibleForTesting
  static void reset() => _played.clear();

  @override
  State<ViewEntrance> createState() => _ViewEntranceState();
}

class _ViewEntranceState extends State<ViewEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.length),
  );
  ScrollPosition? position;
  bool started = false, scheduled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!started) {
      started = true;
      if (MediaQuery.disableAnimationsOf(context) ||
          ViewEntrance._played.contains(widget.id)) {
        controller.value = 1;
        return;
      }
    }
    if (controller.value > 0 || controller.isAnimating) return;
    // A Scrollable replaces its position when its own dependencies change,
    // on an appearance switch for one: follow the current position.
    final current = Scrollable.maybeOf(context)?.position;
    if (current != position) {
      position?.removeListener(schedule);
      position = current?..addListener(schedule);
    }
    schedule();
  }

  /// Measures after the next layout: a scroll notification arrives before
  /// the viewport has laid out its new offset.
  void schedule() {
    if (scheduled) return;
    scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      scheduled = false;
      check();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void check() {
    if (!mounted || controller.value > 0 || controller.isAnimating) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.attached || !box.hasSize) return;
    final viewport = Scrollable.maybeOf(context)?.context.findRenderObject();
    var bottom = MediaQuery.sizeOf(context).height;
    if (viewport is RenderBox && viewport.hasSize) {
      bottom = viewport.localToGlobal(Offset(0, viewport.size.height)).dy;
    }
    final top = box.localToGlobal(Offset.zero).dy;
    final needed = widget.reveal.clamp(0.0, box.size.height);
    final visibleTop = top.clamp(0.0, bottom);
    if (bottom - visibleTop < needed || top + box.size.height <= 0) return;
    ViewEntrance._played.add(widget.id);
    position?.removeListener(schedule);
    position = null;
    controller.forward();
  }

  @override
  void dispose() {
    position?.removeListener(schedule);
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) => widget.builder(context, controller.value),
  );
}

/// A compact segmented switch, for a mode inside a panel. Each choice is a
/// full 48 dp touch target around a 28 dp face; the track's outline hugs the
/// faces.
class MiniSwitch<T> extends StatelessWidget {
  const MiniSwitch({
    super.key,
    required this.choices,
    required this.selected,
    required this.onSelect,
    this.width = 48,
    this.semanticsPrefix = '',
    this.restColor,
  });

  final List<(T, String)> choices;
  final T selected;
  final ValueChanged<T> onSelect;
  final double width;
  final String semanticsPrefix;

  /// The colour of the choices not selected; the muted ink by default.
  final Color? restColor;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SizedBox(
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          IgnorePointer(
            child: Container(
              width: choices.length * width + 4,
              height: 32,
              decoration: BoxDecoration(
                border: Border.all(color: p.line.withValues(alpha: .74)),
                borderRadius: SurfaceCorner.track.circular,
              ),
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (value, label) in choices)
                _MiniChoice(
                  label: label,
                  semantics: '$semanticsPrefix$label',
                  selected: value == selected,
                  width: width,
                  restColor: restColor,
                  onTap: () => onSelect(value),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniChoice extends StatelessWidget {
  const _MiniChoice({
    required this.label,
    required this.semantics,
    required this.selected,
    required this.width,
    required this.onTap,
    this.restColor,
  });

  final String label, semantics;
  final bool selected;
  final double width;
  final Color? restColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: semantics,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        customBorder: RoundedRectangleBorder(
          borderRadius: SurfaceCorner.segmentSelection.circular,
        ),
        child: SizedBox(
          width: width,
          height: 48,
          child: Center(
            child: AnimatedContainer(
              duration: duration(context, 180),
              curve: Curves.easeOutCubic,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? p.tint : Colors.transparent,
                borderRadius: SurfaceCorner.segmentSelection.circular,
              ),
              child: Text(
                label,
                maxLines: 1,
                style: context.type.label(
                  8.5,
                  color: selected ? p.accent : restColor ?? p.muted,
                  tracking: .9,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A position on a leaning film blade, the round tag's device: `1` in the
/// film accent. The leader's plate takes the accent.
class PositionPlate extends StatelessWidget {
  const PositionPlate(
    this.position, {
    super.key,
    this.leader = false,
    this.width = 26,
    this.height = 20,
  });

  final int? position;
  final bool leader;
  final double width, height;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return CustomPaint(
      painter: BladePainter(color: leader ? p.accent : p.film, lean: .3),
      child: SizedBox(
        width: width,
        height: height,
        child: Center(
          child: Text(
            position == null ? '—' : '$position',
            textScaler: TextScaler.noScaling,
            style: context.type.label(
              9.5,
              color: leader ? p.surface : p.filmAccent,
              tracking: .4,
            ),
          ),
        ),
      ),
    );
  }
}

/// A leaning team-colour stroke, on the brand lean.
class TeamSlash extends StatelessWidget {
  const TeamSlash(this.color, {super.key, this.height = 18, this.width = 6});

  final Color? color;
  final double height, width;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(width, height),
    painter: color == null ? null : BladePainter(color: color!, lean: .22),
  );
}

Duration duration(BuildContext context, int milliseconds) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Duration(milliseconds: milliseconds);
