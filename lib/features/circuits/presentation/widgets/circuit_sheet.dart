import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/media/media_image_loader.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../home/presentation/widgets/home_primer_parts.dart'
    show homeLinkColor;
import '../../../shared/presentation/visual_expression.dart';
import '../../../standings/presentation/widgets/standings_card_frame.dart'
    show StandingsLiverySurface;

/// The circuit's editorial hero: the permanent identity (name, place) above
/// the season's verified layout at its own proportions, framed by
/// registration marks and captioned with the season it belongs to, on a
/// localized steel-blue glow. Without a layout the hero is the identity alone.
class CircuitSheet extends StatelessWidget {
  const CircuitSheet({
    super.key,
    required this.name,
    required this.layoutLabel,
    required this.layout,
    this.location,
    this.layoutCaption,
  });

  final String name;
  final String? location;
  final String layoutLabel;

  /// Marks the layout as season context ("2026 season"), apart from the
  /// circuit's permanent identity above it.
  final String? layoutCaption;
  final MediaImageRequest? Function(BuildContext context, double width) layout;

  static const double nameMaxEm = 14;
  static const int unbrokenHyphenatedMax = 18;
  static const int balanceMaxLines = 6;

  static bool isNarrow(double contentWidth, TextScaler scaler) =>
      contentWidth <= GvPrimerLayout.containerEm(scaler, 21);

