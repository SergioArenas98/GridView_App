import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/gv_primer_app_bar.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../calendar/presentation/widgets/calendar_header.dart'
    show CalendarTitle;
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
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: GvPrimerAppBar(
        title: Semantics(
          sortKey: const OrdinalSortKey(0),
          child: CalendarTitle(l10n.exploreTitle),
        ),
        season: season == null
            ? null
            : Semantics(
                container: true,
                sortKey: const OrdinalSortKey(2),
                child: Text(
                  season!,
                  key: const ValueKey<String>('explore-season'),
                  style: GvPrimerTypography.archivo(
                    size: 13,
                    weight: 500,
                    height: 1.3,
                  ).copyWith(color: roles.text.secondary),
                ),
              ),
        actions: <Widget>[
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
        bottom: Semantics(
          sortKey: const OrdinalSortKey(3),
          child: ExploreSelectorBar(selected: selected, onSelect: onSelect),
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
