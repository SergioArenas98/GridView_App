import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/core/preferences/preference_values.dart';
import 'package:gridview/features/calendar/presentation/atlas/kit.dart';
import 'package:gridview/features/calendar/presentation/atlas/panel/grand_prix_panel.dart';
import 'package:gridview/features/calendar/presentation/atlas/season_atlas.dart';
import 'package:gridview/features/shared/domain/entities/calendar_entry.dart';

import '../support/a11y_harness.dart';
import '../support/fake_repository.dart';
import '../support/router_harness.dart';

/// Season Atlas and its Calendar view at larger text.
///
/// At default text the header stays the approved single 64 dp row. Larger
/// text grows the header with the text, and on narrow screens the
/// Atlas/Calendar switch moves to a second row instead of overflowing.
void main() {
  const widths = <double>[320, 411];
  const scales = <double>[1.0, 1.3, 2.0];
  const themes = <AppThemePreference>[
    AppThemePreference.light,
    AppThemePreference.dark,
  ];
  const height = 914.0;

  Finder viewOption(AtlasView view) =>
      find.byKey(ValueKey(('atlas-view', view)));

  Future<void> pumpAtlas(
    WidgetTester tester, {
    required double width,
    required double scale,
    required AppThemePreference theme,
    FakeRaceWeekendRepository? repository,
  }) async {
    // The surface size alone leaves MediaQuery at the 800 dp test view.
    tester.view.physicalSize =
        Size(width, height) * tester.view.devicePixelRatio;
    addTearDown(tester.view.resetPhysicalSize);
    await pumpApp(
      tester,
      initialLocation: '/calendar',
      surfaceSize: Size(width, height),
      textScale: scale,
      preferences: AppPreferences.defaults.copyWith(theme: theme),
      disableAnimations: true,
      repository: repository,
    );
  }

  String describe(double width, double scale, AppThemePreference theme) =>
      '${width.toInt()} dp, ${(scale * 100).round()}%, ${theme.name}';

  /// Asserts the header at the current view and returns whether the switch
  /// sits on its own row.
  bool expectHeader(WidgetTester tester, double width, String where) {
    final title = find.text('Season atlas');
    final atlas = viewOption(AtlasView.atlas);
    final calendar = viewOption(AtlasView.calendar);
    expect(title, findsOneWidget);
    expect(labelOccurrences(tester, 'Season atlas'), greaterThan(0));

    final titleBox = tester.getRect(title);
    final atlasBox = tester.getRect(atlas);
    final controlBox = tester.getRect(find.byType(AtlasControl));

    // Every control keeps its touch target and stays on screen.
    for (final target in [atlas, calendar]) {
      expect(tester.getSize(target).height, greaterThanOrEqualTo(44));
      expect(tester.getRect(target).right, lessThanOrEqualTo(width));
    }
    expect(controlBox.width, greaterThanOrEqualTo(48));
    expect(controlBox.right, lessThanOrEqualTo(width));

    // The header never reaches the round panel.
    final panel = tester.getRect(find.byType(GrandPrixPanel));
    expect(
      [titleBox.bottom, atlasBox.bottom, controlBox.bottom],
      everyElement(lessThan(panel.top)),
      reason: 'header over panel, $where',
    );
    return atlasBox.top >= titleBox.bottom;
  }

  for (final width in widths) {
    for (final scale in scales) {
      for (final theme in themes) {
        final where = describe(width, scale, theme);

        testWidgets('Atlas header at $where', (tester) async {
          final semantics = tester.ensureSemantics();
          await pumpAtlas(tester, width: width, scale: scale, theme: theme);
          expect(tester.takeException(), isNull, reason: 'Atlas at $where');
          final stacked = expectHeader(tester, width, where);

          if (scale == 1.0) {
            // The approved layout: one 64 dp row, switch beside the title.
            expect(stacked, isFalse, reason: 'switch moved at $where');
            final atlas = tester.getRect(viewOption(AtlasView.atlas));
            final control = tester.getRect(find.byType(AtlasControl));
            expect(atlas.center.dy, closeTo(control.center.dy, .5));
            expect(control.bottom, lessThanOrEqualTo(64));
          }
          if (scale == 2.0 && width == 320) {
            expect(stacked, isTrue, reason: 'switch stayed beside at $where');
          }
          semantics.dispose();
        });

        testWidgets('Calendar view at $where', (tester) async {
          final semantics = tester.ensureSemantics();
          await pumpAtlas(tester, width: width, scale: scale, theme: theme);
          final calendar = viewOption(AtlasView.calendar);
          await tester.tap(calendar);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: 'Calendar, $where');
          expect(
            tester.widget<Semantics>(calendar).properties.selected,
            isTrue,
          );
          expectHeader(tester, width, where);

          await tester.tap(viewOption(AtlasView.atlas));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          semantics.dispose();
        });
      }
    }
  }

  for (final width in widths) {
    for (final scale in scales) {
      testWidgets('empty Calendar header grows with text at '
          '${describe(width, scale, AppThemePreference.dark)}', (tester) async {
        await pumpAtlas(
          tester,
          width: width,
          scale: scale,
          theme: AppThemePreference.dark,
          repository: FakeRaceWeekendRepository(
            calendar: (_) => const <CalendarEntry>[],
          ),
        );
        expect(tester.takeException(), isNull);
        expect(find.text('Season atlas'), findsOneWidget);
        final control = tester.getRect(find.byType(AtlasControl));
        if (scale == 1.0) {
          // The control stays centred in the approved 64 dp row.
          expect(control.center.dy, closeTo(32, .5));
        }
        expect(control.right, lessThanOrEqualTo(width));
      });
    }
  }

  test('a stacked header adds the switch row to the approved 64 dp', () {
    expect(
      const AtlasHeaderMetrics(row: 64, stacked: false).extent,
      AtlasHeaderMetrics.minimumRow,
    );
    expect(
      const AtlasHeaderMetrics(row: 80, stacked: true).extent,
      80 + AtlasHeaderMetrics.switchRow,
    );
  });
}
