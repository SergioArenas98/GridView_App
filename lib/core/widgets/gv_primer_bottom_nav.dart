import 'package:flutter/material.dart';

import '../theme/gv_primer_roles.dart';
import '../theme/gv_primer_surface.dart';
import '../theme/tokens/gv_motion.dart';
import '../theme/tokens/gv_primer_typography.dart';
import 'gv_nav_palette.dart';
import 'gv_primer_fit.dart';
import 'gv_primer_focus.dart';
import 'gv_primer_icons.dart';
import 'gv_primer_livery_cut.dart';

/// A destination in [GvPrimerBottomNav]: a label and either a Material icon or
/// a Primer stroke glyph (Standings uses [GvPrimerGlyph.standings]).
@immutable
class GvPrimerNavItem {
  const GvPrimerNavItem({required this.label, this.icon, this.glyph})
    : assert((icon == null) != (glyph == null));

  final String label;
  final IconData? icon;
  final GvPrimerGlyph? glyph;
}

/// The bottom navigation: the matte motorsport plate.
///
/// A restrained bar on the shared header surface. The current destination
/// sits on a flat steel plate with the 12° livery cut; the plate **slides**
/// to the destination the user picks (200ms, a strong ease-out, interruptible,
/// and instant when the platform asks for no animation).
///
/// One adaptive ladder, never a 2 × 2 stack:
///
/// 1. **labels**: an icon and its label under every destination (regular,
///    then condensed width) while every label fits its quarter of the bar;
/// 2. **caption**: otherwise one row of icons with the selected destination
///    named beneath it in full at the ambient text scale (condensing, then
///    wrapping to two lines). The bar stays a single row of four 48dp targets
///    however large the text, and the text is never capped or clipped.
///
/// Semantics: one button per destination carrying its name and the selected
/// flag, whichever form is showing; Tab / D-pad stops; Enter and Space
/// activate; a long press shows the name. The visible caption is
/// decoration for the name the tab already carries.
///
/// Focus: the page-family ring 2px inside the tab
/// ([GvPrimerFocusGeometry.navTab]), so the whole ring stays on screen.
///
/// Used as `Scaffold.bottomNavigationBar`: content sits above the bar and the
/// system bottom inset is added to it.
class GvPrimerBottomNav extends StatelessWidget {
  const GvPrimerBottomNav({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
    @visibleForTesting this.focusGeometry = GvPrimerFocusGeometry.navTab,
  }) : assert(items.length == 4);

  final List<GvPrimerNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  /// The tab focus-ring geometry. Always [GvPrimerFocusGeometry.navTab] in
  /// the app; overridable only so tests can measure other rings against it.
  final GvPrimerFocusGeometry focusGeometry;

  static const double _fontSize = 13;
  static const double _sidePadding = 4;
  static const double _tabSidePadding = 2;

  /// The tab's touch height.
  static const double tabHeight = 48;

