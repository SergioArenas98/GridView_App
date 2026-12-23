import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/core/api/errors/api_failure.dart';
import 'package:gridview/core/preferences/preference_values.dart';
import 'package:gridview/core/theme/red_horizon/data_state.dart';
import 'package:gridview/core/time/session_time.dart';
import 'package:gridview/core/widgets/gv_primer_notice.dart';
import 'package:gridview/features/calendar/application/grand_prix_detail_state.dart';
import 'package:gridview/features/calendar/application/grand_prix_results_state.dart';
import 'package:gridview/features/calendar/presentation/weekend/command_cover.dart';
import 'package:gridview/features/calendar/presentation/weekend/nav_dock.dart';
import 'package:gridview/features/calendar/presentation/weekend/results_kit.dart'
    show ClipBeneath, NowButton;
import 'package:gridview/features/calendar/presentation/weekend/timing_sheet.dart';
import 'package:gridview/features/calendar/presentation/weekend/weekend_facts.dart';
import 'package:gridview/features/calendar/presentation/weekend/weekend_kit.dart'
    show TimeSwitch;
import 'package:gridview/features/calendar/presentation/widgets/grand_prix_notices.dart';
import 'package:gridview/features/constructors/presentation/constructor_detail_screen.dart';
import 'package:gridview/features/drivers/presentation/driver_detail_screen.dart';
import 'package:gridview/features/shared/domain/entities/circuit.dart';
import 'package:gridview/features/shared/domain/entities/enums.dart';
import 'package:gridview/features/shared/domain/entities/grand_prix.dart';
import 'package:gridview/features/shared/domain/entities/grand_prix_view.dart';
import 'package:gridview/features/shared/domain/entities/race_result.dart';
import 'package:gridview/features/shared/domain/entities/session.dart';
import 'package:gridview/features/shared/domain/freshness_evaluator.dart';
import 'package:gridview/features/shared/domain/refresh_result.dart';
import 'package:gridview/features/shared/presentation/not_found_screen.dart';
import 'package:gridview/features/shared/presentation/widgets/primer_detail_notices.dart';
import 'package:gridview/l10n/app_localizations_en.dart';

import '../support/domain_fixtures.dart';
import '../support/entity_fixtures.dart';
import '../support/fake_entity_repository.dart';
import '../support/fake_repository.dart';
import '../support/router_harness.dart';

/// The Grand Prix detail screen is a long page; a tall surface lets a test
/// assert across the whole of it without relaxing any assertion.
const Size _tall = Size(400, 2400);

GrandPrixDetailView _detail({
  int season = 2026,
  int round = 13,
  String name = 'Belgian Grand Prix',
  String? officialName,
  EventStatus status = EventStatus.upcoming,
  WeekendFormat format = WeekendFormat.sprint,
  List<Session>? sessions,
  bool hasResults = false,
  Circuit? circuit,
  String? timezone = 'Europe/Brussels',
  DateTime? raceStartTime,
  bool hasWeekendDates = true,
  String circuitId = 'spa-francorchamps',
}) => GrandPrixDetailView(
  grandPrix: GrandPrix(
    id: '$season-belgian-grand-prix',
    season: season,
    round: round,
    eventSlug: 'belgian-grand-prix',
    name: name,
    officialName: officialName,
    circuitId: circuitId,
    status: status,
    format: format,
    startDate: hasWeekendDates ? '2026-07-24' : null,
    endDate: hasWeekendDates ? '2026-07-26' : null,
    timezone: timezone,
    raceStartTime: raceStartTime,
    sessions: sessions ?? belgianSprintSessions(),
    hasResults: hasResults,
  ),
  circuit: circuit ?? circuitSpa(),
  freshness: freshness(
    generatedAt: DateTime.utc(2026, 7, 18, 12),
    staleAfter: DateTime.utc(2026, 7, 18, 12, 15),
  ),
);

RaceResult _race({
  List<RaceResultEntry>? entries,
  ResultStatus status = ResultStatus.finalResult,
  FastestLap? fastestLap,
}) => raceResultFixture(
  sessionType: SessionType.race,
  status: status,
  fastestLap: fastestLap,
  entries:
      entries ??
      <RaceResultEntry>[
        const RaceResultEntry(
          driverId: 'max-verstappen',
          constructorId: 'red-bull',
          driverName: 'Max Verstappen',
          constructorName: 'Red Bull Racing',
          position: 1,
          points: 25,
          status: FinishStatus.finished,
          laps: 44,
          elapsedTime: Duration(
            hours: 1,
            minutes: 25,
            seconds: 3,
            milliseconds: 456,
          ),
        ),
        const RaceResultEntry(
          driverId: 'oscar-piastri',
          constructorId: 'mclaren',
          driverName: 'Oscar Piastri',
          constructorName: 'McLaren',
          position: 2,
          points: 18.5,
          status: FinishStatus.finished,
          laps: 44,
          gapToLeader: Duration(seconds: 4, milliseconds: 120),
        ),
      ],
);

