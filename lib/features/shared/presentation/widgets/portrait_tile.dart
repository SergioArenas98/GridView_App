import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../visual_expression.dart';

/// The compact driver portrait used in functional rows (standings,
/// classifications, line-ups): a head-and-shoulders crop of the season- and
/// team-matched portrait on a quiet team tint, or the driver's initials when
/// the season has no portrait for them.
///
/// Decorative: the row's own label names the driver. It reserves its full
/// size in every media state, so a pending, failed or absent image never moves
/// a row.
class PortraitTile extends StatelessWidget {
  const PortraitTile({
    super.key,
    required this.name,
    required this.tint,
    this.portrait,
    this.width = 42,
    this.height = 46,
  });

  final String name;

  /// The tile's backdrop (see `expressionTint`).
  final Color tint;

  /// The portrait resolver for this driver; `null` shows the initials.
  final GvPortraitResolver? portrait;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final GvPortraitResolver? resolve = portrait;
    final bool known = resolve != null && resolve(120) != null;
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: SizedBox(
          width: width,
          height: height,
          child: ColoredBox(
            color: tint,
            child: known
                ? GvPortraitFrame(
                    resolve: resolve,
                    framing: GvPortraitFraming.headShoulders,
                    headroom: 0.06,
                  )
                : PortraitInitials(name: name, size: 13),
          ),
        ),
      ),
    );
  }
}

/// The tint [PortraitTile] sits on for a team: the functional team mix.
Color portraitTint(GvPrimerRoles roles, Color? team) =>
    expressionTint(roles, team, GvExpression.functional);
