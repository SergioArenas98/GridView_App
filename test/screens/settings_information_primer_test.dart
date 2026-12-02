// The Settings information screens in Primer V2: App information (identity,
// compact data-source attribution, conditional media credits) and What's new
// (the offline release history). Data and updates, Acknowledgements and
// Privacy and legal were retired; the privacy policy is a direct link on the
// Settings root (settings_primer_test.dart).
//
// Scenario names that survive from the approved reference gallery
// (`settings/information/README.md`): A1 sources, I1-I2 identity, and the
// states gallery frames 1-5.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/app/environment/app_environment.dart';
import 'package:gridview/core/preferences/preference_values.dart';
import 'package:gridview/core/theme/theme.dart';
import 'package:gridview/core/widgets/widgets.dart';
import 'package:gridview/features/settings/application/app_info.dart';
import 'package:gridview/features/settings/application/external_links.dart';
import 'package:gridview/features/settings/domain/data_source_attribution.dart';
import 'package:gridview/features/settings/presentation/about_screen.dart';
import 'package:gridview/features/settings/presentation/whats_new_screen.dart';
import 'package:gridview/features/settings/presentation/widgets/data_source_attribution_card.dart';
import 'package:gridview/features/settings/presentation/widgets/settings_app_bar.dart';
import 'package:gridview/features/settings/presentation/widgets/settings_external_link_row.dart';
import 'package:gridview/features/settings/presentation/widgets/settings_information.dart';
import 'package:gridview/features/settings/presentation/widgets/settings_navigation_row.dart';
import 'package:gridview/features/settings/presentation/widgets/settings_primer_text.dart';
import 'package:gridview/features/settings/presentation/widgets/settings_snackbar.dart';
import 'package:gridview/features/shared/domain/entities/enums.dart';
import 'package:gridview/features/shared/domain/entities/media.dart';
import 'package:gridview/features/shared/presentation/widgets/primer_detail_app_bar.dart';

import '../support/primer_fonts.dart';
import '../support/responsive_cases.dart';
import '../support/router_harness.dart';

const Size _tall = Size(390, 3200);
const String _openFailed = 'That link could not be opened.';

Map<String, Object?> _source({
  String id = 'example',
  String name = 'Example Source',
  String status = 'active',
  String? termsUrl,
  String? copyright = '(c) Example Contributors',
  String? warranty,
  String? creator = 'Example Creator',
}) => <String, Object?>{
  'sourceId': id,
  'name': name,
  'sourceUrl': 'https://example.org/project',
  'termsUrl': termsUrl,
  'licenseName': 'CC BY-NC-SA 4.0',
  'licenseTitle': 'Example licence title',
  'licenseUrl': 'https://example.org/licence',
  'status': status,
  'copyrightNotice': copyright,
  'warrantyDisclaimerNotice': warranty,
  'creatorDesignation': creator,
};

Future<DataSourceAttributions> Function() _record(
  List<Map<String, Object?>> sources,
) =>
    () async => DataSourceAttributions.fromJson(<String, Object?>{
      'kind': 'data-source-attribution',
      'version': 'data-sources-v9',
      'sources': sources,
    });

Future<void> _pump(
  WidgetTester tester, {
  required String location,
  AppEnvironment environment = AppEnvironment.production,
  ExternalLinkLauncher? launcher,
  AppThemePreference theme = AppThemePreference.dark,
  Locale locale = const Locale('en'),
  double textScale = 1,
  Size size = _tall,
  AppInfo appInfo = const AppInfo(
    appName: 'GridView',
    version: '1.2.1',
    buildNumber: '7',
  ),
  Future<DataSourceAttributions> Function()? sources,
  List<MediaAttribution> media = const <MediaAttribution>[],
  Stream<List<MediaAttribution>>? mediaStream,
  bool settle = true,
}) async {
  await loadArchivo(tester);
  FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic;
  await pumpApp(
    tester,
    initialLocation: location,
    environment: environment,
    linkLauncher: launcher,
    preferences: AppPreferences.defaults.copyWith(theme: theme),
    locale: locale,
    textScale: textScale,
    surfaceSize: size,
    appInfoReader: FakeAppInfoReader(appInfo),
    dataSourceAttributions: sources,
    mediaAttributions: media,
    mediaAttributionsStream: mediaStream,
    disableAnimations: true,
  );
  if (settle) await tester.pumpAndSettle();
}

GvPrimerRoles _roles(WidgetTester tester) =>
    GvPrimerSurface.of(tester.element(find.byType(SettingsAppBar).last)).roles;

/// Every string rendered on the current screen.
List<String> _texts(WidgetTester tester) => <String>[
  for (final Element e in find.byType(RichText).evaluate())
    (e.renderObject! as RenderParagraph).text.toPlainText(),
];

/// The fact whose label is [label].
Finder _fact(String label) =>
    find.ancestor(of: find.text(label), matching: find.byType(SettingsFact));

/// The value [Text] of the fact labelled [label].
Text _factValue(WidgetTester tester, String label, String value) =>
    tester.widget<Text>(
      find.descendant(of: _fact(label), matching: find.text(value)),
    );

double _wdth(TextStyle? style) =>
    style?.fontVariations
        ?.where((FontVariation v) => v.axis == 'wdth')
        .map((FontVariation v) => v.value)
        .firstOrNull ??
    100;

