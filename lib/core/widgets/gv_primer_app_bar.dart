import 'package:flutter/material.dart';

import '../theme/gv_app_surfaces.dart';
import '../theme/gv_primer_roles.dart';
import '../theme/gv_primer_surface.dart';
import '../theme/tokens/gv_primer_layout.dart';

/// The GridView mark in the leading slot of a root app bar.
///
/// It sits in the same 48dp slot as the detail bars' Back action, so the
/// title starts at the same x on every screen of the app.
class GvPrimerBrandMark extends StatelessWidget {
  const GvPrimerBrandMark({super.key});

  static const Size size = Size(37, 19);

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final bool dark = roles.brightness == Brightness.dark;
    return SizedBox(
      width: GvPrimerLayout.minTarget,
      child: Center(
        child: Image.asset(
          'assets/branding/gridview-mark.png',
          width: size.width,
          height: size.height,
          fit: BoxFit.contain,
          excludeFromSemantics: true,
          color: dark ? null : roles.text.primary,
        ),
      ),
    );
  }
}

/// The root app bar layout shared by Home, Calendar, Standings and Explore;
/// the detail and Settings bars share its surface, hairline, 56dp minimum
/// height, 48dp slots and title weight (`PrimerDetailAppBar`).
///
/// ```
/// [ mark ]  Title                      [ action ] [ action ]
///           2026 season
/// ```
///
/// The callers supply already-wrapped children (title, season, actions), so
/// each screen keeps its own keys and its reading order. Layout rules:
///
/// * the surface is [GvAppSurfaces.header]; a hairline closes the bar unless
///   a [bottom] selector bar (which carries its own) follows;
/// * at large text the mark gives way (narrow phones), so the title keeps the
///   width it needs and the season stays on one line;
/// * on very narrow screens at large text the actions drop under the title,
///   right-aligned, rather than squeezing it.
class GvPrimerAppBar extends StatelessWidget {
  const GvPrimerAppBar({
    super.key,
    required this.title,
    this.season,
    this.actions = const <Widget>[],
    this.caption,
    this.bottom,
  });

  final Widget title;

  /// The season line under the title, or `null` while no season is known.
  final Widget? season;

  /// The 48dp actions, in order (Refresh, Settings).
  final List<Widget> actions;

  /// A line under the bar's row (Home's freshness caption).
  final Widget? caption;

  /// The selector bar under the bar's row, with its own bottom hairline.
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final bool large = scaler.scale(24) > 30;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: GvAppSurfaces.header(roles),
        border: bottom == null
            ? Border(bottom: BorderSide(color: roles.line.subtle))
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints c) {
                final bool compact = c.maxWidth < 338 && large;
                final bool stack = c.maxWidth < 285 && large;
                // On narrow phones at large text the season takes its own
                // full-width line under the row, so it never wraps beside the
                // actions.
                final bool seasonBelow = compact && season != null;
                final Widget text = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[title, if (!seasonBelow) ?season],
                );
                final Widget actionRow = Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    for (int i = 0; i < actions.length; i++) ...<Widget>[
                      if (i > 0) const SizedBox(width: 4),
                      actions[i],
                    ],
                  ],
                );
                if (stack) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsetsDirectional.only(start: 10),
                        child: text,
                      ),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: actionRow,
                      ),
                    ],
                  );
                }
                final Widget row = Row(
                  children: <Widget>[
                    if (!compact)
                      const GvPrimerBrandMark()
                    else
                      const SizedBox(width: 10),
                    if (!compact) const SizedBox(width: 4),
                    Expanded(child: text),
                    const SizedBox(width: 8),
                    actionRow,
                  ],
                );
                if (!seasonBelow) return row;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    row,
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: 10),
                      child: season,
                    ),
                  ],
                );
              },
            ),
          ),
          ?caption,
          ?bottom,
        ],
      ),
    );
  }
}
