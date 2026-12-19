import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../../../../../core/theme/red_horizon/red_horizon.dart';
import 'cover_kit.dart';

/// The choreography of the next-session readout and the Weekend action as the
/// cover collapses. They are one continuous element: they travel from the
/// foot of the expanded cover to their place in the race bar, and what must
/// change on the way changes smoothly, in windows of the scroll [progress].
///
/// - [eased] moves and sizes everything, on the curve the race name uses, so
///   the title and the readout read as one transformation.
/// - The countdown (`IN 11 DAYS`) fades, then its space closes, by 30%.
/// - The session's name becomes its code (`PRACTICE 1` to `FP1`) from 30% to
///   62%, its width following.
/// - The `Weekend` word fades, then its space closes on the arrow, by 34%.
///   The arrow keeps moving.
class ReadoutMotion {
  const ReadoutMotion({required this.progress, required this.roomy});

  /// Scroll progress, 0 expanded to 1 at the resting bar.
  final double progress;

  /// 0 in the minimum bar, up to 1 in the roomiest resting bar.
  final double roomy;

  double get eased => Curves.easeInOutCubic.transform(progress);

  static double _window(double t, double from, double to) =>
      ((t - from) / (to - from)).clamp(0.0, 1.0);

  static double _ease(double t, double from, double to) =>
      1 - Curves.easeInOut.transform(_window(t, from, to));

  /// The countdown fades over the first 14%, then its space closes.
  double get countdownFade => _ease(progress, 0, .14);
  double get countdown => _ease(progress, .08, .3);

  /// 0 for the session's name, 1 for its code.
  double get word => Curves.easeInOut.transform(_window(progress, .3, .62));

  /// The `Weekend` word fades over the first 16%, then its space closes on
  /// the arrow, which keeps moving.
  double get weekendFade => _ease(progress, 0, .16);
  double get weekend => _ease(progress, .1, .34);

  /// Nominal sizes, expanded to resting bar. The bar's are the baseline's.
  static const labelExpanded = 9.5, timeExpanded = 20.0;
  double get labelBar => 9 + 1.5 * roomy;
  double get timeBar => 13 + 3 * roomy;

  /// The label's line and the session time's line in the resting bar, and the
  /// gap between them there, for the current text scale.
  double barBlock(TextScaler scaler) =>
      scaler.scale(labelBar + .65) * 1.2 +
      3 +
      scaler.scale(timeBar + .65) * 1.2;
}

/// `NEXT · PRACTICE 1   IN 11 DAYS` becoming `NEXT · FP1`.
class ReadoutLabel extends StatelessWidget {
  const ReadoutLabel({super.key, required this.facts, required this.motion});

  final CoverFacts facts;
  final ReadoutMotion motion;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final type = context.type;
    final e = motion.eased;
    final focus = facts.focus;
    final accent = TextStyle.lerp(
      type.label(ReadoutMotion.labelExpanded, color: p.filmAccent, tracking: 1),
      type.label(motion.labelBar, color: p.filmAccent, tracking: .9),
      e,
    )!;
    final soft = type.label(
      ReadoutMotion.labelExpanded,
      color: coverSoft,
      tracking: .9,
    );
    final countdown = motion.countdown;
    return Semantics(
      label: [
        facts.focusWord,
        if (focus != null) facts.name(focus),
        if (facts.countdown.isNotEmpty) facts.countdown,
      ].join(', '),
      child: ExcludeSemantics(
        // Scales down only when large text would overflow its slot.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                focus == null ? facts.focusWord : '${facts.focusWord}  ·  ',
                style: accent,
                maxLines: 1,
                softWrap: false,
              ),
              if (focus != null)
                WordSwap(
                  from: facts.name(focus).toUpperCase(),
                  to: sessionCode(focus),
                  t: motion.word,
                  style: accent,
                ),
              if (countdown > 0 && facts.countdown.isNotEmpty)
                Fold(
                  open: countdown,
                  fade: motion.countdownFade,
                  child: Text(
                    '   ${facts.countdown.toUpperCase()}',
                    style: soft,
                    maxLines: 1,
                    softWrap: false,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// `Fri 12:30 EDT`, from the readout's large time to the bar's.
class ReadoutTime extends StatelessWidget {
  const ReadoutTime({super.key, required this.facts, required this.motion});

  final CoverFacts facts;
  final ReadoutMotion motion;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final e = motion.eased;
    final focus = facts.focus;
    if (facts.when(focus).isEmpty) return const SizedBox.shrink();
    final secondary = facts.secondTime(focus);
    final bar = type.timing(motion.timeBar, color: coverWhite);
    final time = TextStyle.lerp(
      type.timing(ReadoutMotion.timeExpanded, color: coverWhite),
      bar,
      e,
    )!;
    final zone = TextStyle.lerp(type.label(10, color: coverSoft), bar, e)!;
    // Two spaces at the label's size become the bar's one space at its size.
    final gap = TextStyle.lerp(
      type.label(10, color: coverSoft),
      bar.copyWith(fontSize: (bar.fontSize ?? 13) / 2),
      e,
    )!;
    return Semantics(
      label: facts.when(focus),
      child: ExcludeSemantics(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: focus == null
                      ? facts.when(null)
                      : '${facts.day(focus)} ${facts.time(focus)}',
                  style: time,
                ),
                if (focus != null && facts.zone(focus).isNotEmpty) ...[
                  TextSpan(text: '  ', style: gap),
                  TextSpan(text: facts.zone(focus), style: zone),
                ],
                if (secondary != null)
                  TextSpan(text: '  ·  $secondary', style: zone),
              ],
            ),
            maxLines: 1,
            softWrap: false,
          ),
        ),
      ),
    );
  }
}

