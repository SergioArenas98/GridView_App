import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/media/media_image_loader.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../shared/presentation/visual_expression.dart';
import '../../../standings/presentation/widgets/standings_card_frame.dart'
    show StandingsLiverySurface;

/// One circuit in the Explore circuits collection (discovery level): the
/// permanent identity — name, place, lap length — beside the season's verified
/// layout, set in a technical frame of corner marks.
///
/// The layout keeps its own proportions and embedded annotations; nothing is
/// cropped or recoloured. On narrow cards or at large text it moves under the
/// copy at full width rather than shrinking. Without a verified layout (a
/// historical season, a missing image) the card keeps only its copy, with the
/// length on the trailing edge. The season's Grand Prix stays in the spoken
/// label only: the card shows the circuit, not the event.
class ExploreCircuitTile extends StatefulWidget {
  const ExploreCircuitTile({
    super.key,
    required this.name,
    required this.semanticLabel,
    required this.onOpen,
    this.location,
    this.length,
    this.layout,
    this.layoutLabel,
  });

  final String name;
  final String? location;

  /// The formatted lap length ("7.004 km").
  final String? length;
  final MediaImageRequest? layout;

  /// The informative image label, announced once the layout has decoded.
  final String? layoutLabel;
  final String semanticLabel;
  final VoidCallback onOpen;

  /// The largest layout width, for sizing the catalog request.
  static const double layoutMaxWidth = 340;

  /// Width / height of the season layouts in the catalog (16:9).
  static const double layoutAspect = 16 / 9;

  @override
  State<ExploreCircuitTile> createState() => _ExploreCircuitTileState();
}

class _ExploreCircuitTileState extends State<ExploreCircuitTile> {
  bool _visible = false;

