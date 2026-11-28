import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../../core/media/media_image_loader.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../standings/presentation/widgets/standings_card_frame.dart';

/// The driver identity stays readable while the decorative portrait resolves.
class DriverHero extends StatelessWidget {
  const DriverHero({
    super.key,
    required this.name,
    required this.season,
    required this.portrait,
    this.team,
    this.teamColor,
    this.nationality,
    this.nationalityLabel,
    this.number,
    this.code,
  });

  final String name;
  final String season;
  final String? team;
  final Color? teamColor;
  final String? nationality;
  final String? nationalityLabel;
  final ({String label, String value})? number;
  final String? code;
  final MediaImageRequest? Function(BuildContext context, double width)
  portrait;

  static const double _inset = 16;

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
      child: LayoutBuilder(
        builder: (context, constraints) {
          final double width = constraints.maxWidth;
          final double artWidth = (width * 0.59).clamp(0.0, 290.0);
          final MediaImageRequest? request = portrait(context, artWidth);
          final bool stacked =
              width - artWidth - _inset <
              MediaQuery.textScalerOf(context).scale(112);
          return Semantics(
            key: const ValueKey<String>('driver-plate'),
            container: true,
            explicitChildNodes: true,
            child: _DriverHeroSurface(
              key: ValueKey<String?>(request?.cacheKey),
              portrait: request,
              artWidth: artWidth,
              stacked: stacked,
              palette: palette,
              heading: _heading(context, roles),
              affiliation: _affiliation(roles, palette),
              identifier: _identifier(roles),
            ),
          );
        },
      ),
    );
  }

  Widget _heading(BuildContext context, GvPrimerRoles roles) {
    final double nameSize = GvPrimerTypography.cappedSize(
      MediaQuery.textScalerOf(context),
      44,
      64,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Semantics(
          container: true,
          sortKey: const OrdinalSortKey(1),
          child: Text(
            season,
            style: GvPrimerTypography.archivo(
              size: 13,
              weight: 700,
              height: 1.25,
            ).copyWith(color: roles.text.secondary, letterSpacing: 0.3),
          ),
        ),
        const SizedBox(height: 6),
        Semantics(
          container: true,
          sortKey: const OrdinalSortKey(0),
          header: true,
          child: Text(
            name,
            key: const ValueKey<String>('driver-plate-name'),
            textScaler: TextScaler.noScaling,
            style:
                GvPrimerTypography.archivo(
                  size: nameSize,
                  weight: 850,
                  width: 76,
                  height: 1,
                ).copyWith(
                  color: roles.text.primary,
                  letterSpacing: -0.02 * nameSize,
                ),
          ),
        ),
      ],
    );
  }

  TextStyle _metadataStyle(GvPrimerRoles roles) => GvPrimerTypography.archivo(
    size: 14,
    weight: 600,
    height: 1.3,
  ).copyWith(color: roles.text.secondary);

  Widget? _affiliation(GvPrimerRoles roles, StandingsCardPalette palette) {
    if (team == null && nationality == null) return null;
    final TextStyle detail = _metadataStyle(roles);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (team case final String value) ...<Widget>[
          if (teamColor case final Color color) ...<Widget>[
            GvPrimerTeamMark(
              shape: GvPrimerTeamShape.pinstripe,
              color: color,
              surface: palette.base,
              length: 26,
            ),
            const SizedBox(height: 8),
          ],
          Semantics(
            container: true,
            sortKey: const OrdinalSortKey(2),
            child: Text(
              value,
              key: const ValueKey<String>('driver-hero-team'),
              style: GvPrimerTypography.archivo(
                size: 15,
                weight: 720,
                height: 1.25,
              ).copyWith(color: roles.text.primary),
            ),
          ),
        ],
        if (nationality case final String value) ...<Widget>[
          if (team != null) const SizedBox(height: 4),
          Semantics(
            container: true,
            sortKey: const OrdinalSortKey(3),
            label: nationalityLabel == null
                ? value
                : '$nationalityLabel: $value',
            excludeSemantics: true,
            child: Text(
              value,
              key: const ValueKey<String>('driver-plate-nationality'),
              style: detail,
            ),
          ),
        ],
      ],
    );
  }

  Widget? _identifier(GvPrimerRoles roles) {
    final ({String label, String value})? identifier = number;
    if (identifier == null && code == null) return null;
    final TextStyle detail = _metadataStyle(roles);
    return Semantics(
      key: const ValueKey<String>('driver-plate-board'),
      container: true,
      sortKey: const OrdinalSortKey(4),
      label: <String>[
        if (identifier != null) '${identifier.label} ${identifier.value}',
        ?code,
      ].join(' · '),
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (identifier != null) ...<Widget>[
            Text(identifier.label, style: detail),
            const SizedBox(height: 3),
            Text(
              identifier.value,
              key: const ValueKey<String>('driver-plate-figure'),
              style: GvPrimerTypography.archivo(
                size: 39,
                weight: 850,
                width: 96,
                height: 1,
                tabularFigures: true,
              ).copyWith(color: roles.text.primary),
            ),
          ],
          if (code case final String value) ...<Widget>[
            if (identifier != null) const SizedBox(height: 3),
            Text(
              value,
              key: const ValueKey<String>('driver-plate-code'),
              style: detail.copyWith(fontSize: 12, letterSpacing: 1.1),
            ),
          ],
        ],
      ),
    );
  }
}

