import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/media/media_image_loader.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../shared/presentation/visual_expression.dart';
import '../standings_row_view.dart';

/// One constructor in the functional classification below the leader.
///
/// The rows form one neutral panel, like the drivers' classification: rank and
/// points columns align on every row, team colour is only the 12° tick, and
/// the season car sits in its own landscape slot between the name and the
/// points. Cars are about four times wider than tall, so the slot is a band,
/// never a portrait tile.
///
/// [reserveCar] is decided per table: when any row has a car the slot is
/// reserved on every row (a missing car leaves it empty, so names and figures
/// never shift); when no row has one the slot is dropped entirely.
class ConstructorClassificationRow extends StatefulWidget {
  const ConstructorClassificationRow({
    super.key,
    required this.row,
    required this.pointsUnit,
    required this.onOpen,
    required this.first,
    required this.last,
    required this.reserveCar,
    this.car,
    this.tableNames = const <String>[],
    this.tablePoints = const <String>[],
  });

  final StandingsRowView row;
  final String pointsUnit;
  final VoidCallback onOpen;
  final bool first;
  final bool last;
  final bool reserveCar;
  final MediaImageRequest? car;

  /// Every name and points figure in the classification, so all rows size
  /// the name column, the car slot and the points column alike: the car takes
  /// the width the widest name and figure leave, not a fixed fraction.
  final List<String> tableNames;
  final List<String> tablePoints;

  static const double rankColumn = 36;
  static const double pointsColumn = 60;

  /// The narrowest points column (the figures are measured beyond it).
  static const double minPointsColumn = 44;

  /// The largest car slot width, for sizing the catalog request.
  static const double carMaxWidth = 148;

  /// Width / height of the trimmed side-profile cars in the season catalog.
  static const double carAspect = 4.5;

  @override
  State<ConstructorClassificationRow> createState() =>
      _ConstructorClassificationRowState();
}

