import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/gv_primer_roles.dart';
import '../theme/gv_primer_surface.dart';
import '../theme/tokens/gv_motion.dart';
import '../theme/tokens/gv_primer_typography.dart';
import 'gv_nav_palette.dart';
import 'gv_primer_fit.dart';
import 'gv_primer_focus.dart';
import 'gv_primer_livery_cut.dart';

/// The segmented selector: the matte motorsport plate on a recessed rail
/// (Standings championship, Explore category).
///
/// The selection is one flat steel plate with the 12° livery cut that
/// **slides** to the chosen option (200ms, a strong ease-out, interruptible,
/// instant when the platform asks for no animation), the same motion as the
/// bottom navigation.
///
/// Fit: while every label fits its share of the row the options are
/// equal-width; otherwise the selector stays **one line** and scrolls
/// horizontally, each option sized to its (selected-weight) label with a 48dp
/// touch height. Nothing stacks and text is never capped. The selected option
/// is kept in view, and a soft fade at an edge that still has options behind
/// it says there is more to scroll to.
///
/// Semantics: each option is a button with the selected flag; each is a Tab /
/// D-pad stop; Enter and Space select.
class GvPrimerSegmentedControl extends StatefulWidget {
  const GvPrimerSegmentedControl({
    super.key,
    required this.segments,
    required this.selectedIndex,
    required this.onChanged,
    this.optionPadding = 12,
  }) : assert(segments.length >= 2);

  final List<String> segments;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  /// Horizontal padding inside each equal-width option: 12 (Standings) or 10
  /// (Explore).
  final double optionPadding;

  static const double _fontSize = 15;
  static const double _scrollPadding = 14;
  static const double _optionHeight = 48;
  static const double _railPadding = 2;
  static const double _edgeFade = 24;

  @override
  State<GvPrimerSegmentedControl> createState() =>
      _GvPrimerSegmentedControlState();
}

class _GvPrimerSegmentedControlState extends State<GvPrimerSegmentedControl> {
  final ScrollController _scroll = ScrollController();
  late List<GlobalKey> _keys = _makeKeys();

  /// Whether options lie beyond the leading / trailing edge of the line.
  final ValueNotifier<({bool before, bool after})> _more =
      ValueNotifier<({bool before, bool after})>((before: false, after: false));

  List<GlobalKey> _makeKeys() => <GlobalKey>[
    for (int i = 0; i < widget.segments.length; i++) GlobalKey(),
  ];

  @override
  void initState() {
    super.initState();
    _reveal(animate: false);
  }

  @override
  void didUpdateWidget(GvPrimerSegmentedControl oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.segments.length != widget.segments.length) {
      _keys = _makeKeys();
    }
    if (oldWidget.selectedIndex != widget.selectedIndex) _reveal();
  }

  @override
  void dispose() {
    _scroll.dispose();
    _more.dispose();
    super.dispose();
  }

  /// Keeps the selected option centred once the line is laid out, moving with
  /// the plate (and at once on first build or without animation).
  void _reveal({bool animate = true}) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scroll.hasClients) return;
        final BuildContext? target = _keys[widget.selectedIndex].currentContext;
        if (target == null) return;
        Scrollable.ensureVisible(
          target,
          alignment: 0.5,
          duration: animate
              ? GvMotion.of(context, GvMotion.medium)
              : Duration.zero,
          curve: GvMotion.out,
        );
      });

  bool _onMetrics(ScrollMetrics m) {
    final ({bool before, bool after}) next = (
      before: m.extentBefore > 1,
      after: m.extentAfter > 1,
    );
    if (next != _more.value) _more.value = next;
    return false;
  }

  double _labelWidth(
    BuildContext context,
    String label,
    double wdth,
    TextScaler scaler,
  ) {
    final TextPainter painter = TextPainter(
      text: TextSpan(
        text: label,
        // Merged over the inherited style so the measure carries the same
        // letter spacing as the rendered label.
        style: DefaultTextStyle.of(context).style.merge(
          GvPrimerTypography.archivo(
            size: GvPrimerSegmentedControl._fontSize,
            weight: 800,
            width: wdth,
            height: 1.2,
          ),
        ),
      ),
      textDirection: Directionality.of(context),
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final double w = painter.width;
    painter.dispose();
    return w;
  }

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final GvNavPalette palette = GvNavPalette.of(roles);
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final Duration motion = GvMotion.of(context, GvMotion.medium);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double inner =
            constraints.maxWidth - 2 * GvPrimerSegmentedControl._railPadding;
        final int count = widget.segments.length;
        final GvPrimerFit fit = gvPrimerChooseFit(
          labels: widget.segments,
          fontSize: GvPrimerSegmentedControl._fontSize,
          maxLabelWidth: inner / count - 2 * widget.optionPadding,
          textScaler: scaler,
        );
        final bool scrolling = fit == GvPrimerFit.stacked;
        final double wdth = scrolling ? 100 : gvPrimerFitWidth(fit);
        final double padding = scrolling
            ? GvPrimerSegmentedControl._scrollPadding
            : widget.optionPadding;
        // Every option's width is known up front, so the plate can slide on
        // one line: equal shares, or each label at its heaviest weight (so
        // selecting never shifts a neighbour).
        final List<double> widths = <double>[
          for (final String s in widget.segments)
            scrolling
                ? math.max(
                    GvPrimerSegmentedControl._optionHeight,
                    _labelWidth(context, s, wdth, scaler) + 2 * padding,
                  )
                : inner / count,
        ];
        double start = 0;
        for (int i = 0; i < widget.selectedIndex; i++) {
          start += widths[i];
        }
        final Widget line = Stack(
          children: <Widget>[
            AnimatedPositionedDirectional(
              duration: motion,
              curve: GvMotion.out,
              start: start,
              top: 0,
              bottom: 0,
              width: widths[widget.selectedIndex],
              child: DecoratedBox(
                key: const ValueKey<String>('selector-plate'),
                decoration: ShapeDecoration(
                  color: palette.plate,
                  shape: const GvLiveryCut(radius: 6),
                ),
              ),
            ),
            Row(
              children: <Widget>[
                for (int i = 0; i < count; i++)
                  SizedBox(
                    width: widths[i],
                    child: _Option(
                      key: _keys[i],
                      label: widget.segments[i],
                      selected: i == widget.selectedIndex,
                      palette: palette,
                      roles: roles,
                      width: wdth,
                      padding: padding,
                      motion: motion,
                      onTap: () => widget.onChanged(i),
                    ),
                  ),
              ],
            ),
          ],
        );
        final Widget body = scrolling
            ? _ScrollingLine(
                controller: _scroll,
                more: _more,
                onMetrics: _onMetrics,
                fade: palette.rail,
                child: line,
              )
            : line;
        return DecoratedBox(
          decoration: BoxDecoration(
            color: palette.rail,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: roles.line.subtle),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: Padding(
              padding: const EdgeInsets.all(
                GvPrimerSegmentedControl._railPadding,
              ),
              child: body,
            ),
          ),
        );
      },
    );
  }
}

