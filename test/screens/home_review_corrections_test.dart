import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/core/preferences/preference_values.dart';
import 'package:gridview/core/theme/red_horizon/red_horizon.dart';
import 'package:gridview/core/widgets/widgets.dart';
import 'package:gridview/features/home/presentation/home_status_kinds.dart';
import 'package:gridview/features/home/presentation/widgets/red_horizon/last_race_kit.dart';
import 'package:gridview/features/home/presentation/widgets/red_horizon/race_ticker.dart';
import 'package:gridview/features/shared/domain/entities/enums.dart';
import 'package:gridview/features/shared/domain/entities/home_dashboard.dart';
import 'package:gridview/features/shared/domain/entities/race_result.dart';
import 'package:gridview/l10n/app_localizations.dart';

import '../support/a11y_harness.dart';
import '../support/domain_fixtures.dart';
import '../support/fake_repository.dart';
import '../support/primer_fonts.dart';
import '../support/router_harness.dart';

/// Step 55C.3: the owner's Home visual-review corrections — a single "Final"
/// indicator for a completed Grand Prix with a final classification (every
/// other pairing keeps both facts), and the approved Primer V2 Explore
/// pictograms in place of the Material stand-ins.

Future<void> _pump(
  WidgetTester tester, {
  required HomeDashboardView dashboard,
  Locale locale = const Locale('en'),
  double width = 400,
  double textScale = 1,
  AppThemePreference theme = AppThemePreference.dark,
}) => pumpApp(
  tester,
  surfaceSize: Size(width, 3600),
  locale: locale,
  textScale: textScale,
  disableAnimations: true,
  preferences: AppPreferences.defaults.copyWith(theme: theme),
  repository: FakeRaceWeekendRepository(
    dashboard: dashboard,
    home: homeViewFixture(),
    calendar: (int season) => calendarFixture(season: season),
    grandPrix: (int season, int round) => grandPrixDetailFixture(season, round),
  ),
);

/// Round 12, with [event] status and, unless [result] is null, a cached race
/// classification of that status naming a winner.
HomeDashboardView _dashboard({
  EventStatus event = EventStatus.completed,
  ResultStatus? result = ResultStatus.finalResult,
}) => homeDashboardFixture(
  latestCompleted: calendarEntry(
    round: 12,
    name: 'Italian Grand Prix',
    startDate: '2026-07-10',
    endDate: '2026-07-12',
    status: event,
    hasResults: true,
  ),
  latestRaceResult: result == null
      ? null
      : raceResultFixture(
          sessionType: SessionType.race,
          round: 12,
          status: result,
          entries: const <RaceResultEntry>[
            RaceResultEntry(
              driverId: 'max-verstappen',
              constructorId: 'red-bull',
              driverName: 'Max Verstappen',
              position: 1,
              status: FinishStatus.finished,
            ),
          ],
        ),
);

final _publication = find.byKey(
  const ValueKey<String>('home-race-publication'),
);

String _resultContext(WidgetTester tester) =>
    tester.widget<Text>(_publication).data!;

