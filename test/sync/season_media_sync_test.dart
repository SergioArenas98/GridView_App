import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/core/api/dto/season_media_dto.dart';
import 'package:gridview/core/api/dto/view_dto.dart';
import 'package:gridview/core/api/errors/api_failure.dart';
import 'package:gridview/core/database/gridview_database.dart';
import 'package:gridview/features/shared/application/refresh_status.dart';
import 'package:gridview/features/shared/data/remote/remote_result.dart';
import 'package:gridview/features/shared/data/sync/resource_sync.dart';
import 'package:gridview/features/shared/domain/entities/resource_key.dart';
import 'package:gridview/features/shared/domain/entities/season_media.dart';
import 'package:gridview/features/shared/domain/entities/sync_state.dart';
import 'package:gridview/features/shared/domain/refresh_result.dart';
import 'package:gridview/features/sync/application/resource_refresh_status.dart';
import 'package:gridview/features/sync/domain/app_sync_state.dart';
import 'package:gridview/features/sync/domain/sync_plan.dart';
import 'package:gridview/features/sync/domain/sync_planner.dart';
import 'package:gridview/features/sync/domain/sync_resource.dart';
import 'package:gridview/features/sync/domain/sync_resource_parser.dart';

import '../support/bootstrap_fixture.dart';
import '../support/scripted_api.dart';
import '../support/season_media_fixtures.dart';
import '../support/sync_harness.dart';

