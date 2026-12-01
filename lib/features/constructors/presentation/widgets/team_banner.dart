import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../../core/media/media_image_loader.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../shared/presentation/visual_expression.dart';
import '../../../standings/presentation/widgets/standings_card_frame.dart'
    show StandingsCardPalette, StandingsLiverySurface;

/// The constructor's editorial hero: the season line, a display team name,
/// the official and stable names, then the season car across the full width
/// on a localized Focal Glow, seated on a soft contact shadow and crossed by
/// restrained 12° livery bands.
///
/// It is composed around the horizontal car rather than copied from the
/// driver hero: the car is about four and a half times wider than tall, so the
/// hero is wide and short, never padded to a portrait's height. Until a car
/// has decoded the hero keeps its compact identity composition; absent,
/// pending and failed media never move it.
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

  static const double logoWidth = 40;

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final StandingsCardPalette palette = expressionPalette(
      roles,
      teamColor,
      GvExpression.editorial,
    );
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
      42,
      56,
    );
    final Color meta = expressionMeta(roles);
    final TextStyle detail = GvExpressionType.meta(13.5).copyWith(color: meta);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Semantics(
          container: true,
          sortKey: const OrdinalSortKey(1),
          child: Text(
            season,
            key: const ValueKey<String>('team-banner-season'),
            style: GvExpressionType.meta(13).copyWith(color: meta),
          ),
        ),
        const SizedBox(height: 4),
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
            style: GvExpressionType.display(
              nameSize,
            ).copyWith(color: roles.text.primary),
          ),
        ),
        if (officialName != name) ...<Widget>[
          const SizedBox(height: 6),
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
  /// Width / height of the trimmed side-profile cars in the season catalog,
  /// used when the request does not carry the source proportions.
  static const double _carAspect = 4.5;
  static const double _logoWidth = TeamBanner.logoWidth;
  static const double _carBottom = 14;
  bool _carVisible = false;
  bool _logoVisible = false;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final bool dark = widget.palette.base.computeLuminance() < 0.2;
      final double carWidth = math.min(constraints.maxWidth - 20, 520);
      final double carHeight =
          carWidth / (widget.car?.aspectRatio ?? _carAspect);
      final double carZone = carHeight + _carBottom + 10;
      return StandingsLiverySurface(
        palette: widget.palette,
        focalPoint: _carVisible
            ? const Alignment(0.15, 0.62)
            : const Alignment(0.86, -0.3),
        focalGlowStrength: _carVisible ? 0.95 : 0.5,
        child: Stack(
          children: <Widget>[
            // Restrained 12° livery bands behind the car zone.
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: _carVisible ? carZone + 24 : 0,
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _LiveryBandsPainter(
                    color: widget.palette.edge,
                    direction: Directionality.of(context),
                  ),
                ),
              ),
            ),
            if (widget.car != null) ...<Widget>[
              // A soft contact shadow under the wheelbase seats the car.
              if (_carVisible)
                Positioned(
                  left: (constraints.maxWidth - carWidth * 0.78) / 2,
                  width: carWidth * 0.78,
                  bottom: _carBottom + 2,
                  height: 4,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: dark ? 0.55 : 0.22,
                            ),
                            blurRadius: 9,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              Positioned(
                left: 0,
                right: 0,
                bottom: _carBottom,
                height: carHeight,
                child: Center(
                  child: SizedBox(
                    width: carWidth,
                    child: _artwork(
                      'team-banner-car',
                      widget.car!,
                      carWidth,
                      widget.car!.aspectRatio ?? _carAspect,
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
            ],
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
                  18,
                  16,
                  _logoVisible ? _logoWidth + 28 : 18,
                  _carVisible ? carZone : 18,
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

/// Three parallel bands at the 12° livery angle across the trailing half of
/// the car zone, fading out at both ends. Decoration only.
class _LiveryBandsPainter extends CustomPainter {
  const _LiveryBandsPainter({required this.color, required this.direction});

  final Color color;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.save();
    if (direction == TextDirection.rtl) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final double run = GvLiveryCut.runFor(size.height);
    final Rect bounds = Offset.zero & size;
    const List<(double, double, double)> bands = <(double, double, double)>[
      // (start as a fraction of the width, band width, alpha)
      (0.56, 26, 0.16),
      (0.66, 10, 0.12),
      (0.72, 4, 0.10),
    ];
    for (final (double at, double width, double alpha) in bands) {
      final double x = size.width * at;
      final Path band = Path()
        ..moveTo(x + run, 0)
        ..lineTo(x + run + width, 0)
        ..lineTo(x + width, size.height)
        ..lineTo(x, size.height)
        ..close();
      canvas.drawPath(
        band,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              color.withValues(alpha: 0),
              color.withValues(alpha: alpha),
              color.withValues(alpha: alpha * 0.4),
            ],
            stops: const <double>[0, 0.5, 1],
          ).createShader(bounds),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LiveryBandsPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.direction != direction;
}
