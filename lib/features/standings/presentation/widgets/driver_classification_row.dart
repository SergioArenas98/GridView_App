import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../shared/presentation/visual_expression.dart';
import '../../../shared/presentation/widgets/portrait_tile.dart';
import '../standings_row_view.dart';

/// One driver in the functional classification below the leader.
///
/// Rows form one neutral panel: [first] rounds its top corners and carries the
/// discreet column headings, [last] rounds the bottom, and every other row
/// starts with a hairline. The whole row is one link with the row's own
/// reading order; the headings and the team tick are hidden from semantics.
class DriverClassificationRow extends StatelessWidget {
  const DriverClassificationRow({
    super.key,
    required this.row,
    required this.team,
    required this.pointsUnit,
    required this.onOpen,
    required this.first,
    required this.last,
    this.portrait,
  });

  final StandingsRowView row;
  final String? team;
  final String pointsUnit;
  final VoidCallback onOpen;
  final bool first;
  final bool last;
  final GvPortraitResolver? portrait;

  static const double _radius = GvPrimerLayout.radiusMd;

  /// Shared column geometry, so headings and figures align on every row.
  static const double rankColumn = 36;
  static const double pointsColumn = 60;
  static const double _tileWidth = 42;
  static const double _tileHeight = 46;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (BuildContext context, BoxConstraints box) =>
        _build(context, box.maxWidth),
  );

  /// How much the row keeps as the room per unit of text scale shrinks.
  ///
  /// The decision is the row's width divided by the text scale (the room the
  /// name really has), so a 320dp screen at 130% and a 390dp one at 170% meet
  /// the same composition, and every row of a table agrees.
  ///
  /// * [DriverRowTier.full]: the points beside the name, the portrait tile.
  /// * [DriverRowTier.stacked]: the points move under the name; the portrait stays.
  /// * [DriverRowTier.compact]: the decorative portrait tile goes too, so the name and
  ///   the team keep the room (the team mark and the name still identify the
  ///   driver; the accessible name is unchanged).
  @visibleForTesting
  static DriverRowTier tierFor(double width, double textScale) {
    final double room = width / textScale;
    if (room >= 270) return DriverRowTier.full;
    if (room >= 190) return DriverRowTier.stacked;
    return DriverRowTier.compact;
  }

  Widget _build(BuildContext context, double width) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final Color ink = roles.text.primary;
    final Color meta = expressionMeta(roles);
    final Color surface = expressionSurface(roles);
    final BorderRadius radius = BorderRadius.vertical(
      top: first ? const Radius.circular(_radius) : Radius.zero,
      bottom: last ? const Radius.circular(_radius) : Radius.zero,
    );
    // The formatted details (team, then wins when supplied) and the
    // provisional marker; nothing is invented for a missing value.
    final List<String> secondary = <String>[
      ...row.details,
      ?row.provisionalLabel,
    ];
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final DriverRowTier tier = tierFor(width, scaler.scale(16) / 16);
    final bool stacked = tier != DriverRowTier.full;
    final bool showPortrait = tier != DriverRowTier.compact;
    // The rank column grows with text, but in the compact composition only as
    // far as two figures need, so the name keeps the rest.
    final double rank = tier == DriverRowTier.compact
        ? math.max(
            rankColumn,
            measureTextWidth(
                  context,
                  '00',
                  GvExpressionType.figure(17, weight: 680),
                ) +
                8,
          )
        : scaler.scale(rankColumn).clamp(rankColumn, 80);
    final TextStyle pointsStyle = GvExpressionType.figure(
      17.5,
      weight: 680,
    ).copyWith(color: ink);
    return ClipRRect(
      borderRadius: radius,
      child: ColoredBox(
        color: surface,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (first)
              _ColumnHeadings(
                rank: rank,
                showPoints: !stacked,
                showPortrait: showPortrait,
              ),
            if (!first)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 14, end: 14),
                child: SizedBox(
                  height: 1,
                  child: ColoredBox(color: expressionDivider(roles)),
                ),
              ),
            GvPrimerFocusTarget(
              semanticLabel: row.semanticLabel,
              role: GvPrimerTargetRole.link,
              onActivate: onOpen,
              geometry: GvPrimerFocusGeometry(offset: -2, radius: 4),
              ringColor: ink,
              pressedColor: roles.state.pressedRow,
              child: ExcludeSemantics(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 62),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(4, 8, 14, 8),
                    child: Row(
                      children: <Widget>[
                        SizedBox(
                          width: rank,
                          child: Text(
                            row.position,
                            textAlign: TextAlign.end,
                            style: GvExpressionType.figure(
                              17,
                              weight: 680,
                            ).copyWith(color: ink),
                          ),
                        ),
                        const SizedBox(width: 10),
                        GvPrimerTeamMark(
                          shape: GvPrimerTeamShape.tick,
                          color: row.accentColor ?? roles.line.strong,
                          surface: surface,
                          length: 22,
                        ),
                        const SizedBox(width: 12),
                        if (showPortrait) ...<Widget>[
                          PortraitTile(
                            name: row.name,
                            tint: portraitTint(roles, row.accentColor),
                            portrait: portrait,
                            width: _tileWidth,
                            height: _tileHeight,
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                row.name,
                                style: GvExpressionType.name(15.5).copyWith(
                                  color: row.nameIsFallback ? meta : ink,
                                ),
                              ),
                              if (secondary.isNotEmpty)
                                Wrap(
                                  spacing: 6,
                                  children: <Widget>[
                                    for (final (int i, String part)
                                        in secondary.indexed) ...<Widget>[
                                      if (i > 0)
                                        Text(
                                          '·',
                                          style: GvExpressionType.meta(
                                            12.5,
                                          ).copyWith(color: meta),
                                        ),
                                      Text(
                                        part,
                                        style: GvExpressionType.meta(
                                          12.5,
                                        ).copyWith(color: meta),
                                      ),
                                    ],
                                  ],
                                ),
                              // A shared lead keeps its own line.
                              if (row.leaderLabel case final String label)
                                Text(
                                  label,
                                  style: GvExpressionType.meta(
                                    12.5,
                                  ).copyWith(color: meta),
                                ),
                              if (stacked)
                                Text.rich(
                                  TextSpan(
                                    children: <InlineSpan>[
                                      TextSpan(
                                        text: row.points,
                                        style: pointsStyle,
                                      ),
                                      TextSpan(
                                        text: ' $pointsUnit',
                                        style: GvExpressionType.meta(
                                          12.5,
                                        ).copyWith(color: meta),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (!stacked) ...<Widget>[
                          const SizedBox(width: 8),
                          ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: pointsColumn,
                            ),
                            child: Text(
                              row.points,
                              textAlign: TextAlign.end,
                              style: pointsStyle,
                            ),
                          ),
                        ],
                      ],
                    ),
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

class _ColumnHeadings extends StatelessWidget {
  const _ColumnHeadings({
    required this.rank,
    required this.showPoints,
    required this.showPortrait,
  });

  final double rank;
  final bool showPoints;
  final bool showPortrait;

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final TextStyle style = GvExpressionType.label(
      11.5,
    ).copyWith(color: roles.text.secondary);
    // Rank gap + tick + gap + portrait tile + gap: "Driver" sits over names.
    final double tick =
        10 +
        3 +
        12 +
        (showPortrait ? DriverClassificationRow._tileWidth + 12 : 0);
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(4, 12, 14, 2),
        child: Row(
          children: <Widget>[
            SizedBox(
              width: rank,
              child: Text(
                l10n.standingsColumnPosition,
                textAlign: TextAlign.end,
                softWrap: false,
                overflow: TextOverflow.visible,
                style: style,
              ),
            ),
            SizedBox(width: tick),
            Expanded(child: Text(l10n.standingsColumnDriver, style: style)),
            if (showPoints) ...<Widget>[
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: DriverClassificationRow.pointsColumn,
                ),
                child: Text(
                  l10n.standingsColumnPoints,
                  textAlign: TextAlign.end,
                  style: style,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The composition tiers of [DriverClassificationRow].
enum DriverRowTier { full, stacked, compact }
