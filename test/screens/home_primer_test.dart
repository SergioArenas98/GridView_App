import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/core/api/errors/api_failure.dart';
import 'package:gridview/core/preferences/preference_values.dart';
import 'package:gridview/core/theme/red_horizon/adaptive_capsule.dart';
import 'package:gridview/core/theme/red_horizon/data_state.dart';
import 'package:gridview/core/theme/red_horizon/red_horizon.dart';
import 'package:gridview/features/home/presentation/home_screen.dart';
import 'package:gridview/features/shared/domain/entities/calendar_entry.dart';
import 'package:gridview/features/shared/domain/entities/enums.dart';
import 'package:gridview/features/shared/domain/entities/home_dashboard.dart';
import 'package:gridview/features/shared/domain/entities/standing_entry.dart';
import 'package:gridview/features/sync/application/sync_providers.dart';
import 'package:gridview/features/sync/domain/app_sync_state.dart';
import 'package:gridview/features/sync/domain/sync_plan.dart';

import '../support/domain_fixtures.dart';
import '../support/fake_repository.dart';
import '../support/primer_fonts.dart';
import '../support/responsive_cases.dart';
import '../support/router_harness.dart';

/// Step 55C.1: the Primer V2 Home composition — notice policy (N-1, N-2, N-3,
/// VS-4), chip vocabulary (VS-1), HM-01, theme switching and the responsive
/// matrix. Behaviour already covered by `home_widget_test.dart` is not
/// repeated here.

const Size _tall = Size(400, 3600);

/// Before the clock the harness pins (2026-07-18 12:10Z), so a resource
/// carrying it is stale.
final DateTime _past = DateTime.utc(2026, 7, 18, 11);

Future<void> _pump(
  WidgetTester tester, {
  HomeDashboardView? dashboard,
  Size surfaceSize = _tall,
  Locale locale = const Locale('en'),
  double textScale = 1,
  AppThemePreference theme = AppThemePreference.dark,
  Set<String> staleKeys = const <String>{},
}) => pumpApp(
  tester,
  surfaceSize: surfaceSize,
  locale: locale,
  textScale: textScale,
  disableAnimations: true,
  preferences: AppPreferences(
    language: AppPreferences.defaults.language,
    theme: theme,
    timeDisplay: AppPreferences.defaults.timeDisplay,
  ),
  syncMetadata: (String key) =>
      syncedMetadata(key, staleAfter: staleKeys.contains(key) ? _past : null),
  repository: FakeRaceWeekendRepository(
    dashboard: dashboard ?? homeDashboardFixture(),
    home: homeViewFixture(),
    calendar: (int season) => calendarFixture(season: season),
    grandPrix: (int season, int round) => grandPrixDetailFixture(season, round),
  ),
);

Future<void> _failHomeRefresh(WidgetTester tester) async {
  containerOf(tester)
      .read(appSyncStateProvider.notifier)
      .publish(
        const AppSyncCompleted(
          trigger: SyncTrigger.manual,
          outcomes: <ResourceSyncOutcome>[
            ResourceSyncOutcome(
              resourceKey: 'home:2026',
              kind: ResourceSyncOutcomeKind.failed,
              failure: ApiFailureKind.networkUnavailable,
            ),
          ],
        ),
      );
  await tester.pumpAndSettle();
}

List<HorizonDataNotice> _notices(WidgetTester tester) => tester
    .widgetList<HorizonDataNotice>(find.byType(HorizonDataNotice))
    .toList(growable: false);

