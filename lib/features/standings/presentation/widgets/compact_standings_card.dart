import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/media/media_image_loader.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../standings_row_view.dart';
import 'standings_card_frame.dart';

enum StandingsIllustration { portrait, car }

/// The compact card uses the same livery and details target as the featured
/// cards. Its own media area stays reserved across all image states.
class CompactStandingsCard extends StatelessWidget {
  const CompactStandingsCard({
    super.key,
    required this.row,
    required this.pointsUnit,
    required this.illustration,
    required this.onOpen,
    this.artwork,
  });

  final StandingsRowView row;
  final String pointsUnit;
  final StandingsIllustration illustration;
  final VoidCallback onOpen;
  final MediaImageRequest? artwork;

  static const double _height = 92;
  static const double _mediaEnd = 36;

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final StandingsCardPalette palette = StandingsCardPalette(
      roles,
      row.accentColor,
    );
    final String rank = row.rankBadge(AppLocalizations.of(context));
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final bool portrait = illustration == StandingsIllustration.portrait;
    return StandingsCardFrame(
      row: row,
      palette: palette,
      focalPoint: Alignment(0.48, portrait ? 0.12 : 0.04),
      onOpen: onOpen,
      compact: true,
      buildContent: (onArtworkAvailabilityChanged) => LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double width = constraints.maxWidth;
          final bool stacked = width < 285 || scaler.scale(18) > 26;
          final double mediaWidth = math.min(
            portrait ? 132 : 152,
            width * (portrait ? 0.32 : 0.37),
          );
          final double mediaHeight = portrait
              ? math.min(87, mediaWidth)
              : mediaWidth * 128 / 304;
          final double bottom = portrait ? 0 : 14;
          return Stack(
            children: <Widget>[
              PositionedDirectional(
                end: _mediaEnd,
                bottom: bottom,
                width: mediaWidth,
                height: mediaHeight,
                child: IgnorePointer(
                  child: _image(
                    portrait,
                    mediaWidth,
                    mediaHeight,
                    onArtworkAvailabilityChanged,
                  ),
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: _height),
                child: Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    14,
                    11,
                    stacked ? _mediaEnd + 8 : _mediaEnd + mediaWidth + 8,
                    stacked ? mediaHeight + bottom + 8 : 11,
                  ),
                  child: _copy(rank, roles, palette),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _image(
    bool portrait,
    double width,
    double height,
    ValueChanged<bool> onArtworkAvailabilityChanged,
  ) {
    final Widget image = GvRemoteImage(
      request: artwork,
      aspectRatio: portrait ? 1 : 304 / 128,
      logicalWidth: width,
      fit: BoxFit.contain,
      decorative: true,
      showPlaceholder: false,
      borderRadius: BorderRadius.zero,
      onImageAvailabilityChanged: onArtworkAvailabilityChanged,
    );
    if (!portrait || width <= height) return image;
    // Keep the head in frame and let the lower torso continue off the card.
    return ClipRect(
      child: OverflowBox(
        alignment: Alignment.topCenter,
        minHeight: width,
        maxHeight: width,
        child: image,
      ),
    );
  }

  Widget _copy(String rank, GvPrimerRoles roles, StandingsCardPalette palette) {
    final Color ink = roles.text.primary;
    final Color metadata = Color.lerp(ink, roles.text.secondary, 0.2)!;
    final TextStyle labelStyle = GvPrimerTypography.chipLabel.copyWith(
      color: metadata,
    );
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            DecoratedBox(
              decoration: ShapeDecoration(
                color: Color.lerp(palette.base, palette.edge, 0.25),
                shape: const GvLiveryCut(radius: 3),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                child: Text(
                  rank,
                  style: GvPrimerTypography.archivo(
                    size: 13,
                    weight: 820,
                    tabularFigures: true,
                  ).copyWith(color: ink),
                ),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    row.name,
                    style: GvPrimerTypography.archivo(
                      size: 18,
                      width: 88,
                      height: 1.15,
                      weight: 830,
                    ).copyWith(color: row.nameIsFallback ? metadata : ink),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 2,
                    children: <Widget>[
                      for (final String label in <String>[
                        ...row.details,
                        ?row.leaderLabel,
                        ?row.provisionalLabel,
                      ])
                        Text(label, style: labelStyle),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Wrap(
          spacing: 4,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: <Widget>[
            Text(
              row.points,
              style: GvPrimerTypography.archivo(
                size: 22,
                height: 1,
                weight: 830,
                tabularFigures: true,
              ).copyWith(color: ink),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 1),
              child: Text(pointsUnit, style: labelStyle),
            ),
          ],
        ),
      ],
    );
  }
}
