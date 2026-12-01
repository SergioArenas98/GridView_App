import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/media/media_image_loader.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../shared/presentation/visual_expression.dart';
import '../standings_row_view.dart';
import 'constructor_classification_row.dart';
import 'standings_card_frame.dart';

/// The constructors' classification leader (editorial level).
///
/// Composed for a car, not a portrait: the leader reads as the first row of
/// the table, enlarged — rank, tick and team name on the leading side, points
/// on the trailing edge in the table's points column — with the season car
/// across the full width below on a localized team glow. Without a car the
/// card is that header row alone, on a quieter glow.
class ConstructorStandingsCard extends StatefulWidget {
  const ConstructorStandingsCard({
    super.key,
    required this.row,
    required this.pointsUnit,
    required this.onOpen,
    this.artwork,
  });

  final StandingsRowView row;
  final String pointsUnit;
  final VoidCallback onOpen;
  final MediaImageRequest? artwork;

  /// The largest car width, for sizing the catalog request.
  static const double carMaxWidth = 380;

  @override
  State<ConstructorStandingsCard> createState() =>
      _ConstructorStandingsCardState();
}

class _ConstructorStandingsCardState extends State<ConstructorStandingsCard> {
  bool _carVisible = false;

  @override
  void didUpdateWidget(ConstructorStandingsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.artwork?.cacheKey != widget.artwork?.cacheKey) {
      _carVisible = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final StandingsRowView row = widget.row;
    final Color ink = roles.text.primary;
    final Color meta = expressionMeta(roles);
    final MediaImageRequest? car = widget.artwork;
    final List<String> details = <String>[
      ?row.leaderLabel,
      ...row.details,
      ?row.provisionalLabel,
    ];
    return GvPrimerFocusTarget(
      semanticLabel: row.semanticLabel,
      role: GvPrimerTargetRole.link,
      onActivate: widget.onOpen,
      geometry: GvPrimerFocusGeometry.leaderRow,
      ringColor: ink,
      pressedColor: roles.state.pressedRow,
      child: ExcludeSemantics(
        child: StandingsLiverySurface(
          palette: expressionPalette(
            roles,
            row.accentColor,
            GvExpression.editorial,
          ),
          focalPoint: car == null
              ? const Alignment(0.86, -0.3)
              : const Alignment(0.2, 0.55),
          focalGlowStrength: car == null ? 0.5 : (_carVisible ? 0.95 : 0.7),
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints c) {
              final TextScaler scaler = MediaQuery.textScalerOf(context);
              final bool narrow = c.maxWidth < 320;
              final double rankSize = narrow ? 46 : 54;
              final double rankWidth = scaler.scale(rankSize * 0.72);
              final double measuredPoints =
                  measureTextWidth(
                    context,
                    row.points,
                    GvExpressionType.figure(28, weight: 660),
                  ) +
                  5 +
                  measureTextWidth(
                    context,
                    widget.pointsUnit,
                    GvExpressionType.meta(13),
                  ) +
                  12;
              // Points share the header row only while the name keeps a
              // readable column; otherwise they move under the name.
              final bool trailingPoints =
                  c.maxWidth - 14 - rankWidth - 40 - measuredPoints - 14 >=
                  scaler.scale(90);
              final double pointsWidth = trailingPoints ? measuredPoints : 0;
              final double nameSize = fitDisplaySize(
                context,
                row.name,
                GvExpressionType.display,
                maxWidth: c.maxWidth - 14 - rankWidth - 40 - pointsWidth - 14,
                min: 24,
                max: 32,
              );
              final double carWidth = math.min(
                c.maxWidth - 24,
                ConstructorStandingsCard.carMaxWidth,
              );
              final Widget points = Wrap(
                spacing: 5,
                crossAxisAlignment: WrapCrossAlignment.end,
                children: <Widget>[
                  Text(
                    row.points,
                    style: GvExpressionType.figure(
                      28,
                      weight: 660,
                    ).copyWith(color: ink),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      widget.pointsUnit,
                      style: GvExpressionType.meta(13).copyWith(color: meta),
                    ),
                  ),
                ],
              );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Padding(
                    padding: EdgeInsetsDirectional.fromSTEB(
                      14,
                      14,
                      14,
                      car == null ? 14 : 0,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          row.position,
                          key: const ValueKey<String>('standings-leader-rank'),
                          style: GvExpressionType.figure(
                            rankSize,
                            weight: 320,
                            width: 110,
                          ).copyWith(color: ink, height: 0.86),
                        ),
                        Padding(
                          padding: const EdgeInsetsDirectional.only(
                            start: 6,
                            top: 5,
                          ),
                          child: GvPrimerTeamMark(
                            shape: GvPrimerTeamShape.tick,
                            color: row.accentColor ?? roles.line.strong,
                            length: rankSize * 0.72,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                row.name,
                                style: GvExpressionType.display(nameSize)
                                    .copyWith(
                                      color: row.nameIsFallback ? meta : ink,
                                    ),
                              ),
                              if (details.isNotEmpty) ...<Widget>[
                                const SizedBox(height: 4),
                                GvMetaLine(
                                  details,
                                  style: GvExpressionType.meta(
                                    12.5,
                                  ).copyWith(color: meta),
                                ),
                              ],
                              if (!trailingPoints) ...<Widget>[
                                const SizedBox(height: 8),
                                points,
                              ],
                            ],
                          ),
                        ),
                        if (trailingPoints) ...<Widget>[
                          const SizedBox(width: 12),
                          ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth:
                                  ConstructorClassificationRow.pointsColumn,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: points,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (car != null)
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        12,
                        6,
                        12,
                        12,
                      ),
                      child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: SizedBox(
                          key: const ValueKey<String>('standings-leader-car'),
                          width: carWidth,
                          height:
                              carWidth / ConstructorClassificationRow.carAspect,
                          child: IgnorePointer(
                            child: Opacity(
                              opacity: _carVisible ? 1 : 0,
                              child: Stack(
                                fit: StackFit.expand,
                                children: <Widget>[
                                  if (roles.brightness == Brightness.dark)
                                    const CarLightPool(strength: 0.8),
                                  GvRemoteImage(
                                    request: car,
                                    aspectRatio:
                                        car.aspectRatio ??
                                        ConstructorClassificationRow.carAspect,
                                    logicalWidth: carWidth,
                                    fit: BoxFit.contain,
                                    decorative: true,
                                    showPlaceholder: false,
                                    borderRadius: BorderRadius.zero,
                                    onImageAvailabilityChanged: (bool v) {
                                      if (v != _carVisible) {
                                        setState(() => _carVisible = v);
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