  @override
  void didUpdateWidget(ExploreCircuitTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.layout?.cacheKey != widget.layout?.cacheKey) {
      _visible = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final Color ink = roles.text.primary;
    final MediaImageRequest? layout = widget.layout;
    final String? label = _visible ? widget.layoutLabel : null;
    return GvPrimerFocusTarget(
      semanticLabel: label == null
          ? widget.semanticLabel
          : '${widget.semanticLabel}, $label',
      role: GvPrimerTargetRole.link,
      onActivate: widget.onOpen,
      geometry: GvPrimerFocusGeometry.leaderRow,
      ringColor: ink,
      pressedColor: roles.state.pressedRow,
      child: ExcludeSemantics(
        child: StandingsLiverySurface(
          palette: expressionPalette(
            roles,
            circuitTone,
            GvExpression.discovery,
          ),
          focalPoint: layout == null
              ? const Alignment(0.86, -0.4)
              : const Alignment(0.55, 0.05),
          focalGlowStrength: layout == null ? 0.4 : (_visible ? 0.8 : 0.5),
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints c) {
              final TextScaler scaler = MediaQuery.textScalerOf(context);
              final bool narrow = c.maxWidth < 320;
              final double side = math.min(
                ExploreCircuitTile.layoutMaxWidth,
                c.maxWidth * (narrow ? 0.5 : 0.54),
              );
              // Beside the copy while it keeps a readable column (also on
              // 320dp phones); below it, at full width, only at large text.
              final bool beside =
                  c.maxWidth - side - 30 >= scaler.scale(narrow ? 108 : 128);
              final Widget? map = layout == null
                  ? null
                  : _frame(roles, beside ? side : c.maxWidth - 28, layout);
              final double nameSize = beside && narrow ? 18 : 21;
              // A long name (more than two lines in the column left beside
              // the layout) takes the full width instead, with the length and
              // the layout on one row below it.
              final double copyWidth = c.maxWidth - 15 - 10 - side - 6;
              final bool longName =
                  beside &&
                  map != null &&
                  _nameLines(context, nameSize, copyWidth) > 2;
              final Widget copy = _copy(
                roles,
                compact: layout == null,
                nameSize: nameSize,
                showLength: !longName,
              );
              if (map == null) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(15, 13, 15, 13),
                  child: copy,
                );
              }
              if (longName) {
                return Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(15, 13, 10, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      copy,
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: <Widget>[
                          if (widget.length != null) _lengthText(roles),
                          const Spacer(),
                          map,
                        ],
                      ),
                    ],
                  ),
                );
              }
              if (beside) {
                return Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(15, 13, 10, 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      Expanded(child: copy),
                      const SizedBox(width: 6),
                      map,
                    ],
                  ),
                );
              }
              return Padding(
                padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[copy, const SizedBox(height: 10), map],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  /// Name, place and length; without a layout the length moves to the
  /// trailing edge so the compact card stays balanced.
  /// How many lines the name takes in a column of [width].
  int _nameLines(BuildContext context, double nameSize, double width) {
    final TextPainter painter = TextPainter(
      text: TextSpan(
        text: widget.name,
        style: GvExpressionType.display(nameSize),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: width);
    final int lines = painter.computeLineMetrics().length;
    painter.dispose();
    return lines;
  }

  Widget _lengthText(GvPrimerRoles roles) => Text(
    widget.length!,
    key: const ValueKey<String>('explore-row-fig'),
    style: GvExpressionType.figure(
      19,
      weight: 640,
    ).copyWith(color: roles.text.primary, height: 1.1),
  );

  Widget _copy(
    GvPrimerRoles roles, {
    required bool compact,
    double nameSize = 21,
    bool showLength = true,
  }) {
    final Color ink = roles.text.primary;
    final Color meta = expressionMeta(roles);
    final Widget identity = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          widget.name,
          key: const ValueKey<String>('explore-row-name'),
          style: GvExpressionType.display(nameSize).copyWith(color: ink),
        ),
        if (widget.location case final String place) ...<Widget>[
          const SizedBox(height: 4),
          Text(place, style: GvExpressionType.meta(13).copyWith(color: meta)),
        ],
      ],
    );
    final Widget? length = widget.length == null || !showLength
        ? null
        : _lengthText(roles);
    if (compact && length != null) {
      // The length trails the name only while the name keeps a readable
      // column beside it (measured); otherwise it follows the place.
      return LayoutBuilder(
        builder: (BuildContext context, BoxConstraints c) {
          final double lengthWidth = measureTextWidth(
            context,
            widget.length!,
            GvExpressionType.figure(19, weight: 640),
          );
          final bool trailing =
              c.maxWidth - lengthWidth - 12 >=
              MediaQuery.textScalerOf(context).scale(130);
          if (!trailing) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[identity, const SizedBox(height: 8), length],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Expanded(child: identity),
              const SizedBox(width: 12),
              length,
            ],
          );
        },
      );
    }
    if (compact) return identity;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        identity,
        if (length != null) ...<Widget>[const SizedBox(height: 10), length],
      ],
    );
  }

  /// The layout in a technical frame: corner marks at the image bounds.
  Widget _frame(GvPrimerRoles roles, double width, MediaImageRequest layout) {
    final double ratio = layout.aspectRatio ?? ExploreCircuitTile.layoutAspect;
    return SizedBox(
      key: const ValueKey<String>('explore-row-media'),
      width: width,
      height: width / ratio,
      child: CustomPaint(
        foregroundPainter: _CornerMarks(
          color: roles.text.primary.withValues(alpha: _visible ? 0.28 : 0),
        ),
        child: Opacity(
          opacity: _visible ? 1 : 0,
          child: GvRemoteImage(
            key: ValueKey<String>(layout.cacheKey),
            request: layout,
            aspectRatio: ratio,
            logicalWidth: width,
            fit: BoxFit.contain,
            decorative: true,
            showPlaceholder: false,
            borderRadius: BorderRadius.zero,
            onImageAvailabilityChanged: (bool v) {
              if (v != _visible) setState(() => _visible = v);
            },
          ),
        ),
      ),
    );
  }
}

/// Four corner marks, as on a technical drawing.
class _CornerMarks extends CustomPainter {
  const _CornerMarks({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (color.a == 0) return;
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    const double arm = 8;
    final double w = size.width;
    final double h = size.height;
    final Path path = Path()
      ..moveTo(0, arm)
      ..lineTo(0, 0)
      ..lineTo(arm, 0)
      ..moveTo(w - arm, 0)
      ..lineTo(w, 0)
      ..lineTo(w, arm)
      ..moveTo(w, h - arm)
      ..lineTo(w, h)
      ..lineTo(w - arm, h)
      ..moveTo(arm, h)
      ..lineTo(0, h)
      ..lineTo(0, h - arm);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_CornerMarks oldDelegate) => oldDelegate.color != color;
}
