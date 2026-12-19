import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:gridview/features/calendar/presentation/calendar_screen.dart';
import 'package:gridview/features/drivers/presentation/driver_detail_screen.dart';
import 'package:gridview/features/home/presentation/home_screen.dart';

import '../support/router_harness.dart';

double _homeScrollOffset(WidgetTester tester) {
  final Finder scrollable = find
      .descendant(
        of: find.byType(HomeScreen),
        matching: find.byType(Scrollable),
      )
      .first;
  return tester.state<ScrollableState>(scrollable).position.pixels;
}

void main() {
  testWidgets('a branch preserves its selected route across tab switches', (
    WidgetTester tester,
  ) async {
    const location = '/standings/constructors/2026';
    final router = await pumpApp(
      tester,
      initialLocation: location,
      disableAnimations: true,
    );
    await tapNav(tester, 'Atlas');
    await tapNav(tester, 'Standings');
    expect(shellLocation(router), location);

    // Re-selecting the active Capsule destination preserves its route.
    await tapNav(tester, 'Standings');
    expect(shellLocation(router), location);
  });

  testWidgets('a branch preserves its scroll position across tab switches', (
    WidgetTester tester,
  ) async {
    await pumpApp(
      tester,
      surfaceSize: const Size(400, 640),
      disableAnimations: true,
    );

    await tester.drag(
      find.descendant(
        of: find.byType(HomeScreen),
        matching: find.byType(Scrollable),
      ),
      const Offset(0, -240),
    );
    await tester.pumpAndSettle();
    final double scrolled = _homeScrollOffset(tester);
    expect(scrolled, greaterThan(0));

    await tapNav(tester, 'Atlas');
    await tapNav(tester, 'Home');

    expect(_homeScrollOffset(tester), closeTo(scrolled, 0.5));
  });

  testWidgets('a detail pushed from a branch returns to that branch on back', (
    WidgetTester tester,
  ) async {
    final GoRouter router = await pumpApp(tester, disableAnimations: true);
    await tapNav(tester, 'Atlas');
    expect(find.byType(CalendarScreen), findsOneWidget);

    unawaited(router.push('/drivers/a-driver'));
    await tester.pumpAndSettle();
    expect(find.byType(DriverDetailScreen), findsOneWidget);

    // Android system back returns to the originating branch, not Home.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(DriverDetailScreen), findsNothing);
    expect(find.byType(CalendarScreen), findsOneWidget);
    expect(shellLocation(router), '/calendar');
  });

  testWidgets('the app-bar back button pops a detail screen', (
    WidgetTester tester,
  ) async {
    final GoRouter router = await pumpApp(tester);
    unawaited(router.push('/circuits/northgate'));
    await tester.pumpAndSettle();

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });
}
