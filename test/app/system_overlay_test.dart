import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gridview/app/app.dart';
import 'package:gridview/app/environment/app_environment.dart';
import 'package:gridview/core/preferences/preference_store.dart';
import 'package:gridview/core/preferences/preference_values.dart';
import 'package:gridview/core/preferences/preferences_providers.dart';
import 'package:gridview/core/preferences/preferences_repository.dart';
import 'package:gridview/core/theme/theme.dart';
import 'package:gridview/features/home/presentation/home_screen.dart';
import 'package:gridview/features/shared/application/providers.dart';
import 'package:gridview/features/shared/domain/entities/sync_state.dart';

import '../support/domain_fixtures.dart';
import '../support/fake_repository.dart';
import '../support/router_harness.dart';

/// XS-35 (Step 55C.16R): the system bars follow the Primer theme in every
/// environment and on every route.
///
/// Before the fix no production widget annotated a system overlay style (the
/// Material `AppBar`s that used to were gone), so production fell back to
/// Flutter's `MaterialApp` default: a black navigation bar in both themes.
/// Development and staging builds took the legacy style from the environment
/// strip instead.
///
/// Red Horizon screens annotate their own header or cover so the status-bar
/// icons contrast with it (light icons over Home's race cover in either theme).
/// Those regions cover only the top of the screen, so the app-level Primer
/// region remains the single owner of the navigation bar, which is what XS-35
/// guards.
///
/// These are flutter_tester checks of what the app *asks* the platform for
/// (`SystemChrome`). They do not prove how a particular Android version
/// renders the bars; that stays a device check (XS-16, Theme Foundation §6r).

/// The app-level region, installed once by [GvPrimerSystemOverlay].
final Finder _appRegion = find.descendant(
  of: find.byType(GvPrimerSystemOverlay),
  matching: find.byWidgetPredicate(
    (Widget w) => w is AnnotatedRegion<SystemUiOverlayStyle>,
    skipOffstage: false,
  ),
);

SystemUiOverlayStyle _expected(GvPrimerRoles roles) =>
    gvPrimerSystemOverlayStyle(roles);

/// The one app-level region carries the Primer style, and the navigation bar
/// the platform was last asked for is the Primer one. The status-bar icons may
/// follow a Red Horizon header; the bar itself is never given a colour.
void _expectApplied(WidgetTester tester, GvPrimerRoles roles, String reason) {
  expect(
    find.byType(GvPrimerSystemOverlay),
    findsOneWidget,
    reason: '$reason: one owner',
  );
  final AnnotatedRegion<SystemUiOverlayStyle> region = tester
      .widget<AnnotatedRegion<SystemUiOverlayStyle>>(_appRegion.first);
  expect(region.value, _expected(roles), reason: '$reason: region');
  // ignore: invalid_use_of_visible_for_testing_member
  final SystemUiOverlayStyle? chrome = SystemChrome.latestStyle;
  expect(
    chrome?.systemNavigationBarColor,
    _expected(roles).systemNavigationBarColor,
    reason: '$reason: navigation bar colour',
  );
  expect(
    chrome?.systemNavigationBarIconBrightness,
    _expected(roles).systemNavigationBarIconBrightness,
    reason: '$reason: navigation bar icons',
  );
  // A header that sets only icon brightness leaves the colour unset, which
  // keeps the transparent bar already applied.
  expect(
    chrome?.statusBarColor,
    anyOf(isNull, const Color(0x00000000)),
    reason: '$reason: status bar',
  );
}

Future<AppPreferencesRepository> _pumpGridViewApp(
  WidgetTester tester, {
  required AppEnvironment environment,
  required AppThemePreference theme,
}) async {
  final FakeRaceWeekendRepository repo = defaultFakeRepository();
  final AppPreferencesRepository preferences = AppPreferencesRepository(
    store: InMemoryPreferenceStore(
      initial: <String, String>{PreferenceKeys.theme: theme.wire},
    ),
  );
  addTearDown(preferences.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        homeRepositoryProvider.overrideWithValue(repo),
        grandPrixRepositoryProvider.overrideWithValue(repo),
        clockProvider.overrideWithValue(() => DateTime.utc(2026, 7, 18, 12)),
        currentSeasonResolverProvider.overrideWithValue(() async => 2026),
        currentSeasonProvider.overrideWith(
          (Ref ref) => Stream<int?>.value(2026),
        ),
        resourceSyncStateProvider.overrideWith(
          (Ref ref, String key) =>
              Stream<ResourceSyncState?>.value(syncedMetadata(key)),
        ),
        appEnvironmentProvider.overrideWithValue(environment),
        usesMockDataProvider.overrideWithValue(false),
        appPreferencesRepositoryProvider.overrideWithValue(preferences),
      ],
      child: const GridViewApp(),
    ),
  );
  await tester.pumpAndSettle();
  expect(find.byType(HomeScreen), findsOneWidget);
  return preferences;
}

