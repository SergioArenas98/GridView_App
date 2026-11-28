import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/media/media_image_loader.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../home/presentation/widgets/home_card_style.dart';
import '../../../home/presentation/widgets/home_primer_parts.dart'
    show homeLinkColor;

/// The circuit's stable name and location, with room for the complete layout.
class CircuitSheet extends StatelessWidget {
  const CircuitSheet({
    super.key,
    required this.name,
    required this.layoutLabel,
    required this.layout,
    this.location,
  });

  final String name;
  final String? location;
  final String layoutLabel;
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
    final Color steel = homeLinkColor(roles);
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
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                borderRadius: homeCardRadius,
                border: Border.all(
                  color: Color.lerp(roles.line.subtle, steel, 0.28)!,
                ),
              ),
              child: ClipRRect(
                borderRadius: homeCardRadius,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    ColoredBox(
                      color: homePanelColor(roles),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          titleInset,
                          18,
                          titleInset,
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
                                style: GvPrimerTypography.archivo(
                                  size: 15,
                                  weight: 600,
                                  height: 1.35,
                                ).copyWith(color: roles.text.secondary),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    if (request != null)
                      CircuitMediaFrame(
                        key: ValueKey<String>(request.cacheKey),
                        request: request,
                        width: width - 2 * mapInset,
                        label: layoutLabel,
                      ),
                  ],
                ),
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

/// A map panel that appears when the first image frame has decoded.
class CircuitMediaFrame extends StatefulWidget {
  const CircuitMediaFrame({
    super.key,
    required this.request,
    required this.width,
    required this.label,
  });

  static const double horizontalInset = 12;

  final MediaImageRequest request;
  final double width;
  final String label;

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
    final bool dark = roles.brightness == Brightness.dark;
    final Color steel = homeLinkColor(roles);
    const double aspectRatio = 3 / 2;
    return Offstage(
      offstage: !_decoded,
      child: AspectRatio(
        key: const ValueKey<String>('circuit-media-frame'),
        aspectRatio: aspectRatio,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF101A28) : const Color(0xFFE5EDF4),
            border: Border(
              top: BorderSide(color: steel.withValues(alpha: 0.22)),
            ),
          ),
          child: CustomPaint(
            painter: _MapBackdrop(
              plane: dark ? const Color(0xFF192B3D) : const Color(0xFFD6E3EE),
              accent: steel,
              rtl: Directionality.of(context) == TextDirection.rtl,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: CircuitMediaFrame.horizontalInset,
                vertical: 16,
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
        ),
      ),
    );
  }
}

/// The diagram surface uses the shared 12° cut and inset registration marks.
class _MapBackdrop extends CustomPainter {
  const _MapBackdrop({
    required this.plane,
    required this.accent,
    required this.rtl,
  });

  final Color plane;
  final Color accent;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    if (rtl) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final Rect panel = Offset.zero & size;
    final Rect trailing = Rect.fromLTRB(
      size.width * 0.57,
      0,
      size.width,
      size.height,
    );
    canvas.drawPath(
      const GvLiveryCut(edges: GvLiveryCutEdges.leading).getOuterPath(trailing),
      Paint()..color = plane,
    );
    canvas.drawLine(
      trailing.topLeft + Offset(GvLiveryCut.runFor(size.height), 0),
      trailing.bottomLeft,
      Paint()..color = accent.withValues(alpha: 0.16),
    );
    canvas.restore();
    canvas.drawRect(
      panel,
      Paint()
        ..shader = RadialGradient(
          radius: 0.56,
          colors: <Color>[accent.withValues(alpha: 0.13), Colors.transparent],
        ).createShader(panel),
    );
    final Rect guides = panel.deflate(10);
    final Paint mark = Paint()..color = accent.withValues(alpha: 0.34);
    for (final Offset corner in <Offset>[
      guides.topLeft,
      guides.topRight,
      guides.bottomLeft,
      guides.bottomRight,
    ]) {
      final double dx = corner.dx < panel.center.dx ? 9 : -9;
      final double dy = corner.dy < panel.center.dy ? 9 : -9;
      canvas.drawLine(corner, corner.translate(dx, 0), mark);
      canvas.drawLine(corner, corner.translate(0, dy), mark);
    }
  }

  @override
  bool shouldRepaint(_MapBackdrop old) =>
      old.plane != plane || old.accent != accent || old.rtl != rtl;
}
