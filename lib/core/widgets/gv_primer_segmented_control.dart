import 'package:flutter/material.dart';

import '../theme/gv_primer_components.dart';
import '../theme/gv_primer_surface.dart';
import '../theme/tokens/gv_primer_typography.dart';
import 'gv_primer_fit.dart';
import 'gv_primer_focus.dart';
import 'gv_primer_livery_cut.dart';

/// The Primer V2 segmented selector (Standings championship, Explore
/// category; `selector.css`, DK-2, DK-3, LT-4).
///
/// - Default selection: a flat Red Oxide slab cut at 12°, with a Chalk label
///   at weight 800. An optional palette provides a recessed rail and a
///   shaded selection. Unselected labels use
///   `text.secondary` at 600 on the band container.
/// - Semantics: each option is a button with the `selected` flag, as the
///   legacy control.
/// - Keyboard: every option is a Tab / D-pad stop; Enter and Space select.
/// - Focus: a ring 3px inside the option. Selected: Chalk on the slab.
///   Unselected: Chalk (Dark) or Graphite over a 5px band backing (Light),
///   painted above the neighbouring slab's tip.
/// - Fit: regular → condensed (`wdth` 72) → stacked (one column, wrapping).
///
/// Slabs are drawn in a layer under every option, so a focus ring or backing
/// is never covered by a neighbour's slab; the slab layer mirrors the option
/// layout exactly and carries no semantics or hit testing.
class GvPrimerSegmentedControl extends StatelessWidget {
  const GvPrimerSegmentedControl({
    super.key,
    required this.segments,
    required this.selectedIndex,
    required this.onChanged,
    this.optionPadding = 12,
    this.compact = false,
    this.palette,
  }) : assert(segments.length >= 2);

  final List<String> segments;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  /// Tightens the frame while keeping the 48dp option targets.
  final bool compact;

  /// A scoped palette for the recessed rail and shaded selection.
  final ({Color container, Color selected, Color edge})? palette;

  /// Horizontal padding inside each option: 12 (Standings) or 10 (Explore);
  /// the prototypes differ and whether that is intended is not recorded.
  final double optionPadding;

  static const double _containerPadding = 3;
  static const double _border = 1;
  static const double _radius = 12;
  static const double _fontSize = 15;

  /// The slab extends 4px past each side of its option (`inset: 0 -4px`).
  static const double slabOverhang = 4;

  @override
  Widget build(BuildContext context) {
    final GvPrimerSurfaceData surface = GvPrimerSurface.of(context);
    final GvPrimerSelectorRoles sel = surface.roles.selector;
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final bool dark = surface.roles.brightness == Brightness.dark;
    final colors = palette;
    final double inset = compact ? 1 : _containerPadding;
    final double radius = compact ? 10 : _radius;
    final Widget slab = colors == null
        ? DecoratedBox(
            decoration: ShapeDecoration(
              color: sel.selectedSlab,
              shape: GvLiveryCut(radius: compact ? 4 : 6),
            ),
          )
        : _InsetSelection(fill: colors.selected, edge: colors.edge);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double inner = constraints.maxWidth - 2 * (_border + inset);
        final GvPrimerFit fit = gvPrimerChooseFit(
          labels: segments,
          fontSize: _fontSize,
          maxLabelWidth: inner / segments.length - 2 * optionPadding,
          textScaler: scaler,
        );
        Widget layer({required bool slabs}) => _SegmentLayer(
          segments: segments,
          selectedIndex: selectedIndex,
          fit: fit,
          optionPadding: optionPadding,
          slabs: slabs,
          roles: sel,
          slab: slab,
          slabInset: compact ? 5 : -slabOverhang,
          onChanged: onChanged,
        );
        return Container(
          decoration: BoxDecoration(
            color: sel.container,
            gradient: colors == null
                ? null
                : LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[
                      Color.lerp(
                        colors.container,
                        Colors.black,
                        dark ? 0.24 : 0.06,
                      )!,
                      colors.container,
                    ],
                  ),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: surface.roles.line.subtle),
          ),
          child: ClipRRect(
            // `overflow: hidden` clips the slab overhang at the padding box.
            borderRadius: BorderRadius.circular(radius - _border),
            child: Padding(
              padding: EdgeInsets.all(inset),
              child: Stack(
                children: <Widget>[
                  ExcludeSemantics(
                    child: IgnorePointer(child: layer(slabs: true)),
                  ),
                  layer(slabs: false),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _InsetSelection extends StatelessWidget {
  const _InsetSelection({required this.fill, required this.edge});

  final Color fill;
  final Color edge;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: edge.withValues(alpha: 0.57),
          shape: const GvLiveryCut(radius: 7),
          shadows: const <BoxShadow>[
            BoxShadow(
              color: Color(0x30101828),
              blurRadius: 5,
              offset: Offset(0, 1),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(0.8),
          child: DecoratedBox(
            decoration: ShapeDecoration(
              shape: const GvLiveryCut(radius: 6),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  Color.lerp(fill, edge, 0.19)!,
                  Color.lerp(fill, Colors.black, 0.26)!,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SegmentLayer extends StatelessWidget {
  const _SegmentLayer({
    required this.segments,
    required this.selectedIndex,
    required this.fit,
    required this.optionPadding,
    required this.slabs,
    required this.roles,
    required this.slab,
    required this.slabInset,
    required this.onChanged,
  });

  final List<String> segments;
  final int selectedIndex;
  final GvPrimerFit fit;
  final double optionPadding;
  final bool slabs;
  final GvPrimerSelectorRoles roles;
  final Widget slab;
  final double slabInset;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final List<Widget> cells = <Widget>[
      for (int i = 0; i < segments.length; i++)
        _Segment(
          label: segments[i],
          selected: i == selectedIndex,
          fit: fit,
          optionPadding: optionPadding,
          slabOnly: slabs,
          roles: roles,
          slab: slab,
          slabInset: slabInset,
          onTap: () => onChanged(i),
        ),
    ];
    if (fit == GvPrimerFit.stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: cells,
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[for (final Widget c in cells) Expanded(child: c)],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.fit,
    required this.optionPadding,
    required this.slabOnly,
    required this.roles,
    required this.slab,
    required this.slabInset,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final GvPrimerFit fit;
  final double optionPadding;
  final bool slabOnly;
  final GvPrimerSelectorRoles roles;
  final Widget slab;
  final double slabInset;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool stacked = fit == GvPrimerFit.stacked;
    final Widget text = Text(
      label,
      textAlign: TextAlign.center,
      maxLines: stacked ? null : 1,
      softWrap: stacked,
      style:
          GvPrimerTypography.archivo(
            size: GvPrimerSegmentedControl._fontSize,
            weight: selected ? 800 : 600,
            width: gvPrimerFitWidth(fit),
            height: 1.2,
          ).copyWith(
            color: slabOnly
                ? const Color(0x00000000)
                : (selected ? roles.selectedLabel : roles.unselectedLabel),
          ),
    );
    final Widget cell = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: optionPadding, vertical: 8),
        child: Center(child: text),
      ),
    );

    if (slabOnly) {
      return Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          if (selected)
            Positioned(
              left: slabInset,
              right: slabInset,
              top: 0,
              bottom: 0,
              child: slab,
            ),
          cell,
        ],
      );
    }
    return GvPrimerFocusTarget(
      selected: selected,
      onActivate: onTap,
      geometry: GvPrimerFocusGeometry.selector,
      ringColor: selected ? roles.selectedFocus : roles.unselectedFocus,
      backingSurface: selected ? null : roles.container,
      child: cell,
    );
  }
}
