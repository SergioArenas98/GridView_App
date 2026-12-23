import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gridview/app/environment/app_environment.dart';
import 'package:gridview/core/preferences/preference_values.dart';
import 'package:gridview/features/calendar/presentation/atlas/calendar/season_calendar.dart';
import 'package:gridview/features/calendar/presentation/atlas/season_atlas.dart';
import 'package:gridview/features/calendar/presentation/weekend/command_cover.dart';
import 'package:gridview/features/calendar/presentation/weekend/timing_sheet.dart';
import 'package:gridview/features/calendar/presentation/weekend/weekend_readout.dart';
import 'package:gridview/features/home/presentation/widgets/red_horizon/cover_readout.dart';
import 'package:gridview/features/home/presentation/widgets/red_horizon/race_cover.dart';
import 'package:gridview/features/shared/domain/entities/circuit.dart';
import 'package:gridview/features/shared/domain/entities/enums.dart';
import 'package:gridview/features/shared/domain/entities/grand_prix.dart';
import 'package:gridview/features/shared/domain/entities/grand_prix_view.dart';
import 'package:gridview/features/shared/domain/entities/home_dashboard.dart';
import 'package:gridview/features/shared/domain/entities/race_result.dart';
import 'package:gridview/features/shared/domain/entities/session.dart';
import 'package:gridview/features/shared/domain/entities/sync_state.dart';

import '../support/domain_fixtures.dart';
import '../support/fake_entity_repository.dart';
import '../support/fake_repository.dart';
import '../support/router_harness.dart';

