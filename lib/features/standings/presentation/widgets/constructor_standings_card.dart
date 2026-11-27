import 'package:flutter/material.dart';

import '../../../../core/media/media_image_loader.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../standings_row_view.dart';
import 'standings_card_frame.dart';

/// One constructor standing with optional season-matched, decorative car art.
class ConstructorStandingsCard extends StatelessWidget {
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

  static const double _height = 188;
  static const double _mediaWidth = 304;
  static const double _mediaHeight = 128;

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final StandingsCardPalette palette = StandingsCardPalette(
      roles,
      row.accentColor,
    );
    final Color ink = roles.text.primary;
    final Color secondaryInk = Color.lerp(ink, roles.text.secondary, 0.25)!;
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final Widget title = _title(
      row.rankBadge(AppLocalizations.of(context)),
      palette,
      ink,
      row.nameIsFallback ? secondaryInk : ink,
    );
    final Widget stats = _stats(ink, secondaryInk);

    return StandingsCardFrame(
      row: row,
      palette: palette,
      onOpen: onOpen,
      buildContent: (onArtworkAvailabilityChanged) => LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double width = (constraints.maxWidth - 28).clamp(
            0.0,
            _mediaWidth,
          );
          final double mediaHeight = width * _mediaHeight / _mediaWidth;
          // The wide, default-scale composition uses the transparent
          // upper-left corner of the review cutouts beside the points.
          // Give the whole slot its own row at narrower or larger scales.
          final bool compact =
              constraints.maxWidth >= 330 && scaler.scale(32) <= 34;
          return Stack(
            children: <Widget>[
              PositionedDirectional(
                end: 10,
                bottom: 5,
                width: width,
                height: mediaHeight,
                child: IgnorePointer(
                  child: GvRemoteImage(
                    request: artwork,
                    aspectRatio: _mediaWidth / _mediaHeight,
                    logicalWidth: width,
                    fit: BoxFit.contain,
                    decorative: true,
                    showPlaceholder: false,
                    borderRadius: BorderRadius.zero,
                    onImageAvailabilityChanged: onArtworkAvailabilityChanged,
                  ),
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: _height),
                child: Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    16,
                    13,
                    16,
                    compact ? 92 : mediaHeight + 8,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      title,
                      const SizedBox(height: 12),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: compact ? 168 : double.infinity,
                          ),
                          child: stats,
                        ),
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

  Widget _title(
    String rank,
    StandingsCardPalette palette,
    Color ink,
    Color nameInk,
  ) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 39),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: Color.lerp(
                  palette.base,
                  palette.edge,
                  row.isLeader ? 0.32 : 0.22,
                ),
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
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              row.name,
              style: GvPrimerTypography.archivo(
                size: 34,
                width: 84,
                height: 1.04,
                weight: 870,
              ).copyWith(color: nameInk, letterSpacing: -1.1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stats(Color ink, Color secondaryInk) {
    return Wrap(
      spacing: 5,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: <Widget>[
        Text(
          row.points,
          style: GvPrimerTypography.archivo(
            size: 32,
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
            ).copyWith(color: secondaryInk),
          ),
        ),
        for (final String label in <String>[
          ...row.details,
          ?row.provisionalLabel,
        ])
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 3, bottom: 2),
            child: Text(
              label,
              style: GvPrimerTypography.chipLabel.copyWith(color: secondaryInk),
            ),
          ),
      ],
    );
  }
}