void main() {
  group('notices (N-1, N-2, N-3, VS-4)', () {
    testWidgets('failure + stale of the Home resource itself is one combined '
        'notice', (WidgetTester tester) async {
      await _pump(tester, staleKeys: <String>{'home:2026'});
      await _failHomeRefresh(tester);

      final List<HorizonDataNotice> notices = _notices(tester);
      expect(notices, hasLength(1));
      expect(notices.single.icon, Icons.sync_problem);
      expect(
        notices.single.message,
        "Couldn't refresh. Saved data may be out of date.",
      );
      // Cached content is retained.
      expect(find.bySemanticsLabel('Belgian Grand Prix'), findsWidgets);
    });

    testWidgets('the combined wording is the approved Spanish text', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        locale: const Locale('es'),
        staleKeys: <String>{'home:2026'},
      );
      await _failHomeRefresh(tester);
      expect(
        _notices(tester).single.message,
        'No se pudo actualizar. Los datos guardados pueden estar '
        'desactualizados.',
      );
    });

    testWidgets('failure + staleness of other content stays two notices, '
        'failure first', (WidgetTester tester) async {
      await _pump(tester, staleKeys: <String>{'standings:drivers:2026'});
      await _failHomeRefresh(tester);

      final List<HorizonDataNotice> notices = _notices(tester);
      expect(notices.map((HorizonDataNotice n) => n.icon), <IconData>[
        Icons.sync_problem,
        Icons.schedule,
      ]);
      expect(notices.first.message, 'Update failed');
      expect(notices.last.message, 'Some information may be outdated');
    });

    testWidgets('stale only: one clock notice', (WidgetTester tester) async {
      await _pump(tester, staleKeys: <String>{'calendar:2026'});
      final List<HorizonDataNotice> notices = _notices(tester);
      expect(notices, hasLength(1));
      expect(notices.single.icon, Icons.schedule);
    });

    testWidgets('failure only: one alert notice over the cached dashboard', (
      WidgetTester tester,
    ) async {
      await _pump(tester);
      await _failHomeRefresh(tester);
      final List<HorizonDataNotice> notices = _notices(tester);
      expect(notices, hasLength(1));
      expect(notices.single.icon, Icons.sync_problem);
      expect(notices.single.message, 'Update failed');
      expect(find.bySemanticsLabel('Belgian Grand Prix'), findsWidgets);
      expect(find.byKey(const ValueKey<String>('home-hero-open')), findsOne);
    });

    testWidgets('an unavailable module keeps its own message; no aggregate '
        'notice beside a failure (N-3)', (WidgetTester tester) async {
      await pumpApp(
        tester,
        surfaceSize: _tall,
        disableAnimations: true,
        syncMetadata: unmaterialized(<String>{'standings:drivers:2026'}),
        repository: FakeRaceWeekendRepository(
          dashboard: homeDashboardFixture(
            driverLeaders: const <DriverStandingEntry>[],
          ),
          home: homeViewFixture(),
          calendar: (int season) => calendarFixture(season: season),
          grandPrix: (int season, int round) =>
              grandPrixDetailFixture(season, round),
        ),
      );
      await _failHomeRefresh(tester);
      expect(_notices(tester).map((HorizonDataNotice n) => n.icon), <IconData>[
        Icons.sync_problem,
      ]);
      expect(find.text('Leader unavailable'), findsOneWidget);
    });

    testWidgets('season empty: failure + stale Home is the combined notice', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        staleKeys: <String>{'home:2026'},
        dashboard: homeDashboardFixture(
          withFocus: false,
          withLatestCompleted: false,
          upcoming: const <CalendarEntry>[],
        ),
      );
      await _failHomeRefresh(tester);
      expect(find.byKey(const ValueKey<String>('home-season-empty')), findsOne);
      final List<HorizonDataNotice> notices = _notices(tester);
      expect(notices, hasLength(1));
      expect(notices.single.icon, Icons.sync_problem);
    });

    testWidgets('each notice is a polite live region read once', (
      WidgetTester tester,
    ) async {
      await _pump(tester, staleKeys: <String>{'standings:drivers:2026'});
      await _failHomeRefresh(tester);
      expect(find.bySemanticsLabel('Update failed'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Some information may be outdated'),
        findsOneWidget,
      );
    });
  });

  group('status vocabulary (VS-1)', () {
    testWidgets('unknown event status stays distinct from Completed', (
      tester,
    ) async {
      await _pump(
        tester,
        dashboard: homeDashboardFixture(
          focus: homeFocusFixture(status: EventStatus.unknown),
        ),
      );
      final cover = find.byKey(const ValueKey<String>('home-dynamic-cover'));
      expect(
        find.descendant(of: cover, matching: find.text('Status unknown')),
        findsNothing,
      );
      expect(
        find.descendant(of: cover, matching: find.textContaining('FINISHED')),
        findsNothing,
      );
    });

    testWidgets('a live sprint weekend keeps race context and live status', (
      tester,
    ) async {
      await _pump(
        tester,
        dashboard: homeDashboardFixture(
          focus: homeFocusFixture(status: EventStatus.inProgress),
        ),
      );
      final cover = find.byKey(const ValueKey<String>('home-dynamic-cover'));
      expect(
        find.descendant(
          of: cover,
          matching: find.textContaining('SPRINT WEEKEND'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: cover,
          matching: find.bySemanticsLabel('Belgian Grand Prix'),
        ),
        findsOneWidget,
      );
    });
  });

  group('themes', () {
    for (final (pref, palette) in [
      (AppThemePreference.dark, redHorizonDark),
      (AppThemePreference.light, redHorizonLight),
    ]) {
      testWidgets('${pref.wire}: Home uses the Red Horizon palette', (
        tester,
      ) async {
        await _pump(tester, theme: pref);
        final context = tester.element(
          find.byKey(const ValueKey<String>('home-dynamic-cover')),
        );
        expect(context.palette, same(palette));
      });
    }
  });

  group('no clipped text at 320 @200%', () {
    for (final Locale locale in const <Locale>[Locale('en'), Locale('es')]) {
      testWidgets('${locale.languageCode}: every text fits its box', (
        WidgetTester tester,
      ) async {
        // Use the bundled typefaces for the cover and the retained modules.
        await loadArchivo(tester);
        await loadExo2(tester);
        // The whole page laid out at once, so every paragraph is measured.
        // The default fixture carries fractional points ("460,5 pts").
        await _pump(
          tester,
          surfaceSize: const Size(320, 7000),
          locale: locale,
          textScale: 2,
          staleKeys: <String>{'standings:drivers:2026'},
        );
        await _failHomeRefresh(tester);
        expect(tester.takeException(), isNull);
        for (final RenderParagraph p
            in tester.renderObjectList<RenderParagraph>(
              find.descendant(
                of: find.byType(HomeScreen),
                matching: find.byType(RichText),
              ),
            )) {
          // A wrapping paragraph only needs its longest unbreakable word to
          // fit; a non-wrapping one needs its whole line.
          final double need = p.softWrap
              ? p.getMinIntrinsicWidth(double.infinity)
              : p.getMaxIntrinsicWidth(double.infinity);
          expect(
            need,
            lessThanOrEqualTo(p.size.width + 0.5),
            reason: '"${p.text.toPlainText()}" is clipped',
          );
        }
      });
    }
  });

  group('responsive matrix (full compact and paired reference)', () {
    for (final (
          Locale locale,
          Size size,
          double scale,
          AppThemePreference theme,
        )
        in responsiveCases) {
      final String name =
          '${locale.languageCode} ${size.width.toInt()}×'
          '${size.height.toInt()} @${(scale * 100).toInt()}% ${theme.wire}';
      testWidgets('$name: scrolls end to end without overflow', (
        WidgetTester tester,
      ) async {
        await _pump(
          tester,
          surfaceSize: size,
          locale: locale,
          textScale: scale,
          theme: theme,
          staleKeys: <String>{'standings:drivers:2026'},
        );
        await _failHomeRefresh(tester);
        expect(tester.takeException(), isNull);

        final Finder scrollable = find
            .descendant(
              of: find.byType(HomeScreen),
              matching: find.byType(Scrollable),
            )
            .first;
        final Finder lastTarget = find.byKey(
          const ValueKey<String>('home-constructor-table'),
        );
        await tester.scrollUntilVisible(
          lastTarget,
          300,
          scrollable: scrollable,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(lastTarget, findsOneWidget);

        // The last target clears the shell's bottom navigation.
        await tester.drag(scrollable, const Offset(0, -4000));
        await tester.pumpAndSettle();
        final Rect last = tester.getRect(lastTarget);
        final Rect nav = tester.getRect(find.byType(AdaptiveCapsule));
        expect(last.bottom, lessThanOrEqualTo(nav.top), reason: name);
      });
    }
  });
}