/// The route into the race weekend. Expanded it is words and an arrow with no
/// container; the word folds away as the action travels, and the arrow
/// becomes the race bar's. Always one 48 dp target.
class WeekendAction extends StatelessWidget {
  const WeekendAction({super.key, required this.onOpen, required this.motion});

  final VoidCallback onOpen;
  final ReadoutMotion motion;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final e = motion.eased;
    final word = motion.weekend;
    final arrow = Icon(
      Icons.arrow_forward_rounded,
      size: lerpDouble(18, 24, e),
      color: Color.lerp(p.filmAccent, coverWhite, e),
    );
    Widget action = Semantics(
      key: const ValueKey<String>('home-hero-open'),
      button: true,
      label: e < .5 ? 'Weekend' : 'Race weekend',
      excludeSemantics: true,
      onTap: onOpen,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onOpen,
          borderRadius: SurfaceCorner.button.circular,
          splashColor: coverWhite.withValues(alpha: .18),
          highlightColor: coverWhite.withValues(alpha: .08),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: Padding(
              padding: EdgeInsets.only(
                left: lerpDouble(10, 12, e)!,
                right: lerpDouble(2, 12, e)!,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (word > 0)
                    Fold(
                      open: word,
                      fade: motion.weekendFade,
                      alignment: Alignment.centerRight,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Text(
                          'Weekend',
                          style: context.type.control(13, color: coverWhite),
                          maxLines: 1,
                          softWrap: false,
                        ),
                      ),
                    ),
                  arrow,
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (e >= .5) action = Tooltip(message: 'Race weekend', child: action);
    return action;
  }
}

/// Two words that trade places: the first fades out as the width moves to the
/// second's, then the second fades in. The line does not jump.
class WordSwap extends StatelessWidget {
  const WordSwap({
    super.key,
    required this.from,
    required this.to,
    required this.t,
    required this.style,
  });

  final String from, to;
  final double t;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    Size measure(String text) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final size = painter.size;
      painter.dispose();
      return size;
    }

    final a = measure(from), b = measure(to);
    // The two overlap through the middle, so the line never goes blank.
    final out = (1 - t / .75).clamp(0.0, 1.0);
    final into = ((t - .25) / .75).clamp(0.0, 1.0);
    Widget word(String text, double opacity) => Opacity(
      opacity: opacity,
      child: OverflowBox(
        alignment: Alignment.centerLeft,
        minWidth: 0,
        maxWidth: double.infinity,
        child: Text(text, style: style, maxLines: 1, softWrap: false),
      ),
    );
    return SizedBox(
      width: lerpDouble(a.width, b.width, t),
      height: lerpDouble(a.height, b.height, t),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (out > 0) Positioned.fill(child: word(from, out)),
          if (into > 0) Positioned.fill(child: word(to, into)),
        ],
      ),
    );
  }
}

/// Folds [child] away to nothing along its width, after it has faded.
class Fold extends StatelessWidget {
  const Fold({
    super.key,
    required this.open,
    required this.fade,
    required this.child,
    this.alignment = Alignment.centerLeft,
  });

  final double open, fade;
  final Widget child;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => ClipRect(
    child: Align(
      alignment: alignment,
      widthFactor: open,
      // [fade] reaches 0 before [open] starts to close: no clipped fragments.
      child: Opacity(opacity: fade, child: child),
    ),
  );
}