  /// Keeps short names like Spa-Francorchamps together on one line.
  static String keepShortHyphenatedWords(
    String value, {
    bool Function(String)? fits,
  }) => value.splitMapJoin(
    RegExp(r'\S+'),
    onMatch: (Match match) {
      final String word = match[0]!;
      if (!word.contains('-') ||
          word.length > unbrokenHyphenatedMax ||
          fits?.call(word) == false) {
        return word;
      }
      return word.replaceAll('-', '-\u2060');
    },
  );

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        GvPrimerLayout.gutter,
        12,
        GvPrimerLayout.gutter,
        0,
      ),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double width = constraints.maxWidth;
          final TextScaler scaler = MediaQuery.textScalerOf(context);
          const double titleInset = 16;
          const double mapInset = CircuitMediaFrame.horizontalInset;
          final MediaImageRequest? request = layout(
            context,
            width - 2 * mapInset,
          );
          return Semantics(
            key: const ValueKey<String>('circuit-sheet'),
            container: true,
            explicitChildNodes: true,
            child: StandingsLiverySurface(
              palette: expressionPalette(
                roles,
                circuitTone,
                GvExpression.editorial,
              ),
              focalPoint: request == null
                  ? const Alignment(0.86, -0.4)
                  : const Alignment(0.1, 0.45),
              focalGlowStrength: request == null ? 0.45 : 0.8,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      titleInset,
                      18,
                      titleInset,
                      // Constant: absent, pending and failed art never move
                      // the page; the decoded frame brings its own spacing.
                      16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        _name(
                          context,
                          roles,
                          scaler,
                          width - 2 * titleInset,
                          isNarrow(width, scaler),
                        ),
                        if (location case final String place) ...<Widget>[
                          const SizedBox(height: 8),
                          Text(
                            place,
                            key: const ValueKey<String>(
                              'circuit-sheet-location',
                            ),
                            style: GvExpressionType.meta(
                              15,
                            ).copyWith(color: expressionMeta(roles)),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (request != null)
                    CircuitMediaFrame(
                      key: ValueKey<String>(request.cacheKey),
                      request: request,
                      width: width - 2 * mapInset,
                      label: layoutLabel,
                      caption: layoutCaption,
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _name(
    BuildContext context,
    GvPrimerRoles roles,
    TextScaler scaler,
    double content,
    bool narrow,
  ) {
    final double size = narrow
        ? GvPrimerTypography.cappedSize(scaler, 34, 36)
        : GvPrimerTypography.cappedSize(scaler, 40, 44);
    final TextStyle style = GvPrimerTypography.archivo(
      size: size,
      weight: 820,
      width: 72,
      height: 0.98,
    ).copyWith(letterSpacing: -0.012 * size, color: roles.text.primary);
    final TextStyle measuredStyle = DefaultTextStyle.of(
      context,
    ).style.merge(style);
    final TextDirection direction = Directionality.of(context);
    final String shown = keepShortHyphenatedWords(
      name,
      fits: (String word) {
        final TextPainter painter = TextPainter(
          text: TextSpan(text: word, style: measuredStyle),
          textDirection: direction,
        )..layout();
        final bool fits = painter.width <= content;
        painter.dispose();
        return fits;
      },
    );
    final double box = balancedWidth(
      shown,
      measuredStyle,
      math.min(content, nameMaxEm * size),
    );
    return Align(
      alignment: Alignment.centerLeft,
      child: SizedBox(
        width: box,
        child: Semantics(
          container: true,
          header: true,
          child: Text(
            shown,
            key: const ValueKey<String>('circuit-sheet-name'),
            semanticsLabel: name,
            textScaler: TextScaler.noScaling,
            style: style,
          ),
        ),
      ),
    );
  }

  /// The width `text-wrap: balance` gives [text] in [style] within
  /// [maxWidth]: the narrowest box that keeps the greedy line count (up to
  /// [balanceMaxLines] lines). The same rule as the Team banner name
  /// (Step 55C.10), kept local so the Circuit feature does not depend on
  /// the Team feature.
  static double balancedWidth(String text, TextStyle style, double maxWidth) {
    if (maxWidth <= 0) return 0;
    int linesAt(double width) {
      final TextPainter painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: TextDirection.ltr,
        textScaler: TextScaler.noScaling,
      )..layout(maxWidth: width);
      final int lines = painter.computeLineMetrics().length;
      painter.dispose();
      return lines;
    }

    final int target = linesAt(maxWidth);
    if (target <= 1 || target > balanceMaxLines) return maxWidth;
    // Never narrower than the longest unbreakable word (words are split at
    // whitespace; a word joiner keeps "Spa-Francorchamps" one word): CSS
    // balancing never breaks inside a word, while a too-narrow Flutter box
    // would split it between characters.
    double longest = 0;
    for (final String word in text.split(RegExp(r'\s+'))) {
      if (word.isEmpty) continue;
      final TextPainter painter = TextPainter(
        text: TextSpan(text: word, style: style),
        textDirection: TextDirection.ltr,
        textScaler: TextScaler.noScaling,
      )..layout();
      longest = math.max(longest, painter.width);
      painter.dispose();
    }
    double low = math.min(maxWidth, math.max(maxWidth / target, longest));
    double high = maxWidth;
    while (high - low > 0.5) {
      final double mid = (low + high) / 2;
      if (linesAt(mid) <= target) {
        high = mid;
      } else {
        low = mid;
      }
    }
    // A hair of slack so the rendered paragraph never wraps one more time
    // than the measurement.
    return math.min(maxWidth, high.ceilToDouble() + 1);
  }
}

/// The layout at its own proportions, shown once the first frame has
/// decoded, inside registration marks with the season caption below.
/// Annotations and labels embedded in the image are never cropped or
/// recoloured.
class CircuitMediaFrame extends StatefulWidget {
  const CircuitMediaFrame({
    super.key,
    required this.request,
    required this.width,
    required this.label,
    this.caption,
  });

  static const double horizontalInset = 8;

  /// Width / height of the season layouts in the catalog (16:9).
  static const double fallbackAspect = 16 / 9;

  final MediaImageRequest request;
  final double width;
  final String label;
  final String? caption;

  @override
  State<CircuitMediaFrame> createState() => _CircuitMediaFrameState();
}

class _CircuitMediaFrameState extends State<CircuitMediaFrame>
    with AutomaticKeepAliveClientMixin<CircuitMediaFrame> {
  bool _decoded = false;

  @override
  bool get wantKeepAlive => _decoded;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final double aspectRatio =
        widget.request.aspectRatio ?? CircuitMediaFrame.fallbackAspect;
    return Offstage(
      offstage: !_decoded,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          CircuitMediaFrame.horizontalInset,
          0,
          CircuitMediaFrame.horizontalInset,
          12,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            AspectRatio(
              key: const ValueKey<String>('circuit-media-frame'),
              aspectRatio: aspectRatio,
              child: CustomPaint(
                foregroundPainter: _RegistrationMarks(
                  color: homeLinkColor(roles).withValues(alpha: 0.42),
                ),
                child: GvRemoteImage(
                  request: widget.request,
                  aspectRatio: aspectRatio,
                  logicalWidth: widget.width,
                  fit: BoxFit.contain,
                  borderRadius: BorderRadius.zero,
                  semanticLabel: widget.label,
                  showPlaceholder: false,
                  onImageAvailabilityChanged: (bool decoded) {
                    setState(() => _decoded = decoded);
                    updateKeepAlive();
                  },
                ),
              ),
            ),
            if (widget.caption case final String caption)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 8, top: 4),
                child: Text(
                  caption,
                  key: const ValueKey<String>('circuit-media-caption'),
                  style: GvExpressionType.label(
                    11.5,
                  ).copyWith(color: expressionMeta(roles)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Corner registration marks at the image bounds, as on a technical drawing.
class _RegistrationMarks extends CustomPainter {
  const _RegistrationMarks({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint mark = Paint()
      ..color = color
      ..strokeWidth = 1;
    const double arm = 9;
    final Rect r = Offset.zero & size;
    for (final Offset corner in <Offset>[
      r.topLeft,
      r.topRight,
      r.bottomLeft,
      r.bottomRight,
    ]) {
      final double dx = corner.dx < r.center.dx ? arm : -arm;
      final double dy = corner.dy < r.center.dy ? arm : -arm;
      canvas.drawLine(corner, corner.translate(dx, 0), mark);
      canvas.drawLine(corner, corner.translate(0, dy), mark);
    }
  }

  @override
  bool shouldRepaint(_RegistrationMarks old) => old.color != color;
}
