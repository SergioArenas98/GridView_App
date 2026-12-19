import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/core/api/dto/event_dto.dart';
import 'package:gridview/core/api/dto/result_dto.dart';
import 'package:gridview/core/api/errors/api_failure.dart';
import 'package:gridview/core/database/gridview_database.dart';
import 'package:gridview/features/home/application/home_state.dart';
import 'package:gridview/features/shared/data/remote/remote_result.dart';
import 'package:gridview/features/shared/domain/entities/home_dashboard.dart';
import 'package:gridview/features/shared/domain/entities/resource_key.dart';
import 'package:gridview/features/shared/domain/entities/sync_state.dart';
import 'package:gridview/features/sync/domain/app_sync_state.dart';

import '../support/bootstrap_fixture.dart';
import '../support/fixtures.dart';
import '../support/release_server.dart';
import '../support/scripted_api.dart';
import '../support/sync_harness.dart';

/// The staging releases of the 2026-10-19 phone check
/// (`device-1d/01-PUBLICATION-1D-CHECK.md`), with their real instants.
///
/// `pm1-…1c`: every document expires 15 minutes after publication.
const Release c1 = Release(
  'c1',
  '2026-10-14T16:19:54.572Z',
  manifestExpiry: '2026-10-14T17:19:54.572Z',
  coreExpiry: '2026-10-14T16:34:54.572Z',
);

/// `pm1-…1d`: the same content republished under the calendar horizon.
const Release d1 = Release(
  'd1',
  '2026-10-19T18:43:32.476Z',
  manifestExpiry: '2026-10-19T19:43:32.476Z',
  coreExpiry: '2026-10-25T20:00:00.000Z',
);

/// The resume that found `…1d` on the phone.
final DateTime resumedAt = DateTime.utc(2026, 10, 19, 18, 55, 27);

/// The fixture calendar's round with a classified result, whose race
/// classification Home shows (round 17 on the phone).
const int round = 12;
final String resultKey = ResourceKey.grandPrixResults(2026, round);

/// Serves the fixture calendar as a Jolpica batch delivers it: every status
/// `unknown` and no weekend dates (ADR 0022 A6, A8). Only a classified result
/// settles a round, so the latest completed round is [round] whatever the
/// date, as R17 was on the phone. [classified] are the rounds that carry a
/// classified result. A calendar whose content changed takes a new
/// [sourceUpdatedAt], as the sequencer stamps a changed document. Conditional
/// like every scripted endpoint.
void serveJolpicaCalendar(
  ScriptedGridViewApi api,
  Release release, {
  Set<int> classified = const <int>{round},
  String? sourceUpdatedAt,
}) {
  api.calendar = (String? etag) {
    if (etag == release.etag('calendar')) {
      return RemoteNotModified<List<GrandPrixSummaryDto>>();
    }
    final Map<String, dynamic> json = loadFixture('calendar/2026.json');
    final Map<String, dynamic> meta = json['meta'] as Map<String, dynamic>
      ..['generatedAt'] = release.generatedAt
      ..['staleAfter'] = release.coreExpiry;
    if (sourceUpdatedAt != null) meta['sourceUpdatedAt'] = sourceUpdatedAt;
    for (final Object? event in json['data'] as List<dynamic>) {
      final Map<String, dynamic> e = event! as Map<String, dynamic>;
      e
        ..['status'] = 'unknown'
        ..['startDate'] = null
        ..['endDate'] = null
        ..['hasResults'] = classified.contains(e['round']);
    }
    return modifiedFromJson<List<GrandPrixSummaryDto>>(
      json,
      (Object? data) => (data! as List<dynamic>)
          .map(
            (Object? e) =>
                GrandPrixSummaryDto.fromJson(e! as Map<String, dynamic>),
          )
          .toList(growable: false),
      etag: release.etag('calendar'),
    );
  };
}

/// Scripts [release] with the Jolpica-shaped calendar.
void serveBatch(
  ScriptedGridViewApi api,
  Release release, {
  Map<String, Served> overrides = const <String, Served>{},
}) {
  serve(api, release, overrides: overrides);
  serveJolpicaCalendar(api, release);
}

