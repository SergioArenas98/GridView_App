import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/app/environment/app_environment.dart';
import 'package:gridview/core/preferences/preference_values.dart';
import 'package:gridview/features/settings/application/app_info.dart';
import 'package:gridview/features/settings/application/external_links.dart';
import 'package:gridview/features/settings/domain/data_source_attribution.dart';
import 'package:gridview/features/settings/domain/release_history.dart';
import 'package:gridview/features/settings/presentation/about_screen.dart';
import 'package:gridview/features/settings/presentation/settings_screen.dart';
import 'package:gridview/features/settings/presentation/whats_new_screen.dart';
import 'package:gridview/features/settings/presentation/widgets/settings_navigation_row.dart';
import 'package:gridview/features/shared/domain/entities/enums.dart';
import 'package:gridview/features/shared/domain/entities/media.dart';
import 'package:gridview/features/shared/presentation/widgets/primer_detail_app_bar.dart';

import '../support/a11y_harness.dart';
import '../support/component_harness.dart';
import '../support/router_harness.dart';

const Size _tall = Size(400, 1800);

Future<void> pumpSettings(
  WidgetTester tester, {
  String location = '/settings',
  Locale locale = const Locale('en'),
  AppPreferences preferences = AppPreferences.defaults,
  AppEnvironment environment = AppEnvironment.development,
  ExternalLinkConfig linkConfig = const ExternalLinkConfig(),
  ExternalLinkLauncher? linkLauncher,
  AppInfoReader appInfoReader = const FakeAppInfoReader(
    AppInfo(appName: 'GridView', version: '9.9.9', buildNumber: '42'),
  ),
  double textScale = 1.0,
  Size surfaceSize = _tall,
  bool mockData = false,
  Future<DataSourceAttributions> Function()? dataSourceAttributions,
  List<MediaAttribution> mediaAttributions = const <MediaAttribution>[],
  List<Override> providerOverrides = const <Override>[],
}) => pumpApp(
  tester,
  initialLocation: location,
  locale: locale,
  preferences: preferences,
  environment: environment,
  linkConfig: linkConfig,
  linkLauncher: linkLauncher,
  appInfoReader: appInfoReader,
  textScale: textScale,
  surfaceSize: surfaceSize,
  mockData: mockData,
  dataSourceAttributions: dataSourceAttributions,
  mediaAttributions: mediaAttributions,
  providerOverrides: providerOverrides,
  disableAnimations: true,
);

/// Taps the app bar's back control, i.e. the Android back affordance: the
/// circular Primer back of every Settings screen (Steps 55C.13A and
/// 55C.13B).
Future<void> tapBack(WidgetTester tester) async {
  final Finder back = find.byType(PrimerDetailBackButton);
  expect(back, findsOneWidget, reason: 'a pushed screen must offer back');
  await tester.tap(back);
  await tester.pumpAndSettle();
}

/// Every string rendered anywhere in the tree.
List<String> renderedText(WidgetTester tester) => tester
    .widgetList<Text>(find.byType(Text))
    .map((Text t) => t.data ?? t.textSpan?.toPlainText() ?? '')
    .toList(growable: false);

/// Every semantic label in the tree.
List<String> semanticLabels(WidgetTester tester) => tester
    .widgetList<Semantics>(find.byType(Semantics))
    .map((Semantics s) => s.properties.label ?? '')
    .where((String s) => s.isNotEmpty)
    .toList(growable: false);