/// Pre-release layout corrections from the real-data audit (2026-12-19, M4,
/// M5, M6): the results table, the Race Weekend and Home headers, the session
/// passes, the Calendar notice, the circuit placeholder and the neutral
/// holding sheet, at 100% and 200% text, light and dark.
///
/// Each scene is asserted geometrically at both sizes and pinned as a golden.
/// The 100% goldens are the approved layouts; the 200% goldens record the
/// corrected large-text layouts.
void main() {
  const Size phone = Size(411, 914);
  const scales = <double>[1.0, 2.0];
  const themes = <AppThemePreference>[
    AppThemePreference.light,
    AppThemePreference.dark,
  ];

  String suffix(double scale, AppThemePreference theme) =>
      '${(scale * 100).round()}_${theme.name}';

  Future<GoRouter> pump(
    WidgetTester tester, {
    required String location,
    required double scale,
    required AppThemePreference theme,
    FakeRaceWeekendRepository? repository,
    FakeCircuitRepository? circuits,
    ResourceSyncState? Function(String key)? syncMetadata,
    AppEnvironment environment = AppEnvironment.development,
    DateTime? clock,
    bool animations = false,
    TimeDisplayPreference timeDisplay = TimeDisplayPreference.device,
  }) async {
    // Race Weekend fits its place name to MediaQuery's width: the view must
    // report the same phone as the surface for the images to be faithful.
    tester.view.physicalSize = phone * tester.view.devicePixelRatio;
    addTearDown(tester.view.resetPhysicalSize);
    return pumpApp(
      tester,
      initialLocation: location,
      surfaceSize: phone,
      textScale: scale,
      preferences: AppPreferences.defaults.copyWith(
        theme: theme,
        timeDisplay: timeDisplay,
      ),
      disableAnimations: !animations,
      repository: repository,
      circuits: circuits,
      syncMetadata: syncMetadata,
      environment: environment,
      clock: clock,
    );
  }

  FakeRaceWeekendRepository weekend() => FakeRaceWeekendRepository(
    home: homeViewFixture(),
    calendar: (int season) => calendarFixture(season: season),
    grandPrix: (int s, int r) => _completedWeekend(),
    results: (int s, int r) => <RaceResult>[_fullRace()],
  );

  bool overlaps(Rect a, Rect b) =>
      a.overlaps(b) && a.intersect(b).width > .5 && a.intersect(b).height > .5;

  group('Race Weekend results table (M6, D7)', () {
    for (final scale in scales) {
      for (final theme in themes) {
        testWidgets('results at ${suffix(scale, theme)}', (tester) async {
          await pump(
            tester,
            location: '/calendar/2026/12?section=results',
            scale: scale,
            theme: theme,
            repository: weekend(),
          );
          expect(tester.takeException(), isNull);

          // No GAP / INT column for v1; the race time stays in the masthead.
          expect(find.text('GAP'), findsNothing);
          expect(find.text('INT'), findsNothing);

          // Two-digit positions stay on one line inside their column, and
          // laps and points never run together.
          for (final row in <String>['charles-leclerc', 'pierre-gasly']) {
            final rowFinder = find.byKey(ValueKey('timing-row-$row'));
            await tester.ensureVisible(rowFinder);
            await tester.pumpAndSettle();
            final cells = find.descendant(
              of: rowFinder,
              matching: find.byType(FitLine),
            );
            final rects = [
              for (final element in cells.evaluate())
                tester.getRect(
                  find.descendant(
                    of: find.byWidget(element.widget),
                    matching: find.byType(Text),
                  ),
                ),
            ];
            // Position, laps, points: each pair is apart.
            for (var i = 0; i < rects.length; i++) {
              for (var j = i + 1; j < rects.length; j++) {
                expect(
                  overlaps(rects[i], rects[j]),
                  isFalse,
                  reason: '$row cells $i and $j overlap at $scale',
                );
              }
            }
          }
          final position = tester.getRect(
            find.descendant(
              of: find.byKey(const ValueKey('timing-row-charles-leclerc')),
              matching: find.text('10'),
            ),
          );
          final rowRect = tester.getRect(
            find.byKey(const ValueKey('timing-row-charles-leclerc')),
          );
          expect(position.height, lessThan(rowRect.height));

          await tester.scrollUntilVisible(
            find.byKey(const ValueKey('timing-row-max-verstappen')),
            -200,
          );
          await tester.pumpAndSettle();
          await tester.drag(
            find.byType(CustomScrollView),
            const Offset(0, 400),
          );
          await tester.pumpAndSettle();
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile(
              'goldens/pre_release_results_${suffix(scale, theme)}.png',
            ),
          );
        });
      }
    }
  });

  group('Race Weekend header (M6)', () {
    for (final scale in scales) {
      for (final theme in themes) {
        testWidgets('expanded and collapsed at ${suffix(scale, theme)}', (
          tester,
        ) async {
          await pump(
            tester,
            location: '/calendar/2026/12',
            scale: scale,
            theme: theme,
            repository: weekend(),
            environment: AppEnvironment.staging,
          );
          expect(tester.takeException(), isNull);
          final cover = find.byType(CommandCover);

          // Expanded: the round and format lines stay above the readout.
          final round = tester.getRect(
            find.descendant(of: cover, matching: find.text('ROUND 12')),
          );
          final readout = tester.getRect(find.byType(WeekendReadout));
          expect(
            round.bottom,
            lessThanOrEqualTo(readout.top),
            reason: 'round label over readout at $scale',
          );
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile(
              'goldens/pre_release_weekend_header_${suffix(scale, theme)}.png',
            ),
          );

          // Collapsed: the bar line keeps clear of the build badge.
          await tester.drag(
            find.byType(CustomScrollView),
            const Offset(0, -900),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          final badge = tester.getRect(
            find.byKey(const ValueKey('weekend-build-label')),
          );
          final line = tester.getRect(
            find.descendant(of: cover, matching: find.textContaining('R12 ·')),
          );
          expect(
            line.right,
            lessThanOrEqualTo(badge.left),
            reason: 'bar line under the badge at $scale',
          );
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile(
              'goldens/pre_release_weekend_bar_${suffix(scale, theme)}.png',
            ),
          );
        });
      }
    }
  });

  group('Home cover at rest (M6)', () {
    for (final scale in scales) {
      for (final theme in themes) {
        testWidgets('collapsed at ${suffix(scale, theme)}', (tester) async {
          // The cover's travelling layout (the one a phone with animations
          // uses), not the reduced-motion crossfade.
          await pump(
            tester,
            location: '/',
            scale: scale,
            theme: theme,
            animations: true,
          );
          // Bring the cover to rest in the bar: scroll Home's own list well
          // past the cover's collapse distance.
          final home = find
              .ancestor(
                of: find.byType(RaceCover),
                matching: find.byType(Scrollable),
              )
              .first;
          tester.state<ScrollableState>(home).position.jumpTo(700);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          final cover = find.byType(RaceCover);
          final name = tester.getRect(
            find.descendant(
              of: cover,
              matching: find.ancestor(
                of: find.text('Belgian'),
                matching: find.byType(FittedBox),
              ),
            ),
          );
          // The readout never gives up its last 40 pt beside the arrow. Only
          // the test font's block glyphs make a name wide enough to reach
          // them; the shorter name below is checked without this limit.
          final limit = math.min(name.right, phone.width - 19 - 42 - 40);
          for (final readout in [ReadoutCountdown, ReadoutTime]) {
            final found = find.descendant(
              of: cover,
              matching: find.byType(readout),
            );
            if (found.evaluate().isEmpty) continue;
            expect(
              tester.getRect(found.first).left,
              greaterThanOrEqualTo(limit - .5),
              reason: '$readout over the name at $scale',
            );
          }
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile(
              'goldens/pre_release_home_bar_${suffix(scale, theme)}.png',
            ),
          );
        });
      }
    }
  });

  testWidgets('the resting readout keeps clear of a name that fits at 200%', (
    tester,
  ) async {
    final race = homeFocusFixture().grandPrix;
    await pump(
      tester,
      location: '/',
      scale: 2,
      theme: AppThemePreference.dark,
      animations: true,
      repository: FakeRaceWeekendRepository(
        home: homeViewFixture(),
        dashboard: homeDashboardFixture(
          focus: HomeFocus(
            grandPrix: GrandPrix(
              id: race.id,
              season: race.season,
              round: race.round,
              eventSlug: race.eventSlug,
              name: 'Spa Grand Prix',
              circuitId: race.circuitId,
              status: race.status,
              format: race.format,
              startDate: race.startDate,
              endDate: race.endDate,
              sessions: race.sessions,
              hasResults: race.hasResults,
            ),
            source: HomeFocusSource.homeSnapshot,
          ),
        ),
        calendar: (int season) => calendarFixture(season: season),
      ),
    );
    final cover = find.byType(RaceCover);
    final home = find
        .ancestor(of: cover, matching: find.byType(Scrollable))
        .first;
    tester.state<ScrollableState>(home).position.jumpTo(700);
    await tester.pumpAndSettle();
    final name = tester.getRect(
      find.descendant(
        of: cover,
        matching: find.ancestor(
          of: find.text('Spa'),
          matching: find.byType(FittedBox),
        ),
      ),
    );
    final time = tester.getRect(
      find.descendant(of: cover, matching: find.byType(ReadoutTime)),
    );
    expect(time.left, greaterThanOrEqualTo(name.right));
  });

  group('Home cover without a track time zone (item 7, M6)', () {
    // Staging events carry no time zone yet: with "Event time" chosen the
    // cover says the times are the reader's own. The extra line must make the
    // cover taller, not push the race name into the round line above it.
    FakeRaceWeekendRepository noZone() {
      final focus = homeFocusFixture();
      final race = focus.grandPrix;
      final zoneless = GrandPrix(
        id: race.id,
        season: race.season,
        round: race.round,
        eventSlug: race.eventSlug,
        name: race.name,
        circuitId: race.circuitId,
        status: race.status,
        format: race.format,
        startDate: race.startDate,
        endDate: race.endDate,
        sessions: race.sessions,
        hasResults: race.hasResults,
      );
      return FakeRaceWeekendRepository(
        home: homeViewFixture(),
        dashboard: homeDashboardFixture(
          focus: HomeFocus(
            grandPrix: zoneless,
            circuit: focus.circuit,
            source: focus.source,
          ),
        ),
        calendar: (int season) => calendarFixture(season: season),
      );
    }

    for (final scale in scales) {
      for (final theme in themes) {
        for (final animations in [true, false]) {
          final motion = animations ? 'motion' : 'reduced';
          testWidgets('expanded, $motion, at ${suffix(scale, theme)}', (
            tester,
          ) async {
            await pump(
              tester,
              location: '/',
              scale: scale,
              theme: theme,
              animations: animations,
              repository: noZone(),
              timeDisplay: TimeDisplayPreference.event,
            );
            expect(tester.takeException(), isNull);
            final cover = find.byType(RaceCover);
            final note = find.byKey(
              const ValueKey<String>('cover-track-time-unavailable'),
            );
            expect(note, findsOneWidget);
            final kicker = tester.getRect(
              find
                  .descendant(
                    of: cover,
                    matching: find.textContaining(
                      RegExp('ROUND'),
                      findRichText: true,
                    ),
                  )
                  .first,
            );
            final name = tester.getRect(
              find.descendant(of: cover, matching: find.text('Belgian')).first,
            );
            expect(
              kicker.bottom,
              lessThanOrEqualTo(name.top + .5),
              reason: 'round line over the race name at $scale ($motion)',
            );
            if (animations) {
              await expectLater(
                find.byType(MaterialApp),
                matchesGoldenFile(
                  'goldens/pre_release_home_no_zone_${suffix(scale, theme)}.png',
                ),
              );
            }
          });
        }
      }
    }
  });

  group('Calendar stale notice (M6)', () {
    for (final scale in scales) {
      for (final theme in themes) {
        testWidgets('notice above the rows at ${suffix(scale, theme)}', (
          tester,
        ) async {
          await pump(
            tester,
            location: '/calendar',
            scale: scale,
            theme: theme,
            syncMetadata: (String key) =>
                syncedMetadata(key, staleAfter: DateTime.utc(2026, 7, 18, 11)),
          );
          await tester.tap(
            find.byKey(const ValueKey(('atlas-view', AtlasView.calendar))),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          final notice = tester.getRect(
            find.textContaining('out of date').first,
          );
          final area = tester
              .widget<SeasonCalendar>(find.byType(SeasonCalendar))
              .area;
          expect(
            area.top,
            greaterThanOrEqualTo(notice.bottom),
            reason: 'notice over the calendar at $scale',
          );
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile(
              'goldens/pre_release_calendar_stale_${suffix(scale, theme)}.png',
            ),
          );
        });
      }
    }
  });

  group('Sprint holding sheet (M5)', () {
    for (final scale in scales) {
      for (final theme in themes) {
        testWidgets('elapsed sprint at ${suffix(scale, theme)}', (
          tester,
        ) async {
          await pump(
            tester,
            location: '/calendar/2026/13?section=results&session=sprint',
            scale: scale,
            theme: theme,
            clock: DateTime.utc(2026, 8, 1),
            repository: FakeRaceWeekendRepository(
              home: homeViewFixture(),
              calendar: (int season) => calendarFixture(season: season),
              grandPrix: (int s, int r) => grandPrixDetailFixture(s, r),
            ),
          );
          expect(tester.takeException(), isNull);
          expect(
            find.text('Results appear here once they are published.'),
            findsOneWidget,
          );
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile(
              'goldens/pre_release_sprint_holding_${suffix(scale, theme)}.png',
            ),
          );
        });
      }
    }
  });
}

