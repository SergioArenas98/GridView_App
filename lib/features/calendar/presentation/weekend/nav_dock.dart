import 'package:flutter/widgets.dart';

import 'nav_kit.dart';
import 'session_pass.dart';

/// The Session Pass along the foot of Race Command's cover: its height
/// expanded and collapsed, and the component at a collapse [t].
abstract final class NavDock {
  /// (expanded, collapsed) heights.
  static (double, double) extents(WeekendFacts facts) => facts.hasProgramme
      ? (SessionPass.expanded, SessionPass.collapsed)
      : (NoProgrammeDock.expanded, NoProgrammeDock.collapsed);

  /// How far the navigation has collapsed when the cover is at
  /// [progress]: it holds while the stage fades, then condenses into the
  /// bar's last stretch.
  static double collapseOf(double progress) =>
      Curves.easeInOutCubic.transform(((progress - .3) / .7).clamp(0.0, 1.0));

  static Widget build(WeekendLink link, double t) =>
      MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.4,
        child: link.facts.hasProgramme
            ? SessionPass(link: link, t: t)
            : NoProgrammeDock(link: link, t: t),
      );
}
