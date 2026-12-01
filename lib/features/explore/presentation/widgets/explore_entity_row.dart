import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/media/media_image_loader.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../home/presentation/widgets/home_card_style.dart';
import '../../../standings/presentation/widgets/standings_card_frame.dart';

enum ExploreCardKind {
  driver(height: 132, artSize: Size(154, 154), artFraction: 0.43),
  team(height: 142, artSize: Size(208, 85), artFraction: 0.58),
  circuit(height: 130, artSize: Size(154, 88), artFraction: 0.43);

  const ExploreCardKind({
    required this.height,
    required this.artSize,
    required this.artFraction,
  });

  final double height;
  final Size artSize;
  final double artFraction;
}

/// The entity's whole-card link, with dedicated copy and illustration areas.
class ExploreEntityRow extends StatefulWidget {
  const ExploreEntityRow({
    super.key,
    required this.name,
    required this.semanticLabel,
    required this.onOpen,
    this.subtitle,
    this.supportingText,
    this.supportingLabel,
    this.figure,
    this.kind = ExploreCardKind.driver,
    this.accent,
    this.media,
    this.artLabel,
  });

  final String name;
  final String? subtitle;
  final String? supportingText;
  final String? supportingLabel;
  final String? figure;
  final ExploreCardKind kind;
  final Color? accent;
  final MediaImageRequest? media;
  final String semanticLabel;
  final String? artLabel;
  final VoidCallback onOpen;

  static const double textInset = 15;
  static const double endInset = 12;
  static const double arrowWidth = 25;

  @override
  State<ExploreEntityRow> createState() => _ExploreEntityRowState();
}

class _ExploreEntityRowState extends State<ExploreEntityRow> {
  bool _artVisible = false;

