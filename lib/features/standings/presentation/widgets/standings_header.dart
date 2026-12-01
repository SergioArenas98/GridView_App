import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/gv_primer_app_bar.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../l10n/app_localizations.dart';
// The shared app-bar parts already migrated with Home and Calendar: the 48dp
// action and the S-2 adaptive title. Reused as they are (neither screen is
// modified); promoting them to one shared app bar is the open shell-step item.
import '../../../calendar/presentation/widgets/calendar_header.dart'
    show CalendarTitle;
import '../../../home/presentation/widgets/home_header.dart'
    show HomeIconButton;
import '../../application/standings_state.dart';

const Color standingsDarkPage = gvDarkPage;

/// The pinned Standings header (`standings/`, light-foundations
/// `st-index-*`): the title row (adaptive title, Settings) and the
/// season row (ST01), then the championship selector bar (ST02) with a
/// hairline below. The screen pins it above the selected table when there is
/// room for the table to scroll, and the caption and notices travel with the
/// standings rows.
class StandingsHeader extends StatelessWidget {
  const StandingsHeader({
    super.key,
    required this.selected,
    required this.onSelect,
    required this.onOpenSettings,
    this.season,
  });

  final StandingsChampionship selected;
  final ValueChanged<StandingsChampionship> onSelect;
  final VoidCallback onOpenSettings;

  /// "2026 season", or `null` while no season is known.
  final String? season;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final String? seasonLabel = season;
    // Reading order follows the prototype's markup (title, Settings, season,
    // selector), not geometry: the 48dp button starts above the title's text
    // box.
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: GvPrimerAppBar(
        title: Semantics(
          sortKey: const OrdinalSortKey(0),
          child: CalendarTitle(l10n.standingsTitle),
        ),
        season: seasonLabel == null
            ? null
            : Semantics(
                container: true,
                sortKey: const OrdinalSortKey(2),
                child: Text(
                  seasonLabel,
                  key: const ValueKey<String>('standings-season'),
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
              key: const ValueKey<String>('standings-settings'),
              icon: Icons.settings_outlined,
              label: l10n.settingsOpen,
              onPressed: onOpenSettings,
            ),
          ),
        ],
        bottom: Semantics(
          sortKey: const OrdinalSortKey(3),
          child: StandingsSelectorBar(selected: selected, onSelect: onSelect),
        ),
      ),
    );
  }
}

/// The selector bar (`.pinbar`): the Drivers / Constructors segmented control
/// on the Standings surface with a full-width hairline under the pinned header. The group is labelled
/// "Championship" (ST02) and each option is a selected-aware button.
class StandingsSelectorBar extends StatelessWidget {
  const StandingsSelectorBar({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  final StandingsChampionship selected;
  final ValueChanged<StandingsChampionship> onSelect;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    return DecoratedBox(
      key: const ValueKey<String>('standings-selector-bar'),
      decoration: BoxDecoration(
        color: GvAppSurfaces.header(roles),
        border: Border(bottom: BorderSide(color: roles.line.subtle)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          GvPrimerLayout.gutter,
          7,
          GvPrimerLayout.gutter,
          10,
        ),
        child: Semantics(
          label: l10n.standingsChampionshipSelector,
          container: true,
          child: GvPrimerSegmentedControl(
            segments: <String>[
              l10n.standingsDrivers,
              l10n.standingsConstructors,
            ],
            selectedIndex: selected.index,
            onChanged: (int index) =>
                onSelect(StandingsChampionship.values[index]),
          ),
        ),
      ),
    );
  }
}