Future<void> _keyboardMode(WidgetTester tester) async {
  await tester.sendKeyEvent(LogicalKeyboardKey.shiftLeft);
  await tester.pump();
  expect(FocusManager.instance.highlightMode, FocusHighlightMode.traditional);
}

FocusNode _targetNode(WidgetTester tester, Finder target) => Focus.of(
  tester.element(
    find.descendant(of: target, matching: find.byType(GestureDetector)).first,
  ),
);

bool _ringVisible(WidgetTester tester, Finder target) => tester
    .widget<GvPrimerFocusRing>(
      find.descendant(of: target, matching: find.byType(GvPrimerFocusRing)),
    )
    .visible;

/// The shared Primer chrome and no legacy surface.
void _expectPrimerChrome(WidgetTester tester) {
  expect(find.byType(SettingsAppBar), findsOneWidget);
  expect(find.byType(PrimerDetailBackButton), findsOneWidget);
  // The retired GvScreenScaffold always drew this legacy Material bar.
  expect(find.byType(GvAppBar), findsNothing);
  expect(find.byType(GvContentCard), findsNothing);
  expect(find.byType(GvSkeletonBlock), findsNothing);
  expect(find.byType(BackButton), findsNothing);
}

/// Nothing visible is a raw URL, a scheme or a technical identifier.
void _expectNoTechnicalText(WidgetTester tester) {
  for (final String text in _texts(tester)) {
    for (final String banned in <String>[
      'http',
      'https',
      'example.org/privacy',
      'mailto',
      'data-sources-v',
      'jolpica-',
      'sourceId',
    ]) {
      if (banned == 'jolpica-' && text.startsWith('github.com/')) continue;
      expect(text, isNot(contains(banned)), reason: text);
    }
  }
}

/// No clipped or overflowing text inside [screen]; whole words except
/// displayed addresses (free to break anywhere) and hyphenated licence
/// tokens (SF-14: natural wrapping, nothing inserted), and [breakable]
/// texts whose single word is wider than the column at every approved width
/// (they wrap where the line breaker allows: the readable fallback).
void _expectAllTextVisible(
  WidgetTester tester,
  Finder screen, {
  Set<String> breakable = const <String>{},
}) {
  expect(tester.takeException(), isNull);
  final Rect bounds = tester.getRect(screen);
  for (final Element e
      in find
          .descendant(of: screen, matching: find.byType(RichText))
          .evaluate()) {
    final RenderParagraph p = e.renderObject! as RenderParagraph;
    final String text = p.text.toPlainText();
    if (text.trim().isEmpty) continue;
    expect(p.didExceedMaxLines, isFalse, reason: text);
    expect(p.textSize.width, lessThanOrEqualTo(p.size.width + 0.5));
    expect(p.textSize.height, lessThanOrEqualTo(p.size.height + 0.5));
    final Rect box = p.localToGlobal(Offset.zero) & p.size;
    expect(box.left, greaterThanOrEqualTo(bounds.left - 0.5), reason: text);
    expect(box.right, lessThanOrEqualTo(bounds.right + 0.5), reason: text);
    if (breakable.contains(text)) continue;
    for (final RegExpMatch m in RegExp(r'\S+').allMatches(text)) {
      final String word = m[0]!;
      if (word.contains('/') || word.contains('-')) continue;
      final Set<double> tops = <double>{
        for (final TextBox b in p.getBoxesForSelection(
          TextSelection(baseOffset: m.start, extentOffset: m.end),
        ))
          b.top.roundToDouble(),
      };
      expect(tops, hasLength(1), reason: '"$word" breaks inside "$text"');
    }
  }
}

/// Every Primer target on screen is at least 48dp each way.
void _expectTargets(WidgetTester tester) {
  for (final Element e in find.byType(GvPrimerFocusTarget).evaluate()) {
    final Size s = tester.getSize(find.byWidget(e.widget));
    expect(s.height, greaterThanOrEqualTo(48));
    expect(s.width, greaterThanOrEqualTo(48));
  }
}

AttributedString _attributedLabel(WidgetTester tester, Finder finder) =>
    tester.getSemantics(finder).attributedLabel;

