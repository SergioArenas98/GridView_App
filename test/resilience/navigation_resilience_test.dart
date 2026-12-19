import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gridview/core/theme/red_horizon/adaptive_capsule.dart';
import 'package:gridview/features/home/presentation/home_screen.dart';
import 'package:gridview/features/standings/presentation/standings_screen.dart';

import '../support/router_harness.dart';

/// Locations that exercise the shell chrome and representative content.
const List<String> _locations = <String>[
  '/',
  '/calendar',
  '/standings/drivers/2026',
  '/calendar/2026/3',
  '/drivers/a-driver',
];

/// The Season Atlas globe turns continuously while animations are enabled, so
/// `pumpAndSettle` could never settle on it; layout is checked with reduced
/// motion instead, as the Atlas integration tests do.
bool _animatesContinuously(String location) => location == '/calendar';

void main() {
  for (final String location in _locations) {
    testWidgets('$location renders at 2.0x text scale without overflow', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: location,
        textScale: 2.0,
        surfaceSize: const Size(390, 900),
        disableAnimations: _animatesContinuously(location),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('$location renders at 320px width without overflow', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: location,
        surfaceSize: const Size(320, 720),
        disableAnimations: _animatesContinuously(location),
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Spanish content lays out on a narrow phone without overflow', (
    WidgetTester tester,
  ) async {
    await pumpApp(
      tester,
      initialLocation: '/standings/constructors/2026',
      locale: const Locale('es'),
      surfaceSize: const Size(320, 720),
    );
    expect(tester.takeException(), isNull);
    // Confirms Spanish actually loaded (title and the Tower's championship
    // label, which the approved design sets in capitals).
    expect(find.byType(StandingsScreen), findsOneWidget);
    expect(find.text('Clasificaciones'), findsOneWidget);
    expect(find.textContaining('CONSTRUCTORES'), findsWidgets);
  });

  testWidgets('content is not hidden behind the nav with a bottom safe area', (
    WidgetTester tester,
  ) async {
    await pumpApp(
      tester,
      surfaceSize: const Size(390, 780),
      padding: const EdgeInsets.only(bottom: 34),
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(AdaptiveCapsule), findsOneWidget);
  });

  testWidgets('screens render with animations disabled (reduced motion)', (
    WidgetTester tester,
  ) async {
    await pumpApp(
      tester,
      initialLocation: '/standings/drivers/2026',
      disableAnimations: true,
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(StandingsScreen), findsOneWidget);
  });
}