RaceResult _sprint() => raceResultFixture(
  sessionType: SessionType.sprint,
  entries: <RaceResultEntry>[
    const RaceResultEntry(
      driverId: 'lando-norris',
      constructorId: 'mclaren',
      driverName: 'Lando Norris',
      constructorName: 'McLaren',
      position: 1,
      points: 8,
      status: FinishStatus.finished,
    ),
  ],
);

FakeRaceWeekendRepository _repo({
  GrandPrixDetailView? detail,
  List<RaceResult>? results,
  Future<RefreshResult> Function(int season, int round)? onRefreshGrandPrix,
  Future<RefreshResult> Function(int season, int round)? onRefreshResults,
}) => FakeRaceWeekendRepository(
  home: homeViewFixture(),
  calendar: (int season) => calendarFixture(season: season),
  grandPrix: (int s, int r) => detail ?? _detail(season: s, round: r),
  results: (int s, int r) => results ?? const <RaceResult>[],
  onRefreshGrandPrix: onRefreshGrandPrix,
  onRefreshResults: onRefreshResults,
);

Future<void> _open(
  WidgetTester tester, {
  FakeRaceWeekendRepository? repository,
  String location = '/calendar/2026/13',
  double textScale = 1,
  Size surfaceSize = _tall,
  Locale locale = const Locale('en'),
  DateTime? now,
  TimeDisplayPreference timeDisplay = TimeDisplayPreference.fallback,
}) => pumpApp(
  tester,
  initialLocation: location,
  repository: repository ?? _repo(),
  surfaceSize: surfaceSize,
  textScale: textScale,
  locale: locale,
  clock: now,
  disableAnimations: true,
  preferences: AppPreferences.defaults.copyWith(timeDisplay: timeDisplay),
);

Finder _key(String key) => find.byKey(ValueKey(key));
Finder _pass(String id) => find
    .byWidgetPredicate(
      (widget) =>
          widget.key is ValueKey<WeekendSession> &&
          (widget.key! as ValueKey<WeekendSession>).value.type.wire == id,
    )
    .first;

/// A figure of the published classification's header, marked as final.
Finder _masthead(String label) => find.ancestor(
  of: find.text(label),
  matching: find.ancestor(
    of: find.text('FINAL'),
    matching: find.byType(SheetMasthead),
  ),
);

Future<void> _select(WidgetTester tester, SessionType type) async {
  await tester.tap(_pass(type.wire));
  await tester.pumpAndSettle();
}

WeekendFacts _facts(
  GrandPrixDetailView detail,
  DateTime now, {
  List<RaceResult> results = const [],
}) => WeekendFacts(
  race: detail.grandPrix,
  circuit: detail.circuit,
  clock: now,
  presenter: const SessionTimePresenter(locale: 'en'),
  results: results,
);

