import 'package:flutter/widgets.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../home/presentation/widgets/home_card_style.dart'
    show homeCardRadius, homePanelDecoration;

/// One inline championship statistic (`.ch__more`): "Wins 7".
@immutable
class DriverInlineStat {
  const DriverInlineStat({required this.label, required this.value});

  final String label;
  final String value;
}

/// Season standings, optional statistics and the exact-season table link.
class DriverChampionship extends StatelessWidget {
  const DriverChampionship({
    super.key,
    required this.stats,
    required this.more,
    required this.standingsLabel,
    required this.onOpenStandings,
    this.provisionalLabel,
  });

  /// Position (lead figure or word) and points.
  final List<GvPrimerStat> stats;
  final List<DriverInlineStat> more;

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
            key: const ValueKey<String>('driver-championship'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: GvPrimerStatStrip(
                  stats: stats,
                  style: GvPrimerStatStripStyle.driver,
                  fitContent: true,
                  // Positions 1-22 keep the seam and points in one place.
                  leadFigureSample: '88',
                ),
              ),
              if (more.isNotEmpty) _InlineStats(stats: more),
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

/// `.ch__more`: a hairline, 12px, then label/value pairs on a shared
/// baseline, 28px apart (6px between wrapped lines). Label 14px weight 600
/// secondary; value `min(1.25rem, 28px)` weight 800 `wdth` 112, tabular.
class _InlineStats extends StatelessWidget {
  const _InlineStats({required this.stats});

  final List<DriverInlineStat> stats;

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final double valueSize = GvPrimerTypography.cappedSize(scaler, 20, 28);
    // One paragraph per pair, rendered unscaled with the label pre-scaled,
    // so label and value share a baseline and a long pair wraps instead of
    // overflowing (the CSS pair cannot wrap; at 320 @200% a long Spanish
    // label fills the line).
    final TextStyle labelStyle = GvPrimerTypography.archivo(
      size: scaler.scale(14),
      weight: 600,
      height: 1.45,
    ).copyWith(color: roles.text.secondary);
    final TextStyle valueStyle = GvPrimerTypography.archivo(
      size: valueSize,
      weight: 800,
      width: 112,
      height: 1.1,
      tabularFigures: true,
    ).copyWith(color: roles.text.primary);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: GvPrimerLayout.gutter),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: roles.line.subtle)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Wrap(
            spacing: 28,
            runSpacing: 6,
            children: <Widget>[
              for (final DriverInlineStat stat in stats)
                Text.rich(
                  TextSpan(
                    children: <InlineSpan>[
                      TextSpan(text: stat.label, style: labelStyle),
                      const WidgetSpan(child: SizedBox(width: 8)),
                      TextSpan(text: stat.value, style: valueStyle),
                    ],
                  ),
                  textScaler: TextScaler.noScaling,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
