import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/app/environment/app_environment.dart';
import 'package:gridview/core/network/data_source_config.dart';
import 'package:gridview/features/shared/domain/fixture_data_identity.dart';
import 'package:gridview/features/shared/presentation/widgets/mock_data_banner.dart';

import '../support/router_harness.dart';

const Size _tall = Size(400, 2400);

final FrozenCaptureData _frozen = FrozenCaptureData(
  capturedAt: DateTime.utc(2026, 10, 8, 12),
  season: 2026,
  sourceIds: const <String>{'jolpica'},
  manifestSha256: 'ab' * 32,
);

const String _frozenBanner =
    'Frozen test data captured 2026-10-08 — not live, no updates';
const String _sampleBanner = 'Sample data — not live results';
const String _dormant =
    'Not connected yet. GridView does not currently retrieve data from this '
    'source automatically.';

List<String> _texts(WidgetTester tester) => tester
    .widgetList<Text>(find.byType(Text))
    .map((Text t) => t.data ?? t.textSpan?.toPlainText() ?? '')
    .toList(growable: false);

Future<void> _pump(
  WidgetTester tester, {
  String location = '/',
  bool mockData = true,
  FixtureDataIdentity? fixtureData,
  Locale locale = const Locale('en'),
  DataSourceMode? dataSourceMode,
  AppEnvironment environment = AppEnvironment.development,
}) async {
  await pumpApp(
    tester,
    initialLocation: location,
    mockData: mockData,
    fixtureData: fixtureData,
    locale: locale,
    dataSourceMode: dataSourceMode,
    environment: environment,
    surfaceSize: _tall,
    disableAnimations: true,
  );
  await tester.pumpAndSettle();
}

void main() {
  group('the fixture data banner', () {
    testWidgets('labels a frozen build with its capture date', (
      WidgetTester tester,
    ) async {
      await _pump(tester, fixtureData: _frozen);

      expect(find.byType(MockDataBanner), findsOneWidget);
      expect(find.text(_frozenBanner), findsOneWidget);
      expect(find.text(_sampleBanner), findsNothing);
      expect(
        tester
            .widgetList<Semantics>(
              find.descendant(
                of: find.byType(MockDataBanner),
                matching: find.byType(Semantics),
              ),
            )
            .map((Semantics s) => s.properties.label),
        contains(_frozenBanner),
      );
    });

    testWidgets('keeps the committed sample fixtures labelled as sample data', (
      WidgetTester tester,
    ) async {
      // No override: the real bundle is read, and it holds no descriptor.
      await _pump(tester);

      expect(find.text(_sampleBanner), findsOneWidget);
      expect(_texts(tester).join(' '), isNot(contains('Frozen test data')));
    });

    testWidgets('never presents a synthetic batch as captured data', (
      WidgetTester tester,
    ) async {
      await _pump(tester, fixtureData: const SampleFixtureData());

      expect(find.text(_sampleBanner), findsOneWidget);
      expect(_texts(tester).join(' '), isNot(contains('captured')));
    });

    testWidgets('names data of unverified origin as such', (
      WidgetTester tester,
    ) async {
      await _pump(tester, fixtureData: const UnverifiedFixtureData());

      expect(
        find.text('Test data of unverified origin — not live results'),
        findsOneWidget,
      );
      expect(find.text(_sampleBanner), findsNothing);
    });

    testWidgets('is absent from a build that does not serve fixtures', (
      WidgetTester tester,
    ) async {
      await _pump(tester, mockData: false);

      expect(find.byType(MockDataBanner), findsNothing);
    });

    testWidgets('is localized', (WidgetTester tester) async {
      await _pump(tester, fixtureData: _frozen, locale: const Locale('es'));

      expect(
        find.text(
          'Datos de prueba congelados capturados el 2026-10-08 — no son en '
          'directo ni se actualizan',
        ),
        findsOneWidget,
      );
    });
  });

  // The About screen carries the data-source credit in every build, including
  // fixture builds: it is read from the repository-owned record and never
  // depends on what the bundled data is. The compact wording itself is covered
  // by test/settings/settings_widget_test.dart.
  group('app information credit', () {
    final Map<String, FixtureDataIdentity?> builds =
        <String, FixtureDataIdentity?>{
          'a frozen build': _frozen,
          'a sample-data build': null,
        };
    for (final MapEntry<String, FixtureDataIdentity?> build in builds.entries) {
      testWidgets('${build.key} credits Jolpica F1 and its licence', (
        WidgetTester tester,
      ) async {
        await _pump(
          tester,
          location: '/settings/about',
          fixtureData: build.value,
        );
        final String all = _texts(tester).join(' ');

        expect(all, contains('Jolpica F1'));
        expect(all, contains('CC BY-NC-SA 4.0'));
        expect(all, contains('does not endorse this application'));
        expect(all, isNot(contains(_dormant)));
      });
    }
  });
}
