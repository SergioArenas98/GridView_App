import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import 'weekend_kit.dart';

class ClipBeneath extends SingleChildRenderObjectWidget {
  const ClipBeneath({
    super.key,
    required this.anchor,
    this.alsoBelow,
    super.child,
  });

  final GlobalKey anchor;
  final GlobalKey? alsoBelow;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderClipBeneath(
    anchor,
    alsoBelow,
    Scrollable.maybeOf(context)?.position,
  );

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderClipBeneath)
      ..anchor = anchor
      ..alsoBelow = alsoBelow
      ..position = Scrollable.maybeOf(context)?.position;
  }
}

class _RenderClipBeneath extends RenderProxyBox {
  _RenderClipBeneath(this.anchor, this.alsoBelow, this._position);

  GlobalKey anchor;
  GlobalKey? alsoBelow;
  ScrollPosition? _position;

  set position(ScrollPosition? value) {
    if (value == _position) return;
    if (attached) _position?.removeListener(markNeedsPaint);
    _position = value;
    if (attached) _position?.addListener(markNeedsPaint);
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _position?.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _position?.removeListener(markNeedsPaint);
    super.detach();
  }

  double _bottomOf(GlobalKey? key) {
    final box = key?.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) {
      return double.negativeInfinity;
    }
    return box.localToGlobal(Offset(0, box.size.height)).dy;
  }

  double _measure() {
    final bottom = math.max(_bottomOf(anchor), _bottomOf(alsoBelow));
    final top = localToGlobal(Offset.zero).dy;
    return (bottom - top).clamp(0.0, size.height);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final cut = _measure();
    if (cut <= 0) {
      layer = null;
      super.paint(context, offset);
      return;
    }
    if (cut >= size.height) {
      layer = null;
      return;
    }
    layer = context.pushClipRect(
      needsCompositing,
      offset,
      Rect.fromLTRB(0, cut, size.width, size.height),
      super.paint,
      oldLayer: layer as ClipRectLayer?,
    );
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (position.dy < _measure()) return false;
    return super.hitTest(result, position: position);
  }
}

// Shared marks.

/// A figure that rolls when it changes: the GAP / INT and TIME / Δ switch
/// changes values in place, in a column whose width does not move.
class ValueRoll extends StatelessWidget {
  const ValueRoll(
    this.text, {
    super.key,
    required this.style,
    this.alignment = Alignment.centerRight,
  });

  final String text;
  final TextStyle style;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: duration(context, 220),
    switchInCurve: Curves.easeOutCubic,
    switchOutCurve: Curves.easeInCubic,
    layoutBuilder: (current, previous) =>
        Stack(alignment: alignment, children: [...previous, ?current]),
    transitionBuilder: (child, animation) {
      final entering = child.key == ValueKey(text);
      return FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(
            begin: Offset(0, entering ? .5 : -.5),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      );
    },
    child: Text(
      text,
      key: ValueKey(text),
      maxLines: 1,
      softWrap: false,
      style: style,
    ),
  );
}

/// The session's name over its results and the way back to the session
/// that matters now (Session Pass's rule: nothing else above the results).
class SlimHead extends StatelessWidget {
  const SlimHead({super.key, required this.link, required this.session});
  final WeekendLink link;
  final WeekendSession session;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final diverted = link.choice.divertedFrom(link.facts);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                session.name,
                style: type
                    .display(DisplayRole.feature)
                    .copyWith(fontStyle: FontStyle.italic, fontSize: 28),
              ),
            ),
          ),
          if (diverted) NowButton(link: link),
        ],
      ),
    );
  }
}

class NowButton extends StatelessWidget {
  const NowButton({super.key, required this.link, this.color});
  final WeekendLink link;
  final Color? color;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () {
      HapticFeedback.selectionClick();
      link.follow();
    },
    child: Text(
      'NOW ›',
      style: context.type.label(
        8,
        color: color ?? context.palette.accent,
        tracking: 1.2,
      ),
    ),
  );
}

/// A heading's label in ink (the Standings rule: labels in the ink colour
/// for contrast on the atmosphere).
TextStyle headLabel(BuildContext context, {Color? color, double size = 7}) =>
    context.type.label(size, color: color ?? context.palette.ink, tracking: 1);

class MarkTag extends StatelessWidget {
  const MarkTag(this.text, {super.key, this.color, this.filled = false});
  final String text;
  final Color? color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.palette.accent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.2),
      decoration: ShapeDecoration(
        color: filled ? c : null,
        shape: HorizonBladeBorder(
          lean: .3,
          side: filled
              ? BorderSide.none
              : BorderSide(color: c.withValues(alpha: .7), width: .8),
        ),
      ),
      child: Text(
        text,
        textScaler: TextScaler.noScaling,
        style: context.type.label(
          6.3,
          color: filled ? context.palette.surface : c,
          tracking: .8,
        ),
      ),
    );
  }
}