  @override
  void didUpdateWidget(ExploreEntityRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.media?.cacheKey != widget.media?.cacheKey) {
      _artVisible = false;
    }
  }

  void _reportArtwork(bool available) {
    if (_artVisible != available) setState(() => _artVisible = available);
  }

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = context.gvPrimer;
    final ExploreCardKind kind = widget.kind;
    final StandingsCardPalette palette = StandingsCardPalette(
      roles,
      widget.accent ??
          (kind == ExploreCardKind.circuit ? const Color(0xFF597D9F) : null),
    );
    final String? artLabel = _artVisible ? widget.artLabel : null;
    return GvPrimerFocusTarget(
      semanticLabel: artLabel == null
          ? widget.semanticLabel
          : '${widget.semanticLabel}, $artLabel',
      role: GvPrimerTargetRole.link,
      onActivate: widget.onOpen,
      geometry: const GvPrimerFocusGeometry(offset: -3, radius: 12),
      ringColor: roles.text.primary,
      child: ExcludeSemantics(
        child: StandingsLiverySurface(
          palette: palette,
          focalPoint: switch (kind) {
            ExploreCardKind.driver => const Alignment(0.55, 0.24),
            ExploreCardKind.team => const Alignment(0.46, 0.47),
            ExploreCardKind.circuit => const Alignment(0.61, 0.23),
          },
          focalGlowStrength: _artVisible ? 0.94 : 0.52,
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final double width = constraints.maxWidth;
              final bool stacked =
                  width < 292 ||
                  MediaQuery.textScalerOf(context).scale(23) > 33;
              final double artWidth = math.min(
                kind.artSize.width,
                width * kind.artFraction,
              );
              final double artHeight = kind == ExploreCardKind.driver
                  ? math.min(artWidth, stacked ? 100 : kind.height - 5)
                  : artWidth / kind.artSize.aspectRatio;
              final double artEnd = kind == ExploreCardKind.driver
                  ? 24
                  : ExploreEntityRow.endInset;
              final double artBottom = switch (kind) {
                ExploreCardKind.driver => 0,
                ExploreCardKind.team => 8,
                ExploreCardKind.circuit => 6,
              };
              final Widget title = Text(
                widget.name,
                key: const ValueKey<String>('explore-row-name'),
                style: GvPrimerTypography.archivo(
                  size: kind == ExploreCardKind.team ? 27 : 24,
                  weight: 830,
                  width: 86,
                  height: 1.06,
                ).copyWith(color: roles.text.primary, letterSpacing: -0.4),
              );
              final Widget copy = kind == ExploreCardKind.team
                  ? _teamCopy(
                      title: title,
                      roles: roles,
                      stacked: stacked,
                      artWidth: artWidth,
                      artDepth: artHeight + artBottom,
                    )
                  : _entityCopy(
                      title: title,
                      roles: roles,
                      palette: palette,
                      stacked: stacked,
                      artReserve: artWidth + artEnd + 6,
                      artDepth: artHeight + artBottom,
                    );
              return Stack(
                children: <Widget>[
                  if (widget.media case final MediaImageRequest request)
                    PositionedDirectional(
                      end: artEnd,
                      bottom: artBottom,
                      width: artWidth,
                      height: artHeight,
                      child: IgnorePointer(child: _artwork(request, artWidth)),
                    ),
                  copy,
                  const PositionedDirectional(
                    top: 12,
                    end: ExploreEntityRow.endInset,
                    child: HomeChevron(),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  static const double _actionInset =
      ExploreEntityRow.endInset + ExploreEntityRow.arrowWidth + 8;

  Widget _entityCopy({
    required Widget title,
    required GvPrimerRoles roles,
    required StandingsCardPalette palette,
    required bool stacked,
    required double artReserve,
    required double artDepth,
  }) {
    final bool driver = widget.kind == ExploreCardKind.driver;
    final TextStyle secondary = _secondary(roles);
    final String? figure = widget.figure;
    final String? supporting = widget.supportingText;

    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: widget.kind.height),
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          ExploreEntityRow.textInset,
          13,
          stacked ? _actionInset : artReserve,
          stacked ? artDepth + 8 : 13,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            title,
            if (widget.subtitle case final String subtitle) ...<Widget>[
              const SizedBox(height: 5),
              Text(subtitle, style: secondary),
            ],
            if (figure != null || supporting != null) ...<Widget>[
              const SizedBox(height: 9),
              Wrap(
                key: const ValueKey<String>('explore-row-fig'),
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  if (figure != null)
                    if (driver)
                      DecoratedBox(
                        decoration: ShapeDecoration(
                          color: Color.lerp(palette.base, palette.edge, 0.22),
                          shape: const GvLiveryCut(radius: 4),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          child: Text(figure, style: _figureStyle(roles, 13)),
                        ),
                      )
                    else
                      Text(figure, style: _figureStyle(roles, 17)),
                  if (supporting != null) Text(supporting, style: secondary),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _teamCopy({
    required Widget title,
    required GvPrimerRoles roles,
    required bool stacked,
    required double artWidth,
    required double artDepth,
  }) {
    final String? meta = widget.supportingText;
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: widget.kind.height),
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: ExploreEntityRow.textInset,
          top: 13,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsetsDirectional.only(end: _actionInset),
              child: title,
            ),
            Padding(
              padding: EdgeInsetsDirectional.only(
                top: 5,
                end: stacked
                    ? _actionInset
                    : artWidth + ExploreEntityRow.endInset + 8,
                bottom: stacked ? artDepth + 8 : 11,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: stacked ? 0 : artDepth - 11,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    if (widget.supportingLabel case final String label)
                      Text(label, style: _secondary(roles)),
                    if (meta != null) ...<Widget>[
                      const SizedBox(height: 3),
                      Text(meta, style: _figureStyle(roles, 15)),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _artwork(MediaImageRequest request, double width) {
    final Widget image = GvRemoteImage(
      key: ValueKey<String>(request.cacheKey),
      request: request,
      aspectRatio: widget.kind.artSize.aspectRatio,
      fit: BoxFit.contain,
      logicalWidth: width,
      borderRadius: BorderRadius.zero,
      decorative: true,
      showPlaceholder: false,
      onImageAvailabilityChanged: _reportArtwork,
    );
    final Widget cutout = widget.kind == ExploreCardKind.driver
        ? ClipRect(
            child: OverflowBox(
              alignment: Alignment.topCenter,
              minHeight: width,
              maxHeight: width,
              child: image,
            ),
          )
        : image;
    return SizedBox.expand(
      key: const ValueKey<String>('explore-row-media'),
      child: cutout,
    );
  }

  TextStyle _secondary(GvPrimerRoles roles) => GvPrimerTypography.archivo(
    size: 13,
    weight: 550,
    height: 1.27,
  ).copyWith(color: Color.lerp(roles.text.primary, roles.text.secondary, 0.78));

  TextStyle _figureStyle(GvPrimerRoles roles, double size) =>
      GvPrimerTypography.archivo(
        size: size,
        weight: 740,
        height: 1.16,
        tabularFigures: true,
      ).copyWith(color: roles.text.primary);
}