void main() {
  group('two-resource notices', () {
    final AppLocalizationsEn l10n = AppLocalizationsEn();
    GrandPrixReady ready({bool failed = false, bool stale = false}) =>
        GrandPrixReady(
          view: _detail(),
          freshness: stale ? FreshnessState.stale : FreshnessState.fresh,
          refreshError: failed
              ? const ApiFailure(kind: ApiFailureKind.networkUnavailable)
              : null,
        );
    GrandPrixResultsReady results({bool failed = false, bool stale = false}) =>
        GrandPrixResultsReady(
          documents: <RaceResult>[_race()],
          freshness: stale ? FreshnessState.stale : FreshnessState.fresh,
          refreshError: failed
              ? const ApiFailure(kind: ApiFailureKind.networkUnavailable)
              : null,
        );
    List<String> top(
      GrandPrixReady d,
      GrandPrixResultsState r, {
      bool remote = true,
    }) => grandPrixEventNotices(
      detail: d,
      results: r,
      remoteFreshness: remote,
      l10n: l10n,
    ).map((DetailNoticeSpec n) => n.message).toList();
    List<String> section(GrandPrixResultsReady r, {bool remote = true}) =>
        grandPrixResultsNotices(
          results: r,
          remoteFreshness: remote,
          l10n: l10n,
        ).map((DetailNoticeSpec n) => n.message).toList();

    test('event scope: N-1 order, N-2 only for the event itself', () {
      expect(top(ready(), results()), isEmpty);
      expect(top(ready(failed: true), results()), <String>[
        l10n.refreshFailedNotice,
      ]);
      expect(top(ready(stale: true), results()), <String>[
        l10n.offlineStaleNotice,
      ]);
      expect(top(ready(failed: true, stale: true), results()), <String>[
        l10n.refreshFailedStaleNotice,
      ]);
      // Remote: results-only staleness is the top stale notice …
      expect(top(ready(), results(stale: true)), <String>[
        l10n.offlineStaleNotice,
      ]);
      // … and never combined with an event failure (unrelated resources).
      expect(top(ready(failed: true), results(stale: true)), <String>[
        l10n.refreshFailedNotice,
        l10n.offlineStaleNotice,
      ]);
      // Fixture build: the top never carries the results' staleness.
      expect(top(ready(), results(stale: true), remote: false), isEmpty);
      // Results not ready: no results staleness to carry.
      expect(top(ready(), const GrandPrixResultsLoading()), isEmpty);
    });

    test('results scope: own failure; own staleness only in fixtures', () {
      expect(section(results()), isEmpty);
      expect(section(results(failed: true)), <String>[
        l10n.refreshFailedNotice,
      ]);
      expect(section(results(stale: true)), isEmpty);
      expect(section(results(failed: true, stale: true)), <String>[
        l10n.refreshFailedNotice,
      ]);
      expect(section(results(stale: true), remote: false), <String>[
        l10n.offlineStaleNotice,
      ]);
      expect(
        section(results(failed: true, stale: true), remote: false),
        <String>[l10n.refreshFailedStaleNotice],
      );
    });

    test('notice causes pick the VS-4 icons', () {
      final List<DetailNoticeSpec> specs = grandPrixEventNotices(
        detail: ready(failed: true),
        results: results(stale: true),
        remoteFreshness: true,
        l10n: l10n,
      );
      expect(specs.map((DetailNoticeSpec s) => s.cause), <GvPrimerNoticeCause>[
        GvPrimerNoticeCause.failure,
        GvPrimerNoticeCause.stale,
      ]);
    });
  });

  test('elapsed starts and scheduled ends do not imply completion', () {
    final facts = _facts(_detail(), DateTime.utc(2026, 8, 1));
    expect(facts.resultState(facts.raceSession!), ResultState.elapsed);
    expect(facts.raceCompleted, isFalse);
    expect(facts.live, isNull);
    expect(facts.next, isNull);
  });

  test('only explicit session state can make a particular session live', () {
    final detail = _detail(status: EventStatus.inProgress);
    expect(_facts(detail, DateTime.utc(2026, 8, 1)).live, isNull);
    final facts = _facts(
      _detail(
        sessions: const [
          Session(
            id: 'sprint',
            type: SessionType.sprint,
            status: SessionStatus.live,
          ),
        ],
      ),
      DateTime.utc(2026, 8, 1),
    );
    expect(facts.live?.type, SessionType.sprint);
    expect(facts.raceCompleted, isFalse);
  });

  test('real results and explicit completion have distinct states', () {
    final detail = _detail(status: EventStatus.completed);
    final now = DateTime.utc(2026, 8, 1);
    final pending = _facts(detail, now);
    expect(pending.resultState(pending.raceSession!), ResultState.pending);
    final published = _facts(detail, now, results: [_race()]);
    expect(
      published.resultState(published.raceSession!),
      ResultState.published,
    );
    expect(
      published.leader(published.raceSession!)?.driverId,
      'max-verstappen',
    );
  });

  test(
    'detailed race time wins and the summary fills only an absent start',
    () {
      final summary = DateTime.utc(2026, 7, 26, 13);
      final detailStart = DateTime.utc(2026, 7, 26, 14);
      final detail = _detail(
        raceStartTime: summary,
        sessions: [
          Session(
            id: 'race',
            type: SessionType.race,
            startTime: detailStart,
            status: SessionStatus.scheduled,
          ),
        ],
      );
      final now = DateTime.utc(2026, 7, 26, 12);
      expect(_facts(detail, now).raceSession?.start, detailStart);
      final partial = _facts(
        _detail(raceStartTime: summary, sessions: const []),
        now,
      );
      expect(partial.raceSession?.start, summary);
      expect(partial.raceSession?.end, isNull);
      expect(partial.hasProgramme, isFalse);
      final raceDateOnly = _facts(
        _detail(
          raceStartTime: summary,
          sessions: const [],
          hasWeekendDates: false,
        ),
        now,
      );
      expect(raceDateOnly.hasRaceDateOnly, isTrue);
      expect(raceDateOnly.confirmedDays, [DateTime.utc(2026, 7, 26)]);
      expect(
        _facts(
          _detail(sessions: const [], hasWeekendDates: false),
          now,
        ).confirmedDays,
        isEmpty,
      );
    },
  );

  testWidgets(
    'a winner-only time stays in the summary and frees the row column',
    (tester) async {
      final winner = _race().entries.first;
      const runnerUp = RaceResultEntry(
        driverId: 'oscar-piastri',
        constructorId: 'mclaren',
        driverName: 'Oscar Piastri',
        position: 2,
        points: 18,
        status: FinishStatus.finished,
        laps: 44,
      );
      final race = _race(entries: [winner, runnerUp]);
      await _open(
        tester,
        location: '/calendar/2026/13?section=results',
        repository: _repo(results: [race]),
        now: DateTime.utc(2026, 8, 1),
      );

      expect(find.text('1:25:03.456'), findsOneWidget);
      expect(find.text('TIME'), findsNothing);
      expect(find.text('PTS'), findsOneWidget);
      expect(find.text('LAPS'), findsWidgets);
      expect(_key('timing-row-oscar-piastri'), findsOneWidget);
    },
  );

  test(
    'timing stays visible for other elapsed times or published lap deficits',
    () {
      final winner = _race().entries.first;
      const lapped = RaceResultEntry(
        driverId: 'oscar-piastri',
        constructorId: 'mclaren',
        position: 2,
        status: FinishStatus.lapped,
        lapsBehind: 1,
      );
      const timed = RaceResultEntry(
        driverId: 'oscar-piastri',
        constructorId: 'mclaren',
        position: 2,
        status: FinishStatus.finished,
        elapsedTime: Duration(hours: 2),
      );
      for (final second in [lapped, timed]) {
        final sheet = TimingSheet(
          _race(entries: [winner, second]),
          'en',
          showTiming: true,
        );
        expect(sheet.hasTime, isTrue);
        expect(sheet.hasIntervals, isFalse);
        expect(sheet.value(1, TimingMode.gap), isNotNull);
      }
    },
  );

  test('intervals use adjacent comparable published gaps and keep nulls', () {
    final sample = _race();
    final entries = [
      ...sample.entries,
      const RaceResultEntry(
        driverId: 'norris',
        constructorId: 'mclaren',
        position: 2,
        status: FinishStatus.finished,
        laps: 44,
        gapToLeader: Duration(seconds: 5),
      ),
      const RaceResultEntry(
        driverId: 'hamilton',
        constructorId: 'ferrari',
        position: 4,
        status: FinishStatus.finished,
        laps: 44,
        gapText: '+6.000',
      ),
      const RaceResultEntry(
        driverId: 'russell',
        constructorId: 'mercedes',
        position: 5,
        status: FinishStatus.finished,
        laps: 44,
        gapToLeader: Duration(seconds: 7),
      ),
      const RaceResultEntry(
        driverId: 'leclerc',
        constructorId: 'ferrari',
        status: FinishStatus.lapped,
        lapsBehind: 1,
        laps: 43,
      ),
    ];
    final sheet = TimingSheet(_race(entries: entries), 'en', showTiming: true);
    expect(sheet.entries.map((row) => row.position), [1, 2, 2, 4, 5, null]);
    expect(sheet.interval(1), '+4.120');
    expect(sheet.interval(2), '+0.880');
    expect(sheet.interval(3), isNull);
    expect(sheet.interval(4), isNull);
    expect(sheet.interval(5), isNull);
    expect(sheet.gap(5), '+1 lap');
    expect(sheet.value(0, TimingMode.interval), '1:25:03.456');
  });

  testWidgets(
    'cover, Session Pass and actual race columns render at reference width',
    (tester) async {
      await _open(
        tester,
        now: DateTime.utc(2026, 8, 1),
        repository: _repo(results: [_race()]),
        surfaceSize: const Size(411, 914),
      );
      expect(find.text('Race Weekend'), findsOneWidget);
      expect(find.byType(CommandCover), findsOneWidget);
      final cover = tester.widget<CommandCover>(find.byType(CommandCover));
      expect(NavDock.extents(cover.link.facts), (134.0, 46.0));
      expect(_masthead('RACE TIME'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'direct sprint result selects sprint and follows the current weekend on NOW',
    (tester) async {
      await _open(
        tester,
        location: '/calendar/2026/13?section=results&session=sprint',
        now: DateTime.utc(2026, 8, 1),
        repository: _repo(results: [_race(), _sprint()]),
      );
      final cover = tester.widget<CommandCover>(find.byType(CommandCover));
      expect(cover.link.session?.type, SessionType.sprint);
      expect(_masthead('CLASSIFIED'), findsOneWidget);
      await tester.tap(find.byType(NowButton));
      await tester.pumpAndSettle();
      expect(_masthead('RACE TIME'), findsOneWidget);
      expect(find.byType(NowButton), findsNothing);
    },
  );

  testWidgets(
    'a sprint classified before its race shows on Saturday, race still ahead',
    (tester) async {
      await _open(
        tester,
        location: '/calendar/2026/13?section=results&session=sprint',
        now: DateTime.utc(2026, 7, 25, 12),
        repository: _repo(results: [_sprint()]),
      );
      final cover = tester.widget<CommandCover>(find.byType(CommandCover));
      expect(cover.link.session?.type, SessionType.sprint);
      expect(_masthead('CLASSIFIED'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('a manual session is kept and has no unsupported controls', (
    tester,
  ) async {
    await _open(
      tester,
      repository: _repo(results: [_race()]),
      now: DateTime.utc(2026, 8, 1),
    );
    await _select(tester, SessionType.qualifying);
    expect(find.text('RACE AND SPRINT ONLY'), findsOneWidget);
    expect(find.byType(TimingHeading), findsNothing);
    expect(
      tester.widget<CommandCover>(find.byType(CommandCover)).link.session?.type,
      SessionType.qualifying,
    );
    await tester.tap(find.byType(NowButton));
    await tester.pumpAndSettle();
    expect(_masthead('RACE TIME'), findsOneWidget);
  });

  testWidgets('an elapsed race without results has an unpublished state', (
    tester,
  ) async {
    await _open(tester, now: DateTime.utc(2026, 8, 1));
    expect(find.text('Scheduled start elapsed'), findsWidgets);
    expect(find.text('RESULTS NOT PUBLISHED YET'), findsOneWidget);
    expect(
      find.text('Results appear here once they are published.'),
      findsOneWidget,
    );
    expect(find.text('Session completed'), findsNothing);
    expect(find.byType(TimingHeading), findsNothing);
  });

  group('classification header', () {
    testWidgets('a final result shows its figures without titles', (
      tester,
    ) async {
      await _open(
        tester,
        repository: _repo(results: [_race()]),
        now: DateTime.utc(2026, 8, 1),
      );
      final header = find.byType(SheetMasthead);
      Finder within(String text) =>
          find.descendant(of: header, matching: find.text(text));
      expect(within('FINAL'), findsOneWidget);
      expect(within('44'), findsOneWidget);
      expect(within('1:25:03.456'), findsOneWidget);
      expect(within('2/2'), findsOneWidget);
      for (final removed in ['R13', 'CLASSIFICATION', 'SPA']) {
        expect(
          find.descendant(of: header, matching: find.textContaining(removed)),
          findsNothing,
          reason: removed,
        );
      }
    });

    testWidgets('a provisional result is marked PROVISIONAL', (tester) async {
      await _open(
        tester,
        repository: _repo(results: [_race(status: ResultStatus.provisional)]),
        now: DateTime.utc(2026, 8, 1),
      );
      expect(find.text('PROVISIONAL'), findsOneWidget);
      expect(find.text('FINAL'), findsNothing);
      expect(_key('timing-row-max-verstappen'), findsOneWidget);
    });

    testWidgets('an unknown status and missing figures are left out', (
      tester,
    ) async {
      await _open(
        tester,
        repository: _repo(
          results: [
            _race(
              status: ResultStatus.unknown,
              entries: const [
                RaceResultEntry(
                  driverId: 'max-verstappen',
                  constructorId: 'red-bull',
                  driverName: 'Max Verstappen',
                  status: FinishStatus.dnf,
                ),
              ],
            ),
          ],
        ),
        now: DateTime.utc(2026, 8, 1),
      );
      expect(find.byType(SheetMasthead), findsOneWidget);
      expect(find.text('FINAL'), findsNothing);
      expect(find.text('PROVISIONAL'), findsNothing);
      for (final label in [
        'DISTANCE',
        'RACE TIME',
        'CLASSIFIED',
        'FASTEST LAP',
      ]) {
        expect(find.text(label), findsNothing, reason: label);
      }
      expect(tester.takeException(), isNull);
    });
  });

  group('circuit section', () {
    Future<FakeCircuitRepository> openWith(
      WidgetTester tester, {
      List<RaceResult>? results,
      GrandPrixDetailView? detail,
      FakeCircuitRepository? circuits,
      Locale locale = const Locale('en'),
      double textScale = 1,
      Size surfaceSize = _tall,
    }) async {
      final repository =
          circuits ??
          FakeCircuitRepository(
            profile: (season, id) =>
                circuitProfileFixture(season: season, circuitId: id),
          );
      await pumpApp(
        tester,
        initialLocation: '/calendar/2026/13',
        repository: _repo(results: results, detail: detail),
        circuits: repository,
        clock: DateTime.utc(2026, 8, 1),
        locale: locale,
        textScale: textScale,
        surfaceSize: surfaceSize,
        disableAnimations: true,
      );
      return repository;
    }

    void expectFacts(String reason) {
      for (final text in [
        'Circuit de Spa-Francorchamps',
        'Stavelot',
        'Belgium',
        '7.004 km',
        '1950',
        '1:46.286 · Valtteri Bottas · 2018',
      ]) {
        expect(
          find.descendant(of: _key('gp-circuit'), matching: find.text(text)),
          findsOneWidget,
          reason: '$text, $reason',
        );
      }
    }

    testWidgets('follows every session, with and without results', (
      tester,
    ) async {
      for (final results in <List<RaceResult>>[
        const [],
        [_race(), _sprint()],
      ]) {
        await unmountTestApp(tester);
        final circuits = await openWith(tester, results: results);
        for (final session in belgianSprintSessions()) {
          await _select(tester, session.type);
          expectFacts('${session.type.wire}, ${results.length} results');
        }
        // One on-demand refresh of exactly this circuit and season.
        expect(circuits.detailRefreshes, [
          (entityId: 'spa-francorchamps', season: 2026),
        ]);
      }
    });

    testWidgets('is the last thing on the page and cannot be tapped', (
      tester,
    ) async {
      await openWith(tester, results: [_race()]);
      final section = _key('gp-circuit');
      expect(
        tester.getRect(section).top,
        greaterThan(tester.getRect(_key('timing-row-oscar-piastri')).bottom),
      );
      for (final type in [InkWell, GestureDetector, TextButton, IconButton]) {
        expect(
          find.descendant(of: section, matching: find.byType(type)),
          findsNothing,
          reason: '$type',
        );
        if (type == InkWell) {
          expect(
            find.ancestor(of: section, matching: find.byType(type)),
            findsNothing,
          );
        }
      }
      expect(find.textContaining('Recorded winners'), findsNothing);
      expect(find.textContaining('CORNERS'), findsNothing);
    });

    testWidgets('a circuit failure blocks neither programme nor results', (
      tester,
    ) async {
      await openWith(
        tester,
        results: [_race()],
        circuits: FakeCircuitRepository(
          onRefreshDetail: (_, _) async => const RefreshFailure(
            ApiFailure(kind: ApiFailureKind.networkUnavailable),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(CommandCover), findsOneWidget);
      expect(_key('timing-row-max-verstappen'), findsOneWidget);
      expect(find.byType(HorizonDataNotice), findsNothing);
      // The event's own circuit summary still names the venue.
      expect(
        find.descendant(
          of: _key('gp-circuit'),
          matching: find.text(circuitSpa().name),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a stored circuit is shown while the refresh fails', (
      tester,
    ) async {
      await openWith(
        tester,
        circuits: FakeCircuitRepository(
          profile: (season, id) =>
              circuitProfileFixture(season: season, circuitId: id),
          onRefreshDetail: (_, _) async => const RefreshFailure(
            ApiFailure(kind: ApiFailureKind.networkUnavailable),
          ),
        ),
      );
      expectFacts('offline');
    });

    testWidgets('missing values are omitted, never guessed', (tester) async {
      await openWith(
        tester,
        circuits: FakeCircuitRepository(
          profile: (season, id) => circuitProfileFixture(
            season: season,
            circuitId: id,
            locality: null,
            lengthMeters: null,
            firstGrandPrixYear: null,
            lapRecordDriverName: null,
          ),
        ),
      );
      final section = _key('gp-circuit');
      for (final label in ['LOCATION', 'LAP LENGTH', 'FIRST GRAND PRIX']) {
        expect(
          find.descendant(of: section, matching: find.text(label)),
          findsNothing,
          reason: label,
        );
      }
      expect(
        find.descendant(of: section, matching: find.text('Belgium')),
        findsOneWidget,
      );
      // An unresolved holder is left out, never shown by identifier.
      expect(find.text('1:46.286 · 2018'), findsOneWidget);
    });

    testWidgets('reads in Spanish at 200% text on a narrow phone', (
      tester,
    ) async {
      await openWith(
        tester,
        results: [_race()],
        locale: const Locale('es'),
        textScale: 2,
        surfaceSize: const Size(320, 4000),
      );
      expect(tester.takeException(), isNull);
      for (final label in ['PAÍS', 'LONGITUD DE VUELTA', 'RÉCORD DE VUELTA']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('7,004 km'), findsOneWidget);
    });
  });

  group('track time unavailable (item 7)', () {
    for (final preference in [
      TimeDisplayPreference.event,
      TimeDisplayPreference.both,
    ]) {
      testWidgets('${preference.name}: a missing zone is labelled', (
        tester,
      ) async {
        await _open(
          tester,
          repository: _repo(detail: _detail(timezone: null)),
          timeDisplay: preference,
        );
        expect(_key('weekend-track-time-unavailable'), findsOneWidget);
        expect(find.text('Your time (track time unavailable)'), findsOneWidget);
        expect(find.byType(TimeSwitch), findsNothing);
      });
    }

    testWidgets('a resolvable zone or the device preference adds no note', (
      tester,
    ) async {
      await _open(tester, timeDisplay: TimeDisplayPreference.event);
      expect(_key('weekend-track-time-unavailable'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      await _open(tester, repository: _repo(detail: _detail(timezone: null)));
      expect(_key('weekend-track-time-unavailable'), findsNothing);
    });

    testWidgets('the note reads in Spanish', (tester) async {
      await _open(
        tester,
        repository: _repo(detail: _detail(timezone: null)),
        timeDisplay: TimeDisplayPreference.event,
        locale: const Locale('es'),
      );
      expect(
        find.text('Tu hora (hora del circuito no disponible)'),
        findsOneWidget,
      );
    });
  });

  group('neutral wording for sessions without results (M5, D8)', () {
    testWidgets(
      'an elapsed sprint without a classification waits for it, like the race',
      (tester) async {
        await _open(
          tester,
          location: '/calendar/2026/13?section=results&session=sprint',
          now: DateTime.utc(2026, 8, 1),
        );
        expect(
          find.text('Results appear here once they are published.'),
          findsOneWidget,
        );
        expect(find.text('RESULTS NOT PUBLISHED YET'), findsOneWidget);
        expect(find.textContaining('results only'), findsNothing);
        expect(find.textContaining('not been confirmed'), findsNothing);
        expect(find.text('CLASSIFICATION UNAVAILABLE'), findsNothing);
      },
    );

    testWidgets('an elapsed race reads in Spanish', (tester) async {
      await _open(
        tester,
        now: DateTime.utc(2026, 8, 1),
        locale: const Locale('es'),
      );
      expect(find.text('RESULTADOS AÚN NO PUBLICADOS'), findsOneWidget);
      expect(
        find.text('Los resultados aparecerán aquí cuando se publiquen.'),
        findsOneWidget,
      );
    });
  });

  test('v1 hides the timing column but keeps its rules (ADR 0033 D7)', () {
    expect(showResultTimingColumn, isFalse);
    final winner = _race().entries.first;
    const lapped = RaceResultEntry(
      driverId: 'oscar-piastri',
      constructorId: 'mclaren',
      position: 2,
      status: FinishStatus.lapped,
      lapsBehind: 1,
    );
    final hidden = TimingSheet(_race(entries: [winner, lapped]), 'en');
    expect(hidden.showTiming, isFalse);
    expect(hidden.hasTime, isFalse);
    expect(hidden.hasGaps, isFalse);
    expect(hidden.hasIntervals, isFalse);
    // The rules still answer, so turning the switch back on is enough.
    expect(hidden.gap(1), '+1 lap');
  });

  testWidgets(
    'published results show no GAP or INT column and keep the race time',
    (tester) async {
      await _open(
        tester,
        location: '/calendar/2026/13?section=results',
        repository: _repo(results: [_race()]),
        now: DateTime.utc(2026, 8, 1),
        surfaceSize: const Size(411, 914),
      );
      final headings = find.byType(TimingHeading);
      expect(tester.getSize(headings).height, 24);
      expect(find.text('GAP'), findsNothing);
      expect(find.text('INT'), findsNothing);
      expect(find.text('+4.120'), findsNothing);
      // The winner's race time stays in the sheet's masthead.
      expect(find.text('1:25:03.456'), findsOneWidget);
    },
  );

  testWidgets('a pit-lane starter says so instead of a grid number', (
    tester,
  ) async {
    // Jolpica numbers pit-lane starters after the last grid slot, so with two
    // cars the slot numbered 3 does not exist on the grid.
    RaceResultEntry starter(String id, int position, int grid) =>
        RaceResultEntry(
          driverId: id,
          constructorId: 'mclaren',
          driverName: id,
          constructorName: 'McLaren',
          position: position,
          gridPosition: grid,
          status: FinishStatus.finished,
        );
    await _open(
      tester,
      location: '/calendar/2026/13?section=results',
      repository: _repo(
        results: [
          _race(
            entries: [
              starter('max-verstappen', 1, 2),
              starter('oscar-piastri', 2, 3),
            ],
          ),
        ],
      ),
      now: DateTime.utc(2026, 8, 1),
    );

    await tester.tap(_key('timing-row-max-verstappen'));
    await tester.pumpAndSettle();
    expect(find.text('Grid 2'), findsOneWidget);
    expect(find.text('Pit lane'), findsNothing);

    await tester.tap(_key('timing-row-oscar-piastri'));
    await tester.pumpAndSettle();
    expect(find.text('Pit lane'), findsOneWidget);
    expect(find.text('Grid 3'), findsNothing);
  });

  testWidgets(
    'rows navigate to existing profiles and Back preserves expanded result',
    (tester) async {
      await _open(
        tester,
        location: '/calendar/2026/13?section=results',
        repository: _repo(results: [_race()]),
        now: DateTime.utc(2026, 8, 1),
      );
      await tester.tap(_key('timing-row-max-verstappen'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Driver profile'));
      await tester.pumpAndSettle();
      expect(find.byType(DriverDetailScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Driver profile'), findsOneWidget);
      await tester.tap(find.text('Red Bull Racing'));
      await tester.pumpAndSettle();
      expect(find.byType(ConstructorDetailScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Driver profile'), findsOneWidget);
    },
  );

  testWidgets(
    'cached results survive independent refresh failure and false result flag',
    (tester) async {
      const offline = RefreshFailure(
        ApiFailure(kind: ApiFailureKind.networkUnavailable),
      );
      await _open(
        tester,
        repository: _repo(
          results: [_race()],
          onRefreshGrandPrix: (s, r) async => offline,
          onRefreshResults: (s, r) async => offline,
        ),
        now: DateTime.utc(2026, 8, 1),
      );
      expect(_masthead('RACE TIME'), findsOneWidget);
      expect(_key('timing-row-max-verstappen'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('missing programme and invalid parameters are controlled', (
    tester,
  ) async {
    await _open(
      tester,
      repository: _repo(detail: _detail(sessions: const [])),
    );
    expect(find.text('Programme unavailable'), findsOneWidget);
    expect(find.text('Dates unavailable'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await _open(tester, location: '/calendar/2026/0');
    expect(find.byType(NotFoundScreen), findsOneWidget);
  });
  testWidgets(
    'clipped content cannot receive taps beneath either pinned block',
    (tester) async {
      final cover = GlobalKey(), header = GlobalKey();
      int hits = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Stack(
            children: [
              Positioned.fill(
                child: ClipBeneath(
                  anchor: cover,
                  alsoBelow: header,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => hits++,
                  ),
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: IgnorePointer(child: SizedBox(key: cover, height: 58)),
              ),
              Positioned(
                top: 58,
                left: 0,
                right: 0,
                child: IgnorePointer(child: SizedBox(key: header, height: 72)),
              ),
            ],
          ),
        ),
      );
      await tester.tapAt(const Offset(20, 50));
      await tester.tapAt(const Offset(20, 100));
      expect(hits, 0);
      await tester.tapAt(const Offset(20, 150));
      expect(hits, 1);
    },
  );
}