/// Serves the fixture race classification for each round in [served], as
/// that round's document of the given release (conditional, like
/// [serveJolpicaCalendar]). Any other round answers 404.
void serveResultsByRound(ScriptedGridViewApi api, Map<int, Release> served) {
  final Map<int, String> grandPrixIds = <int, String>{
    for (final Object? e in loadFixture('calendar/2026.json')['data'] as List)
      (e! as Map<String, dynamic>)['round'] as int:
          (e as Map<String, dynamic>)['id'] as String,
  };
  api.resultsByRound = (int r, String? etag) {
    final Release? release = served[r];
    if (release == null) return api.notFound<RaceResultDto>();
    final String tag = release.etag('results-$r');
    if (etag == tag) return RemoteNotModified<RaceResultDto>();
    final Map<String, dynamic> json = loadFixture('results/race-timing.json');
    (json['meta'] as Map<String, dynamic>)
      ..['generatedAt'] = release.generatedAt
      ..['staleAfter'] = release.coreExpiry;
    (json['data'] as Map<String, dynamic>)
      ..['id'] = '${grandPrixIds[r]}-race-results'
      ..['round'] = r
      ..['grandPrixId'] = grandPrixIds[r];
    return modifiedFromJson<RaceResultDto>(
      json,
      (Object? d) => RaceResultDto.fromJson(d! as Map<String, dynamic>),
      etag: tag,
    );
  };
}