/// The image slot has no layout effect until the cache or loader produces a
/// decoded frame. A new request key starts with the compact surface again.
class _DriverHeroSurface extends StatefulWidget {
  const _DriverHeroSurface({
    super.key,
    required this.portrait,
    required this.artWidth,
    required this.stacked,
    required this.palette,
    required this.heading,
    required this.affiliation,
    required this.identifier,
  });

  final MediaImageRequest? portrait;
  final double artWidth;
  final bool stacked;
  final StandingsCardPalette palette;
  final Widget heading;
  final Widget? affiliation;
  final Widget? identifier;

  @override
  State<_DriverHeroSurface> createState() => _DriverHeroSurfaceState();
}

class _DriverHeroSurfaceState extends State<_DriverHeroSurface> {
  bool _hasPortrait = false;

  Widget _metadata() {
    final Widget? affiliation = widget.affiliation;
    final Widget? identifier = widget.identifier;
    if (affiliation == null) return identifier ?? const SizedBox.shrink();
    if (identifier == null) return affiliation;
    if (!_hasPortrait && !widget.stacked) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(flex: 2, child: affiliation),
          const SizedBox(width: 16),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.topEnd,
              child: identifier,
            ),
          ),
        ],
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[affiliation, const SizedBox(height: 14), identifier],
    );
  }

  @override
  Widget build(BuildContext context) {
    const double inset = DriverHero._inset;
    final double artHeight = widget.artWidth * 1.06;
    final bool sideBySide = _hasPortrait && !widget.stacked;
    return StandingsLiverySurface(
      palette: widget.palette,
      focalPoint: _hasPortrait && widget.stacked
          ? const Alignment(0, 0.66)
          : const Alignment(0.68, 0.52),
      focalGlowStrength: _hasPortrait ? 0.95 : 0.56,
      child: Stack(
        children: <Widget>[
          if (widget.portrait != null)
            PositionedDirectional(
              end: widget.stacked ? 0 : 1,
              start: widget.stacked ? 0 : null,
              bottom: 0,
              height: artHeight,
              width: widget.stacked ? null : widget.artWidth,
              child: Center(
                child: SizedBox(
                  width: widget.artWidth,
                  height: artHeight,
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: _hasPortrait ? 1 : 0,
                      child: GvRemoteImage(
                        key: const ValueKey<String>('driver-plate-portrait'),
                        request: widget.portrait,
                        logicalWidth: widget.artWidth,
                        aspectRatio: 1 / 1.06,
                        fit: BoxFit.contain,
                        decorative: true,
                        showPlaceholder: false,
                        borderRadius: BorderRadius.zero,
                        onImageAvailabilityChanged: (available) {
                          if (available != _hasPortrait) {
                            setState(() => _hasPortrait = available);
                          }
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: inset),
                  child: widget.heading,
                ),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: sideBySide ? artHeight : 0,
                  ),
                  child: Padding(
                    padding: EdgeInsetsDirectional.fromSTEB(
                      inset,
                      14,
                      sideBySide ? widget.artWidth + 7 : inset,
                      16,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: _metadata(),
                    ),
                  ),
                ),
                if (_hasPortrait && widget.stacked) SizedBox(height: artHeight),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
