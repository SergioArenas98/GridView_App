import 'package:flutter/widgets.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/gv_primer_livery_cut.dart';

/// The Settings selection marks.
///
/// - [SettingsSelectionMark.option] (22 × 22) is a conventional **circular
///   radio button**, because the options of a Settings preference are
///   mutually exclusive and a standard form control is recognised before it
///   is read: unselected = a 2px `text.secondary` ring; selected = a steel
///   ring holding a filled steel dot that grows in (140ms, ease-out, instant
///   when the platform asks for no animation). Never a check, which would read
///   as an independent checkbox. Selection is not colour alone: the dot, the
///   ring and the label's weight change together, and the row is a radio in
///   semantics.
/// - [SettingsSelectionMark.value] (10 × 14): the small filled steel
///   parallelogram before a current value on the root. A decorative marker,
///   not a control, so it keeps the motorsport cut.
///
/// The selected colour is the app-wide steel of links and selection, not the
/// Ember accent, which is kept for states that need attention. Sizes are
/// fixed logical pixels. The mark is decorative: the row or option carries
/// the meaning in semantics.
class SettingsSelectionMark extends StatelessWidget {
  const SettingsSelectionMark.option({super.key, required this.selected})
    : _small = false;

  const SettingsSelectionMark.value({super.key})
    : selected = true,
      _small = true;

  final bool selected;
  final bool _small;

  /// The option mark's box.
  static const Size optionSize = Size(22, 22);

  /// The current-value mark's box.
  static const Size valueSize = Size(10, 14);

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final Color steel = GvAppSurfaces.link(roles);
    if (_small) {
      return ExcludeSemantics(
        child: SizedBox.fromSize(
          size: valueSize,
          child: CustomPaint(painter: _ValueMarkPainter(fill: steel)),
        ),
      );
    }
    return ExcludeSemantics(
      child: SizedBox.fromSize(
        size: optionSize,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: selected ? 1 : 0),
          duration: GvMotion.of(context, GvMotion.release),
          curve: GvMotion.out,
          builder: (BuildContext context, double dot, Widget? _) => CustomPaint(
            painter: _RadioPainter(
              dot: dot,
              selected: selected,
              steel: steel,
              ring: roles.text.secondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _RadioPainter extends CustomPainter {
  const _RadioPainter({
    required this.dot,
    required this.selected,
    required this.steel,
    required this.ring,
  });

  final double dot;
  final bool selected;
  final Color steel;
  final Color ring;

  static const double _stroke = 2;
  static const double _dotRadius = 5.5;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = size.center(Offset.zero);
    canvas.drawCircle(
      center,
      (size.shortestSide - _stroke) / 2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _stroke
        ..color = selected ? steel : ring
        ..isAntiAlias = true,
    );
    if (dot > 0) {
      canvas.drawCircle(
        center,
        _dotRadius * dot,
        Paint()
          ..color = steel
          ..isAntiAlias = true,
      );
    }
  }

  @override
  bool shouldRepaint(_RadioPainter old) =>
      old.dot != dot ||
      old.selected != selected ||
      old.steel != steel ||
      old.ring != ring;
}

class _ValueMarkPainter extends CustomPainter {
  const _ValueMarkPainter({required this.fill});

  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      const GvLiveryCut(radius: 1.5).getOuterPath(Offset.zero & size),
      Paint()
        ..color = fill
        ..isAntiAlias = true,
    );
  }

  @override
  bool shouldRepaint(_ValueMarkPainter old) => old.fill != fill;
}