void main() {
  late GridViewDatabase db;
  final List<SyncHarness> launches = <SyncHarness>[];

  setUp(() => db = GridViewDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() async {
    for (final SyncHarness h in launches) {
      await h.dispose();
    }
    launches.clear();
    await db.close();
  });

  SyncHarness launch(ScriptedGridViewApi api, DateTime now) {
    final SyncHarness h = SyncHarness(db, api, now: now);
    launches.add(h);
    return h;
  }

  Future<ResourceSyncState?> record(String key) => db.syncMetadataDao.read(key);

  /// Home exactly as `homeStateProvider` derives it in a remote build, from
  /// the stored dashboard and each module's own stored record.
  Future<HomeReady> homeAt(SyncHarness h, DateTime now) async {
    final HomeDashboardView? dashboard = await h.repositories.home
        .watchHomeDashboard()
        .first;
    final int? resultRound = dashboard?.latestRaceResult == null
        ? null
        : (dashboard!.latestRaceResultEvent ?? dashboard.latestCompleted)
              ?.round;
    return computeHomeState(
          HomeStateInputs(
            season: 2026,
            seasonReady: true,
            dashboard: dashboard,
            dashboardReady: true,
            homeMetadata: await record(ResourceKey.home(2026)),
            calendarMetadata: await record(ResourceKey.calendar(2026)),
            driverStandingsMetadata: await record(
              ResourceKey.driverStandings(2026),
            ),
            constructorStandingsMetadata: await record(
              ResourceKey.constructorStandings(2026),
            ),
            resultMetadata: resultRound == null
                ? null
                : await record(ResourceKey.grandPrixResults(2026, resultRound)),
            bootstrapMetadata: await record(ResourceKey.bootstrap()),
            metadataReady: true,
            refreshing: false,
            lastFailure: null,
            driverStandingsFailed: false,
            constructorStandingsFailed: false,
            syncSettled: true,
            now: now,
            bootstrapFreshness: true,
          ),
        )
        as HomeReady;
  }

  /// The phone's state before the publication: bootstrap, then every core
  /// resource and the manifest at `…1c`. With [openGrandPrix] the user also
  /// opened the latest Grand Prix once, caching its classification at `…1c`.
  Future<void> settleOnC1({bool seedClassification = true}) async {
    final ScriptedGridViewApi first = ScriptedGridViewApi()
      ..bootstrap = (_) => bootstrapModified(bootstrapEnvelope());
    await launch(first, DateTime.utc(2026, 10, 14, 16, 20)).coordinator.start();

    final ScriptedGridViewApi second = ScriptedGridViewApi();
    serveBatch(second, c1);
    if (!seedClassification) {
      second.results = (_) => const RemoteFailure<RaceResultDto>(
        ApiFailure(kind: ApiFailureKind.networkUnavailable),
      );
    }
    final SyncHarness h = launch(second, DateTime.utc(2026, 10, 14, 16, 21));
    await h.coordinator.start();
    expect(callsOf(second)['results'], 1);
    if (seedClassification) {
      expect(
        (await record(resultKey))?.generatedAt,
        DateTime.parse(c1.generatedAt),
      );
    }
  }

  ResourceSyncOutcome? outcomeOf(SyncHarness h, String key) {
    final AppSyncState state = h.coordinator.state;
    if (state is! AppSyncCompleted) return null;
    return state.outcomes.lastWhere(
      (ResourceSyncOutcome o) => o.resourceKey == key,
      orElse: () => ResourceSyncOutcome.skipped('none'),
    );
  }

  const RemoteFailure<RaceResultDto> offline = RemoteFailure<RaceResultDto>(
    ApiFailure(kind: ApiFailureKind.networkUnavailable),
  );

  test(
    'bootstrap hydrates one programme and the latest published race',
    () async {
      final programme = modifiedFromFixture<GrandPrixDto>(
        'grand-prix/sprint-weekend.json',
        (data) => GrandPrixDto.fromJson(data! as Map<String, dynamic>),
        etag: 'W/"programme"',
        staleAfter: '2026-07-18T12:15:00Z',
      );
      final api = ScriptedGridViewApi();
      api.bootstrap = (_) => bootstrapModified(bootstrapEnvelope());
      api.grandPrix = (etag) => etag == programme.etag
          ? const RemoteNotModified<GrandPrixDto>()
          : programme;
      serveResultsByRound(api, {12: c1});
      final now = DateTime.utc(2026, 7, 18, 12);
      final h = launch(api, now);
      await h.coordinator.start();

      expect(api.resultRounds, [12]);
      expect(api.callsFor('grandPrix'), 1);
      final view = (await h.repositories.home.watchHomeDashboard().first)!;
      expect(view.focus?.round, 13);
      expect(view.focus?.sessions, hasLength(5));
      expect((await homeAt(h, now)).latestResult?.classification?.round, 12);

      await h.coordinator.refreshNow();
      expect(api.callsFor('grandPrix'), 1, reason: 'programme is still fresh');
      expect(api.resultRounds, [
        12,
      ], reason: 'manual refresh does not force results');

      final resumed = launch(api, DateTime.utc(2026, 7, 18, 12, 16));
      await resumed.coordinator.refreshNow();
      expect(api.callsFor('grandPrix'), 2);
      expect(api.lastEtag['grandPrix'], programme.etag);
      expect(
        (await resumed.repositories.home.watchHomeDashboard().first)
            ?.focus
            ?.sessions,
        hasLength(5),
      );
    },
  );

  test(
    'the run that adopts a newer publication refreshes the cached latest '
    'result, and Home clears its notice without opening the Grand Prix',
    () async {
      await settleOnC1();
      final ScriptedGridViewApi api = ScriptedGridViewApi();
      serveBatch(api, d1);
      final SyncHarness h = launch(api, resumedAt);
      expect((await homeAt(h, resumedAt)).hasStaleSection, isTrue);

      await h.coordinator.start();

      expect(callsOf(api), <String, int>{
        for (final String e in coreEndpoints) e: 1,
        'contentManifest': 1,
        'results': 1,
      });
      expect(
        (await record(ResourceKey.home(2026)))?.generatedAt,
        DateTime.parse(d1.generatedAt),
      );
      final ResourceSyncState result = (await record(resultKey))!;
      expect(result.etag, d1.etag('results'));
      expect(result.generatedAt, DateTime.parse(d1.generatedAt));
      expect(result.staleAfter, DateTime.parse(d1.coreExpiry));
      expect(result.lastFailureCategory, isNull);
      // Identical content: the metadata-only republication rule, no domain write.
      expect(result.sourceUpdatedAt, DateTime.parse('2026-07-18T11:55:00Z'));
      expect(outcomeOf(h, resultKey)?.kind, ResourceSyncOutcomeKind.unchanged);

      final HomeReady home = await homeAt(h, resumedAt);
      expect(home.latestResult?.resultProvenance?.isStale, isFalse);
      expect(home.hasStaleSection, isFalse);
      expect(home.latestResult?.winner, isNotNull);

      // Converged: a resume requests nothing, and never the result again.
      api.calls.clear();
      await h.coordinator.onForeground();
      expect(callsOf(api), isEmpty);
    },
  );

  test('a failed result refresh keeps the cached result and the notice, and '
      'is retried once per run', () async {
    await settleOnC1();
    final ScriptedGridViewApi api = ScriptedGridViewApi();
    serveBatch(api, d1);
    api.results = (_) => offline;
    final SyncHarness h = launch(api, resumedAt);
    await h.coordinator.start();

    // The phone's reported state: the core adopted `…1d`, the result did not.
    expect(api.callsFor('results'), 1);
    expect(
      (await record(ResourceKey.home(2026)))?.staleAfter,
      DateTime.parse(d1.coreExpiry),
    );
    final ResourceSyncState result = (await record(resultKey))!;
    expect(result.generatedAt, DateTime.parse(c1.generatedAt));
    expect(result.staleAfter, DateTime.parse(c1.coreExpiry));
    expect(result.lastFailureCategory, isNotNull);
    final HomeReady home = await homeAt(h, resumedAt);
    expect(home.latestResult?.winner, isNotNull, reason: 'cache preserved');
    expect(home.homeProvenance.isStale, isFalse);
    expect(home.latestResult?.resultProvenance?.isStale, isTrue);
    expect(
      home.hasStaleSection,
      isTrue,
      reason: "Home's own expiry is never borrowed for the result",
    );

    // Each later run tries it exactly once while it fails.
    api.calls.clear();
    await h.coordinator.onForeground();
    expect(callsOf(api), <String, int>{'results': 1});

    // Once it answers, the next run converges and Home is fresh.
    api.calls.clear();
    serveBatch(api, d1);
    await h.coordinator.onForeground();
    expect(callsOf(api), <String, int>{'results': 1});
    expect((await homeAt(h, resumedAt)).hasStaleSection, isFalse);
  });

  test(
    'a cache that keeps serving the older result costs one request per run',
    () async {
      await settleOnC1();
      final ScriptedGridViewApi api = ScriptedGridViewApi();
      serveBatch(
        api,
        d1,
        overrides: <String, Served>{
          'results': (release: c1, cache: Cache.stale200),
        },
      );
      final SyncHarness h = launch(api, resumedAt);
      await h.coordinator.start();
      expect(api.callsFor('results'), 1);
      expect(
        (await record(resultKey))?.generatedAt,
        DateTime.parse(c1.generatedAt),
      );
      expect((await homeAt(h, resumedAt)).hasStaleSection, isTrue);

      api.calls.clear();
      await h.coordinator.onForeground();
      expect(callsOf(api), <String, int>{'results': 1});
    },
  );

  test(
    'a published result missing on startup loads without visiting detail',
    () async {
      await settleOnC1(seedClassification: false);
      final ScriptedGridViewApi api = ScriptedGridViewApi();
      serveBatch(api, d1);
      final SyncHarness h = launch(api, resumedAt);
      await h.coordinator.start();

      expect(callsOf(api), <String, int>{
        for (final String e in coreEndpoints) e: 1,
        'contentManifest': 1,
        'results': 1,
      });
      expect((await record(resultKey))?.lastSuccessAt, isNotNull);
      final HomeReady home = await homeAt(h, resumedAt);
      expect(home.latestResult?.winner, isNotNull);
      expect(home.hasStaleSection, isFalse);
    },
  );

  test('a result already on the current release is never requested again, '
      'not by its own expiry nor by a manual refresh', () async {
    await settleOnC1();
    final ScriptedGridViewApi api = ScriptedGridViewApi();
    serveBatch(api, d1);
    await launch(api, resumedAt).coordinator.start();
    expect(
      (await record(resultKey))?.generatedAt,
      DateTime.parse(d1.generatedAt),
    );

    // Later the same evening the manifest is due and answers 304.
    api.calls.clear();
    final SyncHarness evening = launch(api, DateTime.utc(2026, 10, 19, 20));
    await evening.coordinator.start();
    expect(callsOf(api), <String, int>{'contentManifest': 1});

    // The user's manual refresh forces the core set, not the result.
    api.calls.clear();
    await evening.coordinator.refreshNow();
    expect(api.callsFor('results'), 0);

    // Past the horizon with no newer batch: every core resource is checked,
    // and the result, now expired like Home itself, is still not requested.
    api.calls.clear();
    final DateTime afterHorizon = DateTime.utc(2026, 10, 25, 20, 1);
    await launch(api, afterHorizon).coordinator.start();
    expect(callsOf(api), <String, int>{
      for (final String e in coreEndpoints) e: 1,
      'contentManifest': 1,
    });
  });

  final String r13 = ResourceKey.grandPrixResults(2026, 13);

  test(
    'a failed newer result leaves the cached race visible until retry',
    () async {
      await settleOnC1();
      final api = ScriptedGridViewApi();
      serveBatch(api, d1);
      serveJolpicaCalendar(
        api,
        d1,
        classified: {12, 13},
        sourceUpdatedAt: d1.generatedAt,
      );
      api.resultsByRound = (_, _) => offline;
      final h = launch(api, resumedAt);
      await h.coordinator.start();
      expect(api.resultRounds, [13]);
      var home = await homeAt(h, resumedAt);
      expect(home.latestResult?.classification?.round, 12);
      expect(home.latestResult?.showingEarlierClassification, isTrue);

      serveResultsByRound(api, {13: d1});
      await h.coordinator.refreshNow();
      expect(api.resultRounds, [13, 13]);
      home = await homeAt(h, resumedAt);
      expect(home.latestResult?.classification?.round, 13);
      expect(home.latestResult?.showingEarlierClassification, isFalse);
    },
  );

  /// The P2 sequence (PR #80 review) up to the run that must converge. On
  /// `…1c` the calendar classifies R12, and the user opened both R12 and R13
  /// (whose classification the calendar did not list yet). `…1d` classifies
  /// R13, but an edge cache still holds the `…1c` calendar: the first resume
  /// adopts the manifest, keeps the calendar behind, and refreshes R12, which
  /// Home still shows. Returns that harness with the `…1d` calendar now served,
  /// so the next resume's calendar refresh moves Home to R13.
  Future<({SyncHarness h, ScriptedGridViewApi api})>
  settleWithCalendarBehind() async {
    final ScriptedGridViewApi first = ScriptedGridViewApi()
      ..bootstrap = (_) => bootstrapModified(bootstrapEnvelope());
    await launch(first, DateTime.utc(2026, 10, 14, 16, 20)).coordinator.start();
    final ScriptedGridViewApi old = ScriptedGridViewApi();
    serveBatch(old, c1);
    serveResultsByRound(old, <int, Release>{12: c1, 13: c1});
    final SyncHarness h1 = launch(old, DateTime.utc(2026, 10, 14, 16, 21));
    await h1.coordinator.start();
    await h1.repositories.results.refreshResults(season: 2026, round: 12);
    await h1.repositories.results.refreshResults(season: 2026, round: 13);

    final ScriptedGridViewApi api = ScriptedGridViewApi();
    serveBatch(api, d1);
    serveJolpicaCalendar(api, c1);
    serveResultsByRound(api, <int, Release>{12: d1, 13: d1});
    final SyncHarness h = launch(api, resumedAt);
    await h.coordinator.start();
    expect(
      (await record(ResourceKey.calendar(2026)))?.generatedAt,
      DateTime.parse(c1.generatedAt),
    );
    expect(
      (await record(ResourceKey.contentManifest()))?.generatedAt,
      DateTime.parse(d1.generatedAt),
    );
    expect(api.resultRounds, <int>[12]);
    expect((await record(r13))?.generatedAt, DateTime.parse(c1.generatedAt));
    expect((await homeAt(h, resumedAt)).latestResult?.event.round, round);

    api.calls.clear();
    api.resultRounds.clear();
    serveJolpicaCalendar(
      api,
      d1,
      classified: <int>{12, 13},
      sourceUpdatedAt: d1.generatedAt,
    );
    return (h: h, api: api);
  }

  test('a Calendar refresh that moves Home to another cached result behind '
      'the stored release refreshes that result in the same run', () async {
    final (:SyncHarness h, :ScriptedGridViewApi api) =
        await settleWithCalendarBehind();

    // The manifest is current and not due; the calendar is behind. Its
    // refresh moves Home to R13, cached and behind the release, and the same
    // run refreshes it - no further launch and no Grand Prix visit.
    await h.coordinator.onForeground();
    expect(callsOf(api), <String, int>{'calendar': 1, 'results': 1});
    expect(api.resultRounds, <int>[13]);
    expect((await record(r13))?.generatedAt, DateTime.parse(d1.generatedAt));
    final HomeReady home = await homeAt(h, resumedAt);
    expect(home.latestResult?.event.round, 13);
    expect(home.hasStaleSection, isFalse);

    // Converged: nothing more on the next resume.
    api.calls.clear();
    await h.coordinator.onForeground();
    expect(callsOf(api), isEmpty);
  });

  test('when that refresh fails, the cached R13 and the notice remain, and '
      'R12 is not requested again', () async {
    final (:SyncHarness h, :ScriptedGridViewApi api) =
        await settleWithCalendarBehind();
    api.resultsByRound = (int r, String? _) => offline;

    await h.coordinator.onForeground();
    expect(callsOf(api), <String, int>{'calendar': 1, 'results': 1});
    expect(api.resultRounds, <int>[13]);
    final ResourceSyncState stored = (await record(r13))!;
    expect(stored.generatedAt, DateTime.parse(c1.generatedAt));
    expect(stored.lastFailureCategory, isNotNull);
    final HomeReady home = await homeAt(h, resumedAt);
    expect(home.latestResult?.event.round, 13);
    expect(home.latestResult?.winner, isNotNull, reason: 'cache preserved');
    expect(home.hasStaleSection, isTrue);
  });
}
