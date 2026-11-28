import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../../core/media/media_image_loader.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../standings/presentation/widgets/standings_card_frame.dart'
    show StandingsCardPalette, StandingsLiverySurface;

/// Season branding and a season-matched car slot above the team statistics.
class TeamBanner extends StatelessWidget {
  const TeamBanner({
    super.key,
    required this.name,
    required this.officialName,
    required this.season,
    this.stableName,
    this.stableNameLabel,
    this.nationality,
    this.nationalityLabel,
    this.teamColor,
    this.car,
    this.logo,
  });

  final String name;
  final String officialName;
  final String season;
  final String? stableName;
  final String? stableNameLabel;
  final String? nationality;
  final String? nationalityLabel;
  final Color? teamColor;
  final MediaImageRequest? car;
  final MediaImageRequest? logo;

  static const double logoWidth = 44;

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final StandingsCardPalette palette = StandingsCardPalette(roles, teamColor);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        GvPrimerLayout.gutter,
        12,
        GvPrimerLayout.gutter,
        0,
      ),
      child: Semantics(
        key: const ValueKey<String>('team-banner'),
        container: true,
        explicitChildNodes: true,
        child: _TeamBannerSurface(
          key: ValueKey((car?.cacheKey, logo?.cacheKey)),
          palette: palette,
          car: car,
          logo: logo,
          identity: _identity(context, roles, palette),
        ),
      ),
    );
  }

  Widget _identity(
    BuildContext context,
    GvPrimerRoles roles,
    StandingsCardPalette palette,
  ) {
    final double nameSize = GvPrimerTypography.cappedSize(
      MediaQuery.textScalerOf(context),
      44,
      60,
    );
    final TextStyle detail = GvPrimerTypography.archivo(
      size: 14,
      weight: 600,
      height: 1.3,
    ).copyWith(color: roles.text.secondary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Semantics(
          container: true,
          sortKey: const OrdinalSortKey(1),
          child: Text(
            season,
            key: const ValueKey<String>('team-banner-season'),
            style: detail.copyWith(fontSize: 13, letterSpacing: 0.3),
          ),
        ),
        const SizedBox(height: 6),
        Semantics(
          container: true,
          sortKey: const OrdinalSortKey(0),
          header: true,
          label: officialName,
          excludeSemantics: true,
          child: Text(
            name,
            key: const ValueKey<String>('team-banner-name'),
            textScaler: TextScaler.noScaling,
            style:
                GvPrimerTypography.archivo(
                  size: nameSize,
                  width: 78,
                  weight: 850,
                  height: 1.02,
                ).copyWith(
                  color: roles.text.primary,
                  letterSpacing: -0.02 * nameSize,
                ),
          ),
        ),
        if (officialName != name) ...<Widget>[
          const SizedBox(height: 5),
          ExcludeSemantics(
            child: Text(
              officialName,
              key: const ValueKey<String>('team-banner-official-name'),
              style: detail,
            ),
          ),
        ],
        if (teamColor != null || stableName != null || nationality != null) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 5,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (teamColor case final Color color)
                GvPrimerTeamMark(
                  key: const ValueKey<String>('team-banner-pinstripe'),
                  shape: GvPrimerTeamShape.pinstripe,
                  color: color,
                  surface: palette.base,
                  length: 26,
                ),
              if (stableName case final String value)
                _meta(value, stableNameLabel, detail, 2),
              if (nationality case final String value)
                _meta(value, nationalityLabel, detail, 3),
            ],
          ),
        ],
      ],
    );
  }

  Widget _meta(String value, String? term, TextStyle style, double order) =>
      Semantics(
        container: true,
        sortKey: OrdinalSortKey(order),
        label: term == null ? value : '$term: $value',
        excludeSemantics: true,
        child: Text(value, style: style),
      );
}

class _TeamBannerSurface extends StatefulWidget {
  const _TeamBannerSurface({
    super.key,
    required this.palette,
    required this.identity,
    this.car,
    this.logo,
  });

  final StandingsCardPalette palette;
  final Widget identity;
  final MediaImageRequest? car;
  final MediaImageRequest? logo;

  @override
  State<_TeamBannerSurface> createState() => _TeamBannerSurfaceState();
}

class _TeamBannerSurfaceState extends State<_TeamBannerSurface> {
  static const double _carRatio = 2.3;
  static const double _logoWidth = TeamBanner.logoWidth;
  bool _carVisible = false;
  bool _logoVisible = false;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final double width = (constraints.maxWidth - 20).clamp(0.0, 500.0);
      final double carHeight = width / _carRatio;
      return StandingsLiverySurface(
        palette: widget.palette,
        focalPoint: const Alignment(0.45, 0.63),
        focalGlowStrength: _carVisible ? 0.85 : 0.52,
        child: Stack(
          children: <Widget>[
            if (widget.car != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: 7,
                height: carHeight,
                child: Center(
                  child: SizedBox(
                    width: width,
                    child: _artwork(
                      'team-banner-car',
                      widget.car!,
                      width,
                      _carRatio,
                      _carVisible,
                      (visible) {
                        if (visible != _carVisible) {
                          setState(() => _carVisible = visible);
                        }
                      },
                    ),
                  ),
                ),
              ),
            if (widget.logo != null)
              PositionedDirectional(
                end: 16,
                top: 16,
                width: _logoWidth,
                height: _logoWidth,
                child: _artwork(
                  'team-banner-media',
                  widget.logo!,
                  _logoWidth,
                  1,
                  _logoVisible,
                  (visible) {
                    if (visible != _logoVisible) {
                      setState(() => _logoVisible = visible);
                    }
                  },
                ),
              ),
            ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: _logoVisible ? _logoWidth + 32 : 0,
              ),
              child: Padding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  16,
                  16,
                  _logoVisible ? _logoWidth + 26 : 16,
                  _carVisible ? carHeight + 15 : 16,
                ),
                child: SizedBox(width: double.infinity, child: widget.identity),
              ),
            ),
          ],
        ),
      );
    },
  );

  /// Keep pending or unavailable media out of layout, while the shared loader
  /// still resolves and decodes the request at the measured size.
  Widget _artwork(
    String key,
    MediaImageRequest request,
    double width,
    double aspectRatio,
    bool visible,
    ValueChanged<bool> onAvailability,
  ) => IgnorePointer(
    child: Opacity(
      opacity: visible ? 1 : 0,
      child: GvRemoteImage(
        key: ValueKey<String>(key),
        request: request,
        logicalWidth: width,
        aspectRatio: aspectRatio,
        fit: BoxFit.contain,
        decorative: true,
        showPlaceholder: false,
        borderRadius: BorderRadius.zero,
        onImageAvailabilityChanged: onAvailability,
      ),
    ),
  );
}
