import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../calendar/presentation/widgets/calendar_header.dart'
    show CalendarTitle;
import '../../../home/presentation/widgets/home_card_style.dart'
    show homeDarkHeader;
import '../../../home/presentation/widgets/home_header.dart'
    show HomeIconButton;
import '../../application/explore_state.dart';

/// The Explore title, season, settings action and category selector.
class ExploreHeader extends StatelessWidget {
  const ExploreHeader({
    super.key,
    required this.selected,
    required this.onSelect,
    required this.onOpenSettings,
    this.season,
  });

  final ExploreCategory selected;
  final ValueChanged<ExploreCategory> onSelect;
  final VoidCallback onOpenSettings;
  final String? season;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GvPrimerRoles roles = context.gvPrimer;
    final bool dark = roles.brightness == Brightness.dark;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: ColoredBox(
        color: dark ? homeDarkHeader : roles.surface.page,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                GvPrimerLayout.gutter,
                6,
                GvPrimerLayout.gutter - 4,
                3,
              ),
              child: Row(
                children: <Widget>[
                  Image.asset(
                    'assets/branding/gridview-mark.png',
                    width: 37,
                    height: 19,
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                    color: dark ? null : roles.text.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Semantics(
                          sortKey: const OrdinalSortKey(0),
                          child: CalendarTitle(l10n.exploreTitle),
                        ),
                        if (season case final String label)
                          Semantics(
                            container: true,
                            sortKey: const OrdinalSortKey(2),
                            child: Text(
                              label,
                              key: const ValueKey<String>('explore-season'),
                              style: GvPrimerTypography.archivo(
                                size: 13,
                                weight: 500,
                                height: 1.3,
                              ).copyWith(color: roles.text.secondary),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Semantics(
                    sortKey: const OrdinalSortKey(1),
                    child: HomeIconButton(
                      key: const ValueKey<String>('explore-settings'),
                      icon: Icons.settings_outlined,
                      label: l10n.settingsOpen,
                      onPressed: onOpenSettings,
                    ),
                  ),
                ],
              ),
            ),
            Semantics(
              sortKey: const OrdinalSortKey(3),
              child: ExploreSelectorBar(selected: selected, onSelect: onSelect),
            ),
          ],
        ),
      ),
    );
  }
}

/// Explore's three localized destinations use the Standings selector palette.
class ExploreSelectorBar extends StatelessWidget {
  const ExploreSelectorBar({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  final ExploreCategory selected;
  final ValueChanged<ExploreCategory> onSelect;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GvPrimerRoles roles = context.gvPrimer;
    final bool dark = roles.brightness == Brightness.dark;
    return DecoratedBox(
      key: const ValueKey<String>('explore-selector-bar'),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: roles.line.subtle)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          GvPrimerLayout.gutter,
          7,
          GvPrimerLayout.gutter,
          8,
        ),
        child: Semantics(
          label: l10n.exploreCategorySelector,
          container: true,
          child: GvPrimerSegmentedControl(
            optionPadding: 10,
            compact: true,
            palette: dark
                ? (
                    container: const Color(0xFF121D2C),
                    selected: const Color(0xFF294A64),
                    edge: const Color(0xFF82AFD2),
                  )
                : (
                    container: roles.surface.band,
                    selected: const Color(0xFF365A78),
                    edge: const Color(0xFF8EB9DA),
                  ),
            segments: <String>[
              l10n.exploreDrivers,
              l10n.exploreTeams,
              l10n.exploreCircuits,
            ],
            selectedIndex: selected.index,
            onChanged: (int index) => onSelect(ExploreCategory.values[index]),
          ),
        ),
      ),
    );
  }
}
