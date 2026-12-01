import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/media/media_image_loader.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../shared/presentation/visual_expression.dart';
import '../../../standings/presentation/widgets/standings_card_frame.dart'
    show StandingsLiverySurface;

/// One team in the Explore teams collection (discovery level): a horizontal
/// editorial card led by the season car.
///
/// The name and its season context sit above; the car crosses the full card
/// width on a moderated team glow, undistorted; the line-up closes the card
/// beside the team tick. The team colour is diluted toward the neutral
/// surface (never a full-strength panel), so eleven cards in a row stay calm.
///
/// Without a season car the card keeps only its copy, on a quieter glow —
/// a compact card rather than an empty image band. An existing team logo, when
/// the stable identity has one, is shown small at the trailing top corner.
class ExploreTeamTile extends StatefulWidget {
  const ExploreTeamTile({
    super.key,
    required this.name,
    required this.semanticLabel,
    required this.onOpen,
    this.context = const <String>[],
    this.lineup,
    this.teamColor,
    this.car,
    this.logo,
  });

  final String name;

  /// Season context under the name: the official season name, the stable
  /// identity when rebranded, the power unit. Only present values.
  final List<String> context;

  /// The season line-up as surnames ("Norris · Piastri").
  final String? lineup;
  final Color? teamColor;
  final MediaImageRequest? car;
  final MediaImageRequest? logo;
  final String semanticLabel;
  final VoidCallback onOpen;

  /// The largest car width, for sizing the catalog request.
  static const double carMaxWidth = 360;

  /// Width / height of the trimmed side-profile cars in the season catalog.
  static const double carAspect = 4.5;

  static const double logoSize = 28;

  @override
  State<ExploreTeamTile> createState() => _ExploreTeamTileState();
}

class _ExploreTeamTileState extends State<ExploreTeamTile> {
  bool _carVisible = false;
  bool _logoVisible = false;

  @override
  void didUpdateWidget(ExploreTeamTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.car?.cacheKey != widget.car?.cacheKey) _carVisible = false;
    if (oldWidget.logo?.cacheKey != widget.logo?.cacheKey) {
      _logoVisible = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final Color ink = roles.text.primary;
    final Color meta = expressionMeta(roles);
    final MediaImageRequest? car = widget.car;
    final MediaImageRequest? logo = widget.logo;
    return GvPrimerFocusTarget(
      semanticLabel: widget.semanticLabel,
      role: GvPrimerTargetRole.link,
      onActivate: widget.onOpen,
      geometry: GvPrimerFocusGeometry.leaderRow,
      ringColor: ink,
      pressedColor: roles.state.pressedRow,
      child: ExcludeSemantics(
        child: StandingsLiverySurface(
          palette: expressionPalette(
            roles,
            widget.teamColor,
            GvExpression.discovery,
          ),
          focalPoint: car == null
              ? const Alignment(0.86, -0.4)
              : const Alignment(0.35, 0.5),
          focalGlowStrength: car == null ? 0.45 : (_carVisible ? 0.95 : 0.6),
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints c) {
              final double carWidth = math.min(
                c.maxWidth - 24,
                ExploreTeamTile.carMaxWidth,
              );
              final Widget lineup = Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: GvPrimerTeamMark(
                      shape: GvPrimerTeamShape.tick,
                      color: widget.teamColor ?? roles.line.strong,
                      length: 14,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      widget.lineup ?? '',
                      key: const ValueKey<String>('explore-row-fig'),
                      style: GvExpressionType.label(
                        13,
                      ).copyWith(color: ink, letterSpacing: 0.4),
                    ),
                  ),
                ],
              );
              return Stack(
                children: <Widget>[
                  if (logo != null)
                    PositionedDirectional(
                      top: 14,
                      end: 14,
                      width: ExploreTeamTile.logoSize,
                      height: ExploreTeamTile.logoSize,
                      child: IgnorePointer(
                        child: Opacity(
                          opacity: _logoVisible ? 1 : 0,
                          child: GvRemoteImage(
                            key: const ValueKey<String>('explore-team-logo'),
                            request: logo,
                            aspectRatio: 1,
                            logicalWidth: ExploreTeamTile.logoSize,
                            fit: BoxFit.contain,
                            decorative: true,
                            showPlaceholder: false,
                            borderRadius: BorderRadius.zero,
                            onImageAvailabilityChanged: (bool v) {
                              if (v != _logoVisible) {
                                setState(() => _logoVisible = v);
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Padding(
                        padding: EdgeInsetsDirectional.fromSTEB(
                          15,
                          13,
                          logo == null ? 15 : 15 + ExploreTeamTile.logoSize + 8,
                          0,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              widget.name,
                              key: const ValueKey<String>('explore-row-name'),
                              style: GvExpressionType.display(
                                25,
                              ).copyWith(color: ink),
                            ),
                            if (widget.context.isNotEmpty) ...<Widget>[
                              const SizedBox(height: 4),
                              GvMetaLine(
                                widget.context,
                                style: GvExpressionType.meta(
                                  13.5,
                                ).copyWith(color: meta),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (car != null)
                        Padding(
                          padding: const EdgeInsetsDirectional.fromSTEB(
                            12,
                            8,
                            12,
                            2,
                          ),
                          child: Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: SizedBox(
                              key: const ValueKey<String>('explore-row-media'),
                              width: carWidth,
                              height: carWidth / ExploreTeamTile.carAspect,
                              child: IgnorePointer(
                                child: Opacity(
                                  opacity: _carVisible ? 1 : 0,
                                  child: GvRemoteImage(
                                    request: car,
                                    aspectRatio:
                                        car.aspectRatio ??
                                        ExploreTeamTile.carAspect,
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
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (widget.lineup != null)
                        Padding(
                          padding: EdgeInsetsDirectional.fromSTEB(
                            15,
                            car == null ? 10 : 6,
                            15,
                            13,
                          ),
                          child: lineup,
                        )
                      else
                        const SizedBox(height: 13),
                    ],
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
