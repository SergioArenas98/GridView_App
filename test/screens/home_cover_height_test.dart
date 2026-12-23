import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/features/shared/domain/entities/enums.dart';
import 'package:gridview/features/shared/domain/entities/home_dashboard.dart';
import 'package:gridview/features/shared/domain/entities/session.dart';

import '../support/domain_fixtures.dart';
import 'home_widget_test.dart' show pumpHome;

/// The Home cover's height in dp, measured on 2.1.2 before the weekend
/// timeline and the status line were removed. Removing them must not move the
/// rest of Home, so the numbers are fixed here.
const List<(String, Size, double, double)> _heights = [
  ('upcoming', Size(400, 1800), 1, 868.0),
  ('upcoming', Size(400, 600), 1, 340.13),
  ('upcoming', Size(400, 600), 2, 515.3134889248339),
  ('live', Size(400, 600), 1, 340.13),
  ('finished', Size(400, 600), 1, 340.13),
  ('cancelled', Size(400, 600), 1, 340.13),
  ('no programme', Size(400, 600), 1, 274.37),
  ('no programme', Size(400, 600), 2, 425.7934889248339),
];

HomeDashboardView _dashboard(String state) => homeDashboardFixture(
  focus: switch (state) {
    'live' => homeFocusFixture(status: EventStatus.inProgress),
    'finished' => homeFocusFixture(status: EventStatus.completed),
    'cancelled' => homeFocusFixture(status: EventStatus.cancelled),
    'no programme' => homeFocusFixture(sessions: const <Session>[]),
    _ => homeFocusFixture(),
  },
);

void main() {
  for (final (state, size, scale, height) in _heights) {
    testWidgets('cover height: $state, ${size.height.toInt()} dp tall, '
        '${(scale * 100).toInt()}% text', (tester) async {
      await pumpHome(
        tester,
        surfaceSize: size,
        textScale: scale,
        dashboard: _dashboard(state),
      );
      final cover = find.byKey(const ValueKey<String>('home-dynamic-cover'));
      expect(tester.getSize(cover).height, closeTo(height, .01));
      expect(tester.takeException(), isNull);
    });
  }
}
