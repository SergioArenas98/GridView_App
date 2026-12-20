import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/app/environment/app_environment.dart';
import 'package:gridview/core/legal/data_licenses.dart';
import 'package:gridview/core/preferences/preference_store.dart';
import 'package:gridview/core/preferences/preference_values.dart';
import 'package:gridview/core/preferences/preferences_repository.dart';
import 'package:gridview/core/theme/red_horizon/atlas_licenses.dart';
import 'package:gridview/core/theme/red_horizon/red_horizon.dart';
import 'package:gridview/features/settings/application/app_info.dart';
import 'package:gridview/features/settings/application/external_links.dart';
import 'package:gridview/features/settings/domain/data_source_attribution.dart';
import 'package:gridview/features/settings/domain/release_history.dart';
import 'package:gridview/features/settings/presentation/about_screen.dart';
import 'package:gridview/features/settings/presentation/preference_choice_screen.dart';
import 'package:gridview/features/settings/presentation/preference_screens.dart';
import 'package:gridview/features/settings/presentation/settings_screen.dart';
import 'package:gridview/features/settings/presentation/whats_new_screen.dart';
import 'package:gridview/features/shared/domain/entities/enums.dart';
import 'package:gridview/features/shared/domain/entities/media.dart';

import '../support/router_harness.dart';

const Size _tall = Size(400, 1800);

Future<void> pumpSettings(
  WidgetTester tester, {
  String location = '/settings',
  Locale locale = const Locale('en'),
  AppPreferences preferences = AppPreferences.defaults,
  PreferenceStore? preferenceStore,
  AppEnvironment environment = AppEnvironment.development,
  ExternalLinkConfig linkConfig = const ExternalLinkConfig(),
  ExternalLinkLauncher? linkLauncher,
  AppInfoReader appInfoReader = const FakeAppInfoReader(
    AppInfo(appName: 'GridView', version: '9.9.9', buildNumber: '42'),
  ),
  double textScale = 1.0,
  Size surfaceSize = _tall,
  Future<DataSourceAttributions> Function()? dataSourceAttributions,
  List<MediaAttribution> mediaAttributions = const <MediaAttribution>[],
  List<Override> providerOverrides = const <Override>[],
}) async {
  await pumpApp(
    tester,
    initialLocation: location,
    locale: locale,
    preferences: preferences,
    preferenceStore: preferenceStore,
    environment: environment,
    linkConfig: linkConfig,
    linkLauncher: linkLauncher,
    appInfoReader: appInfoReader,
    textScale: textScale,
    surfaceSize: surfaceSize,
    dataSourceAttributions: dataSourceAttributions,
    mediaAttributions: mediaAttributions,
    providerOverrides: providerOverrides,
    disableAnimations: true,
  );
  await tester.pumpAndSettle();
}

/// Every string rendered anywhere in the tree.
List<String> renderedText(WidgetTester tester) => tester
    .widgetList<Text>(find.byType(Text))
    .map((Text t) => t.data ?? t.textSpan?.toPlainText() ?? '')
    .toList(growable: false);

ValueKey<Object?> _option(Object value) =>
    ValueKey<Object?>('preference-option-$value');

final ExternalLinkConfig _policy = ExternalLinkConfig(
  privacyPolicy: ExternalLink.parse('https://example.org/privacy'),
);

MeridianPalette _settingsPalette(WidgetTester tester) => Theme.of(
  tester.element(find.byKey(SettingsScreen.footerKey)),
).extension<MeridianPalette>()!;

