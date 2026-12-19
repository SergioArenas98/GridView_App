import 'package:flutter/widgets.dart';

/// Whether the reader's text is larger than the default size.
bool hasLargeText(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(10) > 10.01;

/// Scales [child] down to fit the width it is given, but only when the
/// reader's text is larger than the default.
///
/// Red Horizon places some text in fixed-size regions (session passes, cover
/// lines). At the default size the approved rendering is kept exactly; at a
/// large text size the text shrinks to fit instead of clipping, wrapping or
/// running into its neighbour.
class LargeTextFit extends StatelessWidget {
  const LargeTextFit({
    super.key,
    required this.child,
    this.alignment = AlignmentDirectional.centerStart,
  });

  final Widget child;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) => hasLargeText(context)
      ? FittedBox(fit: BoxFit.scaleDown, alignment: alignment, child: child)
      : child;
}
