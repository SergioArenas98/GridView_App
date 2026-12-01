import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../media/media_image_loader.dart';
import 'gv_remote_image.dart';

/// How much of a standing figure a portrait slot shows, as a fraction of the
/// figure's height measured from the top of the head.
enum GvPortraitFraming {
  /// Compact rows and tiles: face and shoulders.
  headShoulders(0.24),

  /// Featured rows: down to the chest.
  chest(0.34),

  /// Featured cards and Home: down to the waist.
  waistUp(0.47),

  /// Discovery tiles and wide heroes: to mid-thigh.
  threeQuarter(0.68),

  /// The whole figure.
  full(1);

  const GvPortraitFraming(this.figureFraction);

  final double figureFraction;
}

/// Resolves the image for a slot at a logical width. Called with the slot's
/// width first and, once the source proportions are known, with the width the
/// framing actually needs, so a crop never upsamples a small variant.
typedef GvPortraitResolver = MediaImageRequest? Function(double logicalWidth);

/// A transparent portrait framed for its context, scaled uniformly and never
/// distorted.
///
/// The framing is applied to the source's real proportions
/// ([MediaImageRequest.aspectRatio]): a full-length portrait (about 0.35 wide
/// per unit of height) holds the whole figure, a narrower crop is shown when
/// the slot asks for one, and a wider historical image (a waist-up or a bust)
/// is treated as already cropped, so it is shown more completely instead of
/// being enlarged further. The head stays at the top edge (after [headroom])
/// and the slot clips the rest.
///
/// When the proportions are unknown (a review override, an unmeasured
/// variant) the image is shown whole with `BoxFit.contain` — never a guessed
/// crop. A missing image leaves the slot empty for the caller's own fallback.
class GvPortraitFrame extends StatelessWidget {
  const GvPortraitFrame({
    super.key,
    required this.resolve,
    required this.framing,
    this.alignX = 0,
    this.headroom = 0,
    this.imageKey,
    this.onImageAvailabilityChanged,
  });

  final GvPortraitResolver resolve;
  final GvPortraitFraming framing;

  /// Horizontal placement of the figure in the slot, −1 (start) to 1 (end).
  final double alignX;

  /// Space kept above the head, as a fraction of the slot's height.
  final double headroom;

  /// Key for the inner [GvRemoteImage], for tests that locate the image.
  final Key? imageKey;

  final ValueChanged<bool>? onImageAvailabilityChanged;

  /// Width / height of a full-length standing portrait.
  static const double fullLengthAspect = 0.35;

  /// The fraction of a standing figure a source of [aspectRatio] holds: all of
  /// it for a full-length portrait, about a third for a square bust.
  static double sourceCoverage(double aspectRatio) =>
      (fullLengthAspect / aspectRatio).clamp(0.2, 1.0);

  /// The image size, in the slot's logical pixels, that shows [framing] of a
  /// source with [aspectRatio] in a slot of [slotHeight].
  static Size imageSizeFor({
    required double aspectRatio,
    required double slotHeight,
    required GvPortraitFraming framing,
    double headroom = 0,
  }) {
    final double visible = math.min(
      1,
      framing.figureFraction / sourceCoverage(aspectRatio),
    );
    final double height = slotHeight * (1 - headroom) / visible;
    return Size(height * aspectRatio, height);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (BuildContext context, BoxConstraints constraints) {
      final double width = constraints.maxWidth;
      final double height = constraints.maxHeight;
      final MediaImageRequest? probe = resolve(width);
      if (probe == null || !width.isFinite || !height.isFinite) {
        return const SizedBox.shrink();
      }
      final double? aspect = probe.aspectRatio;
      if (aspect == null || aspect <= 0) {
        return _image(probe, width / height, width);
      }
      final Size image = imageSizeFor(
        aspectRatio: aspect,
        slotHeight: height,
        framing: framing,
        headroom: headroom,
      );
      final MediaImageRequest request = image.width > width * 1.05
          ? resolve(image.width) ?? probe
          : probe;
      return ClipRect(
        child: OverflowBox(
          alignment: Alignment(alignX, -1),
          minWidth: image.width,
          maxWidth: image.width,
          minHeight: image.height,
          maxHeight: image.height,
          child: Transform.translate(
            offset: Offset(0, height * headroom),
            child: _image(request, aspect, image.width),
          ),
        ),
      );
    },
  );

  Widget _image(MediaImageRequest request, double aspect, double width) =>
      GvRemoteImage(
        key: imageKey,
        request: request,
        aspectRatio: aspect,
        logicalWidth: width,
        fit: BoxFit.contain,
        decorative: true,
        showPlaceholder: false,
        borderRadius: BorderRadius.zero,
        onImageAvailabilityChanged: onImageAvailabilityChanged,
      );
}
