# GridView test consolidation

Phase 4 starts at master commit
[`8ddcd55`](https://github.com/SergioArenas98/GridView_App/commit/8ddcd5588fe999691eb52184ecf743733abdbb81),
with the approved provider-network correction from
[PR #130](https://github.com/SergioArenas98/GridView_App/pull/130). The
integrated commit and the validated PR candidate have the same Git tree,
`b352d726d045dcf949297af8dcd369b219f4437f`. The initial
[master Full CI](https://github.com/SergioArenas98/GridView_App/actions/runs/46902514633)
was green. The [Linux baseline](https://github.com/SergioArenas98/GridView_App/actions/runs/46903895641)
re-ran the integrated test tree. Its only branch additions were the
diagnostic workflow and its report verifier. The ordinary and instrumented
runs had the same complete case inventories and both passed.

## Corpus and decision register

| Corpus | Files before → after | Passed before → after | Skipped before → after |
| --- | ---: | ---: | ---: |
| Flutter ordinary | 190 → 190 | 3,423 → 3,301 | 1 → 1 |
| Edge API | 345 → 345 | 6,732 → 6,685 | 16 → 16 |
| Canonical goldens | 6 → 6 | 85 → 85 | 0 → 0 |
| CI infrastructure | 1 → 1 | 15 → 15 | 0 → 0 |

Flutter registers 122 fewer cases (3.56% of the starting corpus). Edge
registers 47 fewer (0.70%). The unchanged discoveries and the same statuses
for every deliberate skip are verified by path, full description and
multiplicity. All original golden paths and images are preserved.

- [Exact case reconciliation](phase-4-evidence/case-inventory.csv.gz)
  records each distinct file, full case identity and outcome with its before
  and after multiplicity. A positive count on both sides records retained
  protection. Extract with `gzip -dc` or read with Python `gzip.open`.
- [Consolidation register](phase-4-evidence/case-changes.csv) identifies
  every removed, merged, renamed and added case and the case moved to a
  unit assertion. The register gives exact retained case identities and
  the elapsed time reported for the original case. The rationale, preserved
  assertions and risks for related cases are recorded below.
- [Complete suite inventory](phase-4-evidence/suite-inventory.csv) includes
  all 535 files, their starting classification, outcomes and timings. It
  distinguishes changed and retained candidate files. DEFER means the
  screening found insufficient grounds for a change.
- [Overlap screening](phase-4-evidence/overlap-screening.csv) lists 202
  repeated-title groups and the reviewed disposition of each occurrence.
  The detailed matrix and semantic equivalences are in the separate
  consolidation register.
- [Per-source coverage](phase-4-evidence/coverage.csv) preserves actual
  hit counts and denominators from the instrumented Linux runs.

The register records 82 renamed identities, including the representative
accessibility selections and the responsive groups. A rename keeps all
assertions and fixtures at the same level. Across both corpora the other
changes are 74 merged cases, 98 removed cases (including 92 omitted
matrix cells), three additions and one relocation with the same identity.
No executable test files were added or deleted. The Flutter support file
contains only the shared viewport data.

The comparison sorts triples of file, full case identity and outcome,
appends their multiplicities, serializes compact UTF-8 JSON and computes
SHA-256. The baseline fingerprints matched Phase 3. The final fingerprints
are `eeeb53e8a5c5d779a6188b93c98a4d308523c8d0cd76b4fd15816f749dbd636c`
for Flutter and
`6bbb11d280ae8e1a6010baa3c2d969ec5464f7e80f9a10f21a3ea7415c28a277`
for Edge. Reporter outputs retain individual case timings.

## Screening and adjudication

The screening used reported cases and timings for all Flutter and Edge
files, prior layer and risk classifications, and searchable source
patterns for repeated fixtures, cross-suite case titles, source-level
assertions and parameterized products. Equal titles routed a candidate
to source inspection. Decisions used preconditions, execution path,
historical requirements and assertions. Unresolved overlaps remain in
the corpus. The opt-in visual capture harnesses and operational release
checks remain outside both ordinary timing and the consolidation.

| Families reviewed | Disposition and boundary |
| --- | --- |
| Flutter domain, controller, mapper, repository, database, legacy and synchronization | KEEP offline data retention, sync and migration cases at their individual seams. Controller state and mapper coverage cannot prove that the rendered label, restore position or live-region update reaches the screen. Separate saved-state, fake-clock and transactional persistence scenarios remain. |
| Flutter contract, localization, time, media, preference and observability | KEEP fixture conformance, unknown DTO fallback, both-language parity, timezone boundaries, media rights and environment isolation. Separate contract fixtures and runtime validation exercise different consumers. |
| Flutter shell, accessibility, navigation and resilience | KEEP the 320×480 matrix, keyboard and reading-order checks, focus restoration, safe areas, route stack and branch re-entry. Navigation resilience uses default motion and some distinct deep-link destinations. The two remaining-family 200% cells are representative. The four highest-risk families still run their full accessibility product. |
| Flutter Driver, Team, Circuit and entity details | DEFER overlaps in missing biography, unknown competitor and empty facts. The retained older suite exercises different fixtures and direct routes. Primer checks add measured geometry, navigation origin, media and accessible actions. The Driver Detail inset case remains at 796 px. |
| Flutter Home, Calendar, Settings Information and not-found | REWRITE repeated reference-phone cells with the shared responsive selection. KEEP initial scroll, jump reachability, hierarchy, toolbar widths, deep links, retry, keyboard and back-stack tests. The Calendar matrices assert different behaviors even when they use identical viewport inputs. |
| Flutter status, content and design system | KEEP type-specific label, scope and component integration tests. REWRITE only ordinary stat-strip theme geometry and the described duplicate settings-label checks. Retain all stress inputs and accessible order. |
| Edge contract, fixtures and timestamp rules | MERGE the fixture load and privacy check with its typed case. REMOVE identical envelope and timestamp controls. KEEP separate Ajv policy, runtime validation, adapter schema and formatter/offset boundary cases. |
| Edge identity, providers, mappings and content | KEEP the two mapping parity implementations, per-port resource identity, no-request rejection and provider failure controls. Matching titles in calendar/circuit and participants/results/standings exercise different request routes, decoding schemas, mappings and containment surfaces. |
| Edge admin, publication, sync, recovery, storage and end-to-end | MERGE only the rollback scenarios that the real Worker route covers over both sequencer transports. KEEP state transitions, independent auth and admission checks, atomicity, release-before-resume, expired leases, recovery, separate status projections, rate limits and Miniflare persistence. Isolated publication-instant arithmetic and two-phase integration cover different failure modes. |
| Edge config, tooling, media, logging, caching and routes | KEEP policy boundaries, replay integrity, path/credential redaction, license and publication guards, environment constraints, content validation and route-level HTTP contracts. No deployment, operational policy or toolchain change. |

### Environment badge and responsive selections

The STAGING badge matrix replaces 84 widget mounts with 26. The nine DEV,
tap pass-through and production controls stay. Every screen keeps the
320×568 Spanish 200% boundary and an English reference-phone baseline,
plus an intermediate-scale cell. Historical Step 55C and commit
[`6500042`](https://github.com/SergioArenas98/GridView_App/commit/6500042)
identified overlapping titles in Grand Prix detail, Acknowledgements and
Spanish Standings. Their Spanish 360×640 cells, the narrow Spanish
Standings boundary, the Grand Prix 320×568 Spanish 130% cell and the
canonical badges remain. Every retained mount asserts the original strip
position, one top inset and title clearance. The unit verifier enumerates
all six two-factor projections of screen, viewport, locale and text scale.
Each removed cell maps to the retained tests that collectively cover its
pairs. Interactions of three or more factors outside the selected worst
cases retain the residual risk of any pairwise selection.

Home, three Calendar suites, Explore, Standings, not-found and Settings
Information keep all compact 320 dp / 200% theme and locale combinations.
The two reference cells pair English with dark and Spanish with light.
The verifier covers each pair of configuration factors and the full compact
product. Viewport and text scale are a single factor here because those
fixtures paired them in the original matrix. This omits 26 wide-case
mounts. All route-specific assertions remain, including 48 dp targets,
hit testing, word wrapping, notice reveal, last-row reachability, both
not-found kinds and Settings Information's unchanged tall layout.
The owner-approved Explore status placement matrix and the tiny viewport
matrix retain their full coverage because their interactions are part of
the regression being tested.

For the stat strip, both themes use the same Archivo metrics. The dark
theme keeps all four ordinary data fixtures in every locale/size cell.
The light theme runs each fixture at the English reference and Spanish
compact boundaries. The full long-number stress matrix, all semantics,
default behavior and exact box comparisons remain. Theme paint and
geometry in other consumers are checked independently.

### Screen overlaps and testing level

- **Grand Prix** merges eight older cases into the corresponding Primer
  cases. The official-name test retains exactly one event heading and no
  duplicate official label. The missing-time fixture keeps Race, Scheduled
  and the absence of `00:00`, plus its semantics and missing time-slot
  checks. The sprint and race retain distinct entrants, order and winner.
  Circuit, driver and team actions keep their stable IDs, the return
  stack and physical targets. A separate direct deep-link case remains.
- **Explore and Standings** merge overlapping bootstrap and stale-data
  views including the no-caption, no-fabricated-affiliation and saved-row
  assertions. Standings retains its featured-row provisional variant
  alongside Primer's compact-row variant. The first-load failure
  scenarios that use a real repository response, separate branch offsets
  and resource-isolation cases remain.
- **Settings and Settings Information** merge duplicate root, theme,
  language, radio-group, label, version, unreadable attribution and
  release-list cases. The retained tests exercise actual preference
  selection, persistence or rollback, route return, localized values,
  single accessibility announcements, attribution notice and the visible
  list of released versions. The pure blank label and typography rules
  move out of the widget mount. The title-only component still proves that
  the composed label reaches the accessibility tree once, and the
  description/value cases retain their exact announcement and duplicate
  suppression assertions.

The omitted configurations exercise already retained paths and the cost
avoided is real widget mounting. Per-case attribution is available in the
register. Remaining risk is concentrated in higher-order layout
interactions and incidental behavior outside the documented assertions.
The passing exact goldens and the negative top-inset probe cover different
visual failure modes.

### Edge consolidation

- `contract/fixtures.test.ts` removes 36 duplicate fixture registrations.
  Every fixture still has an exact coverage/manifest check, loads from the
  same map, rejects provider IDs using the original substring expression,
  and drives its envelope, error or entity assertions. The manifest now
  explicitly checks the type vocabulary so unknown types cannot evade the
  per-kind cases. The provider assertion is soft so validation diagnostics
  still run in a case with a leak. The CLI continues to validate strict
  OpenAPI and intentional tolerance fixtures independently. Two success
  controls in `validation.test.ts` used the same fixture, arguments and
  runtime validator. Its negative and meta-variant cases remain.
- Four controls in the older numeric offset suite used exactly the same
  session, input, field and code as the timestamp-forms checks. All
  signed limits, precision, lexical case, date boundaries, rejection
  redaction, no-coercion and long-input controls remain.
- The duplicate rollback flows in `outcome/stops.test.ts` are retained in
  `admin/coordinated-rollback.test.ts` for both transports. They still
  drive the real hold check, accepted rollback, blocked drift, release
  and resume, and rejected D14 rollback with the hold and active version
  intact. The Worker test now checks the attempted result and successful
  lease release from its bounded operator event, and verifies the hold
  remains after the drift ticks. The direct suite still protects
  in-flight, expired and throwing lease paths. No route authorization,
  response semantics, production guard or test isolation changed.
- A new `shadow.test.ts` case advances the fake wall clock exactly from
  drain opening to its 2,000 ms deadline while extraction is pending. It
  asserts one observation was collected, a timeout diagnostic was emitted,
  no observation was persisted, and no store write was attempted. The
  distinct in-flight deadline still checks 1,999 and 2,000 ms and exactly
  one write. No runner delays, timeout increases or retries are involved.

## Linux instrumentation and negative controls

Both trees use Flutter 3.44.0, Dart 3.12.0, the locked Node 22 toolchain
and npm 10.9.9 on `ubuntu-latest`. Flutter uses `--coverage
--branch-coverage` with LCOV. The collector reports 375 of 425 tracked Dart
sources and provides line/branch metrics. The generated-free scope is
the same as Phase 3. Edge uses Vitest and the isolated V8 provider
4.1.10 with `--maxWorkers=4`, `src/` and `scripts/` TS/MJS, and no
declaration files. The 329 files and unchanged denominators exclude
workerd and separate-process attribution. The ordinary reports do not
run under coverage.

| Measure | Before | Final |
| --- | ---: | ---: |
| Flutter lines | 20,812 / 30,969 (67.20%) | 20,812 / 30,969 (67.20%) |
| Flutter branches | 6,657 / 10,725 (62.07%) | 6,657 / 10,725 (62.07%) |
| Flutter lines excluding generated files | 17,696 / 19,443 (91.01%) | 17,696 / 19,443 (91.01%) |
| Flutter branches excluding generated files | 5,658 / 6,624 (85.42%) | 5,658 / 6,624 (85.42%) |
| Edge lines | 15,701 / 17,916 (87.64%) | 15,701 / 17,916 (87.64%) |
| Edge branches | 13,246 / 15,450 (85.73%) | 13,247 / 15,450 (85.74%) |
| Edge functions | 3,022 / 3,334 (90.64%) | 3,022 / 3,334 (90.64%) |

The first instrumented candidate missed the empty-word-list arm of
`settings_primer_text.dart:232` after the blank-label widget mount
became a unit case. The unit case now calls `settingsFitWidth` with
whitespace and expects the approved first width step. The
[final instrumented Flutter repeat](https://github.com/SergioArenas98/GridView_App/actions/runs/46919016514)
restored the exact Flutter line and branch hit counts in every source
file. The one change in Edge is the intended additional hit on the
deadline branch in `identity/discovery/persist.ts:127`. Coverage
matched the ordinary case identities and skip statuses for both final
corpora. The last Flutter assertion leaves the Edge tree identical to
the tree exercised by the paired after diagnostic.

Four focused local regressions were detected using temporary changes
that were reverted before any commit or push: restoring a second status-bar
inset made the retained narrow Spanish Standings case fail, replacing a
unique matrix cell made the pair verifier fail, and removing the deadline
guard made the new test fail on an observed write. Adding a synthetic
provider ID substring to an otherwise valid Calendar name failed the
merged fixture case. The Edge distribution
verifier accepted the complete live reports and rejected a missing report,
unsuccessful report, overlapping file, changed case identity and changed
skip in offline probes. A simulated new file received a fallback weight
and a single shard assignment.

## Runner measurements

Times are wall-clock seconds per step or job unless noted. Case and file
durations overlap across workers. They are never summed to estimate
developer wait. Exclude diagnostic coverage and concurrent alternatives
when reporting ordinary Full CI.

| Dedicated Linux comparison | Before step | After step | Before job | After job |
| --- | ---: | ---: | ---: | ---: |
| Flutter ordinary | 305 | 231 | 352 | 269 |
| Edge native shard 1 | 206 | 202 | 269 | 249 |
| Edge native shard 2 | 125 | 128 | 183 | 181 |
| Edge weighted shard 1 | 234 | 255 | 296 | 327 |
| Edge weighted shard 2 | 183 | 177 | 233 | 230 |
| Flutter coverage | 439 | 429 | 476 | 478 |
| Edge instrumented coverage | 453 | 597 | 508 | 665 |
| Flutter explicit file partitions | — | 133 / 157 | — | 174 / 214 |

The final Flutter-only repeat took 307 s in the ordinary test step
(348 s job) and 310 s instrumented (337 s job). Ordinary post-change
observations span 231–307 s with a two-sample median of 269 s. The
baseline diagnostic was 305 s. With different runner assignments and
parallel diagnostic jobs, this spread prevents attributing the full
74 s difference in the first comparison to the removals. The badge
file's cumulative case durations fell from 7.39 to 3.08 s and the
stat strip fell from 2.33 to 1.37 s in that comparison. Edge native
test durations were similar before and after.

The [paired after comparison](https://github.com/SergioArenas98/GridView_App/actions/runs/46908607524)
used the proposed corpus under the same pinned runtime. It preceded the
final whitespace assertion. It compares native and weighted Edge in
the same hosted run. The two methods had the same files, exact case
identities and multiplicities, outcomes, and skips. The allocator assigns
the next largest historical file to the lightest bin, with a median
weight for new files. It checks each shard's assigned file set and
rejects unsuccessful outcomes. With equal runner counts, weighted Edge
was slower in both cohorts and increased summed job time
(529 vs 452 s before, 557 vs 430 s after). The native split stays.

Explicit Flutter shards were disjoint and collectively reproduced the
ordinary inventory. Their longest job took 214 s versus 269 s for the
single runner. They used 388 s in aggregate and would still wait on the
249 s native Edge job in this cohort. The maximum isolated-lane benefit
for the joint critical path is therefore 20 s at the cost of 119 extra
runner-seconds, subject to the rest of the workflow and runner assignment.
Keep one Flutter runner and the existing Full CI aggregation.

The initial master CI and corrected Phase 3 PR CI took 6:33 and 6:32 from
queueing to Full CI completion, with 26:01 and 24:00 runner time. Edge
shard 1 was critical. Its Vitest step was 303–305 s and install took
49–50 s. The Flutter test step was 289–333 s. Both Android builds restored
the Gradle entry, with cache setup 35–63 s and APK compilation 136–142 s.
These are two warm reference runs on the approved starting tree, with a
median wait of 6:32.5 and median runner time of 25:00.5.
The Phase 2 comparison of 14:04 to 6:35 remains historical.

The [first green Full CI on PR #131](https://github.com/SergioArenas98/GridView_App/actions/runs/46936997991)
took 5:44 from Actions run creation, including 3 s initial job queue and
24:45 aggregate runner time. Flutter was critical at 318 s, with 243 s in
the test step. Edge used 223 / 130 s for Vitest and 40 / 41 s for
dependency installation. The Android lane took 311 s, including 79 s of
Gradle cache setup and 124 s to build the APK. This measures the Actions
run after GitHub registered it. A delay in registering the PR event was
visible before the run and is separate from the 3 s initial queue.

The diagnostic workflows persist the ordinary Flutter JSONL, native and
weighted Vitest JSON, and both coverage formats by job. Download the run
artifacts with `gh run download RUN_ID -D DESTINATION` while they are
available. Use `flutter test --no-pub --reporter=json` for the one-runner
Flutter comparison and `npm test -- --shard=N/2 --reporter=json
--outputFile=REPORT` from `services/edge-api` for the native comparison.
The [experimental allocator and validator](https://github.com/SergioArenas98/GridView_App/blob/b4cf4b1d6e5a5d22bc98bd6de763f9aa34243fa2/.github/diagnostics/phase4.py)
are pinned to the diagnostic commit and remain outside ordinary CI.

### npm reliability

The separate Phase 3 outlier was 498 s before cancellation inside
`npm ci`, after an exact npm cache restore. The log shows no package,
script, retry or network error between step launch and cancellation.
Other jobs on the same candidate installed successfully. The targeted
re-run completed installation in 50 s. Phase 4's native diagnostic
installs were 35–40 s and the corrected Phase 3 Full CI installs
49–50 s. The incident is real, while the logs cannot distinguish a
registry request retry, an install script or a stalled hosted runner.
Neither installation integrity nor retry policy changed. A bounded
install step with npm debug logs on failure is a separate proposal if
the stall recurs. Keep ordinary latency and actual incident wait
separate in future comparisons.

## Phase 5 evidence and deferred work

The largest remaining measured Edge costs are controlled-source
automatic updates, catalogue ingestion, run-context, and the release
gate. The paired comparisons show continued dependence on real
progression and identity state. Consider an earlier profile of
checkpoint catalogue building with per-stage wall time before any
further fixture reuse or test removal. Native file-count balance does
not predict milliseconds, and the measured weighted trial shows that
file weights alone are a poor substitute for runner scheduling.

Flutter's Grand Prix, Circuit, Team, Driver, Explore and screen-golden
files still dominate cumulative case times. Numerous large responsive
and focus fixtures protect different outcomes. Any further reduction
should start at verified correspondence in those flows and keep the
explicit visual, presentation and accessibility assertions at the
widget level. Compare several controlled warm Full CI observations
before revisiting runner counts or the four-minute target.
