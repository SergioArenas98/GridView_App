import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../../core/theme/theme.dart';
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

const Color standingsDarkPage = Color(0xFF0B121E);
const Color _standingsDarkHeader = Color(0xFF101926);

/// The pinned Standings header (`standings/`, light-foundations
/// `st-index-*`): the title row (adaptive title, Refresh, Settings) and the
/// season row (ST01), then the championship selector bar (ST02) with a
/// hairline below. The screen pins it above the selected table when there is
/// room for the table to scroll, and the caption and notices travel with the
/// standings rows.
class StandingsHeader extends StatelessWidget {
  const StandingsHeader({
    super.key,
    required this.selected,
    required this.onSelect,
    required this.onRefresh,
    required this.onOpenSettings,
    this.season,
  });

  final StandingsChampionship selected;
  final ValueChanged<StandingsChampionship> onSelect;
  final VoidCallback onRefresh;
  final VoidCallback onOpenSettings;

  /// "2026 season", or `null` while no season is known.
  final String? season;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final bool dark = roles.brightness == Brightness.dark;
    final String? seasonLabel = season;
    final Widget? seasonText = seasonLabel == null
        ? null
        : Semantics(
            container: true,
            sortKey: const OrdinalSortKey(3),
            child: Text(
              seasonLabel,
              key: const ValueKey<String>('standings-season'),
              style: GvPrimerTypography.archivo(
                size: 13,
                weight: 500,
                height: 1.3,
              ).copyWith(color: roles.text.secondary),
            ),
          );
    final Widget title = Semantics(
      sortKey: const OrdinalSortKey(0),
      child: CalendarTitle(l10n.standingsTitle),
    );
    // Reading order follows the prototype's markup (title, Refresh, Settings,
    // season, selector), not geometry: the 48dp buttons start above the
    // title's text box, so a geometric sort would read Refresh first.
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: ColoredBox(
        color: dark ? _standingsDarkHeader : roles.surface.page,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                GvPrimerLayout.gutter,
                9,
                GvPrimerLayout.gutter - 4,
                4,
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
                      children: <Widget>[title, ?seasonText],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Semantics(
                    sortKey: const OrdinalSortKey(1),
                    child: HomeIconButton(
                      key: const ValueKey<String>('standings-refresh'),
                      icon: Icons.refresh,
                      label: l10n.standingsRefreshAction,
                      onPressed: onRefresh,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Semantics(
                    sortKey: const OrdinalSortKey(2),
                    child: HomeIconButton(
                      key: const ValueKey<String>('standings-settings'),
                      icon: Icons.settings_outlined,
                      label: l10n.settingsOpen,
                      onPressed: onOpenSettings,
                    ),
                  ),
                ],
              ),
            ),
            Semantics(
              sortKey: const OrdinalSortKey(4),
              child: StandingsSelectorBar(
                selected: selected,
                onSelect: onSelect,
              ),
            ),
          ],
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
    final bool dark = roles.brightness == Brightness.dark;
    return DecoratedBox(
      key: const ValueKey<String>('standings-selector-bar'),
      decoration: BoxDecoration(
        color: dark ? _standingsDarkHeader : roles.surface.page,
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
            onChanged: (int index) =>
                onSelect(StandingsChampionship.values[index]),
          ),
        ),
      ),
    );
  }
}
