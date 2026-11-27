import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import 'home_primer_parts.dart';

const Color homeDarkPage = Color(0xFF0B121E);
const Color homeDarkHeader = Color(0xFF101926);
const Color _darkPanel = Color(0xFF141F2E);
const BorderRadius homeCardRadius = BorderRadius.all(Radius.circular(14));

Color homePanelColor(GvPrimerRoles roles) => roles.brightness == Brightness.dark
    ? _darkPanel
    : roles.surface.card ?? roles.surface.band;

BoxDecoration homePanelDecoration(GvPrimerRoles roles) => BoxDecoration(
  color: homePanelColor(roles),
  border: Border.all(color: roles.line.subtle),
  borderRadius: homeCardRadius,
);

/// The visible row of a whole-card link. The anchor owns focus and semantics.
class HomeCardAction extends StatelessWidget {
  const HomeCardAction(this.label, {super.key, this.semanticLabel});

  final String label;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = context.gvPrimer;
    return HomeStretchedLinkAnchor(
      semanticLabel: semanticLabel ?? label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: GvPrimerLayout.minTarget),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Flexible(
              child: Text(
                label,
                style: homeTextStyle(
                  size: 13,
                  weight: 740,
                  height: 1.25,
                  color: homeLinkColor(roles),
                ),
              ),
            ),
            const SizedBox(width: 7),
            const HomeChevron(),
          ],
        ),
      ),
    );
  }
}

class HomeChevron extends StatelessWidget {
  const HomeChevron({super.key});

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = context.gvPrimer;
    final bool dark = roles.brightness == Brightness.dark;
    final Color ink = homeLinkColor(roles);
    return Container(
      width: 25,
      height: 25,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF21344A) : const Color(0xFFE9F1F8),
        border: Border.all(color: ink.withValues(alpha: 0.32)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Transform.flip(
        flipX: Directionality.of(context) == TextDirection.rtl,
        child: GvPrimerIcon(GvPrimerGlyph.chevronRight, size: 14, color: ink),
      ),
    );
  }
}