  /// The selection plate (and the well that holds each icon).
  static const Size plateSize = Size(60, 32);

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final GvNavPalette palette = GvNavPalette.of(roles);
    final EdgeInsets insets = MediaQuery.paddingOf(context);
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final Duration motion = GvMotion.of(context, GvMotion.medium);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double content =
            constraints.maxWidth -
            2 * _sidePadding -
            insets.left -
            insets.right;
        final GvPrimerFit fit = gvPrimerChooseFit(
          labels: <String>[for (final GvPrimerNavItem i in items) i.label],
          fontSize: _fontSize,
          maxLabelWidth: content / items.length - 2 * _tabSidePadding,
          textScaler: scaler,
        );
        final bool caption = fit == GvPrimerFit.stacked;
        final double tabWidth = content / items.length;
        // The icon's well sits at a fixed height in the tab (top-aligned with
        // labels, centred without), so the plate can slide on one line.
        final double plateTop = caption ? 8 : 4;
        return DecoratedBox(
          decoration: BoxDecoration(
            color: palette.surface,
            border: Border(top: BorderSide(color: roles.line.subtle)),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              _sidePadding + insets.left,
              caption ? 4 : 6,
              _sidePadding + insets.right,
              insets.bottom + (caption ? 6 : 0),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Stack(
                  children: <Widget>[
                    AnimatedPositionedDirectional(
                      duration: motion,
                      curve: GvMotion.out,
                      start:
                          selectedIndex * tabWidth +
                          (tabWidth - plateSize.width) / 2,
                      top: plateTop,
                      width: plateSize.width,
                      height: plateSize.height,
                      child: DecoratedBox(
                        key: const ValueKey<String>('nav-plate'),
                        decoration: ShapeDecoration(
                          color: palette.plate,
                          shape: const GvLiveryCut(radius: 4),
                        ),
                      ),
                    ),
                    Row(
                      children: <Widget>[
                        for (int i = 0; i < items.length; i++)
                          Expanded(
                            child: _Tab(
                              item: items[i],
                              selected: i == selectedIndex,
                              palette: palette,
                              roles: roles,
                              fit: fit,
                              showLabel: !caption,
                              motion: motion,
                              focusGeometry: focusGeometry,
                              onTap: () => onSelect(i),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                if (caption)
                  _Caption(
                    text: items[selectedIndex].label,
                    width: content,
                    color: palette.ink,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.item,
    required this.selected,
    required this.palette,
    required this.roles,
    required this.fit,
    required this.showLabel,
    required this.motion,
    required this.focusGeometry,
    required this.onTap,
  });

  final GvPrimerNavItem item;
  final bool selected;
  final GvNavPalette palette;
  final GvPrimerRoles roles;
  final GvPrimerFit fit;
  final bool showLabel;
  final Duration motion;
  final GvPrimerFocusGeometry focusGeometry;
  final VoidCallback onTap;

  Widget _icon(Color color) {
    final GvPrimerGlyph? glyph = item.glyph;
    return glyph != null
        ? GvPrimerIcon(glyph, size: 24, color: color)
        : Icon(item.icon, size: 24, color: color);
  }

  @override
  Widget build(BuildContext context) {
    final Color iconColor = selected ? palette.onPlate : palette.idle;
    final Widget well = SizedBox.fromSize(
      size: GvPrimerBottomNav.plateSize,
      // The icon changes colour with the plate arriving under it, so the
      // light-on-light moment of a half-finished slide never shows.
      child: Center(
        child: TweenAnimationBuilder<Color?>(
          tween: ColorTween(end: iconColor),
          duration: motion,
          curve: GvMotion.out,
          builder: (BuildContext context, Color? color, Widget? _) =>
              _icon(color ?? iconColor),
        ),
      ),
    );
    return Tooltip(
      message: item.label,
      excludeFromSemantics: true,
      child: GvPrimerFocusTarget(
        selected: selected,
        onActivate: onTap,
        semanticLabel: item.label,
        ringColor: roles.nav.focus,
        geometry: focusGeometry,
        child: ExcludeSemantics(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: GvPrimerBottomNav.tabHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: GvPrimerBottomNav._tabSidePadding,
                vertical: 4,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  well,
                  if (showLabel) ...<Widget>[
                    const SizedBox(height: 4),
                    // Only the colour eases: the weight switches at once, so
                    // no text is laid out again on every frame of the slide.
                    TweenAnimationBuilder<Color?>(
                      tween: ColorTween(
                        end: selected ? palette.ink : palette.idle,
                      ),
                      duration: motion,
                      curve: GvMotion.out,
                      builder:
                          (BuildContext context, Color? color, Widget? _) =>
                              Text(
                                item.label,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                softWrap: false,
                                style: GvPrimerTypography.archivo(
                                  size: GvPrimerBottomNav._fontSize,
                                  weight: selected ? 800 : 600,
                                  width: gvPrimerFitWidth(fit),
                                  height: 1.15,
                                ).copyWith(color: color),
                              ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The selected destination's name under an icon-only row: full width,
/// regular then condensed, then wrapped to two lines. Never an ellipsis.
class _Caption extends StatelessWidget {
  const _Caption({
    required this.text,
    required this.width,
    required this.color,
  });

  final String text;
  final double width;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final TextDirection direction = Directionality.of(context);
    TextStyle style(double wdth) => GvPrimerTypography.archivo(
      size: GvPrimerBottomNav._fontSize,
      weight: 800,
      width: wdth,
      height: 1.15,
    ).copyWith(color: color);
    double measure(TextStyle s) {
      final TextPainter painter = TextPainter(
        text: TextSpan(text: text, style: s),
        textDirection: direction,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final double w = painter.width;
      painter.dispose();
      return w;
    }

    final TextStyle chosen = measure(style(100)) <= width
        ? style(100)
        : style(72);
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(top: 2),
        // A change of destination changes the caption: a short crossfade,
        // never a movement, and the box keeps its height.
        child: AnimatedSwitcher(
          duration: GvMotion.of(context, GvMotion.fast),
          switchInCurve: GvMotion.out,
          layoutBuilder: (Widget? current, List<Widget> previous) => Stack(
            alignment: Alignment.topCenter,
            children: <Widget>[...previous, ?current],
          ),
          child: KeyedSubtree(
            key: ValueKey<String>(text),
            child: Text(
              text,
              key: const ValueKey<String>('nav-caption'),
              textAlign: TextAlign.center,
              maxLines: 2,
              style: chosen,
            ),
          ),
        ),
      ),
    );
  }
}
