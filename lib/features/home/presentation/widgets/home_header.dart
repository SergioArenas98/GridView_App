import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../l10n/app_localizations.dart';
import 'home_card_style.dart';
import 'home_primer_parts.dart';

/// The Home app bar (`shared/components/app-bar.css`, primary variant): the
/// GridView wordmark as the page `h1`, the season beside it, the 48dp Refresh
/// and Settings actions, and the freshness caption on its own row.
///
/// It scrolls with the content (`HEADER-AND-HEADING-DECISIONS.md`: "Home
/// scrolls"). Every value is supplied by the screen: the season only once it is
/// known, the caption only when the screen has something truthful to say.
class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.onRefresh,
    required this.onOpenSettings,
    this.season,
    this.caption,
  });

  final VoidCallback onRefresh;
  final VoidCallback onOpenSettings;

  /// The season label ("2026 season"), or `null` while no season is known.
  final String? season;

  /// "Last successful check: 4:22", "Refreshing…", or `null` for none.
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final bool dark = roles.brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? homeDarkHeader : roles.surface.page,
        border: Border(bottom: BorderSide(color: roles.line.subtle)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(GvPrimerLayout.gutter, 6, 12, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            LayoutBuilder(
              builder: (context, constraints) {
                final bool large =
                    MediaQuery.textScalerOf(context).scale(24) > 30;
                final bool compact = constraints.maxWidth < 338 && large;
                final bool stack = constraints.maxWidth < 285 && large;
                final Widget title = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Semantics(
                      header: true,
                      child: HomeDisplayText(
                        l10n.appTitle,
                        size: 24,
                        cap: 34,
                        weight: 800,
                        width: 118,
                        height: 1.1,
                        tracking: -0.02,
                        color: roles.text.primary,
                      ),
                    ),
                    if (season case final String label)
                      HomeReadable(
                        child: Text(
                          label,
                          style: homeTextStyle(
                            size: 13,
                            weight: 500,
                            height: 1.3,
                            color: roles.text.secondary,
                          ),
                        ),
                      ),
                  ],
                );
                final Widget actions = Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    HomeIconButton(
                      key: const ValueKey<String>('home-refresh'),
                      icon: Icons.refresh,
                      label: l10n.homeRefreshAction,
                      onPressed: onRefresh,
                    ),
                    const SizedBox(width: 4),
                    HomeIconButton(
                      icon: Icons.settings_outlined,
                      label: l10n.settingsOpen,
                      onPressed: onOpenSettings,
                    ),
                  ],
                );
                if (stack) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      title,
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: actions,
                      ),
                    ],
                  );
                }
                return Row(
                  children: <Widget>[
                    if (!compact) ...<Widget>[
                      Image.asset(
                        'assets/branding/gridview-mark.png',
                        width: 37,
                        height: 19,
                        fit: BoxFit.contain,
                        excludeFromSemantics: true,
                        color: dark ? null : roles.text.primary,
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(child: title),
                    const SizedBox(width: 8),
                    actions,
                  ],
                );
              },
            ),
            if (caption case final String text)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: HomeReadable(
                  child: Text(
                    text,
                    key: const ValueKey<String>('home-freshness'),
                    style: homeTextStyle(
                      size: 13,
                      height: 1.35,
                      color: roles.text.secondary,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The 48dp round app-bar action (`.icon-btn`): a 24dp icon in the primary
/// text colour, `state.hover` from hovering pointers, `state.pressed.control`
/// while pressed (XT-5), the standard 3px outer focus ring, one button node
/// named by [label] and the same tooltip the legacy action had.
class HomeIconButton extends StatelessWidget {
  const HomeIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    const BorderRadius round = BorderRadius.all(Radius.circular(24));
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: GvPrimerFocusTarget(
        onActivate: onPressed,
        semanticLabel: label,
        hoverColor: roles.surface.band,
        pressedColor: roles.state.pressedControl,
        fillRadius: round,
        child: SizedBox.square(
          dimension: GvPrimerLayout.minTarget,
          child: Center(child: Icon(icon, size: 24, color: roles.text.primary)),
        ),
      ),
    );
  }
}
