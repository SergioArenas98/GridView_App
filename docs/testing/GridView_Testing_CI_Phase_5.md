# Testing and CI Phase 5 validation

## Integration and review status

[PR #131](https://github.com/SergioArenas98/GridView_App/pull/131) integrated
Phase 4 at `6fa747b40a9abbee8fa1dfb4c282826881a63bb2`. The merge has parents
`8ddcd5588fe999691eb52184ecf743733abdbb81` and
`c2cdf0703de0c7a3ff9fbbb689656b88ca79f791`. Its tree
`7295bdf801c520bb0c80542cbd55fe7246c9b8f0` exactly matches the tested PR
candidate `903775a26b3af827bca07906b8e010ea3b97faae`. The first [master Full CI](https://github.com/SergioArenas98/GridView_App/actions/runs/46950365873/attempts/1)
passed on the integrated commit and attested the same tree.

The owner authorized a **one-time exception** for the reported GitHub service
incident. The [Advanced Security aggregate](https://github.com/SergioArenas98/GridView_App/runs/143669375084)
was still queued after both [CodeQL analyses](https://github.com/SergioArenas98/GridView_App/actions/runs/46939212777)
passed and uploaded zero results for `c2cdf07`. The PR alert query returned no
open code-scanning alerts and the pre-merge review check found no blocking
findings. GitHub rejected a retry of the managed workflow. The aggregate
eventually reported success at 19:26:10 UTC, after the 19:18:36 UTC merge.
Public GitHub Status
did not establish a cause for this check, so the incident attribution is the
owner's report. The integration commit records the exception and the underlying
successful checks. Existing security configuration, checks and push protection
were retained. [Merge record](https://github.com/SergioArenas98/GridView_App/commit/6fa747b40a9abbee8fa1dfb4c282826881a63bb2) ·
[GitHub Status](https://www.githubstatus.com/)

This report, the [governance proposal](GridView_CI_Governance_Phase_5.md), and
the [maintenance policy](README.md#testing-maintenance-policy) are ready for
independent review. Actual GitHub enforcement and Fast CI timings remain open.
Unconditional Full CI is the active policy. Closing the workstream requires
the owner's protection decision and final acceptance.

## Final benchmark

Five successful ordinary Full CI observations exercised the exact integrated
tree. The original final PR run and master push provided two observations.
One full PR rerun and two full master reruns brought the sample to five
without extra commits or workflows. The PR candidate and master commit share
a tree and lane set. Their event and cache-write policies differ, so the
table gives pooled descriptive measurements and reports both groups separately.
The two hosted image versions appear across both groups. The sample supports
a measured reference and range. It is too small for tail percentiles or a
long-term runtime estimate.

| Ordinary attempt | Registered → Full CI | Initial queue | Runner time | Critical job | Flutter tests | Vitest 1 / 2 | Edge `npm ci` 1 / 2 | Gradle restore / post | APK |
| --- | ---: | ---: | ---: | --- | ---: | ---: | ---: | ---: | ---: |
| [Final PR, 1](https://github.com/SergioArenas98/GridView_App/actions/runs/46940141187/attempts/1) | 7:01 | 3 s | 25:18 | Edge 1 | 240 s | 333 / 169 s | 43 / 49 s | 67 / 1 s | 140 s |
| [Master push, 1](https://github.com/SergioArenas98/GridView_App/actions/runs/46950365873/attempts/1) | 6:48 | 3 s | 28:48 | Flutter | 268 s | 290 / 169 s | 52 / 49 s | 80 / 0 s | 140 s |
| [Master rerun, 2](https://github.com/SergioArenas98/GridView_App/actions/runs/46950365873/attempts/2) | 5:23 | 3 s | 21:18 | Android | 242 s | 213 / 101 s | 37 / 30 s | 61 / 0 s | 132 s |
| [PR rerun, 2](https://github.com/SergioArenas98/GridView_App/actions/runs/46940141187/attempts/2) | 6:58 | 3 s | 24:03 | Flutter | 335 s | 234 / 151 s | 41 / 44 s | 68 / 0 s | 108 s¹ |
| [Master rerun, 3](https://github.com/SergioArenas98/GridView_App/actions/runs/46950365873/attempts/3) | 5:51 | 4 s | 22:00 | Flutter | 225 s | 189 / 115 s | 32 / 33 s | 61 / 0 s | 123 s |
| **Median (range), n=5** | **6:48 (5:23–7:01)** | **3 (3–4) s** | **24:03 (21:18–28:48)** | | **242 (225–335) s** | **234 (189–333) / 151 (101–169) s** | **41 (32–52) / 44 (30–49) s** | **67 (61–80) / 0 (0–1) s** | **132 (108–140) s** |

¹ Successful step, lower-bound timing from log timestamps. The jobs endpoint
lacked complete timestamps for this step.

| Matching warm cohort | n | Registered → Full CI median (range) | Runner time median (range) |
| --- | ---: | ---: | ---: |
| Master, write-enabled Gradle policy | 3 | 5:51 (5:23–6:48) | 22:00 (21:18–28:48) |
| PR, read-only Gradle policy | 2 | 6:59.5 (6:58–7:01) | 24:40.5 (24:03–25:18) |

The merge-to-registration delay for the master push was 30 seconds, and
merge-to-Full CI elapsed time was 7:18. The first PR attempt registered 4:13
after the same-head CodeQL run registered. The PR event timestamp itself was
unavailable, so this is a registration gap between two workflows. The three
reruns started 3–5 seconds before their new attempt registrations according to
the Actions API. Each exact-tree workflow attempt is listed. There were zero
failed or cancelled CI attempts in this cohort. Phase 2's cold Gradle
observation, the earlier Phase 3 cancelled install and the Phase 4 coverage
diagnostics stay outside the warm sample.

All five runs restored Flutter SDK, pub and npm download caches. The Flutter
test job's `pub get` took 1–3 s and the proxy's `npm ci` took 1 s. Gradle had
five exact hits out of five. Each cache setup took 61–80 s, including transfer.
The after-job step took 0–1 s and reported zero entries saved, including on
the three write-enabled master attempts. Actual save cost and longer-term
cache availability are unmeasured.
Both runner images were `ubuntu-26.04` (builds `20261122.9.1` and
`20261129.15.1`) with runner `2.338.2`. The recorded Java and Node versions
were Temurin `17.0.21.1` and Node `22.23.5`.

The [attempt data](phase-5-evidence/runs.csv) gives registration, candidate and
completion clocks. The [job data](phase-5-evidence/jobs.csv) gives durations,
image versions, toolchain observations, cache outcomes and test counts for
all 50 jobs. The [step data](phase-5-evidence/steps.csv) gives the measured
steps, including each dependency install, test, APK build and cache post step.

### Reproduction and clocks

Use the unchanged integrated tree and the ordinary `CI` workflow. Its input
configuration keeps `ubuntu-latest`, Flutter 3.44.0 with Dart 3.12.0, Node 22
and npm 10.9.9, Temurin 17, Gradle 8.11.1, and AGP 8.9.1. The job CSV records
the actual image build, runner version and versions visible in each job's logs.
The deployment and diagnostic coverage workflows are outside the sample.

For each run and attempt, use `gh api repos/OWNER/REPO/actions/runs/RUN/attempts/N`
and the `/jobs?per_page=100` and `/logs` endpoints beneath it. The jobs endpoint
supplies UTC job and step starts and completions. Preserve exact attempt
numbers because an Actions run is reused on retry. Use `created_at` from the
attempt endpoint as Actions registration. The run-level response retains the
original creation time across reruns. Record `run_started_at` as the separate
attempt start clock. A rerun generates no new PR or push event.
Calculate initial queue to the earliest job start, elapsed time to the Full CI
job's completion, and aggregate runner consumption as the sum of job wall
seconds before billing rounding. The critical job is the last mandatory job
to finish before aggregation. Keep actual step elapsed time separate from
parallel case timings. If the jobs endpoint omits a successful step's start or
finish after the job is complete, the first and last timestamped step log
lines give a lower bound. Extract runner, cache, test and candidate evidence
from the corresponding attempt logs. A missing event timestamp leaves
developer wait unmeasured. Confirm that both the planner and aggregator log
the same candidate SHA and tree.

## Before and after

| Metric | Phase 1 historical | Phase 2 controlled original → parallel | Phase 4 paired warm references | Phase 5, matched warm tree |
| --- | --- | --- | --- | --- |
| Registered wait to CI completion | 13:31 median (10:34–14:51, n=10) | 14:04 → 6:35 | 6:32.5 → 6:22.5 medians (n=2 each) | 6:48 median (5:23–7:01, n=5). Actual master merge-to-check wait 7:18. |
| Aggregate runner time | 22:08.5 median (about 22.1 min) | 23:49 → 27:15 | 25:00.5 → 25:01.5 medians | 24:03 median (21:18–28:48). Master-only median 22:00. |
| Flutter tests | 328.5 s median, in the 809 s median monolithic job | 333 → 352 s | 289–333 → 240–243 s | 242 s median, 225–335 s. Flutter job median 320 s. |
| Edge tests | 359 s median, unsharded, job median 446 s | 414 s → 273 s for the critical native shard | Shard 1 at 303–305 → 223–333 s | Native shard medians 234 / 151 s, job medians 294 / 246 s. |
| Android debug build | 318 s median in the original Flutter job | 338 → 293 s | 136–142 → 124–140 s | 132 s median, 108–140 s. Android job median 291 s. |
| Dedicated Gradle cache setup | No dedicated cache | Read-only miss in the final verification | Hits, 35–63 → 67–79 s | Five exact hits, setup median 67 s and range 61–80 s. |
| Corpus and infrastructure | 535 Flutter/Edge files, 10,155 passes, 17 skips, 85 goldens | Same application corpus, 15 CI infrastructure cases added | Same files, skips and goldens. 169 fewer passing cases. | Confirms 535 files, 9,986 passes, 17 skips, 85 goldens and 15 CI infrastructure cases. |
| Coverage | Diagnostic Windows scope and known failures | Ordinary CI remained uninstrumented | Comparable Linux denominators, one additional Edge branch | Reconciled all 704 source records with the same denominators and scopes. |
| Resilience and maintenance | Monolithic Flutter lane, report verification incomplete | Independent lanes, case execution preserved, complete shard file proof and canonical regeneration | Phase 3 isolated fixtures and stopped unintended provider traffic. Phase 4 reduced duplicate mounts and retained named regressions. | Fail-closed probes verified, complete traceability and ongoing maintenance policy. GitHub enforcement pending. |

The Phase 1 cohort is a historical reference from ten green runs with the
earlier three-job pipeline. Phase 2's controlled comparison isolated the
parallel CI architecture and included a read-only Gradle cache miss. Phase 4's
first two warm observations compare nearby changes rather than identical trees.
Phase 5 measures the integrated tree with the current ordinary workflow. Its
pooled median is 6:43 shorter than the Phase 1 historical median and uses
about 8.6% more aggregate runner time. It is also 25.5 seconds above the
two-run Phase 4 post-consolidation median. The fresh sample's critical job
varied among Flutter, Edge and Android. These cohorts give no long-term
runtime guarantee. [Phase 1 audit](GridView_Testing_CI_Audit.md#performance-baseline) ·
[Phase 2 verification](GridView_CI_Phase_2.md#final-pipeline-verification) ·
[Phase 4 measurements](GridView_Test_Consolidation_Phase_4.md#runner-measurements)

Phase 2 added 15 automated infrastructure cases and a stable aggregate,
separated independent lanes, and made both shard and golden inventories
verifiable. Phase 3 improved fixture reuse and provider-network isolation.
Phase 4 removed equivalent widget and Edge work and added deterministic
pre-write deadline coverage and explicit responsive matrix checks. The cost
of maintaining CI now includes matrix evidence, a planner and separate cache
behavior. Fewer duplicated assertions and a documented test review process
reduce the amount of application-test maintenance. Full CI still uses one
Flutter runner and two native Edge shards.

**Targets not achieved.** The original 15–25% Flutter case-reduction
hypothesis yielded 3.56%. The four-minute Full CI objective remains
undemonstrated. The expected two- to four-minute selective feedback time is
unmeasured pending approved protection and rollout. Keep tests that protect
distinct behaviors and use the measured critical path to guide future work.

## Corpus and coverage

| Ordinary corpus | Phase 1 files | Integrated files | Phase 1 passes / skips | Integrated passes / skips |
| --- | ---: | ---: | ---: | ---: |
| Flutter | 190 | 190 | 3,423 / 1 | 3,301 / 1 |
| Edge API | 345 | 345 | 6,732 / 16 | 6,685 / 16 |
| Total Flutter and Edge | 535 | 535 | 10,155 / 17 | 9,986 / 17 |
| Canonical goldens, included in ordinary Flutter | 6 | 6 | 85 / 0 | 85 / 0 |
| CI infrastructure | — | 1 | — | 15 / 0 |

The reusable Jolpica proxy checks cover three executable test files and sit
outside the Flutter and Edge counts. The ordinary totals exclude diagnostic
coverage jobs, developer capture harnesses and operational release verification.
The Phase 4 [suite inventory](phase-4-evidence/suite-inventory.csv) matches all
535 tracked test paths in the integrated tree. The 17 skip identities and 85
canonical golden PNGs remain. Both Edge shards together attest 345 files and
6,701 reported cases, which includes the 16 skips. These are distinct from the
6,685 passes in the Vitest summaries.

All 258 [register entries](phase-4-evidence/case-changes.csv) reconcile to the
10,252 distinct file, case and outcome records in the
[compressed case inventory](phase-4-evidence/case-inventory.csv.gz). Group by
file, full case identity and outcome, subtract `after` from `before`, and use
the register multiplicities. Renames balance on the source and retained target.
The relocation keeps its identity and multiplicity. There are no unmatched
deltas. The permanent inventory preserves the reason, assertion destination,
and exact skip outcomes.

| Corpus | Merged | Removed | Added | Renamed | Relocated | Net passes |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Flutter | 32 | 92 | 2 | 82 | 1 | −122 |
| Edge | 42 | 6 | 1 | 0 | 0 | −47 |
| Total | 74 | 98 | 3 | 82 | 1 | −169 |

Of the removed cases, 92 are omitted Flutter matrix cells with traceable
retained coverage. The additions verify two matrices and the pre-write
deadline. Phase 4 found no Flutter coverage changes across 375 files and one
additional covered Edge branch across 329 files. Rechecking all 704
[per-source records](phase-4-evidence/coverage.csv) found the same sole change,
38 to 39 branches hit in `src/identity/discovery/persist.ts`. The integration
matched the validated candidate. The only test-code delta after the final
coverage correction appended full paths to existing provider-ID failure
messages without changing the coverage assertion. Phase 5 reused the
instrumented comparisons and the final diagnostic correction, and independently
reconciled the records and exercised the ordinary corpus on the merged tree.

| Linux instrumentation | Phase 4 reference | Final |
| --- | ---: | ---: |
| Flutter lines | 20,812 / 30,969 | 20,812 / 30,969 |
| Flutter branches | 6,657 / 10,725 | 6,657 / 10,725 |
| Flutter lines excluding generated files | 17,696 / 19,443 | 17,696 / 19,443 |
| Flutter branches excluding generated files | 5,658 / 6,624 | 5,658 / 6,624 |
| Edge lines | 15,701 / 17,916 | 15,701 / 17,916 |
| Edge branches | 13,246 / 15,450 | 13,247 / 15,450 |
| Edge functions | 3,022 / 3,334 | 3,022 / 3,334 |

Flutter's Linux LCOV branch run covers 375 of 425 tracked Dart sources.
The generated-free scope is preserved. Edge uses isolated Vitest V8 coverage
provider 4.1.10 with four workers, `src/` and `scripts/` TS/MJS, excluding
declarations. Separate-process and workerd execution are outside the attribution
scope. Phase 1's Windows instrumented samples had known failures and differing
coverage environments. The Linux Phase 3 and Phase 4 reports provide the
comparable denominators. [Phase 1 instrumentation](GridView_Testing_CI_Audit.md#coverage-baseline) ·
[Phase 3 Linux scope](GridView_Test_Runtime_Phase_3.md#coverage-scope) ·
[Phase 4 scope and probes](GridView_Test_Consolidation_Phase_4.md#linux-instrumentation-and-negative-controls)

### Critical guarantees

The integrated Linux run and suite audit trace these boundaries. The examples
identify independent assertions or lanes, with the full inventory available
above.

| Guarantee | Retained evidence |
| --- | --- |
| Offline-first and last-known-good | `test/data/repositories/`, `test/screens/vertical_slice_widget_test.dart`, and `test/sync/app_sync_coordinator_test.dart` preserve cached presentation and data after invalid, stale or failed updates. |
| Persistence and migrations | `test/database/schema_migration_test.dart`, persistence reopen, and `test/legacy/` preserve upgrade and isolation behavior. Edge publication and identity storage integration cover durable state and restart separately. |
| Synchronization and recovery | Flutter `test/sync/` protects reconcile, retries and release convergence. Edge `services/edge-api/test/sync/` and `publication/sequencer/` exercise quotas, lease boundaries and recovery. |
| API compatibility and integrity | Flutter `test/contract/dto_parsing_test.dart`, Edge `test/contract/fixtures.test.ts` and `npm run validate` share examples while checking distinct parser, tolerance and schema behavior. Cross-layer chronology, snapshot and provider-coordination suites check time and cross-resource consistency. |
| Stable identity and reconciliation | Edge `test/identity/` and `test/providers/coordination/` check reviewed R0/P0 content, stable keys, cross-source mappings and explicit admission. `identity/discovery/shadow.test.ts` verifies the pre-write deadline in addition to the in-flight boundary. |
| Publication and rollback | Edge `test/admin/coordinated-rollback.test.ts` exercises the retained real route over both sequencer transports. Publication failure containment, active version, provenance and recovery retain separate controls. |
| Authorization and security | Edge `test/admin/identity/auth.test.ts` and other admin admission tests cover denied operations. Secret scan, separately managed CodeQL and repository secret push protection remain in effect. |
| Privacy and provider containment | Edge fixture privacy, provider-neutrality, refusal diagnostics and network controls remain independent of Flutter `test/observability/` and production isolation. Phase 4's synthetic provider-ID probe failed the retained fixture assertion. |
| Environment isolation and Android policies | Flutter `test/application/production_isolation_test.dart`, Edge `test/config/`, and Android's four Gradle verification tasks cover configured variants, mapping authorization, resource gates and staging backup behavior. |
| Accessibility and responsive layout | `test/a11y/`, `test/app/environment_badge_layout_test.dart`, `test/resilience/` and Primer suites retain semantic order, focus, touch targets, worst cases and canonical rendering. Phase 4's extra inset and missing-pair probes still have retained controls. |
| Navigation and lifecycle | `test/navigation/`, `test/settings/settings_navigation_test.dart` and the controller/sync harnesses preserve deep links, back stacks, branch restoration and state on re-entry. |
| Localization and time calculations | Flutter locale resolution, translated settings, session time and cross-layer chronology check locale, timezone and DST boundaries. Edge timestamp forms and offset tests retain strict lexical and numerical boundaries. |
| Media rights and attribution | Flutter `test/settings/data_source_attribution_test.dart` and `test/media/` preserve source display and safe media fallback. Edge media rights, inventory isolation and empty approved-inventory dry run cover admission independently. |
| Release safeguards | `test/release/production_defines_test.dart`, the Edge automatic update gate, Android variants, and implementation plan §15.8 and §24 cover different release boundaries. Release, signing and production deployment require their existing separate evidence and authorization. |

## Negative controls and remaining verification

The 15 tests in `.github/ci/test_ci.py` passed on the integrated tree and ran
in the hosted planner. Reproduce the local framework suite with
`python -B -m unittest discover -v -s .github/ci -p 'test_*.py'`. Supplemental
probes invoked the same gate functions using throwaway Git repositories,
synthetic commit histories and reports, and no provider endpoints. The
[Phase 2 Actions probe](https://github.com/SergioArenas98/GridView_App/actions/runs/46861458176/job/143391603990)
exercised actual job failure, missing artifact and mismatched evidence behavior
with the same gate code. The workflow and gates match the Phase 4 starting
tree. Each integrated run independently verifies successful evidence.

| Gate | Phase 5 result |
| --- | --- |
| Failed, cancelled, skipped or omitted jobs | Aggregator rejected failure, cancellation and skips for test, matrix, planner, Android and secret-scan lanes. It also rejected an absent Android lane and a false planned lane. |
| Failed tests and incomplete shard artifacts | Recorder rejected a failed Vitest result and a failed individual assertion. Verifier rejected missing, overlapping, incomplete and wrong-candidate evidence. The hosted aggregate accepted the two complete manifests. |
| Wrong candidate or draft Fast evidence | Aggregator rejected a different candidate and `fast` even with successful synthetic job results. Healthy hosted job logs agree with the planner checkout SHA and tree. |
| Stale or new generated output | Changing a tracked output and adding an untracked output each failed the clean-tree guard. The hosted Flutter job ran all three freshness commands. |
| Canonical inventory and bytes | Missing, unexpected, orphaned and empty output were rejected. A deliberate byte change was detected and reverted by the guard locally and in the canonical Linux job. |
| Android build policies | All four Gradle tasks passed in the hosted dev debug/policy lane. A failed or skipped Android lane was separately injected into the aggregator. This probe exercised aggregation, and the Gradle tasks retain their own policy assertions. |
| Secret scan | Gitleaks 8.24.3, the version in the hosted logs, exited `0` for a clean synthetic commit and `2` for a generated fake token in an isolated repository. The aggregator separately rejected secret scan failure. The synthetic token never entered the GridView history. |

### Dormant Fast CI controls

| Control exercised | Result before rollout |
| --- | --- |
| Exact prose, Flutter presentation, audited Edge cache, Android-only paths | Dormant classifier suggests respectively secret scan, Flutter lanes, Edge lanes, or Flutter plus Android, with secret scan included. Active plans remain Full. |
| OpenAPI, shared API fixtures, operational seed JSON, lockfiles, workflow and unknown Markdown | Full suggested. An unknown path in a mixed change dominates the suggestion. |
| Generated Dart and explicitly mixed ownership | Dormant classifier treats generated Dart as Flutter-only and unions eligible Flutter and Edge paths. Restrict both before rollout. |
| Multi-commit history, rename and deletion | The candidate diff includes both independent commits, both sides of a cross-boundary rename and a deleted path. Cross-boundary rename that includes shared content routes Full. |
| Forced push and PR synchronization | Forced `push` goes Full. A matching PR merge candidate produced after a simulated forced PR update can still be Fast in dormant mode. Add a conservative ancestry check for PR synchronization before activation. |
| Base retarget and new head | Old candidate with mismatched parents goes Full. A validated draft retarget candidate can still receive a selective suggestion. Require conservative Full for base retargets. Freshness after a head or base change still needs live enforcement verification. |
| Missing, malformed and failed classification | Missing PR fields, malformed JSON and a failed Git diff went Full. Planner failure or missing checkout proof blocks the aggregate. |
| Draft → ready, ready → draft | A simulated ready payload takes Full even with selective planning enabled. A converted draft is selective only under the dormant flag. Same-head transition timing and queued/cancelled Actions behavior still need the authorized live pilot. |
| Failure, cancellation and missing shard evidence | Full aggregate rejects these states in local controls and the earlier GitHub job/artifact probe. Fast cannot yield a successful Full aggregate through the current gate. |

GitHub enforcement, the candidate-controlled workflow boundary, and the
separate activation sequence are specified in the
[governance proposal](GridView_CI_Governance_Phase_5.md). Local routing results
do not establish remote merge enforcement. No live pilot, activation or
selective feedback measurements are claimed.

## Reliability and follow-up

- The Phase 3 `npm ci` stall reached 498 seconds before cancellation. The
  next successful attempt installed in 50 seconds. Logs establish no root
  cause. Start with recording the attempted run and rerunning the affected
  candidate after checking GitHub and registry availability. If stalls recur,
  use successful and failed install distributions to choose a bounded step
  timeout and preserve redacted npm diagnostic logs as limited-retention
  artifacts. Keep `npm ci`, the lockfile and failed-attempt visibility. Avoid
  retries that mask failures.
- Preserve trusted Gradle writes on `master` push context and read-only PR
  restores. The basic cache is substantial, and a cache hit has a measurable
  transfer/setup cost. No cache invalidation or cold-build experiment ran for
  this baseline. Report cold or legacy uncached results separately.
- Hosted warnings identify v4 checkout, setup-node, upload and download
  artifacts, and the Gitleaks action as Node 20-targeting actions forced onto
  Node 24. Evaluate compatible supported replacements in a separate PR. Watch
  the reusable proxy workflow as well as the top-level CI. Node 24 candidates
  include checkout v5, setup-node v5, upload-artifact v6, download-artifact v7
  and Gitleaks v3. Runner 2.338.2 meets the documented v2.327.1 minimum
  for checkout v5 and setup-node v5. Review the action releases and the
  Gitleaks scanner version when preparing that change. Preserve candidate
  SHA/tree, checkout depth, credential settings, Flutter/Java pins, Node 22,
  npm 10.9.9, lockfiles, cache isolation and keys, artifact identity and
  rerun behavior. Re-run the failure and missing-artifact controls after any
  migration. No action upgrades enter this benchmark series. [Node 24 transition](https://github.blog/changelog/2026-09-23-node-20-is-no-longer-available-in-github-actions/) ·
  [Checkout](https://github.com/actions/checkout) · [Node setup](https://github.com/actions/setup-node) ·
  [Upload](https://github.com/actions/upload-artifact/releases) ·
  [Download](https://github.com/actions/download-artifact/releases) ·
  [Gitleaks](https://github.com/gitleaks/gitleaks-action/releases)
- Keep one Flutter runner and two native Edge shards. Weighted Edge lost in
  both paired cohorts. Explicit Flutter partitions shortened their job but
  offered limited critical-path improvement for additional runner use. Start
  future work with profiling on controlled-source automatic updates, catalogue
  ingestion, identity run-context, the release gate, large Primer detail
  suites, responsive rendering and focus tests. Revisit only when the
  [maintenance triggers](README.md#testing-maintenance-policy) justify it.

The initiative has shortened Full CI feedback and kept the suite guarantees
traceable. The next decision is whether to authorize the disposable branch
protection pilot. Activation and performance verification of selective drafts
require a separate owner decision after enforcement and lifecycle validation.
