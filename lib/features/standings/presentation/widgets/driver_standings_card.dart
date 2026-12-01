import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../shared/presentation/visual_expression.dart';
import '../standings_row_view.dart';
import 'standings_card_frame.dart';

/// The drivers' classification leader (editorial level): the editorial rank
/// and name beside a chest-up portrait on a localized team glow. It heads the
/// functional classification below it and keeps its text in its own column in
/// every artwork state.
///
/// Without a portrait the leader is one compact row — rank, name and context,
/// points on the trailing edge — rather than the portrait composition with an
/// empty image area.
class DriverStandingsCard extends StatefulWidget {
  const DriverStandingsCard({
    super.key,
    required this.row,
    required this.team,
    required this.wins,
    required this.pointsUnit,
    required this.onOpen,
    this.portrait,
  });

  final StandingsRowView row;
  final String? team;
  final String? wins;
  final String pointsUnit;
  final VoidCallback onOpen;

  /// The season- and team-matched portrait, resolved at the width it needs.
  final GvPortraitResolver? portrait;

  @override
  State<DriverStandingsCard> createState() => _DriverStandingsCardState();
}

class _DriverStandingsCardState extends State<DriverStandingsCard> {
  bool _art = false;

  static const double _minHeight = 172;

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StandingsRowView row = widget.row;
    final Color ink = roles.text.primary;
    final Color meta = expressionMeta(roles);
    final (String _, String surname) = splitDisplayName(row.name);
    final bool unranked = row.position == l10n.standingsUnrankedPosition;
    final List<String> details = <String>[
      ?widget.team,
      ?row.leaderLabel,
      ?widget.wins,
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
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints c) {
            final TextScaler scaler = MediaQuery.textScalerOf(context);
            final bool narrow = c.maxWidth < 320;
            final bool scaled = scaler.scale(16) > 18.4;
            // The rank steps down on narrow cards so the name keeps a column.
            final double rankSize = narrow ? 54 : 64;
            final double rankWidth = scaler.scale(
              unranked ? 30 : rankSize * 0.72,
            );
            final double art = c.maxWidth * (narrow || scaled ? 0.36 : 0.40);
            final double nameWidth =
                c.maxWidth - art - 14 - rankWidth - 16 - 12 - 8;
            // The portrait stays while the name keeps a readable column; it
            // gives way only at large text on narrow screens.
            final bool showArt =
                widget.portrait != null && nameWidth >= scaler.scale(84);
            if (!showArt) {
              return _compact(
                context,
                roles: roles,
                surname: surname,
                details: details,
                rankSize: rankSize,
                rankWidth: rankWidth,
                maxWidth: c.maxWidth,
              );
            }
            final double surnameSize = fitDisplaySize(
              context,
              surname,
              GvExpressionType.display,
              maxWidth: nameWidth,
              min: 22,
              max: 30,
            );
            final double surnameWidth = fitDisplayWidth(
              context,
              surname,
              GvExpressionType.display,
              size: surnameSize,
              maxWidth: nameWidth,
            );
            return StandingsLiverySurface(
              palette: expressionPalette(
                roles,
                row.accentColor,
                GvExpression.editorial,
              ),
              focalPoint: const Alignment(0.74, -0.05),
              focalGlowStrength: _art ? 0.95 : 0.7,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: narrow ? _minHeight - 12 : _minHeight,
                ),
                child: Stack(
                  children: <Widget>[
                    PositionedDirectional(
                      end: 0,
                      top: 4,
                      bottom: 0,
                      width: art,
                      child: GvPortraitFrame(
                        resolve: widget.portrait!,
                        framing: GvPortraitFraming.chest,
                        headroom: 0.04,
                        onImageAvailabilityChanged: (bool v) {
                          if (v != _art) setState(() => _art = v);
                        },
                      ),
                    ),
                    Padding(
                      padding: EdgeInsetsDirectional.fromSTEB(
                        14,
                        14,
                        art + 8,
                        16,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          _rank(roles, rankSize),
                          _tick(roles, length: rankSize * 0.75),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                _name(roles, surnameSize, surnameWidth),
                                const SizedBox(height: 4),
                                for (final String line in details)
                                  Text(
                                    line,
                                    style: GvExpressionType.meta(
                                      12.5,
                                    ).copyWith(color: meta),
                                  ),
                                const SizedBox(height: 12),
                                _points(roles),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  /// The leader without a portrait: one compact editorial row on a quieter
  /// glow. At large text or on very narrow cards the points move under the
  /// name instead of squeezing it.
  Widget _compact(
    BuildContext context, {
    required GvPrimerRoles roles,
    required String surname,
    required List<String> details,
    required double rankSize,
    required double rankWidth,
    required double maxWidth,
  }) {
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final Color meta = expressionMeta(roles);
    final double measuredPoints =
        measureTextWidth(
          context,
          widget.row.points,
          GvExpressionType.figure(30, weight: 660),
        ) +
        5 +
        measureTextWidth(
          context,
          widget.pointsUnit,
          GvExpressionType.meta(13),
        ) +
        12;
    final bool trailingPoints =
        maxWidth - 14 - rankWidth - 16 - 12 - measuredPoints - 16 >=
        scaler.scale(96);
    final double pointsWidth = trailingPoints ? measuredPoints : 0;
    final double surnameSize = fitDisplaySize(
      context,
      surname,
      GvExpressionType.display,
      maxWidth: maxWidth - 14 - rankWidth - 16 - 12 - pointsWidth - 16,
      min: 22,
      max: 30,
    );
    final double surnameWidth = fitDisplayWidth(
      context,
      surname,
      GvExpressionType.display,
      size: surnameSize,
      maxWidth: maxWidth - 14 - rankWidth - 16 - 12 - pointsWidth - 16,
    );
    return StandingsLiverySurface(
      palette: expressionPalette(
        roles,
        widget.row.accentColor,
        GvExpression.editorial,
      ),
      focalPoint: const Alignment(0.86, -0.3),
      focalGlowStrength: 0.5,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(14, 14, 16, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _rank(roles, rankSize * 0.86),
            _tick(roles, length: rankSize * 0.62),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _name(roles, surnameSize, surnameWidth),
                  if (details.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 4),
                    // One line per detail, as in the portrait composition.
                    for (final String line in details)
                      Text(
                        line,
                        style: GvExpressionType.meta(
                          12.5,
                        ).copyWith(color: meta),
                      ),
                  ],
                  if (!trailingPoints) ...<Widget>[
                    const SizedBox(height: 10),
                    _points(roles),
                  ],
                ],
              ),
            ),
            if (trailingPoints) ...<Widget>[
              const SizedBox(width: 12),
              Padding(
                padding: const EdgeInsets.only(top: 18),
                child: _points(roles),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _rank(GvPrimerRoles roles, double size) => Text(
    widget.row.position,
    key: const ValueKey<String>('standings-leader-rank'),
    style: GvExpressionType.figure(
      size,
      weight: 320,
      width: 110,
    ).copyWith(color: roles.text.primary, height: 0.86),
  );

  Widget _tick(GvPrimerRoles roles, {required double length}) => Padding(
    padding: const EdgeInsetsDirectional.only(start: 6, top: 6),
    child: GvPrimerTeamMark(
      shape: GvPrimerTeamShape.tick,
      color: widget.row.accentColor ?? roles.line.strong,
      length: length,
    ),
  );

  Widget _name(GvPrimerRoles roles, double surnameSize, double surnameWidth) {
    final Color ink = roles.text.primary;
    return EditorialName(
      widget.row.name,
      givenStyle: GvExpressionType.given(15).copyWith(color: ink),
      surnameStyle: GvExpressionType.display(surnameSize, width: surnameWidth)
          .copyWith(
            color: widget.row.nameIsFallback ? expressionMeta(roles) : ink,
          ),
    );
  }

  Widget _points(GvPrimerRoles roles) => Wrap(
    spacing: 5,
    crossAxisAlignment: WrapCrossAlignment.end,
    children: <Widget>[
      Text(
        widget.row.points,
        style: GvExpressionType.figure(
          30,
          weight: 660,
        ).copyWith(color: roles.text.primary),
      ),
      Padding(
        padding: const EdgeInsets.only(bottom: 2),
        child: Text(
          widget.pointsUnit,
          style: GvExpressionType.meta(
            13,
          ).copyWith(color: expressionMeta(roles)),
        ),
      ),
    ],
  );
}