/// ADR 0032 D3 / M6: `media:<year>` through the existing repository,
/// `ResourceSync` and `AppSyncCoordinator` infrastructure.
void main() {
  late GridViewDatabase db;
  late ScriptedGridViewApi api;
  late SyncHarness h;

  final String mediaKey = ResourceKey.seasonMedia(2026);

  setUp(() {
    db = GridViewDatabase.forTesting(NativeDatabase.memory());
    api = ScriptedGridViewApi();
    h = SyncHarness(db, api);
  });
  tearDown(() async {
    await h.dispose();
    await db.close();
  });

  Future<SeasonMediaCatalog?> stored(int season) =>
      db.seasonMediaDao.readSeasonCatalog(season);

  Future<ResourceSyncState?> meta([int season = 2026]) =>
      db.syncMetadataDao.read(ResourceKey.seasonMedia(season));

  Future<RefreshResult> refresh([int season = 2026]) =>
      h.repositories.seasonMedia.refreshSeasonMedia(season);

  Future<void> until(bool Function() done) async {
    for (int i = 0; i < 200 && !done(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    expect(done(), isTrue);
  }

  ResourceSyncOutcome outcomeOf(String key) => h.coordinator.state.outcomes
      .firstWhere((ResourceSyncOutcome o) => o.resourceKey == key);

  group('first launch', () {
    test('bootstrap, then exactly one catalog request', () async {
      final List<String> order = <String>[];
      api.bootstrap = (_) {
        order.add('bootstrap');
        return bootstrapModified(bootstrapEnvelope());
      };
      api.seasonMedia = (int season, _) {
        order.add('media:$season');
        return seasonMediaModified(season: season);
      };

      await h.coordinator.start();

      expect(order, <String>['bootstrap', 'media:2026']);
      expect(api.callsFor('seasonMedia'), 1);
      expect(api.callsFor('home'), 0);
      expect(api.callsFor('calendar'), 0);
      expect(h.coordinator.state, isA<AppSyncCompleted>());
      expect(outcomeOf(mediaKey).isSuccess, isTrue);

      final SeasonMediaCatalog catalog = (await stored(2026))!;
      expect(
        catalog
            .portraitFor(
              driverId: 'test-driver-a',
              constructorId: 'test-team-red',
            )
            ?.id,
        'test-driver-a-team-red-portrait',
      );
      expect(catalog.carFor('test-team-red')?.id, 'test-team-red-car-2026');
    });

    test(
      'a failed catalog request leaves the run complete and sporting statuses '
      'free of error, and is retried on the next run only',
      () async {
        api.bootstrap = (_) => bootstrapModified(bootstrapEnvelope());
        api.seasonMedia = (_, _) => const RemoteFailure<SeasonMediaCatalogDto>(
          ApiFailure(kind: ApiFailureKind.serverUnavailable),
        );

        await h.coordinator.start();

        expect(api.callsFor('seasonMedia'), 1, reason: 'no in-run retry');
        final AppSyncState state = h.coordinator.state;
        expect(state, isA<AppSyncCompleted>());
        expect(outcomeOf(ResourceKey.bootstrap()).isSuccess, isTrue);
        expect(outcomeOf(mediaKey).isFailure, isTrue);
        for (final bool Function(SyncResource) sporting
            in <bool Function(SyncResource)>[
              (SyncResource r) => r is CalendarSyncResource,
              (SyncResource r) => r is HomeSyncResource,
              (SyncResource r) => r is DriverStandingsSyncResource,
              (SyncResource r) => r is SeasonDriversSyncResource,
            ]) {
          final RefreshStatus? status = resourceRefreshStatus(state, sporting);
          expect(status?.lastFailure, isNull);
          expect(status?.inProgress, isFalse);
        }
        expect((await meta())?.lastFailureCategory, isNotNull);
        expect(await stored(2026), isNull);

        // The next run finds it due through the ordinary core-set plan.
        api.seasonMedia = (int season, _) =>
            seasonMediaModified(season: season);
        await h.coordinator.onForeground();
        expect(api.callsFor('seasonMedia'), 2);
        expect(await stored(2026), isNotNull);
      },
    );

    test('the run settles before the catalog request completes', () async {
      final Completer<RemoteResult<SeasonMediaCatalogDto>> pending =
          Completer<RemoteResult<SeasonMediaCatalogDto>>();
      api.bootstrap = (_) => bootstrapModified(bootstrapEnvelope());
      api.seasonMedia = (_, _) => pending.future;
      final List<AppSyncState> states = <AppSyncState>[];
      h.coordinator.states.listen(states.add);

      final Future<void> run = h.coordinator.start();
      await until(() => api.callsFor('seasonMedia') == 1);
      // Bootstrap's result is already published: no screen waits on media.
      expect(h.coordinator.state, isA<AppSyncCompleted>());
      expect(
        h.coordinator.state.outcomes.map(
          (ResourceSyncOutcome o) => o.resourceKey,
        ),
        <String>[ResourceKey.bootstrap()],
      );

      pending.complete(seasonMediaModified());
      await run;
      final AppSyncState last = h.coordinator.state;
      expect(last, isA<AppSyncCompleted>());
      expect(
        last.outcomes.map((ResourceSyncOutcome o) => o.resourceKey),
        <String>[
          ResourceKey.bootstrap(),
          ResourceKey.grandPrix(2026, 13),
          ResourceKey.grandPrixResults(2026, 12),
          mediaKey,
        ],
      );
      // Nothing reported a running state after the first completion.
      final int firstDone = states.indexWhere(
        (AppSyncState s) => s is AppSyncCompleted,
      );
      expect(states.skip(firstDone).whereType<AppSyncRunning>(), isEmpty);
    });

    test(
      'cancelling during the catalog request reports a cancelled run',
      () async {
        final Completer<RemoteResult<SeasonMediaCatalogDto>> pending =
            Completer<RemoteResult<SeasonMediaCatalogDto>>();
        api.bootstrap = (_) => bootstrapModified(bootstrapEnvelope());
        api.seasonMedia = (_, _) => pending.future;

        final Future<void> run = h.coordinator.start();
        await until(() => api.callsFor('seasonMedia') == 1);
        h.coordinator.cancel();
        pending.complete(
          const RemoteFailure<SeasonMediaCatalogDto>(
            ApiFailure(kind: ApiFailureKind.cancelled),
          ),
        );
        await run;
        expect(h.coordinator.state, isA<AppSyncCancelled>());
        expect(outcomeOf(ResourceKey.bootstrap()).isSuccess, isTrue);
        expect(api.callsFor('seasonMedia'), 1);
      },
    );

    test('a failed bootstrap runs no media step', () async {
      api.bootstrap = (_) => const RemoteFailure<BootstrapDataDto>(
        ApiFailure(kind: ApiFailureKind.serverUnavailable),
      );
      await h.coordinator.start();
      expect(api.callsFor('bootstrap'), 1);
      expect(api.callsFor('seasonMedia'), 0);
    });

    test('the follow-up skips a catalog that is not due', () async {
      // A fresh catalog already stored (for instance from an earlier install
      // state): the post-bootstrap step adds no request.
      api.seasonMedia = (int season, _) => seasonMediaModified(
        season: season,
        generatedAt: '2026-07-18T11:00:00.000Z',
        sourceUpdatedAt: '2026-07-18T11:00:00.000Z',
        staleAfter: '2026-07-19T11:00:00.000Z',
      );
      await refresh();
      api.calls.clear();

      api.bootstrap = (_) => bootstrapModified(bootstrapEnvelope());
      await h.coordinator.start();
      expect(api.callsFor('bootstrap'), 1);
      expect(api.callsFor('seasonMedia'), 0);
    });
  });

  test('in an ordinary run the catalog loads after the run settles, with no '
      'running state', () async {
    api.bootstrap = (_) => bootstrapModified(bootstrapEnvelope());
    await h.coordinator.start();
    api.calls.clear();

    final Completer<RemoteResult<SeasonMediaCatalogDto>> pending =
        Completer<RemoteResult<SeasonMediaCatalogDto>>();
    api.seasonMedia = (_, _) => pending.future;
    final List<AppSyncState> states = <AppSyncState>[];
    h.coordinator.states.listen(states.add);

    final Future<void> run = h.coordinator.onForeground();
    await until(() => api.callsFor('seasonMedia') == 1);
    final AppSyncState settled = h.coordinator.state;
    expect(settled, isA<AppSyncCompleted>());
    expect(
      settled.outcomes.map((ResourceSyncOutcome o) => o.resourceKey),
      isNot(contains(mediaKey)),
    );
    expect(api.callsFor('calendar'), 1, reason: 'sporting ran first');

    pending.complete(seasonMediaModified());
    await run;
    expect(h.coordinator.state.outcomes.last.resourceKey, mediaKey);
    final int firstDone = states.indexWhere(
      (AppSyncState s) => s is AppSyncCompleted,
    );
    expect(states.skip(firstDone).whereType<AppSyncRunning>(), isEmpty);
    expect(await stored(2026), isNotNull);
  });

  group('the five catalog states and 304', () {
    test('404 (no media document) fails and preserves stored rows', () async {
      api.seasonMedia = (int season, _) => seasonMediaModified(season: season);
      await refresh();
      api.seasonMedia = (_, _) => const RemoteFailure<SeasonMediaCatalogDto>(
        ApiFailure(kind: ApiFailureKind.notFound),
      );
      final RefreshResult result = await refresh();
      expect(result, isA<RefreshFailure>());
      expect((await stored(2026))!.constructorCars, hasLength(1));
      expect((await meta())!.lastFailureCategory, 'notFound');
      expect((await meta())!.etag, isNotNull, reason: 'validator preserved');
    });

    test('no curated catalog replaces with empty and a null marker', () async {
      api.seasonMedia = (int season, _) => seasonMediaModified(season: season);
      await refresh();
      api.seasonMedia = (int season, _) => seasonMediaModified(
        fixture: kMediaNoCuratedCatalog,
        season: season,
        sourceUpdatedAt: '2026-05-02T12:00:00.000Z',
        generatedAt: '2026-05-02T12:00:00.000Z',
      );
      expect(await refresh(), isA<RefreshSuccess>());
      final SeasonMediaCatalog c = (await stored(2026))!;
      expect(c.isEmpty, isTrue);
      expect(c.catalogVersion, isNull);
      expect(await db.select(db.mediaAssets).get(), isEmpty);
    });

    test('an explicit curated empty catalog records its digest', () async {
      api.seasonMedia = (int season, _) =>
          seasonMediaModified(fixture: kMediaCuratedEmpty, season: season);
      expect(await refresh(), isA<RefreshSuccess>());
      final SeasonMediaCatalog c = (await stored(2026))!;
      expect(c.isEmpty, isTrue);
      expect(c.catalogVersion, isNotNull);
    });

    test('304 with the marker validates metadata only', () async {
      api.seasonMedia = (int season, String? etag) => etag == null
          ? seasonMediaModified(season: season, etag: 'W/"m1"')
          : RemoteNotModified<SeasonMediaCatalogDto>(etag: etag);
      await refresh();
      final RefreshResult second = await refresh();
      expect(
        (second as RefreshSuccess).application,
        RefreshApplication.notModified,
      );
      expect(api.lastEtag['seasonMedia'], 'W/"m1"');
      expect(api.callsFor('seasonMedia'), 2);
    });

    test('304 without the marker is recovered by one refetch', () async {
      api.seasonMedia = (int season, String? etag) => etag == null
          ? seasonMediaModified(season: season, etag: 'W/"m1"')
          : RemoteNotModified<SeasonMediaCatalogDto>(etag: etag);
      // A recorded success and validator, but no marker row: the ADR 0012
      // inconsistent cache (seeded as the other repositories' tests seed it).
      await db.syncMetadataDao.upsert(
        ResourceSyncState(
          resourceKey: mediaKey,
          season: 2026,
          etag: 'W/"m1"',
          lastSuccessAt: DateTime.utc(2026, 7, 18),
        ),
      );

      expect(await refresh(), isA<RefreshSuccess>());
      expect(api.callsFor('seasonMedia'), 2);
      expect(api.lastEtag['seasonMedia'], isNull, reason: 'unconditional');
      expect(await db.seasonMediaDao.hasSeasonCatalog(2026), isTrue);
    });
  });

  group('failure isolation and stale responses', () {
    setUp(() async {
      api.seasonMedia = (int season, _) => seasonMediaModified(season: season);
      await refresh();
    });

    test('a contract-invalid payload is refused before the database', () async {
      api.seasonMedia = (int season, _) => seasonMediaModified(
        season: season,
        generatedAt: '2026-05-03T12:00:00.000Z',
        sourceUpdatedAt: '2026-05-03T12:00:00.000Z',
        edit: (Map<String, dynamic> data) => data['season'] = 2025,
      );
      final RefreshResult result = await refresh();
      expect(
        (result as RefreshFailure).failure.kind,
        ApiFailureKind.invalidResponse,
      );
      expect((await stored(2026))!.constructorCars, hasLength(1));
    });

    test(
      'an equal-version descriptor conflict rejects the whole catalog',
      () async {
        api.seasonMedia = (int season, _) => seasonMediaModified(
          season: season,
          generatedAt: '2026-05-03T12:00:00.000Z',
          sourceUpdatedAt: '2026-05-03T12:00:00.000Z',
          edit: (Map<String, dynamic> data) {
            final Map<String, dynamic> car =
                (data['assets'] as List<dynamic>).first as Map<String, dynamic>;
            car['attribution'] = 'Changed without a new version';
          },
        );
        final RefreshResult result = await refresh();
        expect(result, isA<RefreshFailure>());
        expect(
          (await meta())!.lastFailureCategory,
          SyncFailureCategory.mediaVersionConflict,
        );
        expect(
          (await stored(2026))!.carFor('test-team-red')!.attribution,
          'Synthetic test asset',
        );
        expect(
          (await meta())!.sourceUpdatedAt,
          DateTime.utc(2026, 5, 1, 12),
          reason: 'nothing applied, provenance preserved',
        );
      },
    );

    test('an older response is refused as conflict_older', () async {
      api.seasonMedia = (int season, _) => seasonMediaModified(
        fixture: kMediaNoCuratedCatalog,
        season: season,
        generatedAt: '2026-04-01T12:00:00.000Z',
        sourceUpdatedAt: '2026-04-01T12:00:00.000Z',
      );
      final RefreshResult result = await refresh();
      expect(
        (result as RefreshSuccess).application,
        RefreshApplication.rejectedOlder,
      );
      expect((await stored(2026))!.constructorCars, hasLength(1));
      expect(
        (await meta())!.lastFailureCategory,
        SyncFailureCategory.conflictOlder,
      );
    });

    test('another season never touches this season', () async {
      api.seasonMedia = (int season, _) =>
          seasonMediaModified(fixture: kMediaNoCuratedCatalog, season: season);
      await refresh(2025);
      expect((await stored(2026))!.constructorCars, hasLength(1));
      expect((await stored(2025))!.isEmpty, isTrue);
      expect((await meta(2025))!.season, 2025);
    });
  });

  group('scheduling', () {
    test('the current season catalog is an automatic core resource', () {
      final List<String> keys = SyncPlanner.expectedCoreKeys(2027);
      expect(keys, contains(ResourceKey.seasonMedia(2027)));
      expect(keys, isNot(contains(ResourceKey.seasonMedia(2026))));
      final SyncPlanStage last = SyncPlanner.coreStages(2027).last;
      expect(last.stage, SyncStage.exploreAndContent);
      expect(
        last.resources.map((SyncResource r) => r.key),
        contains(ResourceKey.seasonMedia(2027)),
      );
    });

    test('a catalog behind the manifest release is due once per run', () {
      final DateTime older = DateTime.utc(2026, 7, 18, 10);
      final DateTime newer = DateTime.utc(2026, 7, 18, 12);
      final ResourceSyncState media = ResourceSyncState(
        resourceKey: mediaKey,
        season: 2026,
        generatedAt: older,
        lastSuccessAt: older,
        staleAfter: DateTime.utc(2026, 7, 19, 10),
      );
      final ResourceSyncState manifest = ResourceSyncState(
        resourceKey: ResourceKey.contentManifest(),
        season: 2026,
        generatedAt: newer,
        lastSuccessAt: newer,
        staleAfter: DateTime.utc(2026, 7, 18, 13),
      );
      final Map<String, ResourceSyncState?> metadata =
          <String, ResourceSyncState?>{
            for (final String key in SyncPlanner.expectedCoreKeys(2026))
              key: key == mediaKey
                  ? media
                  : key == ResourceKey.contentManifest()
                  ? manifest
                  : ResourceSyncState(
                      resourceKey: key,
                      season: 2026,
                      generatedAt: newer,
                      lastSuccessAt: newer,
                      staleAfter: DateTime.utc(2026, 7, 18, 13),
                    ),
          };
      SyncPlan plan(Set<String> attempted) => SyncPlanner.plan(
        SyncPlanInput(
          trigger: SyncTrigger.foreground,
          now: DateTime.utc(2026, 7, 18, 12, 30),
          currentSeason: 2026,
          hasUsableFirstScreenCache: true,
          bootstrapMaterialized: true,
          metadata: metadata,
          attemptedKeys: attempted,
        ),
      );
      expect(plan(<String>{}).resourceKeys, <String>[mediaKey]);
      expect(plan(<String>{mediaKey}).resourceKeys, isEmpty);
    });

    test('the key parses back to the resource, and junk does not', () {
      expect(
        SyncResourceParser.parse('media:2026'),
        isA<SeasonMediaSyncResource>(),
      );
      expect(
        SyncResourceParser.parse('media:abc'),
        isA<UnsupportedSyncResource>(),
      );
      expect(
        SyncResourceParser.parse('media:2026:x'),
        isA<UnsupportedSyncResource>(),
      );
    });

    test('a historical season refreshes on demand only when due', () async {
      api.seasonMedia = (int season, _) => seasonMediaModified(
        season: season,
        generatedAt: '2026-07-18T11:00:00.000Z',
        sourceUpdatedAt: '2026-07-18T11:00:00.000Z',
        staleAfter: '2026-07-19T11:00:00.000Z',
      );
      expect(
        await h.repositories.seasonMedia.refreshSeasonMediaIfDue(2025),
        isA<RefreshSuccess>(),
      );
      expect(api.mediaSeasons, <int>[2025]);
      expect(
        await h.repositories.seasonMedia.refreshSeasonMediaIfDue(2025),
        isNull,
      );
      expect(api.mediaSeasons, <int>[2025], reason: 'fresh: no request');
    });

    test('manual refresh includes the catalog even when fresh', () async {
      api.bootstrap = (_) => bootstrapModified(bootstrapEnvelope());
      api.seasonMedia = (int season, _) => seasonMediaModified(
        season: season,
        generatedAt: '2026-07-18T12:00:00Z',
        sourceUpdatedAt: '2026-07-18T11:55:00Z',
        staleAfter: '2026-07-19T12:00:00Z',
      );
      await h.coordinator.start();
      api.calls.clear();
      await h.coordinator.refreshNow();
      expect(api.callsFor('seasonMedia'), 1);
    });
  });

  test('the catalog survives an offline restart', () async {
    final Directory dir = Directory.systemTemp.createTempSync('gv_media');
    addTearDown(() => dir.deleteSync(recursive: true));
    final File file = File('${dir.path}/gridview.sqlite');

    GridViewDatabase disk = GridViewDatabase.forTesting(NativeDatabase(file));
    final ScriptedGridViewApi online = ScriptedGridViewApi()
      ..bootstrap = ((_) => bootstrapModified(bootstrapEnvelope()))
      ..seasonMedia = ((int season, _) => seasonMediaModified(season: season));
    SyncHarness run = SyncHarness(disk, online);
    await run.coordinator.start();
    await run.dispose();
    await disk.close();

    disk = GridViewDatabase.forTesting(NativeDatabase(file));
    final ScriptedGridViewApi offline = ScriptedGridViewApi()
      ..seasonMedia = (_, _) => const RemoteFailure<SeasonMediaCatalogDto>(
        ApiFailure(kind: ApiFailureKind.networkUnavailable),
      );
    run = SyncHarness(disk, offline);
    addTearDown(() async {
      await run.dispose();
      await disk.close();
    });
    await run.coordinator.onForeground();
    final SeasonMediaCatalog c = await run.repositories.seasonMedia
        .watchSeasonCatalog(2026)
        .first;
    expect(c.carFor('test-team-red')?.id, 'test-team-red-car-2026');
    expect(c.layoutFor(round: 3, circuitId: 'test-circuit-north'), isNotNull);
  });
}