void main() {
  late AppLocalizations en;
  setUpAll(() async {
    en = await AppLocalizations.delegate.load(const Locale('en'));
  });

  group('latest result: no redundant "Completed" next to "Final"', () {
    testWidgets('completed + final: the single "Final" indicator', (
      WidgetTester tester,
    ) async {
      await _pump(tester, dashboard: _dashboard());
      expect(_resultContext(tester), contains('FINAL'));
      expect(_resultContext(tester), isNot(contains('COMPLETED')));
    });

    testWidgets('Spanish: "Definitivo" alone, no "Finalizado"', (
      WidgetTester tester,
    ) async {
      await _pump(tester, dashboard: _dashboard(), locale: const Locale('es'));
      expect(_resultContext(tester), contains('DEFINITIVO'));
      expect(_resultContext(tester), isNot(contains('FINALIZADO')));
    });

    for (final (EventStatus event, ResultStatus? result)
        in <(EventStatus, ResultStatus?)>[
          (EventStatus.completed, ResultStatus.provisional),
          (EventStatus.completed, ResultStatus.unavailable),
          (EventStatus.completed, ResultStatus.unknown),
          (EventStatus.unknown, ResultStatus.finalResult),
          (EventStatus.cancelled, ResultStatus.finalResult),
          (EventStatus.postponed, ResultStatus.finalResult),
        ]) {
      testWidgets(
        '${event.wire} + ${result!.name}: keeps relevant status facts',
        (WidgetTester tester) async {
          await _pump(
            tester,
            dashboard: _dashboard(event: event, result: result),
          );
          final context = _resultContext(tester);
          expect(
            context,
            contains(
              (switch (result) {
                ResultStatus.finalResult => en.resultStatusFinal,
                ResultStatus.provisional => en.resultStatusProvisional,
                ResultStatus.unavailable => en.resultStatusUnavailable,
                ResultStatus.unknown => en.resultStatusUnknown,
              }).toUpperCase(),
            ),
          );
          final status = switch (event) {
            EventStatus.completed => en.eventStateCompleted,
            EventStatus.cancelled => en.eventStateCancelled,
            EventStatus.postponed => en.eventStatePostponed,
            _ => null,
          };
          if (status != null) {
            expect(context, contains(status.toUpperCase()));
          } else {
            expect(
              context,
              isNot(contains(en.eventStateUnknown.toUpperCase())),
            );
          }
        },
      );
    }

    testWidgets('completed without a cached classification keeps '
        '"Completed"', (WidgetTester tester) async {
      await _pump(tester, dashboard: _dashboard(result: null));
      expect(_resultContext(tester), contains('COMPLETED'));
    });

    test('only completed + final is covered (truth table)', () {
      for (final EventStatus event in EventStatus.values) {
        for (final ResultStatus? result in <ResultStatus?>[
          null,
          ...ResultStatus.values,
        ]) {
          expect(
            homeFinalResultCoversEvent(event, result),
            event == EventStatus.completed &&
                result == ResultStatus.finalResult,
            reason: '$event + $result',
          );
        }
      }
    });
  });

  group('Explore: the approved Primer V2 pictograms', () {
    // Geometry from the prototype's SVG: points on each primitive are inked,
    // and the mirror points a wrong arc direction would ink are not.
    for (final (GvPrimerGlyph glyph, List<Offset> inked, List<Offset> blank)
        in <(GvPrimerGlyph, List<Offset>, List<Offset>)>[
          (
            GvPrimerGlyph.driver,
            <Offset>[
              const Offset(12, 3), // head (circle 12,7 r4) top
              const Offset(17.83, 16.17), // right shoulder, centre (15,19)
              const Offset(6.17, 16.17), // left shoulder, centre (9,19)
              const Offset(19, 20.5), // right side
              const Offset(12, 15), // shoulder line
            ],
            <Offset>[
              const Offset(12, 7), // inside the head
              const Offset(16.17, 17.83), // a clockwise right shoulder
              const Offset(7.83, 17.83), // a clockwise left shoulder
            ],
          ),
          (
            GvPrimerGlyph.team,
            <Offset>[
              const Offset(9, 3), // head (circle 9,7 r4) top
              const Offset(14.83, 16.17), // body arc, centre (12,19)
              const Offset(3.17, 16.17), // body arc, centre (6,19)
              const Offset(20.83, 16.17), // second shoulder, centre (18,19)
              const Offset(19, 7), // second head arc, rightmost
            ],
            <Offset>[
              const Offset(9, 7), // inside the head
              const Offset(13.17, 17.83), // a clockwise body arc
            ],
          ),
          (
            GvPrimerGlyph.circuit,
            <Offset>[
              const Offset(6, 16), // start circle (6,19 r3) top
              const Offset(18, 8), // end circle (18,5 r3) bottom
              const Offset(21, 15.5), // right loop, rightmost
              const Offset(3, 8.5), // left loop, leftmost
              const Offset(12, 19), // bottom straight
              const Offset(12, 12), // middle straight
              const Offset(12, 5), // top straight
            ],
            <Offset>[
              const Offset(14, 15.5), // a right loop drawn inwards
              const Offset(10, 8.5), // a left loop drawn inwards
            ],
          ),
        ]) {
      testWidgets('${glyph.name}: the prototype geometry', (
        WidgetTester tester,
      ) async {
        const double size = 96;
        const double scale = size / 24;
        final ui.PictureRecorder recorder = ui.PictureRecorder();
        GvPrimerGlyphPainter(
          glyph,
          const Color(0xFF000000),
          GvPrimerIconStroke.regular,
        ).paint(Canvas(recorder), const Size.square(size));
        late ByteData bytes;
        await tester.runAsync(() async {
          final ui.Image image = await recorder.endRecording().toImage(
            size.toInt(),
            size.toInt(),
          );
          bytes = (await image.toByteData())!;
        });
        int alpha(Offset p) {
          final int x = (p.dx * scale).round().clamp(0, size.toInt() - 1);
          final int y = (p.dy * scale).round().clamp(0, size.toInt() - 1);
          return bytes.getUint8((y * size.toInt() + x) * 4 + 3);
        }

        for (final Offset p in inked) {
          expect(alpha(p), greaterThan(128), reason: '${glyph.name} at $p');
        }
        for (final Offset p in blank) {
          expect(alpha(p), lessThan(32), reason: '${glyph.name} at $p');
        }
      });
    }
  });

  group('Race Ticker identity and continuous surface', () {
    for (final (width, scale, locale) in [
      (390.0, 1.0, const Locale('en')),
      (320.0, 2.0, const Locale('en')),
      (320.0, 2.0, const Locale('es')),
    ]) {
      for (final theme in [AppThemePreference.dark, AppThemePreference.light]) {
        testWidgets('$width @ $scale ${locale.languageCode} ${theme.wire}', (
          tester,
        ) async {
          await loadArchivo(tester);
          await loadExo2(tester);
          await _pump(
            tester,
            dashboard: _dashboard(),
            width: width,
            textScale: scale,
            theme: theme,
            locale: locale,
          );
          expect(tester.takeException(), isNull);
          final ticker = find.byType(RaceTicker);
          final heading = tester.getRect(find.byType(LastRaceTitle));
          final identity = tester.getRect(find.byType(RaceIdentity));
          final context = tester.getRect(_publication);
          final board = find.descendant(
            of: ticker,
            matching: find.byType(Panel),
          );
          expect(board, findsOneWidget);
          expect(heading.left, closeTo(19, .5));
          expect(identity.top, greaterThanOrEqualTo(heading.bottom));
          expect(context.right, lessThanOrEqualTo(width - 18.5));
          expect(tester.getRect(board).top, greaterThan(identity.bottom));
        });
      }
    }

    testWidgets('reading order follows the heading, event and publication', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, dashboard: _dashboard(), width: 390);
      expectReadingOrder(tester, ['Last race', 'Italian Grand Prix', 'FINAL']);
      handle.dispose();
    });
  });
}
