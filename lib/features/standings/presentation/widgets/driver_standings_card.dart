import 'package:flutter/material.dart';

import '../../../../core/media/media_image_loader.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../standings_row_view.dart';
import 'standings_card_frame.dart';

/// The illustrated standings tier. Text occupies its own space in every
/// artwork state, including when the portrait has not been assigned.
class DriverStandingsCard extends StatelessWidget {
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
  final MediaImageRequest? portrait;

  static const double _minHeight = 220;
  static const double _nameSize = 34;

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final StandingsCardPalette palette = StandingsCardPalette(
      roles,
      row.accentColor,
    );
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final String rank = row.rankBadge(AppLocalizations.of(context));
    return StandingsCardFrame(
      row: row,
      palette: palette,
      onOpen: onOpen,
      focalPoint: const Alignment(0.53, 0.26),
      buildContent: (onArtworkAvailabilityChanged) => LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double width = constraints.maxWidth;
          final bool stacked = width < 300 || scaler.scale(_nameSize) > 45;
          final double portraitSize = (width * (stacked ? 0.60 : 0.48)).clamp(
            0.0,
            185.0,
          );
          return Stack(
            children: <Widget>[
              PositionedDirectional(
                end: 0,
                bottom: -4,
                width: portraitSize,
                height: portraitSize,
                child: IgnorePointer(
                  child: GvRemoteImage(
                    request: portrait,
                    aspectRatio: 1,
                    logicalWidth: portraitSize,
                    fit: BoxFit.contain,
                    decorative: true,
                    showPlaceholder: false,
                    borderRadius: BorderRadius.zero,
                    onImageAvailabilityChanged: onArtworkAvailabilityChanged,
                  ),
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: _minHeight),
                child: Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    16,
                    16,
                    stacked ? 55 : portraitSize + 8,
                    stacked ? portraitSize + 8 : 15,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _heading(roles, palette, rank),
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: _points(roles, palette.frame),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _heading(
    GvPrimerRoles roles,
    StandingsCardPalette palette,
    String rank,
  ) {
    final Color ink = roles.text.primary;
    final Color metadata = Color.lerp(ink, roles.text.secondary, 0.2)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: 10,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            DecoratedBox(
              decoration: ShapeDecoration(
                color: Color.lerp(palette.base, palette.edge, 0.25),
                shape: const GvLiveryCut(radius: 3),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                child: Text(
                  rank,
                  style: GvPrimerTypography.archivo(
                    size: 14,
                    weight: 820,
                    tabularFigures: true,
                  ).copyWith(color: ink),
                ),
              ),
            ),
            if (team case final String label)
              Text(
                label,
                style: GvPrimerTypography.archivo(
                  size: 14,
                  weight: 750,
                ).copyWith(color: metadata),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          row.name,
          style:
              GvPrimerTypography.archivo(
                size: _nameSize,
                width: 78,
                weight: 870,
                height: 1,
              ).copyWith(
                color: row.nameIsFallback ? metadata : ink,
                letterSpacing: -0.9,
              ),
        ),
      ],
    );
  }

  Widget _points(GvPrimerRoles roles, Color divider) {
    final Color ink = roles.text.primary;
    final Color metadata = Color.lerp(ink, roles.text.secondary, 0.2)!;
    final List<String> labels = <String>[
      ?row.leaderLabel,
      ?wins,
      ?row.provisionalLabel,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (labels.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: <Widget>[
                for (final String label in labels)
                  Text(
                    label,
                    style: GvPrimerTypography.chipLabel.copyWith(
                      color: metadata,
                    ),
                  ),
              ],
            ),
          ),
        SizedBox(width: 120, height: 1, child: ColoredBox(color: divider)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 5,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: <Widget>[
            Text(
              row.points,
              style: GvPrimerTypography.archivo(
                size: 34,
                width: 105,
                weight: 830,
                height: 1,
                tabularFigures: true,
              ).copyWith(color: ink, letterSpacing: -1),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text(
                pointsUnit,
                style: GvPrimerTypography.archivo(
                  size: 14,
                  weight: 500,
                ).copyWith(color: metadata),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