class _ConstructorClassificationRowState
    extends State<ConstructorClassificationRow> {
  bool _carVisible = false;

  @override
  void didUpdateWidget(ConstructorClassificationRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.car?.cacheKey != widget.car?.cacheKey) _carVisible = false;
  }

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final StandingsRowView row = widget.row;
    final Color ink = roles.text.primary;
    final Color meta = expressionMeta(roles);
    final Color surface = expressionSurface(roles);
    final BorderRadius radius = BorderRadius.vertical(
      top: widget.first
          ? const Radius.circular(GvPrimerLayout.radiusMd)
          : Radius.zero,
      bottom: widget.last
          ? const Radius.circular(GvPrimerLayout.radiusMd)
          : Radius.zero,
    );
    final List<String> secondary = <String>[
      ...row.details,
      ?row.provisionalLabel,
    ];
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final bool stacked = scaler.scale(16) > 22;
    final double rank = scaler
        .scale(ConstructorClassificationRow.rankColumn)
        .clamp(ConstructorClassificationRow.rankColumn, 80);
    final TextStyle pointsStyle = GvExpressionType.figure(
      17.5,
      weight: 680,
    ).copyWith(color: ink);
    return ClipRRect(
      borderRadius: radius,
      child: ColoredBox(
        color: surface,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints c) {
            // Inline car between name and points on ordinary phones; on narrow
            // rows or at large text it moves under the name, still landscape.
            final TextStyle nameStyle = GvExpressionType.name(16);
            double widest(Iterable<String> texts, TextStyle style) => texts
                .map((String t) => measureTextWidth(context, t, style))
                .fold(0, math.max);
            final double pointsColumn = math.max(
              ConstructorClassificationRow.minPointsColumn,
              widest(<String>[...widget.tablePoints, row.points], pointsStyle),
            );
            final double nameNeed = math.min(
              widest(<String>[...widget.tableNames, row.name], nameStyle) + 4,
              c.maxWidth * 0.45,
            );
            final double available =
                c.maxWidth - 4 - rank - 25 - 10 - 8 - pointsColumn - 14;
            final double inlineCar = math.min(
              ConstructorClassificationRow.carMaxWidth,
              available - nameNeed,
            );
            final bool inline =
                widget.reserveCar && !stacked && inlineCar >= 96;
            final Widget? car = widget.reserveCar
                ? _car(inline ? inlineCar : 124, roles)
                : null;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (widget.first)
                  _Headings(
                    rank: rank,
                    showPoints: !stacked,
                    carGap: inline ? inlineCar + 10 : 0,
                    pointsColumn: pointsColumn,
                  ),
                if (!widget.first)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: 14,
                      end: 14,
                    ),
                    child: SizedBox(
                      height: 1,
                      child: ColoredBox(color: expressionDivider(roles)),
                    ),
                  ),
                GvPrimerFocusTarget(
                  semanticLabel: row.semanticLabel,
                  role: GvPrimerTargetRole.link,
                  onActivate: widget.onOpen,
                  geometry: GvPrimerFocusGeometry(offset: -2, radius: 4),
                  ringColor: ink,
                  pressedColor: roles.state.pressedRow,
                  child: ExcludeSemantics(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 56),
                      child: Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          4,
                          9,
                          14,
                          9,
                        ),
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
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    row.name,
                                    style: GvExpressionType.name(16).copyWith(
                                      color: row.nameIsFallback ? meta : ink,
                                    ),
                                  ),
                                  if (secondary.isNotEmpty)
                                    GvMetaLine(
                                      secondary,
                                      style: GvExpressionType.meta(
                                        12.5,
                                      ).copyWith(color: meta),
                                    ),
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
                                            text: ' ${widget.pointsUnit}',
                                            style: GvExpressionType.meta(
                                              12.5,
                                            ).copyWith(color: meta),
                                          ),
                                        ],
                                      ),
                                    ),
                                  if (car != null && !inline) ...<Widget>[
                                    const SizedBox(height: 6),
                                    car,
                                  ],
                                ],
                              ),
                            ),
                            if (car != null && inline) ...<Widget>[
                              const SizedBox(width: 10),
                              car,
                            ],
                            if (!stacked) ...<Widget>[
                              const SizedBox(width: 8),
                              ConstrainedBox(
                                constraints: BoxConstraints(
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
            );
          },
        ),
      ),
    );
  }

  /// The car slot: always its full size when reserved, so a pending, failed
  /// or absent car never moves the row. On dark surfaces a soft pool of light
  /// sits behind the car, so dark liveries keep their silhouette without an
  /// outline or an altered image.
  Widget _car(double width, GvPrimerRoles roles) {
    final double height = width / ConstructorClassificationRow.carAspect;
    final MediaImageRequest? request = widget.car;
    final bool dark = roles.brightness == Brightness.dark;
    return SizedBox(
      key: const ValueKey<String>('constructor-row-car'),
      width: width,
      height: height,
      child: request == null
          ? null
          : IgnorePointer(
              child: Opacity(
                opacity: _carVisible ? 1 : 0,
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    if (dark) const CarLightPool(),
                    GvRemoteImage(
                      request: request,
                      aspectRatio:
                          request.aspectRatio ??
                          ConstructorClassificationRow.carAspect,
                      logicalWidth: width,
                      fit: BoxFit.contain,
                      decorative: true,
                      showPlaceholder: false,
                      borderRadius: BorderRadius.zero,
                      onImageAvailabilityChanged: (bool v) {
                        if (v != _carVisible) setState(() => _carVisible = v);
                      },
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

/// A soft, elongated pool of cool light behind a car on a dark surface.
/// Decoration only; it fills the box of the car it sits behind.
class CarLightPool extends StatelessWidget {
  const CarLightPool({super.key, this.strength = 1});

  final double strength;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (BuildContext context, BoxConstraints c) => Padding(
      padding: EdgeInsets.symmetric(
        horizontal: c.maxWidth * 0.1,
        vertical: c.maxHeight * 0.32,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(c.maxHeight),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: const Color(0xFFA9C2DE).withValues(alpha: 0.16 * strength),
              blurRadius: c.maxHeight * 0.55,
              spreadRadius: c.maxHeight * 0.08,
            ),
          ],
        ),
      ),
    ),
  );
}

class _Headings extends StatelessWidget {
  const _Headings({
    required this.rank,
    required this.showPoints,
    required this.carGap,
    required this.pointsColumn,
  });

  final double rank;
  final bool showPoints;
  final double carGap;
  final double pointsColumn;

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final TextStyle style = GvExpressionType.label(
      11.5,
    ).copyWith(color: roles.text.secondary);
    // Rank gap + tick + gap: "Team" sits over the names.
    const double tick = 10 + 3 + 12;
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
                style: style,
              ),
            ),
            const SizedBox(width: tick),
            Expanded(child: Text(l10n.fieldTeam, style: style)),
            if (carGap > 0) SizedBox(width: carGap),
            if (showPoints) ...<Widget>[
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: BoxConstraints(minWidth: pointsColumn),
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
