import 'package:flutter/widgets.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../home/presentation/widgets/home_card_style.dart'
    show homeCardRadius, homePanelDecoration;
import '../../../shared/presentation/widgets/primer_detail_states.dart';

/// Season standings and the link to the exact-season constructors' table.
class TeamChampionship extends StatelessWidget {
  const TeamChampionship({
    super.key,
    required this.stats,
    required this.standingsLabel,
    required this.onOpenStandings,
    this.provisionalLabel,
    this.fitStats = false,
  });

  final List<GvPrimerStat> stats;

  /// The strip's content-aware lines ([GvPrimerStatStrip.fitContent];
  /// Step 55C.10R, owner-approved Step 55C.10F). Off by default; Team
  /// Detail turns it on.
  final bool fitStats;

  /// `resultStatusProvisional` when the standing is provisional.
  final String? provisionalLabel;
  final String standingsLabel;
  final VoidCallback onOpenStandings;

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        GvPrimerLayout.gutter,
        12,
        GvPrimerLayout.gutter,
        0,
      ),
      child: ClipRRect(
        borderRadius: homeCardRadius,
        child: DecoratedBox(
          decoration: homePanelDecoration(roles),
          child: Column(
            key: const ValueKey<String>('team-championship'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: GvPrimerStatStrip(stats: stats, fitContent: fitStats),
              ),
              if (provisionalLabel case final String label)
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 12),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: GvPrimerStatusChip(
                      label: label,
                      kind: GvPrimerChipKind.known,
                    ),
                  ),
                ),
              GvPrimerLinkRow(
                label: standingsLabel,
                onActivate: onOpenStandings,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One row of the season spec sheet.
@immutable
class TeamSpec {
  const TeamSpec({required this.label, required this.value});

  final String label;
  final String value;
}

/// A compact grid of the available season facts, using the profile fact style.
class TeamSpecSheet extends StatelessWidget {
  const TeamSpecSheet({super.key, required this.specs});

  final List<TeamSpec> specs;

  @override
  Widget build(BuildContext context) => Padding(
    key: const ValueKey<String>('team-spec-sheet'),
    padding: const EdgeInsets.symmetric(horizontal: GvPrimerLayout.gutter),
    child: GvPrimerFactGrid(
      children: <Widget>[
        for (final TeamSpec spec in specs)
          GvPrimerFact(label: spec.label, value: spec.value),
      ],
    ),
  );
}

/// The Team Detail loading placeholder (`td.css` `.skel`, TEAM-01 item 11
/// pending): the shared detail skeleton with a 168px banner block and no
/// hairline.
class TeamDetailSkeleton extends StatelessWidget {
  const TeamDetailSkeleton({super.key});

  /// Banner block height (`.skel__banner`).
  static const double bannerHeight = 168;

  @override
  Widget build(BuildContext context) => const PrimerDetailSkeleton(
    blockHeight: bannerHeight,
    listKey: ValueKey<String>('team-detail-skeleton'),
  );
}