GrandPrixDetailView _completedWeekend() => GrandPrixDetailView(
  grandPrix: GrandPrix(
    id: '2026-italian-grand-prix',
    season: 2026,
    round: 12,
    eventSlug: 'italian-grand-prix',
    name: 'Italian Grand Prix',
    circuitId: 'monza',
    status: EventStatus.completed,
    format: WeekendFormat.standard,
    startDate: '2026-07-10',
    endDate: '2026-07-12',
    timezone: 'Europe/Rome',
    sessions: <Session>[
      Session(
        id: 'i-qualifying',
        type: SessionType.qualifying,
        name: 'Qualifying',
        startTime: DateTime.utc(2026, 7, 11, 14),
        status: SessionStatus.completed,
      ),
      Session(
        id: 'i-race',
        type: SessionType.race,
        name: 'Race',
        startTime: DateTime.utc(2026, 7, 12, 13),
        status: SessionStatus.completed,
      ),
    ],
    hasResults: true,
  ),
  circuit: const Circuit(
    id: 'monza',
    name: 'Autodromo Nazionale Monza',
    locality: 'Monza',
    country: 'Italy',
  ),
  freshness: freshness(
    generatedAt: DateTime.utc(2026, 7, 18, 12),
    staleAfter: DateTime.utc(2026, 7, 18, 12, 15),
  ),
);