void main() {
  group('Settings root', () {
    testWidgets('shows the approved rows in order, without Feedback', (
      WidgetTester tester,
    ) async {
      await pumpSettings(
        tester,
        environment: AppEnvironment.production,
        linkConfig: _policy,
      );

      final List<String> titles = <String>[
        'Appearance',
        'Language',
        'Time display',
        'Acknowledgements',
        'Privacy policy',
        "What's new",
      ];
      final List<double> tops = <double>[
        for (final String title in titles)
          tester.getTopLeft(find.text(title)).dy,
      ];
      expect(tops, orderedEquals(<double>[...tops]..sort()));
      expect(find.text('Feedback'), findsNothing);
      // Each preference row shows its stored value.
      expect(find.text('Dark'), findsOneWidget);
      expect(find.text('System default'), findsOneWidget);
      expect(find.text('Device time'), findsOneWidget);
      // The footer reads the installed package metadata.
      expect(find.text('GridView  ·  Version 9.9.9'), findsOneWidget);
      // Production carries no environment label and no developer row.
      expect(find.text('Component catalogue'), findsNothing);
      expect(find.textContaining('STAGING'), findsNothing);
    });

    testWidgets('preference values are localized copy, not wire tokens', (
      WidgetTester tester,
    ) async {
      await pumpSettings(
        tester,
        preferences: const AppPreferences(
          language: AppLanguagePreference.spanish,
          theme: AppThemePreference.light,
          timeDisplay: TimeDisplayPreference.both,
        ),
      );
      final List<String> rendered = renderedText(tester);

      expect(find.text('Ajustes'), findsOneWidget);
      expect(find.text('Apariencia'), findsOneWidget);
      expect(find.text('Agradecimientos'), findsOneWidget);
      expect(find.text('Claro'), findsOneWidget);
      expect(find.text('Ambas'), findsOneWidget);
      for (final String leaked in <String>[
        'Light',
        'Both',
        'system',
        'device',
        'event',
        'both',
      ]) {
        expect(rendered, isNot(contains(leaked)), reason: leaked);
      }
    });

    testWidgets('a staging build carries its label and the developer row', (
      WidgetTester tester,
    ) async {
      await pumpSettings(
        tester,
        environment: AppEnvironment.staging,
        appInfoReader: const FakeAppInfoReader(
          AppInfo(
            appName: 'GridView Staging',
            version: '2.1.0-staging',
            buildNumber: '11',
          ),
        ),
      );

      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.textContaining('STAGING'),
        ),
        findsOneWidget,
      );
      expect(find.text('Component catalogue'), findsOneWidget);
      expect(
        find.text('GridView Staging  ·  Version 2.1.0-staging'),
        findsOneWidget,
      );
      // Settings integrates the label, so the Primer strip is not shown.
      expect(
        find.byKey(const ValueKey<String>('environment-badge-strip')),
        findsNothing,
      );
    });

    testWidgets('unresolvable package metadata omits the version', (
      WidgetTester tester,
    ) async {
      await pumpSettings(
        tester,
        appInfoReader: const FakeAppInfoReader(AppInfo.unknown, fails: true),
      );
      expect(find.text('GridView'), findsOneWidget);
      expect(find.textContaining('Version'), findsNothing);
    });

    testWidgets('Settings follows the light and dark Red Horizon palettes', (
      WidgetTester tester,
    ) async {
      await pumpSettings(
        tester,
        preferences: AppPreferences.defaults.copyWith(
          theme: AppThemePreference.light,
        ),
      );
      expect(tester.takeException(), isNull);
      expect(_settingsPalette(tester), same(redHorizonLight));

      await pumpSettings(tester);
      expect(_settingsPalette(tester), same(redHorizonDark));
    });
  });

  group('privacy policy', () {
    testWidgets('opens the configured policy in the browser', (
      WidgetTester tester,
    ) async {
      final RecordingExternalLinkLauncher launcher =
          RecordingExternalLinkLauncher();
      await pumpSettings(tester, linkConfig: _policy, linkLauncher: launcher);

      await tester.tap(find.text('Privacy policy'));
      await tester.pumpAndSettle();
      expect(launcher.opened, <Uri>[Uri.parse('https://example.org/privacy')]);
      expect(find.text('That link could not be opened.'), findsNothing);
    });

    testWidgets('a failed hand-off is reported in plain language', (
      WidgetTester tester,
    ) async {
      await pumpSettings(
        tester,
        linkConfig: _policy,
        linkLauncher: RecordingExternalLinkLauncher(succeeds: false),
      );

      await tester.tap(find.text('Privacy policy'));
      await tester.pumpAndSettle();
      expect(find.text('That link could not be opened.'), findsOneWidget);
    });

    testWidgets('without a policy, staging states it and production omits it', (
      WidgetTester tester,
    ) async {
      await pumpSettings(tester, environment: AppEnvironment.staging);
      expect(
        find.text('No privacy policy is configured in this build.'),
        findsOneWidget,
      );

      await pumpSettings(tester, environment: AppEnvironment.production);
      expect(find.text('Privacy policy'), findsNothing);
      expect(
        find.text('No privacy policy is configured in this build.'),
        findsNothing,
      );
    });
  });

  group('preference dialogs', () {
    testWidgets('Appearance opens the approved dialog on the preserved route', (
      WidgetTester tester,
    ) async {
      final router = await pumpApp(
        tester,
        initialLocation: '/settings',
        surfaceSize: _tall,
        disableAnimations: true,
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Appearance'));
      await tester.pumpAndSettle();

      expect(router.state.uri.path, '/settings/theme');
      expect(find.byType(ThemeSettingsScreen), findsOneWidget);
      expect(find.byType(AlertDialog), findsOneWidget);
      // The dialog sits over Settings, which stays visible beneath it.
      expect(find.byType(SettingsScreen), findsOneWidget);
      for (final String label in <String>['System', 'Dark', 'Light']) {
        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text(label),
          ),
          findsOneWidget,
          reason: label,
        );
      }
    });

    testWidgets('a choice applies immediately, persists and keeps the dialog '
        'open', (WidgetTester tester) async {
      final InMemoryPreferenceStore store = InMemoryPreferenceStore();
      await pumpSettings(tester, preferenceStore: store);
      expect(_settingsPalette(tester), same(redHorizonDark));

      await tester.tap(find.text('Appearance'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_option(AppThemePreference.light)));
      await tester.pumpAndSettle();

      // Applied at once, beneath the dialog that is still open.
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(_settingsPalette(tester), same(redHorizonLight));
      expect(store.values[PreferenceKeys.theme], 'light');

      // A new repository over the same store is what a cold start reads.
      final AppPreferencesRepository restarted = AppPreferencesRepository(
        store: store,
      );
      addTearDown(restarted.dispose);
      expect(restarted.snapshot.theme, AppThemePreference.light);

      await tester.tap(find.byKey(PreferenceChoiceScreen.closeKey));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Light'), findsOneWidget);
    });

    testWidgets('time display and language use the stored keys and values', (
      WidgetTester tester,
    ) async {
      final InMemoryPreferenceStore store = InMemoryPreferenceStore();
      await pumpSettings(tester, preferenceStore: store);

      await tester.tap(find.text('Time display'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_option(TimeDisplayPreference.both)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(PreferenceChoiceScreen.closeKey));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Language'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_option(AppLanguagePreference.spanish)));
      await tester.pumpAndSettle();
      // The dialog re-renders in place in the new language.
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Idioma'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(PreferenceChoiceScreen.closeKey));
      await tester.pumpAndSettle();

      expect(store.values, <String, String>{
        PreferenceKeys.timeDisplay: 'both',
        PreferenceKeys.language: 'spanish',
      });
      expect(find.text('Ambas'), findsOneWidget);
    });

    testWidgets('system Back closes the dialog and returns to Settings', (
      WidgetTester tester,
    ) async {
      final router = await pumpApp(
        tester,
        initialLocation: '/settings/time',
        surfaceSize: _tall,
        disableAnimations: true,
      );
      await tester.pumpAndSettle();
      expect(find.byType(TimeDisplaySettingsScreen), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(router.state.uri.path, '/settings');
    });

    testWidgets('a failed save is reported and the stored value is kept', (
      WidgetTester tester,
    ) async {
      final InMemoryPreferenceStore store = InMemoryPreferenceStore(
        failingKeys: <String>{PreferenceKeys.theme},
      );
      await pumpSettings(tester, preferenceStore: store);

      await tester.tap(find.text('Appearance'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_option(AppThemePreference.light)));
      await tester.pumpAndSettle();

      expect(
        find.text('That setting could not be saved. Please try again.'),
        findsOneWidget,
      );
      expect(store.values, isEmpty);
      expect(_settingsPalette(tester), same(redHorizonDark));
    });

    testWidgets('dialogs stay usable at 200% text on a narrow phone', (
      WidgetTester tester,
    ) async {
      for (final String route in <String>[
        '/settings',
        '/settings/language',
        '/settings/theme',
        '/settings/time',
        '/settings/about',
      ]) {
        await pumpSettings(
          tester,
          location: route,
          textScale: 2.0,
          surfaceSize: const Size(320, 1400),
        );
        expect(tester.takeException(), isNull, reason: route);
      }
    });
  });

  group('Acknowledgements', () {
    // The sentence that credits the source, whose two names are links.
    final Finder credit = find.byKey(
      const ValueKey<String>('data-source-jolpica-credit'),
    );
    Future<void> tapInCredit(WidgetTester tester, String text) async {
      final RenderParagraph paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: credit, matching: find.byType(RichText)),
      );
      final int start = paragraph.text.toPlainText().indexOf(text);
      expect(start, isNonNegative, reason: text);
      final List<TextBox> boxes = paragraph.getBoxesForSelection(
        TextSelection(baseOffset: start, extentOffset: start + text.length),
      );
      await tester.tapAt(paragraph.localToGlobal(boxes.first.toRect().center));
    }

    testWidgets('opens from Settings as the approved dialog', (
      WidgetTester tester,
    ) async {
      await pumpSettings(tester);
      await tester.tap(find.text('Acknowledgements'));
      await tester.pumpAndSettle();

      expect(find.byType(AboutSettingsScreen), findsOneWidget);
      expect(find.byType(AlertDialog), findsOneWidget);
      final String all = renderedText(tester).join(' ');
      expect(
        all,
        contains(
          'Data from Jolpica F1, adapted by GridView under the CC BY-NC-SA 4.0 '
          'licence.',
        ),
      );
      expect(
        all,
        contains(
          'Jolpica F1 does not endorse this application or guarantee data '
          'uptime, availability or accuracy.',
        ),
      );
      expect(
        all,
        contains(
          'Maps and imagery · Natural Earth, NASA Earth Observatory and '
          'GEBCO/BODC',
        ),
      );
      expect(all, contains('Circuit outlines · Tomislav Bacinger'));
      expect(
        all,
        contains(
          'GridView is an independent application, not affiliated with '
          'Formula 1, the FIA or its teams.',
        ),
      );
      expect(find.text('Licences and notices'), findsOneWidget);
      expect(find.text('Terms of use'), findsOneWidget);
      // The Lab's replay-fixture credit has no production backing.
      expect(all, isNot(contains('Formula 1 and FIA records')));
      expect(find.byKey(AboutSettingsScreen.creditsKey), findsNothing);
    });

    testWidgets('renders in Spanish', (WidgetTester tester) async {
      await pumpSettings(
        tester,
        location: '/settings/about',
        locale: const Locale('es'),
      );
      final String all = renderedText(tester).join(' ');
      expect(find.text('Agradecimientos'), findsWidgets);
      expect(
        all,
        contains(
          'Datos de Jolpica F1, adaptados por GridView bajo la licencia '
          'CC BY-NC-SA 4.0.',
        ),
      );
      expect(all, contains('Trazados de circuitos · Tomislav Bacinger'));
      expect(find.text('Condiciones de uso'), findsOneWidget);
      expect(find.text('Licencias y avisos'), findsOneWidget);
      expect(all, isNot(contains('does not guarantee')));
    });

    testWidgets(
      'the source, licence and Terms of use open the recorded links',
      (WidgetTester tester) async {
        final RecordingExternalLinkLauncher launcher =
            RecordingExternalLinkLauncher();
        await pumpSettings(
          tester,
          location: '/settings/about',
          linkLauncher: launcher,
        );

        await tapInCredit(tester, 'Jolpica F1');
        await tester.pumpAndSettle();
        await tapInCredit(tester, 'CC BY-NC-SA 4.0');
        await tester.pumpAndSettle();
        await tester.tap(find.text('Terms of use'));
        await tester.pumpAndSettle();

        expect(launcher.opened, <Uri>[
          Uri.parse('https://github.com/jolpica/jolpica-f1'),
          Uri.parse('https://creativecommons.org/licenses/by-nc-sa/4.0/'),
          Uri.parse('https://github.com/jolpica/jolpica-f1/blob/main/TERMS.md'),
        ]);
      },
    );

    testWidgets('the inline names are announced as links', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await pumpSettings(tester, location: '/settings/about');

      final SemanticsNode node = tester.getSemantics(
        find.descendant(of: credit, matching: find.byType(RichText)),
      );
      final List<String> links = <String>[];
      void visit(SemanticsNode n) {
        if (n.flagsCollection.isLink) links.add(n.label);
        n.visitChildren((SemanticsNode c) {
          visit(c);
          return true;
        });
      }

      visit(node);
      expect(links, <String>['Jolpica F1', 'CC BY-NC-SA 4.0']);
      handle.dispose();
    });

    testWidgets('supplied notices are retained and a missing terms link is '
        'absent', (WidgetTester tester) async {
      await pumpSettings(
        tester,
        location: '/settings/about',
        dataSourceAttributions: () async =>
            DataSourceAttributions.fromJson(<String, Object?>{
              'kind': 'data-source-attribution',
              'version': 'data-sources-v9',
              'sources': <Object?>[
                <String, Object?>{
                  'sourceId': 'example',
                  'name': 'Example Source',
                  'sourceUrl': 'https://example.org/project',
                  'termsUrl': null,
                  'licenseName': 'CC BY-NC-SA 4.0',
                  'licenseTitle': 'Example licence title',
                  'licenseUrl': 'https://example.org/licence',
                  'status': 'active',
                  'copyrightNotice': '(c) Example Contributors',
                  'warrantyDisclaimerNotice': null,
                  'creatorDesignation': 'Example Creator',
                },
              ],
            }),
      );

      final String all = renderedText(tester).join(' ');
      expect(all, contains('Copyright · (c) Example Contributors'));
      expect(all, contains('Credit · Example Creator'));
      expect(
        find.byKey(const ValueKey<String>('data-source-example-terms')),
        findsNothing,
      );
    });

    testWidgets('an unreadable record says so and keeps the other credits', (
      WidgetTester tester,
    ) async {
      await pumpSettings(
        tester,
        location: '/settings/about',
        dataSourceAttributions: () async =>
            throw const FormatException('damaged record'),
      );

      expect(
        find.byKey(AboutSettingsScreen.sourcesUnavailableKey),
        findsOneWidget,
      );
      expect(find.text('Data source details could not be loaded.'), findsOne);
      expect(find.byKey(AboutSettingsScreen.assetCreditsKey), findsOneWidget);
      expect(find.text('Licences and notices'), findsOneWidget);
    });

    testWidgets('Licences and notices opens the offline licence viewer', (
      WidgetTester tester,
    ) async {
      await pumpSettings(tester, location: '/settings/about');
      await tester.tap(find.byKey(AboutSettingsScreen.licencesKey));
      await tester.pumpAndSettle();

      expect(find.byType(LicensePage), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(LicensePage), findsNothing);
      expect(find.byType(AboutSettingsScreen), findsOneWidget);
    });

    test(
      'the circuit, map and globe notices are registered licences',
      () async {
        TestWidgetsFlutterBinding.ensureInitialized();
        registerAtlasLicenses();
        final List<LicenseEntry> entries = await LicenseRegistry.licenses
            .toList();
        final Map<String, String> notices = <String, String>{
          for (final LicenseEntry entry in entries)
            for (final String package in entry.packages)
              package: entry.paragraphs
                  .map((LicenseParagraph p) => p.text)
                  .join('\n'),
        };
        expect(
          notices['Season Atlas geography and circuit outlines'],
          allOf(contains('Tomislav Bacinger'), contains('Natural Earth')),
        );
        expect(
          notices['Season Atlas globe imagery'],
          allOf(contains('NASA'), contains('GEBCO')),
        );
      },
    );

    test('the Jolpica and time zone notices are registered licences', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      registerDataLicenses();
      final List<LicenseEntry> entries = await LicenseRegistry.licenses
          .toList();
      final Map<String, String> notices = <String, String>{
        for (final LicenseEntry entry in entries)
          for (final String package in entry.packages)
            package: entry.paragraphs
                .map((LicenseParagraph p) => p.text)
                .join('\n'),
      };
      expect(
        notices[jolpicaLicensePackage],
        allOf(contains('Jolpica F1'), contains('CC BY-NC-SA 4.0')),
      );
      expect(
        notices[timeZoneLicensePackage],
        allOf(contains('timezone-boundary-builder'), contains('ODbL')),
      );
    });

    group('media credits', () {
      const List<MediaAttribution> demo = <MediaAttribution>[
        MediaAttribution(
          category: MediaCategory.portrait,
          attribution: 'GridView synthetic fixture',
          license: 'GridView-owned synthetic fixture',
        ),
        MediaAttribution(
          category: MediaCategory.circuitLayout,
          attribution: 'Real Rights Holder',
          license: 'CC BY 4.0',
        ),
      ];

      test('production drops synthetic credits and keeps real ones', () {
        final List<MediaAttribution> shown = visibleMediaCredits(
          demo,
          isProduction: true,
        );
        expect(shown.map((MediaAttribution c) => c.attribution), <String>[
          'Real Rights Holder',
        ]);
      });

      test('outside production every credit is shown', () {
        expect(visibleMediaCredits(demo, isProduction: false), demo);
      });

      testWidgets('a production dialog never shows a synthetic credit', (
        WidgetTester tester,
      ) async {
        await pumpSettings(
          tester,
          location: '/settings/about',
          environment: AppEnvironment.production,
          mediaAttributions: demo.take(1).toList(),
        );
        expect(find.byKey(AboutSettingsScreen.creditsKey), findsNothing);
        expect(find.textContaining('synthetic'), findsNothing);
      });

      testWidgets('a real credit is listed with its licence', (
        WidgetTester tester,
      ) async {
        await pumpSettings(
          tester,
          location: '/settings/about',
          environment: AppEnvironment.production,
          mediaAttributions: demo.skip(1).toList(),
        );
        expect(find.byKey(AboutSettingsScreen.creditsKey), findsOneWidget);
        expect(
          renderedText(tester).join(' '),
          contains('Real Rights Holder · CC BY 4.0'),
        );
      });
    });
  });

  group("What's new", () {
    testWidgets('outside production an upcoming draft is labelled as one', (
      WidgetTester tester,
    ) async {
      await pumpSettings(tester, location: '/settings/whats-new');

      expect(find.text('Coming soon'), findsOneWidget);
      expect(find.text('Draft, not released yet'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Coming soon')).dy,
        lessThan(tester.getTopLeft(find.text('2.0.0')).dy),
      );
    });

    testWidgets('production lists published releases only, in Spanish', (
      WidgetTester tester,
    ) async {
      await pumpSettings(
        tester,
        location: '/settings/whats-new',
        locale: const Locale('es'),
        environment: AppEnvironment.production,
      );

      expect(find.text('Novedades'), findsOneWidget);
      expect(find.text('Una nueva GridView'), findsOneWidget);
      expect(find.text('Próximamente'), findsNothing);
      expect(find.byKey(WhatsNewScreen.releaseKey(1)), findsOneWidget);
      expect(find.byKey(WhatsNewScreen.releaseKey(2)), findsNothing);
    });

    for (final (Locale locale, String expected) in <(Locale, String)>[
      (const Locale('en'), 'April 19, 2025'),
      (const Locale('es'), '19 de abril de 2025'),
    ]) {
      testWidgets(
        'a verified date is shown localized (${locale.languageCode})',
        (WidgetTester tester) async {
          await pumpSettings(
            tester,
            location: '/settings/whats-new',
            locale: locale,
            environment: AppEnvironment.production,
            providerOverrides: <Override>[
              releaseHistoryProvider.overrideWithValue(const <ReleaseNote>[
                ReleaseNote(
                  status: ReleaseStatus.published,
                  version: '9.9.9',
                  date: '2025-04-19',
                  changes: <ReleaseText>[ReleaseText(en: 'One.', es: 'Uno.')],
                ),
              ]),
            ],
          );
          expect(find.text(expected), findsOneWidget);
        },
      );
    }
  });

  group('retired routes', () {
    testWidgets('acknowledgements lands on the Acknowledgements dialog', (
      WidgetTester tester,
    ) async {
      await pumpSettings(tester, location: '/settings/acknowledgements');
      expect(find.byType(AboutSettingsScreen), findsOneWidget);
    });

    testWidgets('Data and updates opens What is new', (
      WidgetTester tester,
    ) async {
      await pumpSettings(tester, location: '/settings/data');
      expect(find.byType(WhatsNewScreen), findsOneWidget);
    });

    testWidgets('privacy returns to Settings', (WidgetTester tester) async {
      await pumpSettings(tester, location: '/settings/privacy');
      expect(find.byType(SettingsScreen), findsOneWidget);
    });
  });
}
