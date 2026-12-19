import 'dart:ui' show FragmentProgram;

import 'package:flutter/material.dart';

import 'atmosphere.dart';
import 'radii.dart';
import 'typography.dart';

export 'large_text_fit.dart';
export 'radii.dart';
export 'typography.dart';

part 'material_palettes.dart';

const double horizonGutter = 19;

/// Applies the approved presentation only to the route being integrated.
class RedHorizon extends StatelessWidget {
  const RedHorizon({super.key, required this.child});

  final Widget child;

  static final Future<FragmentProgram?> _program = FragmentProgram.fromAsset(
    'assets/shaders/red_horizon_atmosphere.frag',
  ).then<FragmentProgram?>((program) => program, onError: (Object _) => null);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (theme.extension<MeridianPalette>() != null) return child;
    final palette = theme.brightness == Brightness.dark
        ? redHorizonDark
        : redHorizonLight;
    return FutureBuilder<FragmentProgram?>(
      future: _program,
      builder: (context, snapshot) => Theme(
        data: palette.applyTo(theme, snapshot.data),
        child: MaterialBackdrop(child: child),
      ),
    );
  }
}

class MeridianPalette extends ThemeExtension<MeridianPalette> {
  const MeridianPalette({
    required this.brightness,
    required this.canvas,
    required this.surface,
    required this.ink,
    required this.muted,
    required this.line,
    required this.accent,
    required this.tint,
    required this.sea,
    required this.atmosphere,
    required this.film,
    required this.filmAccent,
    required this.raisedSurface,
    required this.rim,
    required this.mapWater,
    required this.mapLand,
    required this.panelOpacity,
    this.backdropGround,
  });

  final Brightness brightness;
  final Color canvas, surface, ink, muted, line, accent, tint, sea;
  final Atmosphere atmosphere;
  final Color film, filmAccent, raisedSurface, rim, mapWater, mapLand;
  final Color? backdropGround;
  final double panelOpacity;

  bool get isDark => brightness == Brightness.dark;
  Color get backdrop => backdropGround ?? canvas;
  Color get glass => surface.withValues(alpha: panelOpacity);
  Color get resultHeader => Color.lerp(raisedSurface, surface, .15)!;

  ThemeData applyTo(ThemeData base, FragmentProgram? program) => base.copyWith(
    scaffoldBackgroundColor: backdrop,
    extensions: [
      ...base.extensions.values,
      this,
      AtmosphereProgram(program),
      PerformanceTypography(ink: ink, muted: muted),
    ],
  );

  @override
  MeridianPalette copyWith() => this;

  @override
  MeridianPalette lerp(covariant MeridianPalette? other, double t) =>
      t < .5 ? this : other ?? this;
}

extension MeridianContext on BuildContext {
  PerformanceTypography get type =>
      Theme.of(this).extension<PerformanceTypography>()!;

  MeridianPalette get palette => Theme.of(this).extension<MeridianPalette>()!;
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(
    this.title, {
    super.key,
    this.action,
    this.onTap,
    this.actionKey,
  });

  final String title;
  final String? action;
  final Key? actionKey;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final heading = Semantics(
      header: true,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(title, style: context.type.display(DisplayRole.section)),
        ),
      ),
    );
    final label = action;
    if (label == null) return heading;
    final button = TextButton(
      key: actionKey,
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: p.sea,
        padding: const EdgeInsets.symmetric(horizontal: 4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(label, style: context.type.control(12, color: p.sea)),
          ),
          const SizedBox(width: 4),
          const Icon(Icons.arrow_forward_rounded, size: 15),
        ],
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final stack =
            constraints.maxWidth < 360 &&
            MediaQuery.textScalerOf(context).scale(12) > 18;
        if (stack) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              heading,
              Align(alignment: AlignmentDirectional.centerEnd, child: button),
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: heading),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: constraints.maxWidth * .4),
              child: button,
            ),
          ],
        );
      },
    );
  }
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.onTap,
    this.color,
    this.corner = SurfaceCorner.panel,
  });
  final Widget child;
  final VoidCallback? onTap;
  final Color? color;
  final SurfaceCorner corner;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final corners = corner.circular;
    final raised = color != null;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: corners,
        boxShadow: [
          if (raised)
            BoxShadow(
              color: p.film.withValues(alpha: p.isDark ? .25 : .12),
              offset: const Offset(0, 4),
              blurRadius: 12,
              spreadRadius: -3,
            ),
        ],
      ),
      child: Material(
        color: color ?? p.glass,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: corners,
          side: BorderSide(color: p.line.withValues(alpha: raised ? .88 : .74)),
        ),
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                p.rim.withValues(alpha: p.isDark ? .11 : .31),
                p.rim.withValues(alpha: 0),
                p.film.withValues(alpha: p.isDark ? .09 : .025),
              ],
              stops: const [0, .66, 1],
            ),
          ),
          child: onTap == null ? child : InkWell(onTap: onTap, child: child),
        ),
      ),
    );
  }
}

class ChoiceStrip<T> extends StatelessWidget {
  const ChoiceStrip({
    super.key,
    required this.choices,
    required this.selected,
    required this.onSelect,
  });

  final List<(T, String)> choices;
  final T selected;
  final ValueChanged<T> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Panel(
      corner: SurfaceCorner.track,
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Row(
          children: [
            for (final (value, label) in choices)
              Expanded(
                child: Semantics(
                  selected: value == selected,
                  child: TextButton(
                    onPressed: () => onSelect(value),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 43),
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      shape: RoundedRectangleBorder(
                        borderRadius: SurfaceCorner.segmentSelection.circular,
                      ),
                      backgroundColor: value == selected
                          ? p.tint
                          : Colors.transparent,
                      foregroundColor: value == selected ? p.accent : p.muted,
                      textStyle: context.type.control(
                        12,
                        selected: value == selected,
                      ),
                    ),
                    child: Text(label, textAlign: TextAlign.center),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class MaterialBackdrop extends StatelessWidget {
  const MaterialBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Stack(
      fit: StackFit.expand,
      children: [
        AtmosphereSurface(
          ground: p.backdrop,
          mesh: p.atmosphere,
          program: Theme.of(context).extension<AtmosphereProgram>()?.program,
        ),
        child,
      ],
    );
  }
}
