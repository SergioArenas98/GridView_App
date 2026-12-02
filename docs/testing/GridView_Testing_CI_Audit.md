# GridView testing and CI audit

Phase 1 evidence collected on 2026-12-02. Baseline source tree
[`3999eae`](https://github.com/SergioArenas98/GridView_App/commit/3999eae23b1e08b6cf898125b3a9d9307ab2e2fa).
The recommendations below are proposals for later phases. The acceptance
baseline is the existing full Linux workflow and the release procedures.

## Repository and validation environment

- The working tree was clean at the start. Local `master`, `origin/master` and
  the GitHub branch API agreed. PR [#122](https://github.com/SergioArenas98/GridView_App/pull/122)
  merged as `4cb87f0` on 2026-12-01 at 20:10:57 UTC. Its final tip `a363868`
  and the baseline differ only in `pubspec.yaml` (version and comments).
  Documentation consolidation PR [#127](https://github.com/SergioArenas98/GridView_App/pull/127)
  was open, as were draft PRs #99, #104, #106 and #107. Their work is outside this audit.
- GitHub identified the public repository as user-owned, with `master` as the
  default branch, `protected: false`, classic protection returning
  `Branch not protected`, and empty repository and effective branch rulesets.
  There were no enforced required checks or merge queue. Merge, squash and
  rebase were enabled. This is a material gap in enforcing the TRD's existing
  pre-merge quality gates. GitHub's merge queue availability excludes
  user-owned repositories. [GitHub merge queue requirements](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/configuring-pull-request-merges/managing-a-merge-queue).
- The baseline CI run used `ubuntu-26.04` via `ubuntu-latest`, Flutter
  **3.44.0** (framework `559ffa3`), Dart **3.12.0**, Dart
  `test` **1.31.0**, `test_core` **0.6.17**, Drift **2.34.0**,
  Temurin **17**, Gradle **8.11.1**, AGP **8.9.1** and Kotlin **2.0.21**.
  Edge used Node **22.23.5** under the workflow's Node 22 major selection, npm
  **10.9.9** (installed and asserted), Vitest **4.1.10**, Miniflare
  **4.20260714.0** and TypeScript **6.0.3**. The Windows profiling machine
  had the same Flutter and Dart versions, Windows build 26300, an Intel
  i7-12700H, 20 logical processors and about 32 GiB of RAM. The Edge coverage
  run selected installed Node **22.23.2** and npm **10.9.9** explicitly
  because the desktop default was Node 24.9.0 and npm 11.6.1.
  [Baseline workflow](https://github.com/SergioArenas98/GridView_App/actions/runs/46752142108).
- CodeQL default setup is repository-managed. The read-only configuration
  response listed `actions`, `javascript`, `javascript-typescript` and
  `typescript` on a weekly schedule, updated at 21:49 UTC on December 1.
  The baseline commit's checks actually reported Actions, Python and
  JavaScript/TypeScript in a separate run. Keep configuration and observed jobs
  separate when assessing a future required security check.
  [Observed CodeQL run](https://github.com/SergioArenas98/GridView_App/actions/runs/46752143631).

## Inventory

Counts are registered cases and their observed outcomes, including conditional
skips. A skipped case has no executed assertions. File counts include files
whose only cases skipped. The [file inventory](baseline-2026-12-02/test-files.csv)
records the primary testing level, additional guarantees, outcomes, and
reporter timing. Mixed suites are assigned one primary level to avoid adding
the same cases twice. Regression is an overlapping concern. A regression tag
identifies an explicit scenario or source marker. It is not a census of every
bug that a test might catch.

| Corpus | 6 Nov reference | 1 Dec reference rechecked | Current baseline, passing / skipped / failed |
| --- | ---: | ---: | --- |
| Flutter cases | 2,342 | 3,424 | 3,423 / 1 / 0 |
| Flutter files | 152 | 190 | 190, of which 189 have passing cases |
| Canonical golden cases / PNGs | 76 PNGs | 85 / 85 | 85 / 85 across six suites |
| Edge cases | 5,711 | 6,748 | 6,732 / 16 / 0 |
| Edge files | 259 | 345 | 345, of which 339 have passing cases |

The three November counts of tracked files/PNGs were independently verified
from the tree at `b88f4c3`. November case counts remain historical observations.
December outcomes were reconciled from the original audit run, the current
master run and the latest comparable PR run. The ordinary Flutter total
includes the 85 tolerant golden cases. Canonical regeneration is a second
execution with a distinct byte-level guarantee.
[Original CI run](https://github.com/SergioArenas98/GridView_App/actions/runs/46732660471).

The historical observations imply about 46% more Flutter cases and 18% more
Edge cases since November 6. The corresponding tracked file growth is 25%
and 33%. Those figures describe corpus growth. They do not measure added wall
time or prove that the new cases overlap.

Presentation accounts for 1,337 passing cases in `screens` and `design_system`
alone (39.1% of passing Flutter cases). Other directories including
`app`, `settings`, `navigation`, `a11y` and `media` contain additional
presentation and cross-layer tests. The largest non-presentation directories
include `application` (308), `database` (227), `data` (193) and
`sync` (173). Counts alone say little about the cost or distinct guarantees.

| Primary level | Flutter files / pass / skip | Edge files / pass / skip |
| --- | ---: | ---: |
| Unit | 49 / 713 / 0 | 120 / 2,384 / 0 |
| Widget | 66 / 1,688 / 0 | — |
| Database | 20 / 227 / 0 | — |
| Repository | 12 / 131 / 0 | — |
| Controller | 7 / 112 / 0 | — |
| Contract | 5 / 64 / 0 | 15 / 754 / 0 |
| Golden | 6 / 85 / 0 | — |
| Integration | 16 / 255 / 0 | 171 / 2,952 / 2 |
| End-to-end | 1 / 0 / 1 | 7 / 45 / 11 |
| Accessibility | 4 / 106 / 0 | — |
| Security and privacy | — | 3 / 46 / 0 |
| Configuration and build policy | 4 / 42 / 0 | 10 / 161 / 0 |
| Infrastructure and tooling | — | 19 / 390 / 3 |

Primary labels are indicative and recorded per file in the CSV. For example,
Edge integration includes SQLite-backed Worker checks. Flutter privacy
assertions appear in integration, policy and unit files, with separate
tags in the inventory.

### Execution boundaries

| Surface | Execution | Evidence and scope |
| --- | --- | --- |
| Flutter automatic update app gate | Registered in ordinary CI, one skipped case | `test/e2e/automatic_update_app_gate_test.dart` requires `GRIDVIEW_E2E_BASE_URL`. Covers result and correction reaching the app. |
| Edge automatic update app gate / controlled-source export | Registered, one skipped each | `GRIDVIEW_E2E_APP=1` or `GRIDVIEW_CONTROLLED_SOURCE_OUT`. The two offline controlled-source integration suites run ordinarily. |
| Staging / production first-run rehearsal | Registered, four and five skipped | Require captured AU-4 / AU-7 inputs. The offline checks exercise the captures, while creating or validating real captures is separately authorized. |
| Identity export / parity accounting | Registered, two and three skipped | Require U11 inputs or a rehearsal output path. Corpus and Miniflare identity integration normally run. |
| Media source tests | CI passed | Two cases can skip if the OS denies creation of local test links. They use synthetic inputs. The 16 Linux skips came from the six explicit opt-in files above. |
| Flutter review tools | 39 tracked `tool/primer_review/*_test.dart` at baseline | Opt-in capture/probe code outside `test/`. `tool/staging_smoke.dart` also requires a configured endpoint. PR #127 proposes retiring the Primer review tools. |
| Jolpica proxy | Separate Node test runner | Three tracked suites under `services/jolpica-proxy/test`, activated by the proxy workflow. The Node 22.23.2 Windows sanity run passed all 38 cases. Edge also imports the proxy in compatibility tests. |
| Release and system validation | Controlled gate | Upgrade, device/profile, Play distribution and signing, live API and observability, TalkBack when triggered by policy, privacy, and operations evidence. See [production release plan](../release/production-release-plan.md), [automatic updates](../release/automatic-updates.md), [accessibility](../technical/GridView_Accessibility.md) and [performance](../technical/GridView_Performance.md). |

There is no tracked root `integration_test/` directory at the baseline.
Flutter integration in routine CI includes multi-layer app/widget, database
and sync tests. The TRD's device and release journeys have separate evidence
requirements. An offline test pass cannot certify a physical device, TalkBack
speech or a live deployment.

## Performance baseline

The sample is ten successful runs from November 29 to December 1 (seven PRs,
three pushes) using the same workflow and runner OS family. Four additional
runs track failures or cancellation separately. See the [per-job and per-step
timestamps](baseline-2026-12-02/ci-steps.csv). Times below are wall seconds.
Wait is workflow creation until the last CI job completed. Runner seconds are
the sum of job wall durations before billing rounding, excluding CodeQL/other
workflows. Flutter preparation includes checkout, Java and Flutter setup,
dependencies, generation, format and analysis up to the test step. Build is
the APK step. Android policy takes an additional 4–7 s. Queue is workflow
creation until the first job started, 1–3 s in this sample.

| Run | Event | Wait | Flutter job | Edge job | Golden job | Flutter prepare | Flutter tests | Vitest | APK | Runner s |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 46306450172 | PR | 815 | 813 | 594 | 74 | 140 | 342 | 495 | 316 | 1491 |
| 46308099243 | PR | 702 | 700 | 507 | 61 | 122 | 278 | 416 | 281 | 1276 |
| 46316495193 | PR | 803 | 801 | 408 | 68 | 146 | 326 | 342 | 310 | 1286 |
| 46318599469 | PR | 807 | 805 | 443 | 64 | 142 | 327 | 359 | 321 | 1319 |
| 46732660471 | PR | 634 | 631 | 492 | 62 | 146 | 220 | 400 | 245 | 1199 |
| 46734791051 | push | 816 | 814 | 447 | 68 | 141 | 336 | 359 | 320 | 1338 |
| 46750753989 | push | 700 | 696 | 398 | 64 | 119 | 275 | 323 | 281 | 1169 |
| 46751909593 | PR | 829 | 827 | 598 | 61 | 136 | 330 | 494 | 326 | 1499 |
| 46752142108 | push | 864 | 862 | 390 | 83 | 144 | 342 | 320 | 357 | 1343 |
| 46753258908 | PR | 891 | 889 | 445 | 82 | 152 | 345 | 359 | 368 | 1428 |
| **Median** | | **811** | **809** | **446** | **66** | **141.5** | **328.5** | **359** | **318** | **1328.5** |

- Flutter finished last on all ten successful runs. The median wait was
  **13:31**, with a **10:34–14:51** range and roughly **22.1 runner minutes**
  at the median. On baseline master it was **14:24** and **22.4 runner
  minutes**. The pre-test, tests and APK portions on that run were **2:24**,
  **5:42** and **5:57** respectively. The 85 canonical renders took **27–40 s**
  within a **61–83 s** job. Combining the golden controls is low priority.
- The original run supports the reported **3:40** Flutter test, **4:05** APK,
  **6:40** Vitest and **0:27** canonical regeneration. GitHub's job API
  timestamps measure **10:31**, **8:12** and **1:02** for its three jobs.
  Step durations omit runner lifecycle and post actions. Report which clock
  is used when comparing future results.
- Every sampled successful run restored Flutter SDK, pub and npm download
  caches. This is a warm-dependency, no dedicated Gradle cache cohort. The
  APK still paid for a fresh Gradle user home/build where runner preinstalls
  did not help. Cold Flutter/pub/npm timings and warm Gradle comparisons
  remain unmeasured on GitHub. Do not infer either delta from the observed
  variance. The exact baseline SHA has one CI attempt. The closeout PR and
  visual PR have distinct checked-out merge trees. Use the same candidate
  tree for controlled Phase 2 repeats.
- Edge `npm ci` took 31–51 s on warm npm caches and npm pinning took 1–4 s.
  Each runner still installs from the lockfile. Java is provisioned in the
  monolithic Flutter job before work that needs no Java. Flutter SDK/pub
  restore is repeated in the canonical job. Drift generation, Dart
  generation, four Android policy tasks, schema validation and media dry-run
  each protect distinct inputs or outputs.
- A controlled local npm pair copied the same two package files into an
  isolated prefix and ran `npm ci --cache <dedicated-directory> --no-audit
  --no-fund` twice on Node 22.23.2/npm 10.9.9. The empty-cache install took
  **31.01 s**, the reused-cache install **28.35 s**, and both installed 174
  packages. This is one Windows pair during diagnostic work, with reused OS
  filesystem state. It establishes a cache-stratum observation for npm
  only. The Linux cache comparison still needs controlled repetitions.
- Three failed visual PR runs each had 75 Flutter failures and failed
  canonical freshness. One further visual PR run had stale golden drift
  and two cancelled jobs. Across the ten successful
  runs there were no test timeouts or failed cases. The observed same-branch
  failures cleared after source/baseline changes, so they do not establish
  flakes. There is no repeated identical-SHA sample from which to estimate
  a flake rate. Per-job CPU, RSS and billed runner minutes were unavailable
  from the historical job responses. [Visual failure example](https://github.com/SergioArenas98/GridView_App/actions/runs/46477540762).

### File and case timings

The Edge reporter emits a file duration for each executed suite. This is
elapsed time inside a concurrently scheduled file and can exceed the
pipeline's remaining wall time when summed across files. The file inventory
includes three comparable runs. The same three files led each sample.

| Edge suite relative to `services/edge-api/test/` | Original s | Baseline master s | Latest sampled PR s |
| --- | ---: | ---: | ---: |
| `ingest/catalog-v2.test.ts` | 157.101 | 127.216 | 142.683 |
| `e2e/automatic-updates/controlled-source.test.ts` | 117.474 | 93.636 | 111.091 |
| `admin/identity/api.test.ts` | 64.277 | 49.937 | 57.899 |
| `ingest/catalog-v2-optional.test.ts` | 43.118 | 33.380 | 40.208 |
| `e2e/automatic-updates/gate.test.ts` | 41.969 | 32.396 | 39.229 |
| `identity/catalog/run-context.test.ts` | 38.904 | 31.163 | 35.345 |
| `sync/coordinated/identity-context.test.ts` | 32.638 | 25.929 | 29.693 |
| `season-batch/catalog-v2.test.ts` | 32.262 | 25.056 | 28.546 |
| `admin/reconciliation-verification.test.ts` | 31.569 | 24.708 | 29.303 |
| `identity/integration/optional-inventory.test.mjs` | 26.032 | 20.082 | 21.710 |
| `identity/integration/cutover.test.mjs` | 22.684 | 17.101 | 18.706 |
| `identity/catalog/u4-lifecycle.test.ts` | 22.397 | 17.632 | 20.472 |

Flutter's GitHub console records completions, but cannot distinguish file
load from its first case or recover every per-case start. The structured
Windows coverage run recorded file load, elapsed from first visible case
start to final visible case completion, and individual case durations.
Parallel compile/load gaps can overlap, especially for files discovered
early. These readings are profiling leads, with coverage overhead and a
different OS. They should never replace the Linux test-step baseline.

| Flutter file | Cases | Windows case span s | Slowest case s |
| --- | ---: | ---: | ---: |
| `screen_golden_test.dart` | 40 | 73.317 | 7.731 |
| `circuit_detail_primer_test.dart` | 77 | 67.800 | 8.461 |
| `grand_prix_detail_primer_test.dart` | 70 | 65.452 | 5.474 |
| `explore_primer_test.dart` | 77 | 49.242 | 5.907 |
| `driver_detail_primer_test.dart` | 26 | 47.289 | 9.781 |
| `team_detail_primer_test.dart` | 37 | 47.015 | 6.576 |
| `environment_badge_layout_test.dart` | 93 | 41.980 | 3.930 |
| `home_widget_test.dart` | 63 | 39.923 | 4.531 |
| `calendar_jump_action_test.dart` | 33 | 39.041 | 7.042 |
| `standings_widget_test.dart` | 45 | 33.540 | 4.684 |

The Flutter coverage run completed all 190 files in 413.143 s (3,422 passed,
one skipped, one failed). The failure was the previously documented
`primary_shell_nav.png` Windows rasterization case (2.39% differing
pixels), which passed in both
Linux controls on this tree. The two other historical Windows exceptions
passed in this run. The sample therefore supersedes the older exact
Windows-failure count for this source tree.

## Coverage baseline

The [module breakdown](baseline-2026-12-02/coverage-modules.csv) records raw
numerators, denominators, and file scope so future runs can compare like for
like. Flutter used its bundled coverage collector with branch instrumentation.
Edge uses the matching Vitest V8 provider and an explicit source scope.
Coverage and the uninstrumented Linux CI inventory have different purposes.

| Scope | Lines | Branches | Functions |
| --- | ---: | ---: | ---: |
| Flutter, instrumented `lib/` | 20,810 / 30,969 (67.20%) | 6,655 / 10,725 (62.05%) | Unavailable in this report |
| Flutter, excluding generated code | 17,694 / 19,443 (91.00%) | 5,656 / 6,624 (85.39%) | Unavailable in this report |
| Flutter, `lib/core/database` | 2,222 / 2,713 (81.90%) | 657 / 954 (68.87%) | Unavailable in this report |
| Flutter, `lib/features/calendar` | 1,357 / 1,452 (93.46%) | 350 / 392 (89.29%) | Unavailable in this report |
| Edge, `src/` and `scripts/` | 15,685 / 17,916 (87.54%) | 13,231 / 15,450 (85.63%) | 3,021 / 3,334 (90.61%) |
| Edge, `src/identity` | 2,812 / 2,935 (95.81%) | 1,851 / 2,093 (88.44%) | 551 / 569 (96.84%) |
| Edge, `src/publication` | 2,472 / 2,590 (95.44%) | 2,045 / 2,310 (88.53%) | 445 / 450 (98.89%) |
| Edge, `src/sync` | 2,190 / 2,262 (96.82%) | 2,217 / 2,372 (93.47%) | 425 / 430 (98.84%) |

Flutter reports 375 of 425 tracked Dart files under `lib/`, including 26 of
41 generated files. The denominator is executable lines and branch entries
in the LCOV report. It is not a zero-filled inventory of unreachable files.
The missing 50 files include barrel or declaration-only files and
unloaded code. The instrumented run includes a single Windows golden
difference. Its report is diagnostic, with the passing Linux job governing
the expected case outcomes.

The Edge V8 report includes all 329 tracked TS/MJS implementation and
script files in its scope, excluding declaration files. Some code runs in
subprocesses or in bundled workerd workers. The report measures sources
as attributed by Vitest's V8 collector, so a zero or partial result needs
to be checked against the execution boundary.

Both instrumented Windows Edge runs reached all 345 files and returned
6,727 passes, 16 skips and five failures each. With four workers the
case-report span was 915.5 s. Three catalog cases failed in setup near
10 s, one Worker restart case near 30 s, and the identity discovery
overflow test recorded no writes. With eight workers the span was 582.7 s.
Different catalog cases and an export case failed, and the overflow
assertion failed again. The coverage table is from the eight-worker
run with failure reporting enabled. The ordinary isolated Windows run
of the discovery file passed all 15 cases. Treat this as a reproducible
sensitivity to full instrumented load, with a specific test and harness
to investigate in Phase 3. The sampled Linux jobs were green on these
cases. Neither Windows span is comparable to the ordinary Linux timings.

| Critical behavior | Independent coverage to preserve |
| --- | --- |
| Preserve last-known-good state | Repository conditional fetch, 304 without local data, stale snapshots, retry/timeout, on-disk reopen and application lifecycle tests. |
| Atomic data updates and migrations | Drift migrations and constraints, bootstrap transaction and metadata isolation, season rollover and legacy preference/storage cleanup. |
| Contracts and unknown values | Shared fixtures, strict schema and normalized record checks, permissive Flutter DTO parsing, partial data/unknown enums/timezone transitions. |
| Identity and publication | R0/P0 reviewed corpus and stable keys, migration and projection, admission guard, active-pointer assertions, rollback recovery, reconciliation and controlled-source E2E. |
| Security and privacy | Environment admission, authorization, privacy-safe logs and reports, provider boundaries and rate limiter, Android variant policy, media rights and publication dry-run. |
| Accessible UI | Reading order and single announcements, minimum targets, focus/restoration, reduced motion and responsive text. Device and spoken evidence remains separate from automated semantics. |

Branch and line hits can remain identical when a boundary value, output or
fixture is lost. Preserve the critical assertions explicitly in future diffs.
See the [local data](../technical/GridView_Local_Data.md),
[synchronization](../technical/GridView_Synchronization.md),
[observability](../technical/GridView_Observability.md) and [ADRs](../adr/README.md)
for the invariants behind these tests.

### Reproducing the baseline

Use the baseline SHA and pins above, and retain reports as local or CI
artifacts outside Git. The historical cohort used ordinary test commands
and warm download caches. Get exact run and step metadata from
`gh api repos/SergioArenas98/GridView_App/actions/runs/<run-id>` and
`.../actions/runs/<run-id>/jobs?per_page=100`. Get the individual log with
`gh api --allow-escape-sequences .../actions/jobs/<job-id>/logs`. Job timestamps
in the CSV are UTC. The checkout SHA from the job log can differ from the
API head SHA on PRs. Count Flutter visible results by file, including the
skip marker, and Vitest file rows by total, failure and skip. Strip terminal
escape sequences before parsing Vitest. Confirm summaries independently.

For controlled Linux timing samples, use matching runner image and machine
class, the same source tree and dependency locks, fresh workspaces per
trial, and separate cache strata. Measure the wall time of each command
with its normal reporter, then collect structured and coverage data
separately. Read Flutter JSON `suite`, `testStart` and `testDone` by ID,
excluding hidden load and setup events from case counts. Read Vitest JSON
`testResults[].assertionResults`, counting passed, failed and pending/
skipped statuses separately. Use these commands for the diagnostics.

```sh
flutter pub get
mkdir -p .dart_tool/ci-audit
flutter test --no-pub --reporter json > .dart_tool/ci-audit/flutter-tests.jsonl
flutter test --no-pub --coverage --branch-coverage \
  --coverage-path=.dart_tool/ci-audit/flutter-lcov.info --reporter json \
  > .dart_tool/ci-audit/flutter-coverage.jsonl

cd services/edge-api
npm ci
npm test -- --reporter=json --outputFile=/tmp/gridview-edge-tests.json
```

For coverage, expose `@vitest/coverage-v8@4.1.10` in the isolated benchmark
checkout after `npm ci`, preserving the committed lockfile. This audit
installed it into an ignored directory and linked the provider and its
peer Vitest to the checked-out suite's dependency tree. Run the existing
test command with the original config and explicit scope.

```sh
npm test -- --maxWorkers=8 --reporter=json \
  --outputFile=/tmp/gridview-edge-coverage-tests.json --coverage --coverage.reportOnFailure \
  --coverage.include='src/**/*.{ts,mjs}' \
  --coverage.include='scripts/**/*.{ts,mjs}' --coverage.exclude='**/*.d.ts' \
  --coverage.reporter=json-summary --coverage.reporter=lcovonly \
  --coverage.reportsDirectory=/tmp/gridview-edge-coverage
```

For Flutter, sum hit/total unique LCOV `DA` and `BRDA` entries of tracked
`lib/` files and identify generated names separately. For Edge, use the
V8 JSON summary, grouping the per-file hit/total counters by the first
two components below the service root. Report node/runner version and
whether instrumentation sees subprocesses and bundled Workers as part
of each coverage comparison.

## Cross-area inputs and affected checks

Use the tracked path graph below as the initial routing policy. Read archive,
documentation and tooling paths by actual consumers. Git history, generated
outputs and workflow paths require explicit cases.

| Input | Consumers and observed cross-dependencies | Proposed Fast CI |
| --- | --- | --- |
| `lib/`, `test/`, `assets/fonts/`, `assets/branding/` | Flutter runtime, test bundle and goldens. `test/flutter_test_config.dart` loads timezones/date symbols per test executable and installs the tolerant comparator. Helpers include a real router, provider overrides, fixtures and fonts. | Flutter generation/analyze/test and canonical goldens for app-wide or visually relevant paths. At first, route all such changes to canonical goldens. |
| `pubspec.yaml`, `pubspec.lock`, `.fvmrc`, `analysis_options.yaml`, `build.yaml`, `l10n.yaml`, ARB, generated Dart, `drift_schemas/` | Committed generation outputs, localization, database migrations, test runtime, Flutter toolchain. Edge build/export tooling can also read root version/build inputs. | Flutter plus Android. Full for toolchain, version/packaging, and mixed generation/unknown changes. |
| `android/`, `config/`, Firebase and build environment metadata | Flutter `observability_isolation_test.dart` reads Gradle, native config and dependency declarations. Android parses `dart-defines`, guards environment and mapping tasks, and checks merged manifests for all nine variants. Production define tests cover release inputs. | Flutter/Android policies with a dev debug APK when Android inputs change. Full for shared config or unknown variants. |
| `docs/api/`, `redocly.yaml`, `services/edge-api/test/fixtures/api/v1/` | OpenAPI/Redocly/Ajv, Worker parsing/publishing, provider containment, Flutter DTO, mapping, fake transport and offline/widget harness. Some Flutter paths are assembled from segments in `test/support`. | Full. |
| `content/`, `assets/dev_fixtures/`, fixture generation and frozen-data scripts | Worker validation, authority/identity/attribution, maps, publication, media dry-run, Flutter attribution parity and debug artifact fixture assembly. See `test/settings/data_source_attribution_test.dart` and `test/frozen_data/`. | Full. |
| `services/edge-api/` internal source, tests, scripts, lockfile, `wrangler.toml` | Worker/API/ingestion, config schema/types, build helpers, local Miniflare, and publication/rollback. API shape changes can occur in code without touching OpenAPI. | Start with Edge gates only for explicitly owned internal paths. Route contract, response mapping, shared test helpers, fixture and uncertain script paths to Full. |
| `docs/operations/identity-seed-*/`, related structured evidence | Edge projection/integration consume seed JSON. `scripts/identity/corpus.mjs` uses `git show` at `027da5d`, `6d39d48` and `685b57e`. `test/season-batch/tracked-data.test.ts` uses `git ls-files`. | Full. Preserve full checkout for Edge corpus tests and security scan. |
| `services/jolpica-proxy/` | Separate proxy workflow and Edge compatibility suite import proxy handlers/config. Egress measurement scripts have offline tests and an operational workflow. | Proxy plus Edge, or Full for affected shared paths. |
| `.github/`, root repository metadata, operation or publication tooling | Edge reads `automation-monitor.yml`. Test, render, production monitor and diagnostics have separate triggers. Changes can affect checkout, validation, credentials, history and security. | Full and CodeQL/secret scanning per policy. Maintain operational workflow triggers. |
| Prose-only Markdown in reviewed leaves | Allowlist after checking tests, linters and scripts for reads. PR #127 also removes historical capture tools and is a mixed change. | Secret scan and applicable security checks. Unknown or mixed paths use the union or Full. |

## Recommended implementation

The best first savings are avoiding unrelated work, overlapping the Android
build with Flutter tests and generation checks, and caching Gradle safely.
Serial generation alone will rarely recover more than the observed 43–70 s
build-runner step. Splitting every check into its own job repeats SDK restores
and preparation. Both goals require attention to the critical path and the
sum of runner time.

### Phase 2 — CI infrastructure with the complete suites

1. **Parallelize with three substantial Flutter/Android lanes.** Keep
   formatting, analysis, l10n, build-runner and Drift freshness together on
   one checkout. Run ordinary Flutter tests from the same commit using
   committed generated outputs, with freshness separately required. Keep
   Android JDK setup, `flutter build apk` and four Gradle policy tasks in the
   Android lane. `flutter build` creates ignored `android/local.properties`
   for Gradle, and policy tasks reuse the Gradle state. Keep canonical
   freshness independent. Compare the extra SDK/pub restores and job setup
   against the saved developer time. In the Edge lane, place lightweight
   validation ahead of the long test step or split it only if repeated
   install and checkout costs are justified.
2. **Measure Gradle caching first.** Compare the uncached baseline with
   `gradle/actions/setup-gradle` **v6.4.1** as the first candidate, pinned
   to its reviewed release SHA. The action runs on Node 24, which the
   hosted runner already supports, and leaves the wrapper in charge when
   `gradle-version` is unset. Verify wrapper validation against the clean
   checkout, which does not track the wrapper JAR. Try the `basic` provider
   first. Its GitHub cache stores `caches` and `wrapper` under an
   OS/architecture/build-file key, with no restore-key fallback. Confirm
   Gradle's internal invalidation also handles SDK, lockfile and JDK changes.
   Leave build scans and dependency submission disabled.
   Start with dependency, wrapper and reusable Gradle state, with writes
   limited to trusted `master` events and reads from PRs. Keep Gradle home
   caching under one owner. Evaluate the local Gradle build cache separately
   after confirming task inputs and fresh outputs. Exclude signing, secrets,
   compiled release artifacts and sensitive config-cache state. Verify clean
   APK builds and all policies with miss, restored cache and changed build
   inputs. Keep standard SDK/pub/npm download caching and the npm resolver
   assertion. Avoid distributing `node_modules`, `.dart_tool` or mutable
   generation output as dependencies. [Gradle action release](https://github.com/gradle/actions/releases/tag/v6.4.1),
   [cache behavior](https://github.com/gradle/actions/blob/v6.4.1/docs/setup-gradle.md#basic-caching).
3. **Run an always-triggered classifier for Fast feedback.** Use the tested
   event's immutable checkout and proven base, with `git diff --name-status -z`
   and explicit old/new paths for renames (or disable rename detection and
   classify both deletion and addition). PRs use the base and head event
   SHAs and confirm the synthetic merge parent pair. Compare base-to-candidate
   tree when it matches. Handle the whole PR after every push, and the full
   `before..after` tree range for push. Missing refs, zero `before`, fork
   fetch failures, non-ancestor or force-push ambiguity, missing merge base,
   multiple parents outside the supported case, input parsing failures,
   unknown paths and failed classifier outputs all take Full or block.
   Mixed paths take the union. Prefer small explicit path tables and fixture
   tests over a general dependency engine. Keep Secret scan always active.
4. **Separate Fast feedback from merge eligibility.** Start by requiring
   Full on every merge-ready PR and on pushes to `master`. Limit
   selective-only use to draft iteration after the branch enforcement design
   is approved and verified. Include `ready_for_review`, `reopened`,
   `synchronize`, `opened` and base retargets (via `edited`, or a verified
   equivalent). Continue Full while a PR is ready, including subsequent
   commits. Give Fast and Full distinct check output. A stable Full
   aggregator should execute across success, failure and skipped dependencies
   and accept only explicit Full marker, tested candidate identity, and
   `success` from all expected jobs and shards. A missing, skipped, cancelled,
   timed-out or unexpected result in Full blocks. On a Fast-only draft,
   report a completed blocking Full check with the reason and rely on the
   ready-for-review event to produce fresh Full evidence. A classifier error may run
   every check, but can never convert a partial run into Full. Avoid top-level
   path filters for required workflows and duplicate check names. Review
   changes to the aggregator and workflows explicitly because the candidate
   can otherwise redefine an Actions check under the same name. Keep
   untrusted PR execution on a read-only token with no release secrets.
5. **Protect the actual integration candidate.** On this repository the
   viable native route is owner-approved classic protection or an equivalent
   ruleset, required PRs and strict up-to-date required checks on the GitHub
   Actions Full aggregator, with bypass disabled and the allowed merge method
   verified in a disposable PR. Record PR head, base, synthetic merge SHA
   and checked tree in Full. If master advances or the head changes, require
   a new candidate and new job results. Exercise GitHub's actual evaluation
   of the test-merge check and reject evidence from older heads. For merge
   commits, verify the integrated tree equals the evaluated tree with the
   same inputs. GitHub can mint a different final commit SHA (metadata),
   and squash/rebase generate different commit identities. If literal final
   commit SHA or a tracked candidate's Git history is required, the native
   PR merge flow cannot by itself attest that identity before creation.
   Resolve that policy explicitly or retain commit/tree-level claims
   within their proven limits. Without approved protection even correct
   Full jobs cannot block a merge. The initial workflow PR can retain
   unconditional Full while the aggregator and required-check migration are
   demonstrated. [Required checks and test merge commits](https://docs.github.com/en/pull-requests/how-tos/merge-and-close-pull-requests/troubleshooting-required-status-checks).
6. **Cancel obsolete CI by PR number only.** Cancel previous runs on the same
   PR on new candidates. Use per-SHA grouping or avoid concurrency grouping
   for master push runs so that pending-run replacement does not discard
   distinct commits. Keep publication, render, monitor and operational
   workflows outside the group. If merge queue becomes available in future,
   treat `merge_group` as Full on its own candidate and test its required
   context before turning it on.
7. **Measure before enabling shards.** Flutter 3.44.0 exposes
   `--total-shards=N --shard-index=I` (zero-based). Its pinned `test_core`
   slices cases within each suite, which repeats file load and may repeat
   `setUpAll` across shards. Vitest 4.1.10 supports `--shard=I/N` (one-based)
   and blob reports with `--merge-reports`. Its default sequencer hashes
   repository-relative file paths and slices the sorted file list.
   Compare 1/2/3/4 runners and internal concurrency on the same Linux image,
   SHA, lockfiles and cache stratum. Start with two Edge runners because
   Edge becomes the long pole after Android/Flutter separation. For each
   setup record per-shard duration, setup, job wait, aggregate runner time
   and runner size. In Vitest one 127–157 s suite remains an indivisible
   floor. In Flutter include explicit distribution by file as an alternative
   when repeating suite load erases savings. Choose timing-weighted file assignment
   only if repeated native runs show persistent imbalance and the benefit
   pays for maintaining it. Unions of observed files and case IDs must
   equal an unsharded run. Case intersections must be empty, and file
   intersections must also be empty for Vitest and explicit file shards. Deliberate skips
   must match and every expected report must exist for that candidate.
   Record artifacts by suite, shard, commit and attempt. A failed shard
   blocks even if others succeed. [Vitest sharding](https://vitest.dev/guide/features.html#sharding).

The Flutter native shard smoke used `test/environment`, `test/time` and
`test/application/home_controller_test.dart`. The two shards passed 24
and 23 cases. Each loaded all three files. The case identities, outcomes
and multiplicities matched the 47-case unsharded run, with no case
intersection. This proves partition mechanics for the sample.

Replaying the Vitest 4.1.10 partition against the 345 baseline paths and
their reported durations assigns **850.7 s** total concurrently measured
file time. The heaviest shard receives **576.6**, **500.0** and **435.0 s**
with 2, 3 and 4 runners respectively (68%, 59%, 51%). Empty timings for six
skipped files contribute zero. This projection compares balance only. It
does not predict elapsed execution under parallel workers or include
checkout/install and scheduling. Test cost measurements should decide
whether the nominal two-runner improvement survives the observed imbalance.

On the pinned Vitest, `list --filesOnly --shard` returned all 345 files
for every tested shard and cannot demonstrate disjoint execution. An actual
`run` of the environment, contract enums and logging files passed 31 cases.
The two native shards ran two files each and passed 24 and seven cases, with
the same file and case union. Use execution reports for the full check.

A 4–6 minute Full CI is difficult with the current
unsharded Edge median of 5:59 before setup and the Android build median
of 5:18 before setup. A faster Flutter suite alone cannot reach that
target. A docs-only Fast route may finish substantially sooner than the
2–4 minute target. Shared files and changes on ready PRs legitimately pay
for Full. Retain the release gates and defer a scheduled full regression
workflow until case history demonstrates a detection gap. Routine PRs,
master validations and CodeQL already provide recurring coverage.

### Phases 3 and 4 — test cost and equivalence

**Optimize first.** Instrument Flutter harness phases (font, fixture, provider
and router setup, each pump or animation wait, DB setup/close). `loadArchivo`
already loads once per test file. The global test config is initialized
per executable, so avoid treating its setup as a single process-wide call.
Check the 93 badge cases and slow Calendar jump/position files along with
the nominated Primer files. Prefer a deterministic pump for known state
transitions, preserving end-state checks and tests for animation itself.
Retain real navigation in tests of routing, focus/back stack and deep links.

For Edge, profile the three leading files inside their existing harnesses.
`catalog-v2.test.ts` already loads its seed in `beforeAll`, but rebuilds
storage and generates catalog/batch state across cases. `admin/identity/api`
shares a synthetic seed and recreates its harness in `beforeEach`.
`controlled-source.test.ts` protects autonomous progression and failure
containment across multiple independently advancing checkpoints. Measure
catalog generation, validation/serialization, esbuild/Miniflare startup,
SQLite/DO operations, Git reads and filesystem work separately. Cache immutable
fixtures or deterministic setup results only where the test does not assert
the generating behavior. Give each case fresh mutable state. Compare pool
and worker settings using representative slow and fast files. Keep
publication, rollback, attribution/identity, reconciliation, rate limiting,
seeding, and guard failure assertions.

**Consolidate only with an assertion map.** The nominated pairs still total
420 cases, including 118 for Grand Prix, 116 for Explore, 102 for Settings
and 84 for Standings. The following are review dispositions, with removals
pending a case-by-case comparison.

| Candidate | Proposed disposition | Preserve before changing |
| --- | --- | --- |
| Grand Prix official-name and results checks | MERGE candidates, KEEP route/semantics pending comparison | Primer adds blank/identical inputs, headings/roles, section ordering, backstack and responsive/tap behavior. Compare sprint versus race-empty variants and missing times. |
| Explore loading, absent data, retry, scroll | MERGE or MOVE candidates, KEEP route-specific behavior | Repository state, error isolation, scroll persistence across tab changes, accessible names/actions and fallback rendering cover different failure modes. |
| Settings widget/Primer | KEEP, then review verbatim overlaps | Persistence, row interactions/selection, accessibility, and layout across localized routes. Read current Settings before reasoning from retired screens. |
| Standings widget/Primer | KEEP, then review verbatim overlaps | Materialized empty versus unmaterialized loading, constructor selector and filters, rank/row presentation, and accessibility. |
| Environment badge | OPTIMIZE then REWRITE if equivalent | 84 cells plus nine independent checks. Preserve Spanish long titles, Grand Prix detail, Acknowledgements, staging/dev identity, safe area and 320 px at 200%. Compare each header implementation. |
| Text-scale matrix | REWRITE documentation and matrix assertions in Phase 4 | Its two cells `320/EN/dark` and `390/ES/light` cover individual values only, with two of four pairs per two binary factors. The complete matrix covers four high-risk families. Current file has 60 cases. A four-row binary covering array can cover all pairs per remaining family, but may increase case count. Preserve exact historical failures explicitly. |
| Short viewport, resilience, stat strip and other responsive matrices | KEEP pending interaction review | Exact regressions at short viewport plus inset, text expansion, scroll reachability, minimum targets, focus, theme and localization. |

For a true pairwise claim, enumerate both levels of every dimension pair and
assert membership in the proposed rows, accounting for invalid combinations.
Use boundary and equivalence coverage where sound, and a complete product
where high-risk interactions justify it. Keep devices and accessibility checks
at the levels in the accessibility decision. Phase 4 should log each KEEP,
MERGE, REWRITE, MOVE, OPTIMIZE, REMOVE or DEFER decision with original and
retained assertions, fixtures, conditions, timing and residual risk. Exercise
the replacement with a focused negative control where practical. The
15–25% reduction is a hypothesis.

### Golden safeguards

The 2% tolerant comparison and Linux zero-drift regeneration address separate
failure modes. Keep both. The freshness list is six hard-coded paths, despite
the comment about automatically including new suites. The byte diff observes
tracked changes but does not detect untracked new renders or orphan PNGs that
remain untouched. Its known-file corruption proves the diff path can detect a
specific tracked change. It does not prove complete coverage of the suite,
baseline or output sets. The same untracked-file issue applies to generated
code, localization and Drift freshness. Phase 2 can propose explicit
enumeration for expected generated outputs in their current gate. Any golden
consolidation needs a separate design, a completeness check on actual rendered
paths, a visual mutation below 2%, and verification of missing, extra and
misplaced baselines in both freshness and canonical authoring.
[Golden policy and history](README.md#two-complementary-golden-gates).

## Approval sequence and evidence

| Phase | Acceptance evidence |
| --- | --- |
| 1 — Audit | GitHub current-state snapshot, full inventory and outcomes, comparable CI cohort with step evidence, coverage and scope limits, dependency map, and review of the proposed phases in a documentation PR. |
| 2 — CI | PR, master and obsolete-run behavior, all original positive controls and release triggers, classification cases for shared paths, deletes, renames, multiple commits, force-pushes, merges and out-of-date bases. Exercise failed and omitted jobs, failed shard and classifier, code generation drift, invalidated head/base and altered workflow. Compare several controlled cold/warm runs on the same candidate and runner with setup, queue and runner cost. Verify branch enforcement with explicit owner authorization or record it as outstanding. |
| 3 — Test runtime | Same candidate/settings before and after each meaningful change with file/case reports, stable pass/skip/case sets, critical assertion parity, and reproducible savings. |
| 4 — Consolidation | Auditable per-case decisions, checks for retained unique assertions, targeted negative controls, critical behavior matrix, coverage and runner impact, and accessibility combinations checked against historical regressions. |
| 5 — Closure | Before/after table at matched conditions including coverage, waits, job/setup/test/build time, cache strata, runner time, reliability and remaining gaps. Keep release evidence separate and demonstrate negative controls of each CI gate. |

Every phase requires a separate PR and owner approval before the next phase.
The [implementation plan](../technical/GridView_Implementation_Plan.md#32-testing-and-ci-optimization)
tracks the sequence. Release build identity, signing, production versioning,
environment isolation and live operation stay under their existing, separate
authorization.

### Proposed maintenance policy for Phase 5

In test reviews ask what behavior and concrete failure the case protects,
whether an equivalent case already exists, which level can observe the
failure, what interaction warrants a matrix, and whether an existing harness
or fixture provides the needed isolation. Weigh execution time and ongoing
maintenance against that protection. A bug fix can extend an existing case
when the failing assertion remains clear. New features still require
appropriate coverage, including cases involving offline data, privacy,
contract and accessibility when applicable. Recheck the slowest files and
runner cost when the median moves materially or during existing release
retrospectives. Use reports to select work, with no suite-size quota.
