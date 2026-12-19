import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/app/environment/app_environment.dart';
import 'package:gridview/core/preferences/preference_values.dart';
import 'package:gridview/features/settings/application/app_info.dart';
import 'package:gridview/features/settings/application/external_links.dart';

import '../support/router_harness.dart';

/// Visual coverage for the Red Horizon Settings root and its dialogs.
///
/// Everything that could make an image non-deterministic is pinned: locale,
/// appearance, platform brightness, surface size, text scale, clock, package
/// metadata and the external-link configuration. Animations are disabled.
///
/// Canonical baselines are Linux-owned (docs/testing/README.md). The exact
/// visible copy is asserted in settings_widget_test.dart.
const Size _device = Size(390, 844);

const AppInfoReader _appInfo = FakeAppInfoReader(
  AppInfo(appName: 'GridView', version: '2.1.0', buildNumber: '11'),
);

final ExternalLinkConfig _policy = ExternalLinkConfig(
  privacyPolicy: ExternalLink.parse('https://example.org/privacy'),
);

Future<void> _pumpSettings(
  WidgetTester tester, {
  String location = '/settings',
  Locale locale = const Locale('en'),
  AppThemePreference theme = AppThemePreference.dark,
  AppEnvironment environment = AppEnvironment.production,
  double textScale = 1.0,
  Size surfaceSize = _device,
}) async {
  await pumpApp(
    tester,
    initialLocation: location,
    locale: locale,
    preferences: AppPreferences.defaults.copyWith(theme: theme),
    environment: environment,
    linkConfig: _policy,
    appInfoReader: _appInfo,
    textScale: textScale,
    surfaceSize: surfaceSize,
    platformBrightness: Brightness.dark,
    disableAnimations: true,
    clock: DateTime.utc(2026, 7, 18, 12, 10),
    deviceTimeZone: 'UTC',
  );
  await tester.pumpAndSettle();
}

Future<void> _expectGolden(WidgetTester tester, String name) => expectLater(
  find.byType(MaterialApp),
  matchesGoldenFile('goldens/$name.png'),
);

void main() {
  testWidgets('golden: red horizon settings dark', (WidgetTester tester) async {
    await _pumpSettings(tester);
    await _expectGolden(tester, 'red_horizon_settings_dark');
  });

  testWidgets('golden: red horizon settings light', (
    WidgetTester tester,
  ) async {
    await _pumpSettings(tester, theme: AppThemePreference.light);
    await _expectGolden(tester, 'red_horizon_settings_light');
  });

  testWidgets('golden: red horizon settings staging, Spanish', (
    WidgetTester tester,
  ) async {
    await _pumpSettings(
      tester,
      locale: const Locale('es'),
      environment: AppEnvironment.staging,
    );
    await _expectGolden(tester, 'red_horizon_settings_staging_es');
  });

  testWidgets('golden: red horizon appearance dialog dark', (
    WidgetTester tester,
  ) async {
    await _pumpSettings(tester, location: '/settings/theme');
    await _expectGolden(tester, 'red_horizon_settings_appearance_dark');
  });

  testWidgets('golden: red horizon time display dialog light', (
    WidgetTester tester,
  ) async {
    await _pumpSettings(
      tester,
      location: '/settings/time',
      theme: AppThemePreference.light,
    );
    await _expectGolden(tester, 'red_horizon_settings_time_light');
  });

  testWidgets('golden: red horizon acknowledgements dark', (
    WidgetTester tester,
  ) async {
    await _pumpSettings(tester, location: '/settings/about');
    await _expectGolden(tester, 'red_horizon_settings_acknowledgements_dark');
  });

  testWidgets('golden: red horizon settings at 200% text on a narrow phone', (
    WidgetTester tester,
  ) async {
    await _pumpSettings(
      tester,
      textScale: 2.0,
      surfaceSize: const Size(320, 900),
    );
    await _expectGolden(tester, 'red_horizon_settings_large_text_narrow');
  });
}