void main() {
  group('Settings root', () {
    testWidgets('shows every section and the current preference values', (
      WidgetTester tester,
    ) async {
      await pumpSettings(tester);

      expect(find.text('Settings'), findsWidgets);
      expect(find.text('Preferences'), findsOneWidget);
      expect(find.text('Application'), findsOneWidget);

      // Each preference row shows its own value, as localized copy.
      expect(find.text('Language'), findsOneWidget);
      expect(find.text('System default'), findsOneWidget);
      expect(find.text('Theme'), findsOneWidget);
      expect(find.text('Dark'), findsOneWidget);
      expect(find.text('Time display'), findsOneWidget);
      expect(find.text('Device time'), findsOneWidget);
    });

    testWidgets('is no longer a skeleton: no dark-only theme note remains', (
      WidgetTester tester,
    ) async {
      await pumpSettings(tester);
      expect(
        renderedText(tester).join(' '),
        isNot(contains('Only a dark theme')),
      );
    });

    testWidgets('preference values are localized copy, not wire tokens', (
      WidgetTester tester,
    ) async {
      // A token is proved absent by showing the value *changes with the locale*:
      // an English label such as "Dark" is spelled like its token, so equality
      // alone cannot distinguish real copy from a leaked token. Spanish can.
      await pumpSettings(
        tester,
        preferences: const AppPreferences(
          language: AppLanguagePreference.spanish,
          theme: AppThemePreference.light,
          timeDisplay: TimeDisplayPreference.both,
        ),
      );
      final List<String> rendered = renderedText(tester);

      expect(rendered, contains('Claro'));
      expect(rendered, contains('Ambas'));
      // No English label — and therefore no token spelled like one — survives.
      for (final String english in <String>[
        'Light',
        'Dark',
        'Both',
        'Device time',
        'Event time',
        'System default',
      ]) {
        expect(rendered, isNot(contains(english)), reason: english);
      }
      // The multi-word tokens have no label that could coincide with them.
      for (final String token in <String>[
        'system',
        'device',
        'event',
        'both',
      ]) {
        expect(rendered, isNot(contains(token)), reason: token);
      }
    });

    testWidgets('reflects a non-default preference snapshot', (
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

      // Spanish is selected, so the whole screen is Spanish.
      expect(find.text('Ajustes'), findsWidgets);
      expect(find.text('Claro'), findsOneWidget);
      expect(find.text('Ambas'), findsOneWidget);
    });

    testWidgets('the developer section is absent in production', (
      WidgetTester tester,
    ) async {
      await pumpSettings(tester, environment: AppEnvironment.production);
      expect(find.text('Developer'), findsNothing);
      expect(find.text('Component catalogue'), findsNothing);
    });

    testWidgets('the developer section is present outside production', (
      WidgetTester tester,
    ) async {
      await pumpSettings(tester, environment: AppEnvironment.staging);
      expect(find.text('Developer'), findsOneWidget);
      expect(find.text('Component catalogue'), findsOneWidget);
    });
  });

  group('preference selection', () {
    testWidgets('changing the theme applies immediately and persists in the '
        'snapshot', (WidgetTester tester) async {
      await pumpSettings(tester);

      await tester.tap(find.byKey(const ValueKey<String>('settings-theme')));
      await tester.pumpAndSettle();

      expect(find.text('System'), findsOneWidget);
      expect(find.text('Dark'), findsOneWidget);
      expect(find.text('Light'), findsOneWidget);

      await tester.tap(
        find.byKey(
          const ValueKey<Object?>('preference-option-AppThemePreference.light'),
        ),
      );
      await tester.pumpAndSettle();

      // Back on the root, the row summary reflects the new value.
      await tapBack(tester);
      await tester.pumpAndSettle();
      expect(find.text('Light'), findsOneWidget);
    });

    testWidgets('changing the language re-renders the whole screen', (
      WidgetTester tester,
    ) async {
      await pumpSettings(tester);

      await tester.tap(find.byKey(const ValueKey<String>('settings-language')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(
          const ValueKey<Object?>(
            'preference-option-AppLanguagePreference.spanish',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // The selection screen itself is now Spanish.
      expect(find.text('Idioma'), findsWidgets);

      await tapBack(tester);
      await tester.pumpAndSettle();
      expect(find.text('Ajustes'), findsWidgets);
      expect(find.text('Preferencias'), findsOneWidget);
    });

    testWidgets('changing the time display applies immediately', (
      WidgetTester tester,
    ) async {
      await pumpSettings(tester);

      await tester.tap(find.byKey(const ValueKey<String>('settings-time')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(
          const ValueKey<Object?>(
            'preference-option-TimeDisplayPreference.event',
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tapBack(tester);
      await tester.pumpAndSettle();

      expect(find.text('Event time'), findsOneWidget);
    });

    testWidgets('the selected option exposes radio-group semantics', (
      WidgetTester tester,
    ) async {
      await pumpSettings(tester, location: '/settings/theme');
      await tester.pumpAndSettle();

      final Iterable<Semantics> options = tester
          .widgetList<Semantics>(find.byType(Semantics))
          .where(
            (Semantics s) => s.properties.inMutuallyExclusiveGroup ?? false,
          );
      expect(options, hasLength(3));
      expect(
        options.where((Semantics s) => s.properties.checked ?? false),
        hasLength(1),
      );
      // Selection is announced by the radio's checked state, never by the
      // glyph alone; the literal ", Selected" suffix is no longer appended
      // (Step 55C.13A, owner decision: no duplicate announcement).
      final String? selectedLabel = options
          .firstWhere((Semantics s) => s.properties.checked ?? false)
          .properties
          .label;
      expect(selectedLabel, 'Dark');
      expect(selectedLabel, isNot(contains('Selected')));
    });
  });

  group('Settings navigation', () {
    testWidgets('the root lists exactly the preference and application rows', (
      WidgetTester tester,
    ) async {
      await pumpSettings(
        tester,
        environment: AppEnvironment.production,
        linkConfig: ExternalLinkConfig(
          privacyPolicy: ExternalLink.parse('https://example.org/privacy'),
        ),
      );

      expect(find.text('Preferences'), findsOneWidget);
      expect(find.text('Application'), findsOneWidget);
      expect(find.text("What's new"), findsOneWidget);
      expect(find.text('App information'), findsOneWidget);
      expect(find.text('Privacy policy'), findsOneWidget);
      for (final String retired in <String>[
        'Data and updates',
        'Acknowledgements',
        'Privacy and legal',
        'Send feedback',
        'Data and application',
        'Privacy and support',
      ]) {
        expect(find.text(retired), findsNothing, reason: retired);
      }
    });

    testWidgets('the Spanish root names the three application rows', (
      WidgetTester tester,
    ) async {
      await pumpSettings(
        tester,
        locale: const Locale('es'),
        environment: AppEnvironment.production,
        linkConfig: ExternalLinkConfig(
          privacyPolicy: ExternalLink.parse('https://example.org/privacy'),
        ),
      );

      expect(find.text('Novedades'), findsOneWidget);
      expect(find.text('Información de la aplicación'), findsOneWidget);
      expect(find.text('Política de privacidad'), findsOneWidget);
    });

    testWidgets('retired routes land on a screen that exists', (
      WidgetTester tester,
    ) async {
      await pumpSettings(tester, location: '/settings/acknowledgements');
      await tester.pumpAndSettle();
      expect(find.byType(AboutSettingsScreen), findsOneWidget);
    });

    testWidgets('the retired Data and updates link opens What is new', (
      WidgetTester tester,
    ) async {
      await pumpSettings(tester, location: '/settings/data');
      await tester.pumpAndSettle();
      expect(find.byType(WhatsNewScreen), findsOneWidget);
    });

    testWidgets('the retired privacy link returns to Settings', (
      WidgetTester tester,
    ) async {
      await pumpSettings(tester, location: '/settings/privacy');
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
    });
  });

  group('App information', () {
    // The sentence that credits the source, whose two names are links.
    final Finder credit = find.byKey(
      const ValueKey<String>('data-source-jolpica-credit'),
    );
    // Taps the inline link whose text is [text], by the glyphs' own position.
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

    testWidgets('groups the name with the real installed version, and states '
        'independence', (WidgetTester tester) async {
      await pumpSettings(tester, location: '/settings/about');
      await tester.pumpAndSettle();

      expect(find.text('GridView'), findsOneWidget);
      expect(find.text('Version 9.9.9'), findsOneWidget);
      // One block: the name sits directly above the version.
      expect(
        tester.getBottomLeft(find.text('GridView')).dy,
        lessThan(tester.getTopLeft(find.text('Version 9.9.9')).dy + 8),
      );
      // Neither the build number nor the old labelled rows remain.
      expect(find.text('42'), findsNothing);
      expect(find.text('Build'), findsNothing);
      expect(find.text('Application'), findsNothing);
      expect(
        find.text(
          'GridView is an independent application, not affiliated with '
          'Formula 1, the FIA or its teams.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('unresolvable package metadata omits the version rather than '
        'guessing one', (WidgetTester tester) async {
      await pumpSettings(
        tester,
        location: '/settings/about',
        appInfoReader: const FakeAppInfoReader(AppInfo.unknown, fails: true),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Version'), findsNothing);
      expect(find.text('1.2.1'), findsNothing);
      // The screen still renders.
      expect(find.text('GridView'), findsOneWidget);
    });

    testWidgets('credits Jolpica F1 in two sentences, with no ingestion '
        'detail', (WidgetTester tester) async {
      await pumpSettings(tester, location: '/settings/about');
      await tester.pumpAndSettle();

      expect(find.text('Data source'), findsOneWidget);
      // No images are stored, so there is no Images section and no empty note.
      expect(find.text('Images'), findsNothing);
      expect(find.byKey(AboutSettingsScreen.creditsKey), findsNothing);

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
      // The expanded licence name, raw URLs and the old paragraphs are gone.
      for (final String removed in <String>[
        'Creative Commons Attribution',
        'github.com',
        'https',
        'transforms, normalizes',
        'has not reviewed or endorsed',
        'does not guarantee uptime, availability or correctness',
        'hourly',
        'schedule',
        'batches',
        'operator',
        'Not connected yet',
        'Environment',
        'API version',
        'Current season',
        'OpenF1',
        'Ergast',
        'live data',
        'official data',
      ]) {
        expect(all, isNot(contains(removed)), reason: removed);
      }
    });

    testWidgets('credits Jolpica F1 in Spanish, with the disclaimer '
        'translated', (WidgetTester tester) async {
      await pumpSettings(
        tester,
        location: '/settings/about',
        locale: const Locale('es'),
      );
      await tester.pumpAndSettle();

      final String all = renderedText(tester).join(' ');
      expect(find.text('Fuente de datos'), findsOneWidget);
      expect(find.text('Versión 9.9.9'), findsOneWidget);
      expect(
        all,
        contains(
          'GridView es una aplicación independiente, no afiliada a la Fórmula '
          '1, la FIA ni a sus equipos.',
        ),
      );
      expect(
        all,
        contains(
          'Datos de Jolpica F1, adaptados por GridView bajo la licencia '
          'CC BY-NC-SA 4.0.',
        ),
      );
      expect(
        all,
        contains(
          'Jolpica F1 no respalda esta aplicación ni garantiza el tiempo de '
          'actividad, la disponibilidad o la exactitud de los datos.',
        ),
      );
      // The English notice is not shown on a Spanish screen.
      expect(all, isNot(contains('does not guarantee')));
      expect(find.text('Condiciones de uso'), findsOneWidget);
    });

    testWidgets('the source name, the licence and Terms of use open exactly '
        'the recorded links', (WidgetTester tester) async {
      final RecordingExternalLinkLauncher launcher =
          RecordingExternalLinkLauncher();
      await pumpSettings(
        tester,
        location: '/settings/about',
        linkLauncher: launcher,
      );
      await tester.pumpAndSettle();

      await tapInCredit(tester, 'Jolpica F1');
      await tester.pumpAndSettle();
      await tapInCredit(tester, 'CC BY-NC-SA 4.0');
      await tester.pumpAndSettle();
      final Finder terms = find.byKey(
        const ValueKey<String>('data-source-jolpica-terms'),
      );
      await tester.ensureVisible(terms);
      await tester.tap(terms);
      await tester.pumpAndSettle();

      expect(launcher.opened, <Uri>[
        Uri.parse('https://github.com/jolpica/jolpica-f1'),
        Uri.parse('https://creativecommons.org/licenses/by-nc-sa/4.0/'),
        Uri.parse('https://github.com/jolpica/jolpica-f1/blob/main/TERMS.md'),
      ]);
    });

    testWidgets('the inline names are announced as links', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await pumpSettings(tester, location: '/settings/about');
      await tester.pumpAndSettle();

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
        'simply absent', (WidgetTester tester) async {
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
      await tester.pumpAndSettle();

      final String all = renderedText(tester).join(' ');
      expect(all, contains('(c) Example Contributors'));
      expect(all, contains('Example Creator'));
      expect(
        find.byKey(const ValueKey<String>('data-source-example-terms')),
        findsNothing,
      );
    });

    testWidgets('an unreadable record says so and never reads as no sources', (
      WidgetTester tester,
    ) async {
      await pumpSettings(
        tester,
        location: '/settings/about',
        dataSourceAttributions: () async =>
            throw const FormatException('broken record'),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(AboutSettingsScreen.sourcesUnavailableKey),
        findsOneWidget,
      );
      expect(
        find.text('Data source details could not be loaded.'),
        findsOneWidget,
      );
      expect(find.byKey(AboutSettingsScreen.sourcesKey), findsNothing);
    });

    group('synthetic media credits', () {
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

      testWidgets('a production screen never shows a synthetic credit', (
        WidgetTester tester,
      ) async {
        await pumpSettings(
          tester,
          location: '/settings/about',
          environment: AppEnvironment.production,
          mediaAttributions: demo.take(1).toList(),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(AboutSettingsScreen.creditsKey), findsNothing);
        expect(find.textContaining('synthetic'), findsNothing);
        expect(find.text('Images'), findsNothing);
      });
    });
  });

  group("What's new", () {
    testWidgets('lists published releases newest first, offline', (
      WidgetTester tester,
    ) async {
      await pumpSettings(
        tester,
        location: '/settings/whats-new',
        environment: AppEnvironment.production,
      );
      await tester.pumpAndSettle();

      expect(find.byType(WhatsNewScreen), findsOneWidget);
      expect(find.text("What's new"), findsWidgets);
      final double v2 = tester.getTopLeft(find.text('2.0.0')).dy;
      final double v121 = tester.getTopLeft(find.text('1.2.1')).dy;
      expect(v2, lessThan(v121));
      // No release carries an unverified date.
      expect(find.textContaining('2025'), findsNothing);
      // Production never announces an unreleased draft.
      expect(find.text('Coming soon'), findsNothing);
      expect(find.text('Draft, not released yet'), findsNothing);
    });

    testWidgets('outside production an upcoming draft is labelled as one', (
      WidgetTester tester,
    ) async {
      await pumpSettings(tester, location: '/settings/whats-new');
      await tester.pumpAndSettle();

      expect(find.text('Coming soon'), findsOneWidget);
      expect(find.text('Draft, not released yet'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Coming soon')).dy,
        lessThan(tester.getTopLeft(find.text('2.0.0')).dy),
      );
    });

    testWidgets('renders in Spanish', (WidgetTester tester) async {
      await pumpSettings(
        tester,
        location: '/settings/whats-new',
        locale: const Locale('es'),
        environment: AppEnvironment.production,
      );
      await tester.pumpAndSettle();

      expect(find.text('Novedades'), findsWidgets);
      expect(find.text('Una nueva GridView'), findsOneWidget);
      expect(find.text('GridView, reconstruida'), findsNothing);
    });

    // No shipped release has a verified date yet, so the date path is proven
    // with an injected one.
    for (final (Locale locale, String expected) in <(Locale, String)>[
      (const Locale('en'), 'April 19, 2025'),
      (const Locale('es'), '19 de abril de 2025'),
    ]) {
      testWidgets(
        'a verified date is shown localised (${locale.languageCode})',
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
          await tester.pumpAndSettle();
          expect(find.text(expected), findsOneWidget);
        },
      );
    }

    testWidgets('the release headings are accessibility headings', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await pumpSettings(
        tester,
        location: '/settings/whats-new',
        environment: AppEnvironment.production,
      );
      await tester.pumpAndSettle();

      expect(
        tester.getSemantics(find.text('2.0.0')).flagsCollection.isHeader,
        isTrue,
      );
      handle.dispose();
    });
  });

  group('accessibility', () {
    testWidgets('every preference row is a labelled button of at least 48px', (
      WidgetTester tester,
    ) async {
      await pumpSettings(tester);

      for (final String key in <String>[
        'settings-language',
        'settings-theme',
        'settings-time',
        'settings-whats-new',
        'settings-about',
      ]) {
        final Finder row = find.byKey(ValueKey<String>(key));
        expect(row, findsOneWidget, reason: key);
        expect(
          tester.getSize(row).height,
          greaterThanOrEqualTo(48.0),
          reason: key,
        );
      }
    });

    testWidgets('a row label carries both its title and its current value', (
      WidgetTester tester,
    ) async {
      await pumpSettings(tester);
      expect(semanticLabels(tester), contains('Time display, Device time'));
    });

    testWidgets(
      'the whole screen stays usable at 200% text on a narrow phone',
      (WidgetTester tester) async {
        await pumpSettings(
          tester,
          textScale: 2.0,
          surfaceSize: const Size(320, 3600),
        );

        expect(tester.takeException(), isNull);
        expect(find.text('Language'), findsOneWidget);
        expect(find.text('Time display'), findsOneWidget);
      },
    );

    testWidgets('selection screens stay usable at 200% text', (
      WidgetTester tester,
    ) async {
      for (final String route in <String>[
        '/settings/language',
        '/settings/theme',
        '/settings/time',
      ]) {
        await pumpSettings(
          tester,
          location: route,
          textScale: 2.0,
          surfaceSize: const Size(320, 1600),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: route);
      }
    });
  });

  group('both themes', () {
    testWidgets('Settings renders in the light theme without exception', (
      WidgetTester tester,
    ) async {
      await pumpSettings(
        tester,
        preferences: AppPreferences.defaults.copyWith(
          theme: AppThemePreference.light,
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Preferences'), findsOneWidget);
    });
  });

  // --- Settings row accessible name -----------------------------------------
  //
  // The row composes one label over an excluded subtree, so whatever the
  // composition omits is simply never spoken. The description was once
  // omitted, and it is the part that explains what a row does — "Component
  // catalogue" alone says nothing about "Design-system gallery, development
  // only". Step 55C.13BR ports these checks from the retired legacy
  // `GvSettingsRow` to the Primer `SettingsNavigationRow` (Step 55C.13A),
  // which composes its label with the same rule (`settingsSpokenLabel`).
  group('SettingsNavigationRow speaks everything it shows', () {
    testWidgets('a title-only row speaks its title and nothing else', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await pumpComponent(
        tester,
        SettingsNavigationRow(title: 'Language', onActivate: () async {}),
      );

      expect(nodeLabelled(tester, 'Language').flagsCollection.isButton, isTrue);
      expect(labelOccurrences(tester, 'Language'), 1);
      handle.dispose();
    });

    testWidgets('a row with a description speaks the description too', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await pumpComponent(
        tester,
        SettingsNavigationRow(
          title: 'Component catalogue',
          description: 'Design-system gallery, development only',
          onActivate: () async {},
        ),
      );

      expect(
        renderedLabels(tester),
        contains(
          'Component catalogue, Design-system gallery, development only',
        ),
      );
      handle.dispose();
    });

    testWidgets('a preference row speaks title, then value', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await pumpComponent(
        tester,
        SettingsNavigationRow(
          title: 'Theme',
          value: 'Dark',
          onActivate: () async {},
        ),
      );

      // Spoken in the order it is read on screen, deterministically.
      expect(renderedLabels(tester), contains('Theme, Dark'));
      handle.dispose();
    });

    test('the composed label keeps reading order: title, value, then '
        'description', () {
      expect(
        settingsSpokenLabel(<String?>[
          'Theme',
          'Dark',
          'Follows the flagship palette',
        ]),
        'Theme, Dark, Follows the flagship palette',
      );
    });

    testWidgets('a blank description or value is omitted cleanly', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await pumpComponent(
        tester,
        SettingsNavigationRow(
          title: 'Language',
          value: '   ',
          description: '',
          onActivate: () async {},
        ),
      );

      expect(
        renderedLabels(tester),
        contains('Language'),
        reason: 'no dangling separator and no empty component',
      );
      expect(
        settingsSpokenLabel(<String?>['Language', '   ', '', null]),
        'Language',
      );
      handle.dispose();
    });

    for (final (String title, String? value, String? description)
        in <(String, String?, String?)>[
          ('Theme', 'Dark', null),
          (
            'Component catalogue',
            null,
            'Design-system gallery, development only',
          ),
        ]) {
      testWidgets('the visible descendants never repeat the composed label: '
          '$title', (WidgetTester tester) async {
        final SemanticsHandle handle = tester.ensureSemantics();
        await pumpComponent(
          tester,
          SettingsNavigationRow(
            title: title,
            value: value,
            description: description,
            onActivate: () async {},
          ),
        );

        // Each component is visible…
        for (final String part in <String>[title, ?value, ?description]) {
          expect(find.text(part), findsOneWidget, reason: part);
          // …and each is spoken exactly once, from the composed label alone.
          expect(labelOccurrences(tester, part), 1, reason: part);
        }
        handle.dispose();
      });
    }
  });
}
