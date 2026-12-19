import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/app_localizations.dart';
import 'red_horizon.dart';

class DestinationTransition extends StatelessWidget {
  const DestinationTransition({
    super.key,
    required this.animation,
    required this.child,
  });

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final eased = animation.drive(CurveTween(curve: Curves.easeOutCubic));
    return AnimatedBuilder(
      animation: animation,
      child: FadeTransition(
        opacity: eased,
        child: SlideTransition(
          position: eased.drive(
            Tween(begin: const Offset(0, .013), end: Offset.zero),
          ),
          child: child,
        ),
      ),
      builder: (_, child) {
        final exiting = animation.status == AnimationStatus.reverse;
        return ExcludeSemantics(
          excluding: exiting,
          child: IgnorePointer(ignoring: exiting, child: child),
        );
      },
    );
  }
}

enum Destination {
  home,
  atlas,
  standings;

  String label(AppLocalizations strings) => switch (this) {
    home => strings.navHome,
    atlas => strings.navAtlas,
    standings => strings.navStandings,
  };
}

class AdaptiveCapsule extends StatelessWidget {
  const AdaptiveCapsule({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  final Destination selected;
  final ValueChanged<Destination> onSelect;

  @override
  Widget build(BuildContext context) {
    final side = MediaQuery.sizeOf(context).width < 350 ? 12.0 : 21.0;
    return SafeArea(
      top: false,
      minimum: EdgeInsets.only(left: side, right: side, bottom: 7),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 5),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: LayoutBuilder(
              builder: (context, box) => _layout(context, box.maxWidth),
            ),
          ),
        ),
      ),
    );
  }

  Widget _layout(BuildContext context, double width) {
    final p = context.palette;
    final time = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 280);
    final scale = MediaQuery.textScalerOf(context).scale(12) / 12;
    final average = width / Destination.values.length;
    final stackHeight = 24 + 16 * scale + (scale > 1.4 ? 12 : 14);
    final horizontal = average >= 106 && scale <= 1.25;
    final height = horizontal ? stackHeight - 2 : stackHeight;
    // A cold start can lay out a zero-width first frame; never invert the range.
    final inactive = (average - (horizontal ? 20 : 10)).clamp(
      average < 48 ? average : 48.0,
      average,
    );
    final active = width - inactive * (Destination.values.length - 1);

    return SizedBox(
      height: height,
      child: _Glass(
        radius: SurfaceCorner.dock.dp,
        blur: 13,
        opacity: p.isDark ? .34 : .42,
        depth: .48,
        child: Row(
          key: ValueKey(width),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final item in Destination.values)
              AnimatedContainer(
                duration: time,
                curve: Curves.easeInOutCubic,
                width: item == selected ? active : inactive,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    PositionedDirectional(
                      start: 4,
                      end: 4,
                      top: 4,
                      bottom: 4,
                      child: AnimatedOpacity(
                        duration: time,
                        curve: Curves.easeOut,
                        opacity: item == selected ? 1 : 0,
                        child: const _SelectionLens(),
                      ),
                    ),
                    LayoutBuilder(
                      builder: (_, box) => _DockTarget(
                        item: item,
                        active: item == selected,
                        width: box.maxWidth,
                        layout:
                            item == selected &&
                                horizontal &&
                                box.maxWidth >= 108
                            ? _LabelLayout.horizontal
                            : _LabelLayout.vertical,
                        time: time,
                        onTap: () {
                          if (item != selected) {
                            HapticFeedback.selectionClick();
                          }
                          onSelect(item);
                        },
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

enum _LabelLayout { vertical, horizontal }

class _DockTarget extends StatelessWidget {
  const _DockTarget({
    required this.item,
    required this.active,
    required this.width,
    required this.layout,
    required this.time,
    required this.onTap,
  });

  final Destination item;
  final bool active;
  final double width;
  final _LabelLayout layout;
  final Duration time;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final horizontal = layout == _LabelLayout.horizontal;
    final color = active ? p.accent : p.muted;
    final style = context.type.control(11, color: color, selected: active);
    final name = item.label(AppLocalizations.of(context));
    final room = width - (horizontal ? 28 : 4);
    final label =
        item == Destination.standings &&
            textColumnWidth(context, [(name, style)]) > room
        ? 'Tables'
        : name;
    final glyph = TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: color),
      duration: time,
      builder: (_, ink, _) => CustomPaint(
        size: const Size.square(20),
        painter: _DockGlyph(item, ink!),
      ),
    );
    final caption = AnimatedDefaultTextStyle(
      duration: time,
      style: style,
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
      ),
    );

    return Semantics(
      label: name,
      button: true,
      selected: active,
      inMutuallyExclusiveGroup: true,
      onTap: onTap,
      excludeSemantics: true,
      child: Tooltip(
        message: name,
        excludeFromSemantics: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            enableFeedback: false,
            splashFactory: NoSplash.splashFactory,
            highlightColor: p.tint.withValues(alpha: .25),
            focusColor: p.tint.withValues(alpha: .60),
            borderRadius: SurfaceCorner.compact.circular,
            child: Center(
              child: horizontal
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        glyph,
                        const SizedBox(width: 6),
                        Flexible(child: caption),
                      ],
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [glyph, const SizedBox(height: 2), caption],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Glass extends StatelessWidget {
  const _Glass({
    required this.radius,
    required this.blur,
    required this.opacity,
    required this.depth,
    required this.child,
  });

  final double radius;
  final double blur;
  final double opacity;
  final double depth;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final corners = BorderRadius.circular(radius);
    final highContrast = MediaQuery.highContrastOf(context);
    final alpha = highContrast ? .85 : opacity;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: corners,
        boxShadow: [
          BoxShadow(
            color: p.film.withValues(alpha: (p.isDark ? .50 : .22) * depth),
            blurRadius: 16,
            spreadRadius: -3,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: p.film.withValues(alpha: (p.isDark ? .29 : .13) * depth),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: corners,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: CustomPaint(
            foregroundPainter: _GlassRim(
              radius: radius,
              light: p.rim.withValues(alpha: p.isDark ? .45 : .89),
              dark: p.line.withValues(alpha: p.isDark ? .56 : .69),
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  stops: const [0, .56, 1],
                  colors: [
                    Color.lerp(
                      p.surface,
                      p.rim,
                      p.isDark ? .10 : .50,
                    )!.withValues(alpha: alpha),
                    p.surface.withValues(alpha: alpha),
                    p.raisedSurface.withValues(alpha: alpha + .08),
                  ],
                ),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassRim extends CustomPainter {
  const _GlassRim({
    required this.radius,
    required this.light,
    required this.dark,
  });

  final double radius;
  final Color light;
  final Color dark;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final outline = RRect.fromRectAndRadius(
      bounds.deflate(.5),
      Radius.circular(radius - .5),
    );
    canvas.drawRRect(
      outline,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0, .33, .77, 1],
          colors: [
            light,
            light.withValues(alpha: light.a * .65),
            dark,
            dark,
          ],
        ).createShader(bounds),
    );
  }

  @override
  bool shouldRepaint(_GlassRim oldDelegate) =>
      radius != oldDelegate.radius ||
      light != oldDelegate.light ||
      dark != oldDelegate.dark;
}

class _SelectionLens extends StatelessWidget {
  const _SelectionLens();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final radius = SurfaceCorner.dockSelection.dp;
    return CustomPaint(
      foregroundPainter: _GlassRim(
        radius: radius,
        light: p.rim.withValues(alpha: p.isDark ? .48 : .95),
        dark: p.accent.withValues(alpha: p.isDark ? .29 : .22),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0, .19, 1],
            colors: [
              Color.lerp(
                p.tint,
                p.rim,
                p.isDark ? .18 : .58,
              )!.withValues(alpha: .94),
              p.tint.withValues(alpha: .96),
              Color.lerp(p.tint, p.raisedSurface, .31)!.withValues(alpha: .94),
            ],
          ),
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _DockGlyph extends CustomPainter {
  const _DockGlyph(this.symbol, this.ink);

  final Destination symbol;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final stroke = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.55
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path();
    switch (symbol) {
      case Destination.home:
        path
          ..moveTo(3.5, 10.1)
          ..lineTo(11.9, 3.8)
          ..lineTo(20.5, 10.1)
          ..lineTo(20.5, 18.3)
          ..quadraticBezierTo(20.5, 19.8, 19.0, 19.8)
          ..lineTo(5, 19.8)
          ..quadraticBezierTo(3.5, 19.8, 3.5, 18.3)
          ..close()
          ..moveTo(9.1, 19.5)
          ..lineTo(9.1, 13.1)
          ..lineTo(14.9, 13.1)
          ..lineTo(14.9, 19.5);
      case Destination.atlas:
        canvas.drawCircle(const Offset(12, 12), 8.4, stroke);
        path
          ..moveTo(16.2, 7.8)
          ..lineTo(13.9, 13.9)
          ..lineTo(7.8, 16.2)
          ..lineTo(10.1, 10.1)
          ..close()
          ..moveTo(10.1, 10.1)
          ..lineTo(13.9, 13.9);
      case Destination.standings:
        path
          ..moveTo(3.4, 19.8)
          ..lineTo(3.4, 12)
          ..lineTo(8.9, 12)
          ..lineTo(8.9, 5.2)
          ..lineTo(15.1, 5.2)
          ..lineTo(15.1, 9.6)
          ..lineTo(20.6, 9.6)
          ..lineTo(20.6, 19.8)
          ..close()
          ..moveTo(8.9, 12)
          ..lineTo(8.9, 19.8)
          ..moveTo(15.1, 9.6)
          ..lineTo(15.1, 19.8);
    }
    canvas.drawPath(path, stroke);
  }

  @override
  bool shouldRepaint(_DockGlyph oldDelegate) =>
      ink != oldDelegate.ink || symbol != oldDelegate.symbol;
}

/// Behind the capsule: the page ground from 0% to 78%, as on Home.
class CapsuleVeil extends StatelessWidget {
  const CapsuleVeil({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final inset = MediaQuery.paddingOf(context).bottom;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      height: inset + 28,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                p.backdrop.withValues(alpha: 0),
                p.backdrop.withValues(alpha: .78),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