void main() {
  group('gvPrimerSystemOverlayStyle', () {
    test('Dark: transparent status bar, light icons, an opaque dark '
        'navigation surface from the Primer roles', () {
      final SystemUiOverlayStyle s = gvPrimerSystemOverlayStyle(
        GvPrimerRoles.dark,
      );
      expect(s.statusBarColor, const Color(0x00000000));
      expect(s.statusBarIconBrightness, Brightness.light);
      expect(s.statusBarBrightness, Brightness.dark);
      expect(s.systemNavigationBarIconBrightness, Brightness.light);
      expect(
        s.systemNavigationBarColor,
        Color.alphaBlend(
          GvPrimerRoles.dark.surface.nav,
          GvPrimerRoles.dark.surface.page,
        ),
      );
      expect(s.systemNavigationBarColor!.a, 1.0);
      expect(s.systemNavigationBarColor!.computeLuminance(), lessThan(0.05));
    });

    test('Light: transparent status bar, dark icons, an opaque light '
        'navigation surface from the Primer roles', () {
      final SystemUiOverlayStyle s = gvPrimerSystemOverlayStyle(
        GvPrimerRoles.light,
      );
      expect(s.statusBarColor, const Color(0x00000000));
      expect(s.statusBarIconBrightness, Brightness.dark);
      expect(s.statusBarBrightness, Brightness.light);
      expect(s.systemNavigationBarIconBrightness, Brightness.dark);
      expect(
        s.systemNavigationBarColor,
        Color.alphaBlend(
          GvPrimerRoles.light.surface.nav,
          GvPrimerRoles.light.surface.page,
        ),
      );
      expect(s.systemNavigationBarColor!.a, 1.0);
      expect(s.systemNavigationBarColor!.computeLuminance(), greaterThan(0.7));
    });
  });

  group('GridViewApp applies the Primer system-bar style', () {
    for (final AppEnvironment environment in AppEnvironment.values) {
      for (final (AppThemePreference theme, GvPrimerRoles roles)
          in <(AppThemePreference, GvPrimerRoles)>[
            (AppThemePreference.dark, GvPrimerRoles.dark),
            (AppThemePreference.light, GvPrimerRoles.light),
          ]) {
        testWidgets('${environment.name} ${theme.wire}: one region, and the '
            'platform is asked for the Primer style', (
          WidgetTester tester,
        ) async {
          await _pumpGridViewApp(
            tester,
            environment: environment,
            theme: theme,
          );
          _expectApplied(tester, roles, '${environment.name} ${theme.wire}');
          // Red Horizon Home shows the build identity inline, so the global
          // environment strip (which sets no style) is not mounted there.
          expect(
            find.byKey(const ValueKey<String>('environment-badge-strip')),
            findsNothing,
          );
        });
      }
    }

    testWidgets('production: switching theme updates the bars, both ways', (
      WidgetTester tester,
    ) async {
      final AppPreferencesRepository preferences = await _pumpGridViewApp(
        tester,
        environment: AppEnvironment.production,
        theme: AppThemePreference.dark,
      );
      _expectApplied(tester, GvPrimerRoles.dark, 'start dark');

      await preferences.setTheme(AppThemePreference.light);
      await tester.pumpAndSettle();
      _expectApplied(tester, GvPrimerRoles.light, 'after Light');

      await preferences.setTheme(AppThemePreference.dark);
      await tester.pumpAndSettle();
      _expectApplied(tester, GvPrimerRoles.dark, 'after Dark');
    });
  });

  group('route changes never revert the style (production)', () {
    for (final (AppThemePreference theme, GvPrimerRoles roles)
        in <(AppThemePreference, GvPrimerRoles)>[
          (AppThemePreference.dark, GvPrimerRoles.dark),
          (AppThemePreference.light, GvPrimerRoles.light),
        ]) {
      testWidgets('${theme.wire}: shell branches, detail, Settings and '
          'not-found keep the one Primer owner', (WidgetTester tester) async {
        final GoRouter router = await pumpApp(
          tester,
          surfaceSize: const Size(390, 844),
          disableAnimations: true,
          environment: AppEnvironment.production,
          preferences: AppPreferences.defaults.copyWith(theme: theme),
        );
        _expectApplied(tester, roles, 'Home');
        for (final String location in <String>['/calendar', '/standings']) {
          router.go(location);
          await tester.pumpAndSettle();
          _expectApplied(tester, roles, location);
        }
        for (final String location in <String>[
          '/calendar/2026/13',
          '/drivers/max-verstappen',
          '/settings',
          '/settings/theme',
          '/nowhere',
        ]) {
          unawaited(router.push(location));
          await tester.pumpAndSettle();
          _expectApplied(tester, roles, location);
        }
      });
    }
  });
}
