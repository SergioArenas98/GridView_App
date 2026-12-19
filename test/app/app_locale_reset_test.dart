import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/core/preferences/preference_values.dart';
import 'package:gridview/features/settings/presentation/preference_screens.dart';

import '../support/router_harness.dart';

/// The locale the Language dialog is rendered in.
Locale renderedLocale(WidgetTester tester) =>
    Localizations.localeOf(tester.element(find.byType(LanguageSettingsScreen)));

Future<void> chooseLanguage(
  WidgetTester tester,
  AppLanguagePreference preference,
) async {
  await tester.tap(
    find.byKey(ValueKey<Object?>('preference-option-$preference')),
  );
  await tester.pumpAndSettle();
}

/// Regression: returning Language to System default must follow the platform
/// at once, even when the app was started with a pinned language.
///
/// The real [GridViewApp] is pumped, because the defect lived in its
/// `MaterialApp` wiring: Flutter resolves the platform locale once, through
/// the resolution callback, when the app is first built. A callback that also
/// honoured the pinned preference cached the pinned language as "the platform
/// locale", so clearing the pin kept it until the next cold start.
void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized()
        .platformDispatcher
        .localesTestValue = const <Locale>[
      Locale('en', 'US'),
    ];
  });
  tearDown(() {
    TestWidgetsFlutterBinding.instance.platformDispatcher
        .clearLocalesTestValue();
  });

  testWidgets('pinned Spanish at start, then System default, renders English', (
    WidgetTester tester,
  ) async {
    await pumpApp(
      tester,
      initialLocation: '/settings/language',
      surfaceSize: const Size(400, 1600),
      disableAnimations: true,
      useGridViewApp: true,
      preferences: AppPreferences.defaults.copyWith(
        language: AppLanguagePreference.spanish,
      ),
    );
    expect(renderedLocale(tester).languageCode, 'es');

    await chooseLanguage(tester, AppLanguagePreference.system);

    expect(renderedLocale(tester).languageCode, 'en');
  });

  testWidgets('System default at start still follows a later pin and unpin', (
    WidgetTester tester,
  ) async {
    await pumpApp(
      tester,
      initialLocation: '/settings/language',
      surfaceSize: const Size(400, 1600),
      disableAnimations: true,
      useGridViewApp: true,
    );
    expect(renderedLocale(tester).languageCode, 'en');

    await chooseLanguage(tester, AppLanguagePreference.spanish);
    expect(renderedLocale(tester).languageCode, 'es');

    await chooseLanguage(tester, AppLanguagePreference.system);
    expect(renderedLocale(tester).languageCode, 'en');
  });

  testWidgets('pinned English is kept on a Spanish platform', (
    WidgetTester tester,
  ) async {
    tester.platformDispatcher.localesTestValue = const <Locale>[
      Locale('es', 'ES'),
    ];
    await pumpApp(
      tester,
      initialLocation: '/settings/language',
      surfaceSize: const Size(400, 1600),
      disableAnimations: true,
      useGridViewApp: true,
      preferences: AppPreferences.defaults.copyWith(
        language: AppLanguagePreference.english,
      ),
    );
    expect(renderedLocale(tester).languageCode, 'en');

    await chooseLanguage(tester, AppLanguagePreference.system);
    expect(renderedLocale(tester).languageCode, 'es');
  });
}