/// The single scrolling line, with a soft fade on an edge that still has
/// options behind it.
class _ScrollingLine extends StatelessWidget {
  const _ScrollingLine({
    required this.controller,
    required this.more,
    required this.onMetrics,
    required this.fade,
    required this.child,
  });

  final ScrollController controller;
  final ValueNotifier<({bool before, bool after})> more;
  final bool Function(ScrollMetrics) onMetrics;
  final Color fade;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final Duration hint = GvMotion.of(context, GvMotion.fast);
    Widget edge({required bool leading, required bool shown}) =>
        PositionedDirectional(
          start: leading ? 0 : null,
          end: leading ? null : 0,
          top: 0,
          bottom: 0,
          width: GvPrimerSegmentedControl._edgeFade,
          child: IgnorePointer(
            child: AnimatedOpacity(
              duration: hint,
              opacity: shown ? 1 : 0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: AlignmentDirectional(leading ? -1 : 1, 0),
                    end: AlignmentDirectional(leading ? 1 : -1, 0),
                    colors: <Color>[fade, fade.withValues(alpha: 0)],
                  ),
                ),
              ),
            ),
          ),
        );
    return Stack(
      children: <Widget>[
        NotificationListener<ScrollMetricsNotification>(
          onNotification: (ScrollMetricsNotification n) => onMetrics(n.metrics),
          child: NotificationListener<ScrollNotification>(
            onNotification: (ScrollNotification n) => onMetrics(n.metrics),
            child: SingleChildScrollView(
              key: const ValueKey<String>('selector-scroll'),
              controller: controller,
              scrollDirection: Axis.horizontal,
              child: child,
            ),
          ),
        ),
        // The fades cover exactly the line the scroll view laid out.
        Positioned.fill(
          child: ValueListenableBuilder<({bool before, bool after})>(
            valueListenable: more,
            builder: (BuildContext context, ({bool before, bool after}) m, _) =>
                Stack(
                  children: <Widget>[
                    edge(leading: true, shown: m.before),
                    edge(leading: false, shown: m.after),
                  ],
                ),
          ),
        ),
      ],
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    super.key,
    required this.label,
    required this.selected,
    required this.palette,
    required this.roles,
    required this.width,
    required this.padding,
    required this.motion,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final GvNavPalette palette;
  final GvPrimerRoles roles;
  final double width;
  final double padding;
  final Duration motion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TextStyle style = GvPrimerTypography.archivo(
      size: GvPrimerSegmentedControl._fontSize,
      weight: selected ? 800 : 600,
      width: width,
      height: 1.2,
    ).copyWith(color: selected ? palette.onPlate : palette.idle);
    return GvPrimerFocusTarget(
      selected: selected,
      onActivate: onTap,
      geometry: GvPrimerFocusGeometry.selector,
      ringColor: roles.text.primary,
      backingSurface: palette.rail,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: GvPrimerSegmentedControl._optionHeight,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: padding, vertical: 8),
          child: Center(
            // Only the colour eases; the weight switches at once (no text
            // is laid out again on every frame of the slide).
            child: TweenAnimationBuilder<Color?>(
              tween: ColorTween(end: style.color),
              duration: motion,
              curve: GvMotion.out,
              builder: (BuildContext context, Color? color, Widget? _) => Text(
                label,
                maxLines: 1,
                softWrap: false,
                textAlign: TextAlign.center,
                style: style.copyWith(color: color),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