/// Opens a Settings screen titled [title] above the current one.
///
/// The app-bar title fit (SF-10R) is a property of [SettingsAppBar], not of
/// any one screen. It was exercised through the retired "Acknowledgements"
/// title, the only single word wider than the column at 320dp and 200%. No
/// remaining screen is titled that way, so the same widget is opened with
/// that exact title to keep every numeric assertion meaningful.
Future<void> _openTitled(WidgetTester tester, String title) async {
  unawaited(
    Navigator.of(tester.element(find.byType(SettingsAppBar))).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => SettingsPrimerScaffold(
          title: title,
          body: (BuildContext context, double bottomPadding) =>
              const SizedBox.shrink(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() {
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic;
  });

  group('App information', () {
    final Finder credit = find.byKey(
      const ValueKey<String>('data-source-jolpica-credit'),
    );

    testWidgets('I1 name and version are one block, then the independence '
        'statement', (WidgetTester tester) async {
      await _pump(
        tester,
        location: '/settings/about',
        appInfo: const AppInfo(
          appName: 'GridView',
          version: '3.4.5',
          buildNumber: '99',
        ),
      );
      _expectPrimerChrome(tester);
      expect(find.text('GridView'), findsOneWidget);
      expect(find.text('Version 3.4.5'), findsOneWidget);
      expect(
        tester.getBottomLeft(find.text('GridView')).dy,
        lessThan(tester.getTopLeft(find.text('Version 3.4.5')).dy + 8),
      );
      // The build number is no longer shown.
      expect(find.text('99'), findsNothing);
      expect(find.text('Build'), findsNothing);
      expect(find.text('Application'), findsNothing);
      // One accessibility node: "GridView, Version 3.4.5".
      expect(
        tester.getSemantics(find.text('Version 3.4.5')).label,
        'GridView\nVersion 3.4.5',
      );
      expect(find.byType(SettingsFact), findsNothing);
      expect(
        find.text(
          'GridView is an independent application, not affiliated with '
          'Formula 1, the FIA or its teams.',
        ),
        findsOneWidget,
      );
      // The statement follows the identity block.
      expect(
        tester.getTopLeft(find.textContaining('independent application')).dy,
        greaterThan(tester.getBottomLeft(find.text('Version 3.4.5')).dy),
      );
    });

    testWidgets('I2 unreadable metadata shows only the application name', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        location: '/settings/about',
        appInfo: AppInfo.unknown,
      );
      expect(find.text(AppInfo.unknown.appName), findsOneWidget);
      expect(find.textContaining('Version'), findsNothing);
    });

    testWidgets('A1 production: one compact source section, no media credits, '
        'no empty note', (WidgetTester tester) async {
      await _pump(tester, location: '/settings/about');
      _expectPrimerChrome(tester);
      expect(find.text('Data source'), findsOneWidget);
      expect(find.byKey(AboutSettingsScreen.sourcesKey), findsOneWidget);
      // Known-empty media is simply absent: no section, no sentence.
      expect(find.text('Images'), findsNothing);
      expect(find.byKey(AboutSettingsScreen.creditsKey), findsNothing);
      expect(find.text('No attributions are stored yet.'), findsNothing);
      // One external row (Terms of use) with the open glyph and no chevron;
      // the source and licence are inline links, not rows.
      expect(find.byType(SettingsExternalLinkRow), findsOneWidget);
      expect(find.byType(GvPrimerRowChevron), findsNothing);
      // The legal strings are intact: nothing inserted into "BY-NC-SA".
      final String all = _texts(tester).join('\n');
      expect(
        all,
        contains(
          'Data from Jolpica F1, adapted by GridView under the CC BY-NC-SA 4.0 '
          'licence.',
        ),
      );
      for (final String inserted in <String>['‑', '⁠', ' ', '­', '​']) {
        expect(all, isNot(contains(inserted)));
      }
      _expectNoTechnicalText(tester);
    });

    testWidgets('the source credit says nothing about how data arrives', (
      WidgetTester tester,
    ) async {
      for (final String status in <String>['dormant', 'active', 'automatic']) {
        await _pump(
          tester,
          location: '/settings/about',
          sources: _record(<Map<String, Object?>>[_source(status: status)]),
        );
        final String all = _texts(tester).join('\n');
        for (final String removed in <String>[
          'hourly',
          'schedule',
          'batch',
          'Not connected yet',
          'retrieve',
          'operator',
        ]) {
          expect(all, isNot(contains(removed)), reason: '$status $removed');
        }
      }
    });

    testWidgets('the inline names are links and Terms of use is a button; '
        'they open the recorded links', (WidgetTester tester) async {
      final RecordingExternalLinkLauncher launcher =
          RecordingExternalLinkLauncher();
      await _pump(tester, location: '/settings/about', launcher: launcher);

      // Terms of use: a meaningful label, never a URL.
      final Finder terms = find.byKey(
        const ValueKey<String>('data-source-jolpica-terms'),
      );
      final SemanticsNode node = tester.getSemantics(terms);
      expect(node.label, 'Terms of use');
      expect(node.flagsCollection.isButton, isTrue);
      expect(node.label, isNot(contains('https')));
      expect(
        tester.getSize(terms).height,
        greaterThanOrEqualTo(SettingsExternalLinkRow.minHeight),
      );

      // The inline links: each is a separate accessibility link.
      final List<String> links = <String>[];
      void visit(SemanticsNode n) {
        if (n.flagsCollection.isLink) links.add(n.label);
        n.visitChildren((SemanticsNode c) {
          visit(c);
          return true;
        });
      }

      visit(
        tester.getSemantics(
          find.descendant(of: credit, matching: find.byType(RichText)),
        ),
      );
      expect(links, <String>['Jolpica F1', 'CC BY-NC-SA 4.0']);

      await tester.ensureVisible(terms);
      await tester.tap(terms);
      await tester.pumpAndSettle();
      expect(launcher.opened, <Uri>[
        Uri.parse('https://github.com/jolpica/jolpica-f1/blob/main/TERMS.md'),
      ]);
    });

    testWidgets('a failed attribution link shows the Primer snackbar', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        location: '/settings/about',
        launcher: RecordingExternalLinkLauncher(succeeds: false),
      );
      final Finder row = find.byKey(
        const ValueKey<String>('data-source-jolpica-terms'),
      );
      await tester.ensureVisible(row);
      await tester.tap(row);
      await tester.pump();
      expect(find.byType(SettingsSnackbarContent), findsOneWidget);
      expect(find.text(_openFailed), findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);
    });

    testWidgets('Spanish: the disclaimer is translated, supplied notices stay '
        'in their own language and are marked for speech', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        location: '/settings/about',
        locale: const Locale('es'),
        sources: _record(<Map<String, Object?>>[
          _source(
            id: 'jolpica',
            name: 'Jolpica F1',
            creator: 'Example Creator',
          ),
        ]),
      );
      final String all = _texts(tester).join('\n');
      expect(
        all,
        contains(
          'Jolpica F1 no respalda esta aplicación ni garantiza el tiempo de '
          'actividad, la disponibilidad o la exactitud de los datos.',
        ),
      );
      expect(all, isNot(contains('does not guarantee')));
      // A supplied notice is the licensor's own English, never translated, and
      // marked English so a screen reader pronounces it correctly.
      final AttributedString notice = _attributedLabel(
        tester,
        _fact('Crédito'),
      );
      expect(notice.string, 'Crédito, Example Creator');
      final LocaleStringAttribute mark =
          notice.attributes.single as LocaleStringAttribute;
      expect(mark.locale, const Locale('en'));
      expect(
        notice.string.substring(mark.range.start, mark.range.end),
        'Example Creator',
      );
      expect(
        tester.widget<Text>(find.text('Example Creator')).style!.locale,
        const Locale('en'),
      );
      // GridView's own Spanish copy carries no language mark.
      expect(
        tester
            .getSemantics(find.text('Versión 1.2.1'))
            .attributedLabel
            .attributes,
        isEmpty,
      );
    });

    testWidgets('several sources: one block each, 40dp apart, supplied notices '
        'kept and an absent terms link omitted', (WidgetTester tester) async {
      await _pump(
        tester,
        location: '/settings/about',
        sources: _record(<Map<String, Object?>>[
          _source(),
          _source(
            id: 'second',
            name: 'Second Source',
            status: 'dormant',
            termsUrl: 'https://example.org/terms',
            copyright: null,
            creator: null,
            warranty: 'Second Source makes no warranty.',
          ),
        ]),
      );
      expect(find.byType(DataSourceAttributionCard), findsNWidgets(2));
      expect(find.textContaining('Example Source'), findsWidgets);
      expect(find.textContaining('Second Source'), findsWidgets);
      expect(find.text('(c) Example Contributors'), findsOneWidget);
      expect(find.text('Example Creator'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('data-source-example-terms')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('data-source-second-terms')),
        findsOneWidget,
      );
      final double firstBottom = tester
          .getBottomLeft(
            find.byKey(const ValueKey<String>('data-source-example')),
          )
          .dy;
      final double secondTop = tester
          .getTopLeft(find.byKey(const ValueKey<String>('data-source-second')))
          .dy;
      expect(secondTop - firstBottom, 40);
    });

    testWidgets('frame 1: a loading record shows a static announced '
        'skeleton', (WidgetTester tester) async {
      final Completer<DataSourceAttributions> never =
          Completer<DataSourceAttributions>();
      await _pump(
        tester,
        location: '/settings/about',
        sources: () => never.future,
      );
      final Finder state = find.byKey(AboutSettingsScreen.sourcesResolvingKey);
      expect(state, findsOneWidget);
      expect(
        find.descendant(of: state, matching: find.byType(GvPrimerSkeleton)),
        findsOneWidget,
      );
      // `.skel`: a 20px bar across the gutter-inset column.
      expect(
        tester.getSize(
          find.descendant(of: state, matching: find.byType(GvPrimerSkeleton)),
        ),
        const Size(390 - 2 * 16, 20),
      );
      expect(
        find.descendant(of: state, matching: find.byType(GvPrimerLoading)),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Loading'), findsOneWidget);
      // Static: nothing keeps scheduling frames.
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('frame 2: an unreadable record is the Primer notice, never an '
        'empty list', (WidgetTester tester) async {
      await _pump(
        tester,
        location: '/settings/about',
        sources: () async => throw const FormatException('broken'),
      );
      final Finder notice = find.byKey(
        AboutSettingsScreen.sourcesUnavailableKey,
      );
      expect(
        find.descendant(of: notice, matching: find.byType(GvPrimerNotice)),
        findsOneWidget,
      );
      final SemanticsNode node = tester.getSemantics(
        find.descendant(of: notice, matching: find.byType(GvPrimerNotice)),
      );
      expect(node.label, 'Data source details could not be loaded.');
      expect(node.flagsCollection.isLiveRegion, isTrue);
      expect(
        find.text('Data source details could not be loaded.'),
        findsOneWidget,
      );
      expect(find.byKey(AboutSettingsScreen.sourcesKey), findsNothing);
      expect(find.text('Data source'), findsOneWidget);
    });

    testWidgets('frame 3: a record with no sources omits the section', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        location: '/settings/about',
        sources: _record(const <Map<String, Object?>>[]),
      );
      expect(find.text('Data source'), findsNothing);
      expect(find.byKey(AboutSettingsScreen.sourcesKey), findsNothing);
    });

    testWidgets('frame 4: media that is loading or failed shows no section '
        'and no claim', (WidgetTester tester) async {
      final StreamController<List<MediaAttribution>> pending =
          StreamController<List<MediaAttribution>>();
      addTearDown(pending.close);
      await _pump(
        tester,
        location: '/settings/about',
        mediaStream: pending.stream,
      );
      expect(find.byKey(AboutSettingsScreen.creditsKey), findsNothing);
      expect(find.text('Images'), findsNothing);
      expect(find.text('No attributions are stored yet.'), findsNothing);

      await _pump(
        tester,
        location: '/settings/about',
        mediaStream: Stream<List<MediaAttribution>>.error(StateError('x')),
      );
      expect(find.byKey(AboutSettingsScreen.creditsKey), findsNothing);
      expect(find.text('Images'), findsNothing);
      expect(find.text('No attributions are stored yet.'), findsNothing);
      // The data-source credit is unaffected by the media read.
      expect(credit, findsOneWidget);
    });

    testWidgets('frame 5: populated media credits appear as one compact '
        'section of facts', (WidgetTester tester) async {
      await _pump(
        tester,
        location: '/settings/about',
        media: const <MediaAttribution>[
          MediaAttribution(
            category: MediaCategory.portrait,
            attribution: 'Example Rights Holder',
            license: 'CC BY 4.0',
          ),
          MediaAttribution(
            category: MediaCategory.circuitLayout,
            attribution: 'Second Rights Holder',
          ),
        ],
      );
      expect(find.text('Images'), findsOneWidget);
      final Finder credits = find.byKey(AboutSettingsScreen.creditsKey);
      expect(
        find.descendant(of: credits, matching: find.byType(SettingsFact)),
        findsNWidgets(2),
      );
      expect(
        _attributedLabel(tester, _fact('Portrait')).string,
        'Portrait, Example Rights Holder · CC BY 4.0',
      );
      expect(_attributedLabel(tester, _fact('Portrait')).attributes, isEmpty);
      expect(find.text('Second Rights Holder'), findsOneWidget);
      // After the data source, as the last section.
      expect(
        tester.getTopLeft(find.text('Images')).dy,
        greaterThan(tester.getTopLeft(credit).dy),
      );
    });
  });

  group("What's new", () {
    testWidgets('renders the release list under the Primer chrome', (
      WidgetTester tester,
    ) async {
      await _pump(tester, location: '/settings/whats-new');
      _expectPrimerChrome(tester);
      expect(find.byType(WhatsNewScreen), findsOneWidget);
      expect(find.text("What's new"), findsWidgets);
      expect(find.byKey(WhatsNewScreen.releaseKey(0)), findsOneWidget);
      expect(find.byKey(WhatsNewScreen.releaseKey(1)), findsOneWidget);
      // Production: only the two published releases.
      expect(find.byKey(WhatsNewScreen.releaseKey(2)), findsNothing);
      expect(find.text('Coming soon'), findsNothing);
      expect(find.text('Draft, not released yet'), findsNothing);
      // The first release starts 20dp below the app bar; later ones are set
      // apart by a hairline, not a card.
      expect(find.byType(GvContentCard), findsNothing);
      expect(
        tester.getTopLeft(find.text('2.0.0')).dy,
        lessThan(tester.getTopLeft(find.text('1.2.1')).dy),
      );
      _expectNoTechnicalText(tester);
    });

    testWidgets('bullets are decorative: each change is spoken once, '
        'without a separate bullet node', (WidgetTester tester) async {
      await _pump(tester, location: '/settings/whats-new');
      expect(find.text('•'), findsWidgets);
      expect(find.bySemanticsLabel('•'), findsNothing);
      expect(
        find.text('A new design, built from the ground up.'),
        findsOneWidget,
      );
    });

    testWidgets('a version heading is a header and no date is invented', (
      WidgetTester tester,
    ) async {
      await _pump(tester, location: '/settings/whats-new');
      for (final String version in <String>['2.0.0', '1.2.1']) {
        final SemanticsNode node = tester.getSemantics(find.text(version));
        expect(node.flagsCollection.isHeader, isTrue, reason: version);
        expect(node.label, version, reason: version);
      }
      expect(find.textContaining('2025'), findsNothing);
    });
  });

  group('keyboard and navigation', () {
    testWidgets('an external row takes the Primer ring and opens with Enter', (
      WidgetTester tester,
    ) async {
      final RecordingExternalLinkLauncher launcher =
          RecordingExternalLinkLauncher();
      await _pump(tester, location: '/settings/about', launcher: launcher);
      await _keyboardMode(tester);
      final Finder row = find.byKey(
        const ValueKey<String>('data-source-jolpica-terms'),
      );
      await tester.ensureVisible(row);
      _targetNode(tester, row).requestFocus();
      await tester.pump();
      await tester.pump();
      expect(_ringVisible(tester, row), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(launcher.opened, <Uri>[
        Uri.parse('https://github.com/jolpica/jolpica-f1/blob/main/TERMS.md'),
      ]);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(launcher.opened, hasLength(2));
    });

    for (final (String key, Type screen) in <(String, Type)>[
      ('settings-whats-new', WhatsNewScreen),
      ('settings-about', AboutSettingsScreen),
    ]) {
      testWidgets('$screen: Back returns to Settings and keyboard focus to '
          'the originating row', (WidgetTester tester) async {
        await _pump(tester, location: '/settings');
        await _keyboardMode(tester);
        final FocusNode row = tester
            .widget<GvPrimerFocusTarget>(
              find.descendant(
                of: find.byKey(ValueKey<String>(key)),
                matching: find.byType(GvPrimerFocusTarget),
              ),
            )
            .focusNode!;
        row.requestFocus();
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(find.byType(screen), findsOneWidget);
        _targetNode(tester, find.byType(PrimerDetailBackButton)).requestFocus();
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(find.byType(screen), findsNothing);
        expect(find.byKey(ValueKey<String>(key)), findsOneWidget);
        expect(row.hasPrimaryFocus, isTrue);
      });
    }

    testWidgets('headings: the title and the section kickers are headers; '
        'facts are not', (WidgetTester tester) async {
      await _pump(
        tester,
        location: '/settings/about',
        media: const <MediaAttribution>[
          MediaAttribution(
            category: MediaCategory.portrait,
            attribution: 'Example Rights Holder',
          ),
        ],
      );
      for (final String heading in <String>[
        'App information',
        'Data source',
        'Images',
      ]) {
        expect(
          tester.getSemantics(find.text(heading)).flagsCollection.isHeader,
          isTrue,
          reason: heading,
        );
      }
      expect(
        tester.getSemantics(_fact('Portrait')).flagsCollection.isHeader,
        isFalse,
      );
    });
  });

  group('rendering', () {
    const List<(String, String)> routes = <(String, String)>[
      ('about', '/settings/about'),
      ('whats-new', '/settings/whats-new'),
    ];
    for (final (String name, String location) in routes) {
      for (final (
            Locale locale,
            Size size,
            double scale,
            AppThemePreference theme,
          )
          in responsiveCases) {
        final double width = size.width;
        testWidgets('$name ${theme.name} ${locale.languageCode} '
            '${width.toInt()} @${(scale * 100).toInt()}%: whole text, '
            'no overflow, 48dp targets', (WidgetTester tester) async {
          await _pump(
            tester,
            location: location,
            theme: theme,
            locale: locale,
            textScale: scale,
            size: Size(width, scale > 1 ? 9000 : 4000),
            sources: name == 'about'
                ? _record(<Map<String, Object?>>[
                    _source(
                      id: 'jolpica',
                      name: 'Jolpica F1',
                      status: 'automatic',
                      termsUrl:
                          'https://github.com/jolpica/jolpica-f1/blob/main/'
                          'TERMS.md',
                      warranty:
                          'Jolpica F1 does not guarantee uptime, '
                          'availability or correctness of the data.',
                    ),
                    _source(
                      name:
                          'Fundación Internacional de Estadísticas '
                          'Históricas del Automovilismo',
                    ),
                  ])
                : null,
            media: const <MediaAttribution>[
              MediaAttribution(
                category: MediaCategory.circuitLayout,
                attribution: 'Second Rights Holder',
                license: 'CC BY-SA 4.0',
              ),
            ],
          );
          final Finder screen = find.byType(Scaffold).last;
          _expectAllTextVisible(
            tester,
            screen,
            breakable: <String>{
              // A synthetic overlong provider name: the reference breaks
              // it (`overflow-wrap: break-word`), never narrower or
              // smaller.
              'Fundación Internacional de Estadísticas Históricas del '
                  'Automovilismo',
            },
          );
          _expectTargets(tester);
          expect(
            tester.widget<Scaffold>(screen).backgroundColor,
            GvAppSurfaces.page(_roles(tester)),
          );
        });
      }
    }

    testWidgets("What's new at 200% keeps a long bullet whole and inside the "
        'screen in both languages', (WidgetTester tester) async {
      for (final Locale locale in <Locale>[
        const Locale('en'),
        const Locale('es'),
      ]) {
        await _pump(
          tester,
          location: '/settings/whats-new',
          locale: locale,
          textScale: 2,
          size: const Size(320, 9000),
        );
        _expectAllTextVisible(tester, find.byType(Scaffold).last);
      }
    });
  });

  // Step 55C.13BR2, owner decision SF-10R: a single-word app-bar title that
  // does not fit even at wdth 62 takes the reference's last-resort scale,
  // at most 13% below its system-scaled size; otherwise SF-10 holds.
  group('SF-10R single-word title fallback', () {
    /// The app-bar title paragraph and what it shows.
    ({Text text, RenderParagraph paragraph, Rect rect}) title(
      WidgetTester tester,
      String expected,
    ) {
      final Finder text = find.descendant(
        of: find.byType(SettingsAppBar),
        matching: find.text(expected),
      );
      return (
        text: tester.widget<Text>(text),
        paragraph: tester.renderObject<RenderParagraph>(
          find.descendant(of: text, matching: find.byType(RichText)),
        ),
        rect: tester.getRect(text),
      );
    }

    int lines(RenderParagraph p) => <double>{
      for (final TextBox b in p.getBoxesForSelection(
        TextSelection(baseOffset: 0, extentOffset: p.text.toPlainText().length),
      ))
        b.top.roundToDouble(),
    }.length;

    /// The title's column: the app bar width less 6px start padding, the
    /// 48px Back column, 4px gap and the 16px end padding.
    double column(double width) => width - 6 - 48 - 4 - 16;

    void expectIntactHeading(
      WidgetTester tester,
      String expected,
      double width,
    ) {
      final ({Text text, RenderParagraph paragraph, Rect rect}) t = title(
        tester,
        expected,
      );
      expect(t.paragraph.text.toPlainText(), expected);
      expect(t.paragraph.didExceedMaxLines, isFalse);
      expect(
        t.paragraph.textSize.width,
        lessThanOrEqualTo(t.paragraph.size.width + 0.5),
      );
      expect(
        t.paragraph.textSize.height,
        lessThanOrEqualTo(t.paragraph.size.height + 0.5),
      );
      expect(t.rect.left, greaterThanOrEqualTo(0));
      expect(t.rect.right, lessThanOrEqualTo(width + 0.5));
      final Rect back = tester.getRect(
        find.byType(PrimerDetailBackButton).last,
      );
      expect(back.overlaps(t.rect), isFalse);
      expect(back.width, greaterThanOrEqualTo(48));
      expect(back.height, greaterThanOrEqualTo(48));
      expect(
        tester.getSemantics(
          find.descendant(
            of: find.byType(SettingsAppBar),
            matching: find.text(expected),
          ),
        ),
        isSemantics(label: expected, isHeader: true, namesRoute: true),
      );
    }

    for (final AppThemePreference theme in <AppThemePreference>[
      AppThemePreference.dark,
      AppThemePreference.light,
    ]) {
      testWidgets('${theme.name}: "Acknowledgements" at 320dp @200% fits on '
          'one line at the reference size (42 → 36.6px), heading intact', (
        WidgetTester tester,
      ) async {
        await _pump(
          tester,
          location: '/settings',
          theme: theme,
          textScale: 2,
          size: const Size(320, 2000),
        );
        await _openTitled(tester, 'Acknowledgements');
        final ({Text text, RenderParagraph paragraph, Rect rect}) t = title(
          tester,
          'Acknowledgements',
        );
        expect(_wdth(t.text.style), 62);
        final double shown = t.text.style!.fontSize! * 2;
        // The reference: 36.63px (`floor(42 × column × 100 / needed) / 100`).
        expect(shown, closeTo(36.63, 0.1));
        expect(shown, greaterThanOrEqualTo(42 * (1 - 0.13) - 0.01));
        expect(lines(t.paragraph), 1);
        expect(
          t.paragraph.textSize.width,
          lessThanOrEqualTo(column(320) + 0.5),
        );
        expectIntactHeading(tester, 'Acknowledgements', 320);

        // Back stays its own action and its keyboard ring is unchanged.
        await _keyboardMode(tester);
        final Finder back = find.byType(PrimerDetailBackButton).last;
        _targetNode(tester, back).requestFocus();
        await tester.pump();
        await tester.pump();
        expect(_ringVisible(tester, back), isTrue);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(find.text('Acknowledgements'), findsNothing);
      });
    }

    testWidgets('Dark and Light lay the fitted title out identically', (
      WidgetTester tester,
    ) async {
      final List<Rect> rects = <Rect>[];
      final List<double?> sizes = <double?>[];
      for (final AppThemePreference theme in <AppThemePreference>[
        AppThemePreference.dark,
        AppThemePreference.light,
      ]) {
        await _pump(
          tester,
          location: '/settings',
          theme: theme,
          textScale: 2,
          size: const Size(320, 2000),
        );
        await _openTitled(tester, 'Acknowledgements');
        final ({Text text, RenderParagraph paragraph, Rect rect}) t = title(
          tester,
          'Acknowledgements',
        );
        rects.add(t.rect);
        sizes.add(t.text.style!.fontSize);
      }
      expect(rects.first, rects.last);
      expect(sizes.first, sizes.last);
    });

    // Titles that fit, multi-word titles and the Spanish single word keep
    // the approved size (and their approved wrapping).
    for (final (
          String location,
          String? synthetic,
          Locale locale,
          String expected,
          double w,
          double scale,
          int expectedLines,
        )
        in <(String, String?, Locale, String, double, double, int)>[
          (
            '/settings',
            'Agradecimientos',
            const Locale('es'),
            'Agradecimientos',
            320,
            2,
            1,
          ),
          (
            '/settings',
            'Acknowledgements',
            const Locale('en'),
            'Acknowledgements',
            390,
            1,
            1,
          ),
          (
            '/settings/about',
            null,
            const Locale('en'),
            'App information',
            390,
            1,
            1,
          ),
          (
            '/settings/whats-new',
            null,
            const Locale('en'),
            "What's new",
            390,
            1,
            1,
          ),
          (
            '/settings/whats-new',
            null,
            const Locale('es'),
            'Novedades',
            390,
            1,
            1,
          ),
          (
            '/settings/about',
            null,
            const Locale('es'),
            'Información de la aplicación',
            320,
            2,
            3,
          ),
        ]) {
      testWidgets('"$expected" at ${w.toInt()}dp @${(scale * 100).toInt()}% '
          'keeps the approved size and $expectedLines line(s)', (
        WidgetTester tester,
      ) async {
        await _pump(
          tester,
          location: location,
          locale: locale,
          textScale: scale,
          size: Size(w, 2000),
        );
        if (synthetic != null) await _openTitled(tester, synthetic);
        final ({Text text, RenderParagraph paragraph, Rect rect}) t = title(
          tester,
          expected,
        );
        expect(t.text.style!.fontSize, 21);
        expect(lines(t.paragraph), expectedLines);
        expectIntactHeading(tester, expected, w);
      });
    }

    // Beyond the 13% bound nothing shrinks: the word keeps the approved size
    // and wraps, whole and readable, never clipped.
    for (final (double w, double scale) in <(double, double)>[
      (300, 2),
      (300, 2.5),
      (320, 2.5),
    ]) {
      testWidgets(
        '"Acknowledgements" at ${w.toInt()}dp @${(scale * 100).toInt()}% '
        'exceeds the bound and wraps at the approved size',
        (WidgetTester tester) async {
          await _pump(
            tester,
            location: '/settings',
            textScale: scale,
            size: Size(w, 2400),
          );
          await _openTitled(tester, 'Acknowledgements');
          final ({Text text, RenderParagraph paragraph, Rect rect}) t = title(
            tester,
            'Acknowledgements',
          );
          expect(t.text.style!.fontSize, 21);
          expect(_wdth(t.text.style), 62);
          expect(lines(t.paragraph), greaterThan(1));
          expectIntactHeading(tester, 'Acknowledgements', w);
        },
      );
    }

    testWidgets('a language change re-fits the title in place', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        location: '/settings/language',
        textScale: 2,
        size: const Size(320, 2400),
      );
      Future<void> choose(AppLanguagePreference language) async {
        final Finder option = find.byKey(
          ValueKey<Object?>('preference-option-$language'),
        );
        await tester.ensureVisible(option);
        await tester.tap(option);
        await tester.pumpAndSettle();
      }

      await choose(AppLanguagePreference.spanish);
      await _openTitled(tester, 'Agradecimientos');
      expect(title(tester, 'Agradecimientos').text.style!.fontSize, 21);
      expectIntactHeading(tester, 'Agradecimientos', 320);
      await tester.tap(find.byType(PrimerDetailBackButton).last);
      await tester.pumpAndSettle();

      await choose(AppLanguagePreference.english);
      await _openTitled(tester, 'Acknowledgements');
      final ({Text text, RenderParagraph paragraph, Rect rect}) en = title(
        tester,
        'Acknowledgements',
      );
      expect(en.text.style!.fontSize! * 2, closeTo(36.63, 0.1));
      expect(lines(en.paragraph), 1);
      expectIntactHeading(tester, 'Acknowledgements', 320);
    });

    test('settingsSingleWordFitSize applies only to one overlong word, '
        'within the bound', () {
      const TextScaler x2 = TextScaler.linear(2);
      // Multi-word text never shrinks, however narrow.
      expect(
        settingsSingleWordFitSize(
          text: 'App information',
          role: SettingsType.appBarTitle,
          width: 62,
          maxWidth: 40,
          textScaler: x2,
          maxReduction: 0.13,
        ),
        isNull,
      );
      // An empty string or an unbounded column does nothing.
      for (final double maxWidth in <double>[double.infinity, 0]) {
        expect(
          settingsSingleWordFitSize(
            text: 'Acknowledgements',
            role: SettingsType.appBarTitle,
            width: 62,
            maxWidth: maxWidth,
            textScaler: x2,
            maxReduction: 0.13,
          ),
          isNull,
        );
      }
    });
  });

  group('rendering (fit)', () {
    const List<MediaAttribution> credits = <MediaAttribution>[
      MediaAttribution(
        category: MediaCategory.portrait,
        attribution: 'Example Rights Holder',
      ),
    ];
    testWidgets('fact values take wdth 88 in a list at most 17em wide', (
      WidgetTester tester,
    ) async {
      await _pump(tester, location: '/settings/about', media: credits);
      expect(
        _wdth(_factValue(tester, 'Portrait', 'Example Rights Holder').style),
        100,
      );
      await _pump(
        tester,
        location: '/settings/about',
        media: credits,
        textScale: 2,
        size: const Size(320, 3000),
      );
      expect(
        _wdth(_factValue(tester, 'Portrait', 'Example Rights Holder').style),
        88,
      );
    });
  });

  group('components', () {
    test(
      'settingsAttributedLabel drops blanks and marks only located parts',
      () {
        final AttributedString label =
            settingsAttributedLabel(const <SettingsSpokenPart>[
              SettingsSpokenPart('Licence'),
              SettingsSpokenPart('  '),
              SettingsSpokenPart(null),
              SettingsSpokenPart('Title', locale: Locale('en')),
            ]);
        expect(label.string, 'Licence, Title');
        final LocaleStringAttribute mark =
            label.attributes.single as LocaleStringAttribute;
        expect(mark.range, const TextRange(start: 9, end: 14));
      },
    );

    testWidgets('a fact list with no values renders nothing', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: SettingsFactList(
            facts: <SettingsFact>[
              SettingsFact(label: 'A', value: null),
              SettingsFact(label: 'B', value: ''),
            ],
          ),
        ),
      );
      expect(find.text('A'), findsNothing);
      expect(find.text('B'), findsNothing);
    });

    test('the static policy row is a Settings row without an action', () {
      const SettingsNavigationRow row = SettingsNavigationRow(title: 'x');
      expect(row.onActivate, isNull);
    });
  });
}