/// Twelve classified rows, so two-digit positions and every column appear.
RaceResult _fullRace() {
  const drivers = <(String, String, String, int)>[
    ('max-verstappen', 'Max Verstappen', 'red-bull', 25),
    ('lando-norris', 'Lando Norris', 'mclaren', 18),
    ('oscar-piastri', 'Oscar Piastri', 'mclaren', 15),
    ('george-russell', 'George Russell', 'mercedes', 12),
    ('lewis-hamilton', 'Lewis Hamilton', 'ferrari', 10),
    ('carlos-sainz', 'Carlos Sainz', 'williams', 8),
    ('alexander-albon', 'Alexander Albon', 'williams', 6),
    ('fernando-alonso', 'Fernando Alonso', 'aston-martin', 4),
    ('nico-hulkenberg', 'Nico Hülkenberg', 'sauber', 2),
    ('charles-leclerc', 'Charles Leclerc', 'ferrari', 1),
    ('pierre-gasly', 'Pierre Gasly', 'alpine', 0),
    ('esteban-ocon', 'Esteban Ocon', 'haas', 0),
  ];
  return raceResultFixture(
    round: 12,
    sessionType: SessionType.race,
    entries: <RaceResultEntry>[
      for (final (index, (id, name, team, points)) in drivers.indexed)
        RaceResultEntry(
          driverId: id,
          constructorId: team,
          driverName: name,
          position: index + 1,
          points: points.toDouble(),
          status: index < 10 ? FinishStatus.finished : FinishStatus.lapped,
          laps: index < 10 ? 53 : 52,
          lapsBehind: index < 10 ? null : 1,
          elapsedTime: index == 0
              ? const Duration(hours: 1, minutes: 15, seconds: 12)
              : null,
        ),
    ],
  );
}
