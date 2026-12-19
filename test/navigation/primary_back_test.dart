import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gridview/core/theme/red_horizon/adaptive_capsule.dart';
import 'package:gridview/features/calendar/application/atlas_selection.dart';
import 'package:gridview/features/calendar/presentation/calendar_screen.dart';
import 'package:gridview/features/calendar/presentation/grand_prix_detail_screen.dart';
import 'package:gridview/features/drivers/presentation/driver_detail_screen.dart';
import 'package:gridview/features/home/presentation/home_screen.dart';
import 'package:gridview/features/settings/presentation/settings_screen.dart';
import 'package:gridview/features/standings/presentation/standings_screen.dart';

import '../support/router_harness.dart';

/// System Back at the primary destinations.
///
/// Back at the root of Atlas or Standings switches to Home instead of closing
/// the app; Back at Home closes it as before. Screens opened above the shell
/// pop first and keep their existing return targets.
void main() {
  late List<String> platformCalls;
  late List<bool> frameworkHandlesBack;

  setUp(() {
    platformCalls = <String>[];
    frameworkHandlesBack = <bool>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          platformCalls.add(call.method);
          if (call.method == 'SystemNavigator.setFrameworkHandlesBack') {
            frameworkHandlesBack.add(call.arguments as bool);
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  bool closedApp() => platformCalls.contains('SystemNavigator.pop');

  Destination selected(WidgetTester tester) =>
      tester.widget<AdaptiveCapsule>(find.byType(AdaptiveCapsule)).selected;

  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  Future<GoRouter> open(WidgetTester tester, String location) =>
      pumpApp(tester, initialLocation: location, disableAnimations: true);

  for (final (location, destination) in [
    ('/calendar', Destination.atlas),
    ('/standings', Destination.standings),
  ]) {
    testWidgets('Back at the $destination root returns to Home', (
      tester,
    ) async {
      final router = await open(tester, location);
      expect(selected(tester), destination);
      await back(tester);
      expect(closedApp(), isFalse);
      expect(selected(tester), Destination.home);
      expect(shellLocation(router), '/');
      expect(find.byType(HomeScreen), findsOneWidget);

      // Back again, now at Home, closes the app as before.
      await back(tester);
      expect(closedApp(), isTrue);
    });
  }

  // Android asks Flutter about Back only while the framework says it handles
  // it; otherwise the system closes the app without a pop request. A branch
  // navigator at its root reports that it cannot pop, so the shell must
  // answer for it away from Home.
  testWidgets('Android routes Back to Flutter away from Home only', (
    tester,
  ) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await open(tester, '/');
    await tapNav(tester, 'Atlas');
    expect(selected(tester), Destination.atlas);
    expect(frameworkHandlesBack, isNotEmpty);
    expect(frameworkHandlesBack.last, isTrue);

    await tapNav(tester, 'Standings');
    expect(frameworkHandlesBack.last, isTrue);

    await back(tester);
    expect(selected(tester), Destination.home);
    expect(frameworkHandlesBack.last, isFalse);
    expect(closedApp(), isFalse);
  });

  testWidgets('Back at Home closes the app', (tester) async {
    final router = await open(tester, '/');
    await back(tester);
    expect(closedApp(), isTrue);
    expect(shellLocation(router), '/');
  });

  testWidgets('Back from a Capsule switch returns to Home, then the branch '
      'keeps its place', (tester) async {
    final router = await open(tester, '/');
    await tapNav(tester, 'Atlas');
    final container = containerOf(tester);
    container.read(atlasSelectionProvider.notifier).select(2026, 13);
    await tester.pumpAndSettle();
    await back(tester);
    expect(selected(tester), Destination.home);
    expect(closedApp(), isFalse);
    await tapNav(tester, 'Atlas');
    expect(shellLocation(router), '/calendar');
    expect(container.read(atlasSelectionProvider), (season: 2026, round: 13));
  });

  testWidgets('a Race Weekend above Atlas pops back to Atlas first', (
    tester,
  ) async {
    final router = await open(tester, '/calendar');
    unawaited(router.push('/calendar/2026/13'));
    await tester.pumpAndSettle();
    expect(find.byType(GrandPrixDetailScreen), findsOneWidget);
    await back(tester);
    expect(find.byType(GrandPrixDetailScreen), findsNothing);
    expect(selected(tester), Destination.atlas);
    expect(find.byType(CalendarScreen), findsOneWidget);
    await back(tester);
    expect(selected(tester), Destination.home);
    expect(closedApp(), isFalse);
  });

  testWidgets('a profile above Standings pops back to Standings first', (
    tester,
  ) async {
    final router = await open(tester, '/standings');
    unawaited(router.push('/drivers/max-verstappen'));
    await tester.pumpAndSettle();
    expect(find.byType(DriverDetailScreen), findsOneWidget);
    await back(tester);
    expect(find.byType(DriverDetailScreen), findsNothing);
    expect(selected(tester), Destination.standings);
    expect(find.byType(StandingsScreen), findsOneWidget);
    await back(tester);
    expect(selected(tester), Destination.home);
    expect(closedApp(), isFalse);
  });

  testWidgets('Settings above Atlas pops back to Atlas first', (tester) async {
    final router = await open(tester, '/calendar');
    unawaited(router.push('/settings'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    await back(tester);
    expect(find.byType(SettingsScreen), findsNothing);
    expect(selected(tester), Destination.atlas);
    expect(closedApp(), isFalse);
  });
}
