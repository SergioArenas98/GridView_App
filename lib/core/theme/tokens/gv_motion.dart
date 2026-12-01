import 'package:flutter/widgets.dart';

/// Animation durations and curves. Motion is short, interruptible and tied to
/// a state change (GridView_UI_UX_Design.md section 13; the motion
/// specification in `docs/art-direction/GridView_Motion_Spec_v1.md`).
///
/// A deliberately small set:
///
/// * [press] / [release]: pressed feedback. In is immediate, out eases away.
/// * [fast]: small state changes (a caption, a fade of a newly decoded image,
///   a scroll-edge hint).
/// * [medium]: selection indicators and the scroll that keeps a selection in
///   view.
/// * [slow]: the only looping pulse left (loading placeholders), which stands
///   still under reduced motion.
abstract final class GvMotion {
  static const Duration press = Duration(milliseconds: 100);
  static const Duration release = Duration(milliseconds: 140);
  static const Duration fast = Duration(milliseconds: 120);
  static const Duration medium = Duration(milliseconds: 200);
  static const Duration slow = Duration(milliseconds: 320);

  /// A strong ease-out: the response starts at once and settles gently. The
  /// curve for everything that answers a touch.
  static const Curve out = Cubic(0.23, 1, 0.32, 1);

  static const Curve standard = Curves.easeInOutCubic;
  static const Curve emphasized = Curves.easeOutCubic;
  static const Curve exit = Curves.easeInCubic;

  /// [duration], or [Duration.zero] when the platform asks for no animation
  /// (Android's "Remove animations", Flutter's `disableAnimations`). State
  /// changes still happen at once; only the movement between them goes.
  static Duration of(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}
