> **U0 approval, 2026-11-13:** PO-1 through PO-8 are accepted as architecture only.
> See [the dated U0 amendment](#u0-amendment---2026-11-13) for current authority and gates.
> Earlier text is preserved as historical context; U1-U11 and deployments remain
> pending separate authorization. No runtime behavior changed in U0.

# GridView - Environment configuration

Status: living document, updated as environments gain real configuration.

## Flutter build flavors

| Flavor | Application ID | versionName | Purpose |
|---|---|---|---|
| dev | `com.sejuma.gridview.dev` | `<base>-dev` | Local development |
| staging | `com.sejuma.gridview.staging` | `<base>-staging` | Pre-production validation |
| production | `com.sejuma.gridview` | `<base>` | Google Play releases |

The production application ID must never change. The base versionCode and
versionName come from `pubspec.yaml` and are governed by
`../release/play-store-baseline.md`.

The Dart-side environment is selected with a build-time define that should
always match the flavor:

```text
flutter run   --flavor dev        --dart-define=APP_ENV=development
flutter build apk --debug --flavor dev --dart-define=APP_ENV=development
flutter build appbundle --flavor production --dart-define=APP_ENV=production
```

Unknown or missing `APP_ENV` values fall back to `development`
(`lib/app/environment/app_environment.dart`), so a misconfigured build can
never behave as production. Non-production builds show a technical
environment badge in the UI.

### Staging backup and restore isolation

`com.sejuma.gridview.staging` never backs up, transfers or restores
application data. The staging source set (`android/app/src/staging/`) gives
every staging build type's merged manifest three layers, each excluding every
application-data domain, credential- and device-protected alike:

- `android:allowBackup="false"` - no cloud backup and no cloud restore,
  including restore-at-install;
- `android:dataExtractionRules` (Android 12 and higher) - exclude-only
  `cloud-backup` and `device-transfer` sections. This is the layer that closes
  device-to-device transfer: for an app targeting Android 12 or higher,
  `allowBackup="false"` does not;
- `android:fullBackupContent` (Android 11 and lower) - the same exclusions for
  legacy Auto Backup.

Dev and production receive none of this and keep the platform defaults they
had before. `:app:verifyStagingBackupPolicy` asserts all of it in CI, from the
nine merged manifests and the two rule files.

This is the contract-migration alternative of the historical-floor
precondition in
[ADR 0025 D12](../adr/0025-season-publication-authority-and-rollback-republication.md#d12-activation-boundary).
Four layers of evidence are recorded separately:

- **Implementation.** PR #27, merged as `35a59e8`. CI runs
  `verifyStagingBackupPolicy`.
- **Protected artifact verification (2026-09-14).** A staging debug APK built
  from `35a59e8` carries `allowBackup="false"` and both rule files. All nine
  domains are excluded in both the cloud-backup and device-transfer sections,
  with no include rule and no BackupAgent.
- **Device evidence (2026-09-14).**
  - That APK was installed once on the reference phone, the HONOR DNP-NX9
    (the Honor 400 Pro). It was never launched and restored no data. It was
    then cleared and uninstalled.
  - Backup Manager still started its restore-at-install workflow for the
    package, but the transport delivered no package.
  - The four locally retained staging APKs built before this change were
    deleted.
- **D12 evidence.** Season 2026's client baseline is recorded through
  `authorized-client-baseline-reset` in
  [ADR 0025, "What the authorized client-baseline reset supplies (2026-09-14)"](../adr/0025-season-publication-authority-and-rollback-republication.md#what-the-authorized-client-baseline-reset-supplies-2026-09-14).
  That record also corrects the invalidated 2026-09-13 decommissioning
  record.

Limits that still apply:

- a historical cloud backup dataset, if one exists, is not claimed to have been
  deleted - this change is meant to stop it being restored, not to erase it;
- the exclusion layers have not been exercised against a real backup payload;
- staging APKs built before this change must never be installed or used;
- checkpoint, seed and activation remain pending.

## Remote data source

The remote data source is chosen deliberately at build time from two defines,
`DATA_SOURCE` and `API_BASE_URL` (`lib/features/shared/application/providers.dart`,
`remoteApiProvider`):

- `DATA_SOURCE=remote` (default) — talk to the real GridView API over HTTPS;
  requires a valid `API_BASE_URL`.
- `DATA_SOURCE=fixture` — serve the bundled OpenAPI-valid fixtures under
  `assets/dev_fixtures/`. **Deliberate and non-production only.** It shows the
  "Sample data" banner (`usesMockDataProvider`).

Fixture mode is **never** inferred from a missing `API_BASE_URL`: it requires the
explicit `DATA_SOURCE=fixture` value, and a missing or malformed `DATA_SOURCE`
resolves to `remote` (`DataSourceConfig.parse`), so a misconfiguration can never
silently enable fixtures.

Selection truth table:

| Environment | `DATA_SOURCE` | `API_BASE_URL` | Source |
|---|---|---|---|
| dev / staging | `remote` (or missing/malformed) | valid | `DioGridViewApi` |
| dev / staging | `remote` (or missing/malformed) | missing | controlled configuration failure (`MisconfiguredGridViewApi`) — **not** fixtures |
| dev / staging | `fixture` | any | `FixtureGridViewApi` (Sample data banner) |
| production | `remote` (or missing/malformed) | valid | `DioGridViewApi` |
| production | `remote` (or missing/malformed) | missing | controlled configuration failure |
| production | `fixture` (attempted) | any | controlled configuration failure — production **never** constructs `FixtureGridViewApi` |

A `MisconfiguredGridViewApi` is not a mock source (`usesMockData` is `false`, so
no banner); every call returns a typed `ApiFailureKind.configuration` failure.

Common commands:

```text
# Local dev against the bundled fixtures (deliberate fixture mode).
flutter run --flavor dev --dart-define=APP_ENV=development --dart-define=DATA_SOURCE=fixture

# Dev/staging against a real HTTP endpoint (a local Worker or staging edge API).
flutter run --flavor staging --dart-define=APP_ENV=staging \
  --dart-define=DATA_SOURCE=remote \
  --dart-define=API_BASE_URL=https://gridview-api-staging.example.workers.dev

# Production always talks to the real API; a missing API_BASE_URL is a
# controlled configuration failure, never fixtures. Release builds take every
# define from the committed file, which test/release/ guards
# (docs/release/production-release-plan.md, A2). A bundle for Play is built with
# the full A2 procedure: this command alone uploads no Crashlytics mapping.
flutter build appbundle --release --flavor production \
  --dart-define-from-file=config/dart_defines/production.json

# Manual (non-CI) staging orchestration smoke: first-use bootstrap, close/reopen
# and a returning conditional-revalidation pass over public routes only.
flutter test tool/staging_smoke.dart \
  --dart-define=DATA_SOURCE=remote \
  --dart-define=API_BASE_URL=https://gridview-api-staging.example.workers.dev
```

None of this touches Android flavors, application IDs or Gradle configuration —
it is purely Dart build-time defines.

Whatever the environment, the data source only decides *where* representations
come from. *When* they are fetched is the application synchronization
coordinator's decision (`docs/technical/GridView_Synchronization.md` §11): the
shell and any cached content always render first, one run starts after the first
frame, and refreshes follow server-provided freshness rather than any
environment-specific interval.

### Frozen-data test builds (test only)

A fixture build normally bundles the committed sample fixtures and shows the
"Sample data" banner. A **test-only frozen-data build** replaces them, in a
throwaway `git archive` export outside the repository, with fixtures
converted from one reviewed Jolpica capture
(`../operations/GridView_Frozen_Test_APK_Runbook.md`). It is a staging debug
APK with `APP_ENV=staging` and `DATA_SOURCE=fixture`: the selection truth
table above is unchanged, and production still never constructs the fixture
source.

What the app shows is decided by the bundled descriptor
`assets/dev_fixtures/frozen-dataset.json`, which only the converter writes
and the repository never contains. `fixtureDataIdentityProvider` reads it,
and only when the build serves fixtures:

| Bundled data | Banner | Settings → Data source | Jolpica credit |
|---|---|---|---|
| No descriptor (the committed samples) | Sample data — not live results | Sample data | record status (`automatic` since `data-sources-v3`; `active`, the batch-only line, from `data-sources-v2`; neither claims that data is shown) |
| `origin: synthetic` | Sample data — not live results | Sample data | record status (as above) |
| `origin: provider-capture` | Frozen test data captured <date> — not live, no updates | Frozen test data captured <date> | a fixed snapshot captured <date>, no updates; licence CC BY-NC-SA 4.0 |
| A descriptor that cannot be read | Test data of unverified origin — not live results | Test data of unverified origin | record status |

"Record status" is the attribution record bundled into the APK, so it is the
record of the commit the APK was built from. Since `data-sources-v3`
(2026-11-03) the committed record credits Jolpica `automatic`, and an APK
built from it shows the automatic line (scheduled retrieval, batches still
possible, lag and corrections, no claim that data is shown). From
`data-sources-v2` (2026-10-13) it credited Jolpica `active`: its data is
eligible for publication through operator-captured, reviewed batches only.
That line says GridView does not retrieve the data automatically and never
claims that any is shown, because a sample-data build shows none. An APK built
from an earlier commit bundles `data-sources-v1` and shows the `dormant` line
instead.

**Such a build shows a fixed snapshot and receives no live updates.** It
talks to no GridView service and to no provider.

## Firebase

- The production Firebase configuration
  (`android/app/src/production/google-services.json`) is preserved unchanged and
  applies only to production builds: the Google services Gradle plugin is applied
  to every variant, but its `process<Variant>GoogleServices` task is enabled for
  the production flavor alone (`android/app/build.gradle`). The scoping is by
  variant, never by the requested task name.
- **Pending:** dedicated Firebase projects/configurations for development and
  staging do not exist yet. Until they are approved and created, dev and staging
  builds contain **no Firebase configuration** and never initialize the **Dart
  adapters**. They are not free of the SDK itself — see the packaging note below,
  which is the accurate statement. Do not create new Firebase projects without
  approval.
- **Phase 8C-1 integrated the SDKs.** `firebase_core`, `firebase_crashlytics`
  and `firebase_performance` are dependencies; exactly one file
  (`lib/core/observability/firebase/firebase_observability.dart`) imports them,
  and a test enforces that. There is still **no** `firebase_options.dart` and no
  new configuration file: the default app comes from the existing production
  `google-services.json`, which is byte-identical.
- **The native Firebase components are packaged in every flavor.** Dart
  dependencies are not flavor-scoped, so `FirebaseInitProvider` and the
  Crashlytics, Performance, Sessions, Installations, Remote Config and ABT
  registrars appear in the dev, staging and production manifests alike. Only the
  *configuration* and the two build tasks that consume it are production-only;
  the plugins themselves are applied everywhere. Do not state that no Firebase
  SDK is initialized outside production.
- **Collection starts off on a fresh installation of every flavor.** The main
  manifest declares `firebase_crashlytics_collection_enabled=false` and
  `firebase_performance_collection_enabled=false` for all flavors, and only an
  eligible production build ever turns them on at runtime. This is the boundary
  that matters, because Android instantiates `FirebaseInitProvider` before any
  Dart code runs.
- **The runtime opt-in persists, so the manifest is a default and not a
  per-launch rule.** A successful production activation writes a preference the
  SDKs read at a higher priority than the manifest, and it survives process
  death. A production installation that has activated once therefore begins
  **later** launches with native collection already on, before Dart runs. Do
  **not** write that the packaged SDKs are inert from process start in every
  flavor: it is true only until the first successful production activation.
  Dev and staging are structurally unaffected — different application IDs, no
  Firebase configuration, and the production activation never runs for them.
- **A failed activation proves only that this process's Dart adapters were
  unavailable.** It is not evidence that a previously persisted native override
  is off, and no document, status value or user-facing string may imply that.
- `isObservabilityEligible` returns true for `production` only and governs the
  **Dart adapters**. Development, staging and tests resolve to a no-op reporter
  and tracer.
- **Flavor and `APP_ENV` are bound by a build gate.** `validate<Variant>Environment`
  in `android/app/build.gradle` fails the build unless dev↔development,
  staging↔staging and production↔production, and fails when `APP_ENV` is absent.
  Contradictory artifacts can no longer be produced.
- Dev and staging still build with **no** `google-services.json`. Verified: a
  production build runs `processProductionDebugGoogleServices` and emits
  resources with `google_app_id` and `project_id = gridview-fb20f`; the task is
  disabled for dev and staging, which emit neither. The Crashlytics build-ID
  injection tasks run for every variant and prove nothing about configuration.
- Firebase initialization is never awaited before `runApp`; it degrades to inert
  on any failure. See `GridView_Observability.md` and
  [ADR 0016](../adr/0016-production-only-firebase-observability.md).
- **No Firebase Analytics implementation**, no advertising SDK, no Messaging or
  Authentication, and no Crashlytics NDK. **Remote Config and ABT *are* present
  as transitive native components of Performance Monitoring** — GridView has no
  Remote Config Dart API or product feature. A transitive
  `firebase-measurement-connector` interop stub is present and is not Analytics.
  The Android facts are asserted by the Gradle gate
  `verify<Variant>FirebaseDependencies`; the Dart lockfile test covers only
  direct Dart packages.
- Crashlytics and Performance data **have** been observed arriving in Firebase
  Console (**Phase 8C-2, complete, 2026-08-16**), from two passes on a dedicated
  emulator: a production **debug** build contributed a controlled fatal, a
  controlled non-fatal and a `gv_sync_run` sample; a **release-like** pass from a
  signed, R8-minified, non-debuggable production release APK contributed a further
  Console-confirmed controlled fatal (correct five owned keys) and a
  Console-confirmed `gv_sync_run` at ≈ 9.71 s. Keep the three evidence levels
  apart: produced locally, accepted by ingestion (HTTP 200), observed in Console —
  only the last is delivery, and `outcome=success` on that trace rests on retained
  SDK evidence rather than Console display. No mapping or symbol upload occurred,
  no AAB was built and nothing was published. See `GridView_Observability.md` §9
  and `GridView_Preferences_And_Settings.md` §6.2 and §7.

## Advertising

**Decided and closed: advertising is not retained for v1.** See
[ADR 0018](../adr/0018-advertising-not-retained-for-v1.md). The PRD (§17) says
advertising *may* remain, which makes it optional rather than mandatory, and the
decision deadline in `GridView_Implementation_Plan.md` §25 — before Phase 8
production integration — passed with no approval to integrate it.

- No `google_mobile_ads` or consent/UMP dependency exists, no ad unit ID exists,
  no ad request exists, and nothing initializes an advertising SDK at runtime.
  `android/app/build.gradle` lists `com.google.android.gms:play-services-ads`
  and `play-services-ads-identifier` in its **forbidden** dependency set, so
  `verify<Variant>FirebaseDependencies` fails the build if either is ever
  resolved into a variant.
- The production AdMob **application ID** is preserved in
  `android/app/src/production/AndroidManifest.xml` only; dev and staging
  manifests do not carry it. It is published-app identity (§2.6 of the
  Implementation Plan), and it is **inert**: an application ID is read by the
  Google Mobile Ads SDK at initialization, and that SDK is neither packaged nor
  initialized. It is unchanged by this decision.
- `GvAdContainer` remains a **development catalogue component only**. It
  reserves layout space and performs no ad initialization, it is constructed
  only by the component catalogue, and the catalogue is unreachable from every
  live production route (`ComponentCatalogueScreen.open` refuses to navigate in
  production).
- **Dev and staging require no test ad units.** The earlier instruction to use
  Google test identifiers outside production presumed an integration; with no
  integration there is nothing to point at a test unit.
- The Settings → Privacy screen reports advertising as disabled, truthfully. See
  `GridView_Preferences_And_Settings.md` §6.1.
- Reintroducing advertising later requires a new reviewed phase: a superseding
  architecture decision, consent/privacy analysis, test identifiers outside
  production, and a measured startup impact. It is not an incremental change to
  Phase 8.

## Edge API (Cloudflare Worker)

Wrangler environments are defined in `services/edge-api/wrangler.toml`:

| Environment | Worker name | State |
|---|---|---|
| development | `gridview-api-dev` | Local `wrangler dev` only |
| staging | `gridview-api-staging` | **Publicly reachable, observed 2026-08-17.** See below for exactly what that does and does not establish. Redeployed 2026-09-12 as version `00012c06-6c09-4b2f-b24c-02d6e51ec08d` (season-2026 admission closure; superseded version `985115b7-abb3-4346-8845-d8ff41c80cf6`). Redeployed twice more on 2026-09-13, for the season-2026 recovery window: reopening version `38b5169a-6e3b-4e44-aed1-89ef74c0995c`, then reclosure version `c35f99c0-9e89-4dd7-8fbe-449d295fb567`, carrying `seed:2026`. Redeployed on 2026-09-15 as version `cccdcf11-0eb0-44cf-8854-1ceb0eb30e2c`, which adds `SEASON_PUBLICATION_AUTHORITY = "sequencer"` and keeps `seed:2026`. Redeployed on 2026-09-16 as version `c297d260-c81b-4110-bdf2-7572e1206af3`, which keeps `sequencer` and moves the control to `activate:2026`; season 2026 was activated that day. Redeployed on 2026-10-07 as version `cc8d9a54-e2ed-4475-8696-d2e5ec66b275` (Stage A; operator-recorded source `3228725`), which keeps every var, the cron and both Durable Object bindings. Redeployed on 2026-10-13 as version `3b3b8273-41d4-4781-867c-8e517f132823` (from `6ce0ed6`: `PROVIDER_MODE = none`, `SEASON_BATCH_INGEST = 2026`, no schedule), on 2026-10-18 as `ddf551e9-c295-4f87-8ea7-fd6af8da11ed` (from `0cfa312`) and on 2026-10-19 as `453af4fb-e478-42a2-abd6-acdaa1d6473f` (from `d351118`), which is **current, verified read-only 2026-10-21** (staging runbook §2, "Live staging state"). See the Durable Object state below. |
| production | `gridview-api-production` | **Never deployed.** Configuration committed 2026-10-21 (release plan W1). Its KV namespace `gridview-snapshots-production` (`d76328b37da343db92d927142c072593`) was created on 2026-10-22 (W2 step 1), and `[env.production]` binds it (the W2 PR). No Worker, Durable Object namespace, secret or schedule exists for it |
| e2e | `gridview-api-e2e` | **Deployed 2026-10-21** (AU-2 step 3, version `91ff2541`, the original deployment, from `38d84ed`), and redeployed on 2026-10-22 from `eeca9bf` for the AU-3 replay (version `6b52bc02`, code only, schedule still off), with its own three Durable Object namespaces and `ADMIN_TOKEN`; season 2026 born there by genesis (AU-2 step 4). The isolated demonstration Worker of gate AU-3 (`docs/release/automatic-updates.md` §8.1). Its KV namespace `gridview-snapshots-e2e` (`f8970084eef14b6a8e24db521d015df3`) was created on 2026-10-21 (AU-2 step 1), and `[env.e2e]` binds it. AU-3 passed on it on 2026-11-03 (§8.2): no schedule |

> **Staging: public availability observed; administrative state not verified.**
>
> The earlier contradiction in this table — "Not provisioned" against Phase 5B's
> record of a responding public Worker — is resolved **in the direction of
> availability**, on the evidence date only.
>
> **Observed during the Phase 8C-3 verification (2026-08-17), read-only and
> public:**
>
> - `GET /v1/status` returned `200` and reported `environment=staging`,
>   `apiVersion=1`, `maintenance=false`.
> - The public season, calendar, standings, Explore-collection and entity-detail
>   resources were available and populated for season 2026.
> - The staging mobile application **synchronized successfully** against it over
>   ordinary public `GET` traffic, so the earlier note that "the shell does not
>   call the Worker in any shipped flavor" is superseded: a staging build with an
>   explicit `API_BASE_URL` does call it, and did.
>
> **What this does not establish.** No administrative route was called, no
> Cloudflare dashboard, API or tooling was accessed, and `ADMIN_TOKEN` was never
> handled. Deployment ownership, configuration, bindings, secrets, retention and
> future availability were **not** verified and must not be inferred from public
> HTTP behaviour. This records that the service answered on that date — nothing
> about how it is configured or who maintains it.
>
> Production remains unprovisioned, and nothing above changes that.

Production Cloudflare account resources (R2 buckets, routes, domains,
secrets, Durable Object namespaces) do not exist; provisioning happens with
approval in the owning phase. The one exception is the KV namespace
`gridview-snapshots-production` (`d76328b37da343db92d927142c072593`), created on 2026-10-22 (release plan W2 step 1).

**Production Worker configuration (release plan W1), committed 2026-10-21,
never deployed.** The owner chose submission path A, Workers Paid, on
2026-10-20 and bought it on 2026-10-21 (AU-1). `[env.production]` now commits:

- `workers_dev = true`, `preview_urls = false`: the host
  `gridview-api-production.sejuma18.workers.dev` that
  `config/dart_defines/production.json` names;
- `PROVIDER_MODE = "none"`, `PUBLIC_BASE_URL`,
  `SEASON_PUBLICATION_AUTHORITY = "sequencer"`,
  `SEASON_PUBLICATION_CUTOVER_CONTROL = "genesis:2026"` and
  `SEASON_BATCH_INGEST = "2026"`;
- both Durable Object bindings, `PROVIDER_RATE_LIMITER` and
  `SEASON_PUBLICATION_SEQUENCER`, on the shared SQLite `exports`;
- `[env.production.secrets] required = ["ADMIN_TOKEN"]`;
- `[env.production.triggers] crons = []`;
- `[env.production.observability]`: persisted Workers Logs **on**, with
  invocation logs off (ADR 0028 D8, which resolves D-L's engineering side,
  2026-10-21). The Worker writes no line for a successful public request in
  production, a failed one without its request ID, and refused internal
  paths as `/internal/*`, so nothing about app users or credentials is
  stored. PR #85 had committed `enabled = false` as the fail-safe.

W1 deliberately committed **no `GRIDVIEW_DATA` KV binding**: no production
namespace existed, and Wrangler 4.112 provisions a new namespace on deploy for
a KV binding that has no `id`, so a binding without one would create
infrastructure. Release plan W2 created `gridview-snapshots-production` on
2026-10-22, and its PR binds it with the real id
`d76328b37da343db92d927142c072593`. Without the binding the Worker fails
closed with `500 INTERNAL_ERROR` (`GRIDVIEW_DATA KV binding is required in
production`; the message is not returned): the test still shows it for
`/v1/status`, a season read and the ingest. A first `wrangler deploy` refuses
for the missing required secret unless one is supplied with
`--secrets-file`. **Do not deploy this configuration without W3's
authorization.** It stays the bootstrap configuration (`PROVIDER_MODE =
"none"`, no ledger, no schedule); the coordinated production configuration is
gate AU-7 (`docs/release/automatic-updates.md` §8.4).

Once deployed, production serves no season until genesis and the first batch:
before genesis the season resources answer `404 SEASON_NOT_FOUND` and
`/v1/seasons/current` `503 SNAPSHOT_NOT_READY`; in `genesis` they all answer
`503 SNAPSHOT_NOT_READY`; only the first reviewed batch, submitted with
`expectedActiveVersion: null`, makes the season `active` and served.
`services/edge-api/test/config/production-worker-config.test.ts` drives this
through the real Worker with the committed variables.

## Media delivery

| Environment | Media R2 bucket | Public media base URL |
|---|---|---|
| development | none | none |
| staging | `gridview-media-staging` (Standard) | `https://gridview-api-staging.sejuma18.workers.dev` |
| production | `gridview-media-production` (Standard) | `https://gridview-api-production.sejuma18.workers.dev` |

Both buckets are served through the Worker `/media/*` route. Staging carries
the three GridView-owned synthetic assets. The production 2026 catalog is
available and empty. See the [December 3 rollout record](../operations/2026-12-03-production-media-investigation.md#15-production-rollout-record).

`wrangler.toml` binds a KV namespace for staging, and declares the
`PROVIDER_RATE_LIMITER` Durable Object binding in development, staging and
production ([ADR 0021](../adr/0021-hardened-provider-boundary-and-durable-object-rate-limiter.md)).
Bindings are not inherited by named environments, so each declares it; the
SQLite `exports` entry is declared once, because SQLite-backed storage is what
Durable Objects require on the Workers Free plan. *(A staging-only `exports`
table that restated it, committed on 2026-10-07, was removed the same day
before any deployment; see "Reconciliation ledger binding: removed, Stage B
parked" below.)*

**The rate-limiter Durable Object is provisioned in staging only, and
unused.** The 2026-09-12 staging deployment (version
`985115b7-abb3-4346-8845-d8ff41c80cf6`) created its staging namespace;
production has never been deployed and has none. Provisioning is not use: no
provider adapter exists and no production module constructs the hardened
provider client, so nothing reserves through it. What keeps staging off the
network is a `PROVIDER_MODE` that selects no live provider (`mock` live;
`none` committed since 2026-10-13) - not the binding. Wherever the namespace is unbound, every provider reservation
resolves to `unavailable` - the fail-closed default, under which no outbound
provider request can be issued at all.

**`PROVIDER_MODE`, committed and live (2026-09-27; staging committed value
changed 2026-10-13).** The code admits `mock`,
`none` and `coordinated` (Implementation Plan §14.0.29). `coordinated` is
admitted only when `ENVIRONMENT` is `staging` or `production`, and is a
configuration error in development. **Live, only the demonstration Worker
selects it** (`env.e2e`, below). **Committed, staging selects it too since the
AU-4 PR (2026-11-03), not deployed:** live staging is still `none`.
Production selects it at gate AU-7, its own change:

| Environment | Committed (`wrangler.toml`) | Live |
|---|---|---|
| development | unset (`mock`) | local only |
| staging | `coordinated` since the AU-4 PR (2026-11-03, with the ledger below); `none` from 2026-10-13 (decision pack DP-6(b), with `SEASON_BATCH_INGEST` below); `mock` before | `none` since 2026-10-13 (version `3b3b8273-…`); current `453af4fb-…` (from `d351118`). `mock` in Stage A `cc8d9a54-…`, 2026-10-07 to 2026-10-13 |
| production | `none` | not provisioned |

`PROVIDER_MODE` also selects the `staleAfter` policy of every sequenced
release the Worker stamps (committed 2026-10-19 and live since that day's
deployment of `d351118`; ADR 0005, amendment of that date). The 2026-10-19
release `pm1-…1d` is the first stamped under it. `none` stamps the `calendar-horizon` policy: season
documents expire at the first sprint or race the release does not classify,
the content manifest after an hour, and a completed season's data documents
carry `9999-12-31T23:59:59.999Z`. **Since ADR 0028 D4 (2026-10-21, not
deployed), `coordinated` stamps the same policy**, because it publishes only
changed content; only `mock` keeps the generator's fixed 15 minutes. No
`wrangler.toml` value changes for it. The policy applies only when a release
is stamped: deploying it leaves the active release untouched. **Constraint,
narrowed:** a season published under this policy must not be rolled back by
a Worker on `mock`; `none` and `coordinated` re-stamp it identically.

**`CONTROLLED_PROVIDER_SOURCE` (code 2026-10-21; committed only in `[env.e2e]`,
deployed there on 2026-10-21).** `kv` makes a
coordinated **staging** Worker's Jolpica transport read time-aware controlled
documents from its own `GRIDVIEW_DATA` instead of the network: the isolated
demonstration Worker `gridview-api-e2e` of gate AU-3 (ADR 0028 D10,
`docs/release/automatic-updates.md` §8.1). Any other value, or `kv` in
production, development or a non-coordinated Worker, is a configuration
error on every request.

Admitting the value activates nothing. Even where it is selected, the
coordinated runtime needs a bound reconciliation ledger (G9). The e2e
Worker declares and binds one (deployed 2026-10-21, unscheduled since AU-3
passed on 2026-11-03); staging commits one since the AU-4 PR (2026-11-03, not
deployed); production does not. Staging's coordinated runtime reads the
network: it sets no `CONTROLLED_PROVIDER_SOURCE`. Wherever it is unbound, every
coordinated run stops as `ledger-unbound` before any transport, client or port
is constructed, with zero provider requests. See "Reconciliation ledger
binding: removed, Stage B parked" below for staging.

**`SEASON_BATCH_INGEST`, code committed (2026-10-12); staging value
committed (2026-10-13); live in staging since 2026-10-13.** It names the one season the guarded
staging ingest of a reviewed season batch accepts
(`POST /internal/admin/season/ingest`, Implementation Plan §14.0.51). The only
accepted value is a four-digit season with curated season metadata, so
`2026`; anything else is refused as `ingest-misconfigured`. **Committed
staging and production set it; live staging carries it.** Wherever
it is unset the route refuses every request as `ingest-disabled` before
reading its body:

| Environment | Committed (`wrangler.toml`) | Live |
|---|---|---|
| development | unset | local only |
| staging | `2026` since 2026-10-13 (decision pack PR-4); unset before | `2026` since 2026-10-13 (`3b3b8273-…`); current `453af4fb-…` |
| production | `2026` since 2026-10-21 (release plan W1), admitted only under `genesis:2026`; unset before | not provisioned |

The same staging change committed `PROVIDER_MODE = none` (table above) and an
explicitly empty cron list, so a Worker deployed from it builds no provider
and has no schedule. Its manual whole-season sync fails fast as
`provider-unavailable` and never builds or publishes a mock candidate. Its
only source of season data is the ingest. **Since the AU-4 PR (2026-11-03)
staging commits `coordinated`, under which the ingest refuses every batch
(`provider-mode-coordinated`); `SEASON_BATCH_INGEST` stays set, so falling
back to `none` re-admits it.**

**Staging cron, committed and live (2026-10-13; re-read 2026-10-21).**
Committed: none (`[env.staging.triggers] crons = []`). Live: none; the
2026-10-13 deployment removed Stage A's `17 3 * * *`, and the schedules API
answers `[]`. The empty list is deliberate: `wrangler deploy` replaces a
Worker's schedules only when `crons` is set, so an absent key would have kept
the old schedule.
Schedules are script settings, not part of a version, so a `wrangler
rollback` to `cc8d9a54-…` would not bring `17 3 * * *` back. That takes a
separate `wrangler triggers deploy` (staging runbook, section 3). Development
declares no trigger. Production commits an explicitly empty list since
2026-10-21 (W1), so its first deploy sets no schedule.

Setting it enables nothing by itself. The ingest also refuses outside
staging and production, in production without a `genesis:` control naming
the same season (`genesis-control-required`, ADR 0025 D12 "Amendment
(2026-10-20)"), under `PROVIDER_MODE = coordinated`, without a
reachable sequencer, and while the record bundled in the Worker
(`content/attribution/data-sources.json`) calls Jolpica anything but
`active` or `automatic`: committed `automatic`, deployed `active` (see
"Jolpica attribution" below). Enabling it on staging
is a configuration change and a deployment, each separately authorized; see
the staging runbook, section 6, "Guarded season-batch ingest".

**Jolpica attribution: committed record, deployed Worker and served release
(2026-10-13; updated 2026-11-03 for AU-4).** These are three separate facts,
and only the last one says whether Jolpica data is being served:

| Environment | Committed record (`content/attribution/data-sources.json`) | Record bundled in the deployed Worker | Served release (`GET /v1/content/manifest`, `attributionVersion`) |
|---|---|---|---|
| development | `data-sources-v3`, Jolpica `automatic` | local only | mock dataset, `1` |
| staging | `data-sources-v3`, Jolpica `automatic` | `data-sources-v2`, Jolpica `active` (since `3b3b8273-…`, built from `6ce0ed6`; current `453af4fb-…`) | `data-sources-v2` since release `pm1-…1c` (2026-10-14); active `pm1-…1d` (2026-10-19) |
| production | `data-sources-v3`, Jolpica `automatic` | `data-sources-v2`, Jolpica `active` (`62bf40e9-…`, W3, 2026-10-22) | none |

**`automatic` (owner decision 2026-11-03, `data-sources-v3`)** supersedes the
batches-only wording below for Jolpica F1: a GridView Worker may request its
data itself, on a schedule, and publish it once it passes validation and the
publication guard. Where the automatic path is off (`PROVIDER_MODE` other
than `coordinated`), data may instead arrive as an operator-run batch, so the
ingest admits `active` and `automatic` alike; under `coordinated` it refuses
every batch (`provider-mode-coordinated`). The decision is about wording
and is not a legal clearance. A Worker built from `data-sources-v3` publishes
releases credited `data-sources-v3`, and refuses a batch generated under
`data-sources-v2` as `curated-metadata-mismatch`.

`active` (O-9, DP-7; the owner accepted this meaning on 2026-10-13) means only
that Jolpica F1-derived data is eligible for publication through
operator-captured, reviewed batches. It does not mean that a Worker retrieves
Jolpica data, and it does not mean that the release being served contains
any. The served release's `attributionVersion` identifies what was actually
published: a release contains Jolpica F1-derived data only when it is
`data-sources-v2` or later. **Staging serves such a release** since
2026-10-14, from two separately authorized batches; production serves
nothing.

**Wired is not active (2026-10-06).** Since Implementation Plan §14.0.41,
the scheduled handler and `POST /internal/admin/sync/full` in `coordinated`
mode reach the full reconciliation orchestration through one entry point.
That entry point's gate needs the ledger. Since Implementation Plan §14.0.43,
`resolveReconciliationLedger(env)` reads an optional `RECONCILIATION_LEDGER`
Durable Object binding and fails closed: absent, or not a namespace, it
answers `null`. **No deployed Worker carries that binding.** The
orchestration is **wired but unbound** in every deployed Worker, and
**active nowhere**. Active needs a deployed Worker that selects
`coordinated` and resolves a bound ledger, and no environment has either.

| Environment | Orchestration | Ledger | Coordinated run outcome |
|---|---|---|---|
| development | `coordinated` is refused as a configuration error | none | never reached |
| staging | wired in code and in the live version (`453af4fb-…`) | committed since the AU-4 PR (2026-11-03); not deployed, not provisioned (below) | live: not selected (`none`); committed: selected, with the ledger bound, and no schedule (AU-4 step 1) |
| production | wired in code; never deployed | none | not selected (`none`); if selected, refused as `ledger-unbound` |

The rate-limiter note above is otherwise unchanged. Once a coordinated run
can pass that gate, the hardened client reserves through this namespace.
Selecting `coordinated`, adding the ledger registration and binding, and
changing the cron are each cutover-sensitive staging changes (runbook §6).

**Reconciliation ledger binding: removed, Stage B parked (2026-10-07).**

> **Superseded 2026-11-03 (AU-4).** Workers Paid was bought on 2026-10-21
> (AU-1), the demonstration Worker has bound a ledger since that day, and the
> AU-4 PR commits a staging `exports` table restating the two top-level
> classes and adding `ReconciliationLedger`, plus the binding. Not deployed:
> live staging still has two namespaces. Its first deploy creates the class,
> after which `wrangler rollback` cannot reach `453af4fb-…` or any earlier
> version (`docs/release/automatic-updates.md` §8.3). The record below is
> kept as written.

No committed environment declares the `RECONCILIATION_LEDGER` binding or
registers the `ReconciliationLedger` class, and none has ever been deployed
or provisioned. The dormant ledger implementation, its class export and the
fail-closed resolver stay in the code.

> **Superseded 2026-10-07.** The staging-only declaration committed earlier
> that day (Implementation Plan §14.0.44: a staging `exports` table
> restating the two top-level entries and adding `ReconciliationLedger`,
> plus the binding) was **removed before any deployment** (§14.0.45). The
> owner's no-cost requirement authorizes no Workers Paid plan and no other
> paid service. The ledger serves only `coordinated` mode, which the O-10
> run-budget assessment found infeasible on Workers Free, so deploying the
> binding (Stage B) is **parked**, and so is the coordinated runtime.

| State | Staging | Development | Production |
|---|---|---|---|
| Committed (`wrangler.toml` on `master` declares the class registration and binding) | **no** (declared 2026-10-07, removed the same day) | no | no |
| Deployed (a live Worker version carries the binding) | **no**: no staging version ever has | local only | never deployed |
| Provisioned (Cloudflare holds a `ReconciliationLedger` namespace) | **no** | not applicable | no |

- **Staging has the same two bindings as Stage A.** *(Dated 2026-10-07;
  staging is now `453af4fb-…`, which keeps them, and the account still
  holds exactly two Durable Object namespaces, re-read 2026-10-21.)* Stage A
  deployed version `cc8d9a54-…` on
  2026-10-07 from operator-recorded source `3228725`, with the
  `PROVIDER_RATE_LIMITER` and `SEASON_PUBLICATION_SEQUENCER` bindings and
  no ledger binding. Wrangler's resolved staging configuration on `master`
  is again identical to that source's, and development and production
  resolve exactly as before the declaration was added.
- **What the live Worker carries.** It exports the `ReconciliationLedger`
  class as code, which provisions nothing: Wrangler creates a Durable Object
  namespace only from a declared `exports` entry or a migration. On
  2026-10-07, read-only checks found no `RECONCILIATION_LEDGER` binding in
  any of the ten staging versions, and exactly two Durable Object
  namespaces on the account (rate limiter and sequencer).
- **If Stage B is ever reopened**, it needs a new owner decision on cost
  first, then a separately authorized, cutover-sensitive change (runbook
  §6). Wrangler 4.112 treats `exports` as inherited, not merged: a named
  environment's own `exports` table replaces the top-level one. A
  staging-only declaration must therefore restate `ProviderRateLimiter` and
  `SeasonPublicationSequencer` exactly, and a top-level
  `[exports.ReconciliationLedger]` entry would reach production's resolved
  configuration. Once a ledger class is created, `wrangler rollback` to any
  earlier version is blocked for good.
- **Resolver behaviour is unchanged.** With no binding declared anywhere,
  `resolveReconciliationLedger` answers `null` in every environment, and
  every coordinated path stays refused as `ledger-unbound`.

`SEASON_PUBLICATION_AUTHORITY` (ADR 0025, Phase 9B-6b) is **`sequencer` in
live staging** since 2026-09-15 (version `cccdcf11-…`, kept unchanged by
version `c297d260-…` on 2026-09-16), and in `env.staging` as committed. `env.production` commits it too, for production genesis (W1, 2026-10-21, never deployed). It is unset in development. An absent, empty or unrecognised value resolves to `legacy` and
never throws, so the composition builds the existing `SnapshotPublisher` and the
public router performs no Durable Object lookup. The exact string `sequencer`
selects the two-phase path when a sequencer port is reachable, and **fails
closed when one is not**: that combination resolves to an explicit
sequencer-unavailable authority, never back to `legacy`, so a deployment that
lost the binding after a cutover cannot resume reading or mutating legacy KV
pointers.

**The `SeasonPublicationSequencer` Durable Object is provisioned in staging
only, and since 2026-09-16 it is authoritative there for season 2026 alone.**
`wrangler.toml` declares
`[exports.SeasonPublicationSequencer]` with SQLite storage and binds
`SEASON_PUBLICATION_SEQUENCER` for `env.staging` (staging cutover
preparation slice, 2026-09-10) and, since 2026-10-21, for `env.production`
(W1, for production genesis; never deployed); the class is a named export of
the Worker entry point, which is how Wrangler resolves it. There is still
**no `[[migrations]]` block**. The 2026-09-12 staging deployment (version
`985115b7-abb3-4346-8845-d8ff41c80cf6`) created the staging namespace. Since
2026-09-15, live staging selects `sequencer`, so publications and public reads
look the sequencer up. Season 2026 was seeded that day and **activated on
2026-09-16**, so the sequencer is authoritative for it: **staging resolves
season 2026 through the sequencer and every other season through the legacy
pointers, and production has never been deployed.**

| Durable Object state | development | staging | production |
|---|---|---|---|
| `[exports]` entries (both classes) | shared, once | **committed: staging's own table** restating both and adding `ReconciliationLedger` (AU-4 PR, 2026-11-03); **live: shared** (an earlier staging-only table was committed and removed on 2026-10-07, never deployed) | shared, once |
| `PROVIDER_RATE_LIMITER` binding declared | yes (local `wrangler dev` only) | yes | yes |
| `SEASON_PUBLICATION_SEQUENCER` binding declared | none | yes | committed 2026-10-21 (W1); never deployed |
| `RECONCILIATION_LEDGER` binding declared | none | **committed** (AU-4 PR, 2026-11-03), **not deployed** | **none** |
| Namespaces provisioned on Cloudflare | none | **rate limiter and sequencer, 2026-09-12** (version `985115b7-…`); since 2026-09-15 the sequencer is looked up, and the rate limiter still is not. **No ledger namespace** | none - never deployed |
| Authority mode set | no | **live: yes** (`sequencer`, since 2026-09-15, version `cccdcf11-…`, kept by `c297d260-…`); **committed: yes** (`sequencer`) | committed `sequencer` (W1); never deployed |
| Cutover control set | no | **live: yes** (`activate:2026`, since 2026-09-16, version `c297d260-…`; before it `seed:2026`, first deployed 2026-09-12 as version `00012c06-…`, absent only during the 2026-09-13 recovery window, restored as version `c35f99c0-…`, and kept by `cccdcf11-…`); **committed: yes** (`activate:2026`) | committed `genesis:2026` (W1); never deployed |
| Season 2026 cutover state | n/a | **`active` and authoritative** since 2026-09-16 (`admissionClosed: false`) | n/a |

`SEASON_PUBLICATION_CUTOVER_CONTROL` (ADR 0025 D12) is live in staging only —
`activate:2026` since 2026-09-16, and `seed:2026` from 2026-09-12 before that —
and remains unset in development. `env.staging` commits the same
`activate:2026` (below). It accepts exactly `seed:<supported season>`,
`activate:<supported season>` or (since 2026-10-20, ADR 0025 D12 "Amendment
(2026-10-20)") `genesis:<supported season>`, which only `env.production`
commits (`genesis:2026`, W1, 2026-10-21, never deployed); an absent or empty value is disabled and
preserves today's behaviour exactly. A **malformed non-empty value is a bounded
`ConfigurationError`** — the same failure an unknown `PROVIDER_MODE` produces,
surfacing as a 500 that carries no raw value in either the response or the log
line — because an operator who mistyped the control believes a season is paused,
and resolving that to "disabled" would leave the season openly mutable
underneath them.

**Season-2026 admission closure — DONE, 2026-09-12.** The authenticated
operator explicitly selected season 2026, and
`services/edge-api/wrangler.toml` declares
`SEASON_PUBLICATION_CUTOVER_CONTROL = "seed:2026"` under `[env.staging.vars]`
only. A separately authorized `wrangler deploy --env staging` uploaded this
configuration from operator-recorded source revision
`d3de839a7b297c060e6e4ee7cf1d9974a198be93`, replacing staging version
`985115b7-abb3-4346-8845-d8ff41c80cf6` with
`00012c06-6c09-4b2f-b24c-02d6e51ec08d` at 100% traffic. Season 2026's legacy
publication and rollback admission is now closed in deployed staging.
`SEASON_PUBLICATION_AUTHORITY` remains absent everywhere, so this closure
neither seeds nor activates anything.

**Temporary season-2026 reopening configuration — prepared 2026-09-13, not
deployed.** The D12 checkpoint audit found that no retained season-2026
version records an exact `__inventory`, so the seed cannot run, and no existing
release may be given a reconstructed or backfilled one.
The reopening configuration (PR #23) removes
`SEASON_PUBLICATION_CUTOVER_CONTROL` from `[env.staging.vars]` in
`services/edge-api/wrangler.toml`. **Live staging is unchanged**: version
`00012c06-…` still carries `seed:2026`, so season 2026's admission remains
closed. Only a separately authorized, time-bounded
`wrangler deploy --env staging` would reopen it, for exactly one
inventory-bearing publication, after which a further authorized deployment
restores `seed:2026` before any client reset, checkpoint or seed. While the
reopening configuration is committed without the reclosure, routine staging
deployment is prohibited — see the staging runbook, section 6.

**Season-2026 reclosure configuration — prepared 2026-09-13, not deployed.**
Prepared after the reopening configuration and before any reopening
deployment, it restores exactly
`SEASON_PUBLICATION_CUTOVER_CONTROL = "seed:2026"` under `[env.staging.vars]`
— its only change from the reopening configuration — so the committed file
again declares what the 2026-09-12 paragraph above describes, and what live
staging carries. It is that further authorized deployment: deployed only
immediately after the one publication, never before it.

**Season-2026 recovery window — executed 2026-09-13.** This supersedes the "not
deployed" and "live staging is unchanged" statements in the two paragraphs
above, which were true when written. Under separate authorization, which also
covered rotating `ADMIN_TOKEN`:
- Version `38b5169a-6e3b-4e44-aed1-89ef74c0995c` (reopening, from `master`
  `d50ef2f8daa6e0292274e97a5effe231951cc9fd`, 18:29:21Z UTC) omitted the
  control and rotated the secret.
- Exactly one manual full synchronization published
  `20260913183106443-4f683541` with its exact `__inventory`.
- Version `c35f99c0-9e89-4dd7-8fbe-449d295fb567` (reclosure, from
  `549bb5f3f3ee3963727a816b96fa39752355e9cd`, 18:31:58Z UTC) restored
  `seed:2026`.

Live staging is closed again. `SEASON_PUBLICATION_AUTHORITY` stayed absent
and `PROVIDER_MODE` stayed `mock`, and nothing was seeded or activated.
Production is untouched. Until the reclosure configuration is merged,
`master` omits the control, so routine staging deployment of `master` stays
prohibited. Record:
[staging runbook, "Recovery window record (2026-09-13)"](../operations/GridView_Staging_Edge_Runbook.md#recovery-window-record-2026-09-13).

When it *is* set, it closes **that one season's** legacy publication and
rollback admission before `SnapshotPublisher` is reached (bounded reason
`season-paused-for-cutover`), leaves every other season working, keeps the
operator cache purge available, and leaves public reads resolving through the
legacy authority. It is an admission-closure boundary, **not** a quiescence
guarantee: it stops new mutators from starting and claims nothing about an
invocation admitted before it was deployed.

**Season-2026 seed authority — prepared 2026-09-15, not deployed.** The
operator approved the exact season-2026 cutover checkpoint on 2026-09-15. Its
derived fingerprint, which is not a checkpoint field, is
`cutover1:38f726065f8cbb7f46525c213013936b9673cdccbb0128ca45a0ecfccd7c9ac2`.
The seed refuses unless the authority mode is exactly `sequencer`, so
`services/edge-api/wrangler.toml` now selects
`SEASON_PUBLICATION_AUTHORITY = "sequencer"` under `[env.staging.vars]` only,
and keeps `seed:2026`.
- Merging it deploys nothing. Live staging keeps the authority absent until a
  separately authorized, cutover-sensitive deployment (staging runbook,
  section 6).
- Even once it is deployed, `uninitialized` and `seeded` seasons stay on
  legacy pointers until a separately authorized activation, and `seed:2026`
  keeps season 2026's mutators paused.
- No seed has run.

Record:
[ADR 0025 D12, "What the approved checkpoint and seed-authority preparation supply (2026-09-15)"](../adr/0025-season-publication-authority-and-rollback-republication.md#what-the-approved-checkpoint-and-seed-authority-preparation-supply-2026-09-15).

**Season-2026 seed — committed 2026-09-15; activation phase prepared, not
deployed.** This supersedes the "Merging it deploys nothing" and "No seed has
run" statements above, which were true when written.
- A separately authorized, cutover-sensitive deployment made the authority
  live as staging version `cccdcf11-0eb0-44cf-8854-1ceb0eb30e2c`, keeping
  `seed:2026`.
- A separately authorized seed then presented the approved checkpoint
  verbatim, once, at 2026-09-15T20:33:07.492Z UTC. It committed season 2026 as
  `seeded` on the first attempt, under the approved fingerprint.
- The season is **not active**. The sequencer is not authoritative for it, the
  legacy pointers and public responses are unchanged, and no activation
  receipt exists.
- `services/edge-api/wrangler.toml` now replaces `seed:2026` with
  `activate:2026` under `[env.staging.vars]`. That value permits the
  activation route and refuses another seed. It keeps season 2026's
  publication and rollback closed until the sequencer positively reports the
  season `active` and authoritative. A failed or `unavailable` lookup fails
  closed.
- Merging it deploys nothing. Deploying it is a cutover-sensitive step that
  needs its own authorization, and it activates nothing either.
- Activation is a separate authenticated request. It must re-present the
  approved checkpoint exactly, with `confirmActivation: true`.
- A successful activation alone resumes season 2026's publication and
  rollback, through `SequencedPublicationService`. No further configuration
  change is needed. The legacy `active:2026` and `previous:2026` pointers are
  not written and remain historical context.
- Smoke and latency verification stay separately authorized.

Record:
[ADR 0025 D12, "What the season-2026 seed supplies (2026-09-15)"](../adr/0025-season-publication-authority-and-rollback-republication.md#what-the-season-2026-seed-supplies-2026-09-15).

**Season-2026 activation phase deployed and season activated — 2026-09-16.**
This supersedes "`wrangler.toml` now replaces `seed:2026` with `activate:2026`
… not deployed", "Merging it deploys nothing", "The season is **not active**"
and "Smoke and latency verification stay separately authorized" above, each of
which was true when written.

- A separately authorized, cutover-sensitive `wrangler deploy --env staging` of
  `master` `36b0fd21c31c78a7b213f5c542f4367f8471c1e0` replaced version
  `cccdcf11-0eb0-44cf-8854-1ceb0eb30e2c` with
  `c297d260-c81b-4110-bdf2-7572e1206af3` at 100% traffic, between
  `2026-09-16T16:02:49.010Z` and `2026-09-16T16:03:09.042Z` (version created
  `16:03:01.459Z`). It moved the control from `seed:2026` to `activate:2026`,
  kept `sequencer`, and changed nothing else. **It seeded and activated
  nothing**, and no rollback was required: immediately afterwards season 2026
  was still `seeded`, non-authoritative and admission-closed.
- A separately authorized activation followed: **exactly one** authenticated
  `POST` (request `48bc9ea7-87bf-42a6-ae1e-da45e3dbf9fa`, 481-byte body, HTTP
  `200`, `no-store`) re-presented the approved checkpoint verbatim and
  committed the `seeded → active` transition. **Season 2026 is now `active`,
  `authoritative: true` and `admissionClosed: false`**, under the unchanged
  fingerprint `cutover1:38f726065f8cbb7f46525c213013936b9673cdccbb0128ca45a0ecfccd7c9ac2`
  and active version `20260913183106443-4f683541`.
- **The activation alone resumed the mutators. No third deployment was
  required.** The legacy `active:2026` and `previous:2026` pointers are present
  and unchanged but **no longer authoritative**.
- **There is no durable activation-receipt object.** `CutoverActivationReceipt`
  is the HTTP response shape; the durable proof is the authority record itself.
- Post-activation smoke, ETag, concurrency and latency verification passed
  read-only the same day (41 checks, exit code 0; twelve concurrent `200`s with
  no `429` or `5xx`; combined p95 **94.7 ms** against a 300 ms target; 163
  local fallback tests). The live state was byte-identical to its baseline, and
  the KV key set identical by name (2328 keys: 2321 snapshot, 7 non-snapshot).
- **Production is untouched and unauthorized.** It has no Worker, KV namespace,
  sequencer binding, admin token or provider configuration. No real provider
  was exercised, no live failure was injected, no legacy pointer was deleted,
  and no phone or emulator participated. The next step is a separate
  production-readiness assessment and an explicit operator decision.

Record:
[ADR 0025 D12, "What the season-2026 activation supplies (2026-09-16)"](../adr/0025-season-publication-authority-and-rollback-republication.md#what-the-season-2026-activation-supplies-2026-09-16)
and
["What the post-activation verification supplies (2026-09-16)"](../adr/0025-season-publication-authority-and-rollback-republication.md#what-the-post-activation-verification-supplies-2026-09-16).

**No media bucket exists in any environment**, so no image has ever been published and no
production CDN host appears anywhere in this repository — fabricating one would
put URLs into a manifest that nothing serves.

The public media base URL is therefore always supplied by the operator at
publication time and validated with the same HTTPS rule the app applies to a
media URL.

On the client, media URL policy is decided by `MediaUrlPolicy`, not by
environment inference:

| Policy | Accepts |
|---|---|
| `MediaUrlPolicy.strict` (staging, production) | HTTPS only, non-empty host, no embedded credentials, no control characters |
| `MediaUrlPolicy.developmentLoopback` | the above, plus `http` on `localhost` / `127.0.0.1` |

The loopback relaxation must be **injected explicitly**. No environment
selects it, and there is no configuration that makes arbitrary `http`
acceptable. Tests use a fake loader rather than relaxing the policy.

See [GridView_Media.md](GridView_Media.md).

## Flutter SDK pin

The exact Flutter SDK is pinned with FVM in `.fvmrc` and CI reads the same
value. Local usage:

```text
dart pub global activate fvm
fvm install        # installs the pinned version from .fvmrc
fvm flutter <cmd>  # run Flutter through the pinned SDK
```

`.fvm/` is ignored; only `.fvmrc` is committed.

## U0 amendment - 2026-11-13

Status: Accepted architecture; implementation and activation pending separate approval.

[ADR 0031](../adr/0031-identity-review-authority-and-catalog-cutover.md) D5-D6 defines future identity isolation and rollout. Each local/staging/E2E/production Worker uses its own catalog namespace and explicit persisted installation UUID. `ENVIRONMENT` alone cannot distinguish staging from E2E; no cross-Worker catalog binding or copied staging credentials/synthetic decisions are permitted.

No IdentityCatalog binding, export, secret, flag or migration is provisioned by U0. Future defaults remain discovery off, catalog bundled, admin off and inventory strict. Read-only/review, compare/runtime and optional-driver modes need their respective implementation and activation gates. Existing environment configuration remains unchanged.

Named reviewer, activator, recovery/export custodian and backups are unassigned. Names, individual credentials, local capacity evidence, verified exports and restore drills are gates before provisioning/staging activation or runtime cutover as specified in ADR 0031. U11 authorizes nothing by its presence in a roadmap: actual staging work needs separate approval; production always requires a separate change approval. Code rollback must retain compatible runtime state after cutover.
