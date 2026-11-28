import 'package:flutter/widgets.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';

/// The hero footer is one focusable circuit link. If [name] is unresolved,
/// the action still opens the same destination.
class GrandPrixCircuitRow extends StatelessWidget {
  const GrandPrixCircuitRow({
    super.key,
    required this.action,
    required this.semanticLabel,
    required this.onOpen,
    this.name,
  });

  /// The resolved circuit name, or `null` when it is not known locally.
  final String? name;

  /// "View circuit" / "Ver circuito".
  final String action;
  final String semanticLabel;
  final VoidCallback onOpen;

  static const double minHeight = 72;

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final bool dark = roles.brightness == Brightness.dark;
    final Color accent = dark
        ? const Color(0xFFACD3EF)
        : const Color(0xFF305C7A);
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final String? circuit = name;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF202A38) : const Color(0xFFEAF0F6),
        border: Border(top: BorderSide(color: roles.line.subtle)),
      ),
      child: GvPrimerFocusTarget(
        key: const ValueKey<String>('gp-circuit-link'),
        onActivate: onOpen,
        role: GvPrimerTargetRole.link,
        semanticLabel: semanticLabel,
        geometry: GvPrimerFocusGeometry.row,
        pressedColor: roles.state.pressedRow,
        hoverColor: roles.state.hover,
        child: ExcludeSemantics(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: minHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: GvPrimerLayout.gutter,
                vertical: 12,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        if (circuit != null) ...<Widget>[
                          Text(
                            circuit,
                            key: const ValueKey<String>('gp-circuit-name'),
                            textScaler: TextScaler.noScaling,
                            style: GvPrimerTypography.archivo(
                              size: GvPrimerTypography.cappedSize(
                                scaler,
                                20,
                                34,
                              ),
                              weight: 800,
                              width: 78,
                              height: 1.15,
                            ).copyWith(color: roles.text.primary),
                          ),
                          const SizedBox(height: 4),
                        ],
                        Text(
                          action,
                          style: GvPrimerTypography.archivo(
                            size: 14,
                            weight: 700,
                            height: 1.3,
                          ).copyWith(color: accent),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: dark
                          ? const Color(0xFF263D54)
                          : const Color(0xFFE0EBF5),
                      border: Border.all(color: accent.withValues(alpha: 0.32)),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Transform.flip(
                      flipX: Directionality.of(context) == TextDirection.rtl,
                      child: GvPrimerRowChevron(size: 16, color: accent),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
