# GridView test runtime

Phase 3 changes test setup and diagnosis. The baseline application tree is
[`05a0e3d`](https://github.com/SergioArenas98/GridView_App/commit/05a0e3d360eae4a52de559e2789b583fb2316609).
The owner approved the merge of [Phase 1](https://github.com/SergioArenas98/GridView_App/pull/128)
first. [Phase 2](https://github.com/SergioArenas98/GridView_App/pull/129) was then
updated from master, [passed Full CI](https://github.com/SergioArenas98/GridView_App/actions/runs/46874648145),
and was merged with separate approval.

The [first Full CI on that master](https://github.com/SergioArenas98/GridView_App/actions/runs/46875846010)
passed. It took **9:24** and **29:25 runner time** on a Gradle miss that seeded
the cache. APK compilation took 435 s and Gradle cache post-processing took
61 s. The Flutter test step took 329 s. The two Vitest steps took 335 s and
142 s. The Phase 2 comparison of 14:04 original and 6:35 optimized on a
read-only miss remains a separate controlled cohort.

## Linux measurement

The [before run](https://github.com/SergioArenas98/GridView_App/actions/runs/46875475971)
used an unchanged application and test tree. The runtime experiments run on
dedicated branches. They use the existing hosted Linux label, lockfiles,
Flutter 3.44.0, Dart 3.12.0, Node 22, npm 10.9.9, and Vitest 4.1.10.
Ordinary Edge tests use the same two ordered native partitions as Full CI.
Coverage and profiling are separate runs and use their own reports.

- Flutter records the case start/end and the hidden file-load events in
  `--reporter=json`. File load includes compiler and scheduler waits.
- Vitest records complete names, outcomes, per-case duration and file start
  and end. Concurrent file times can overlap. Performance comparisons use
  command/job wall for wait and the sum of job wall for runner use.
- For equivalence, compare a multiset of relative source path, full case
  name and outcome. Preserve coincident names within a file by comparing
  the counts. Ignore Flutter hidden setup/load messages and normalize
  deliberate skips. The file set is checked independently. To reproduce
  a fingerprint, sort the triples lexically, append each multiplicity,
  serialize the resulting array as compact UTF-8 JSON with Unicode kept
  literal, and calculate SHA-256. The full machine reports are available
  in the run artifacts for their retention period.

### Flutter harness profile

The [11-file harness timing run](https://github.com/SergioArenas98/GridView_App/actions/runs/46876186397)
used a throwaway timing-only commit. It timed real elapsed sections with a
`Stopwatch` and emitted a fixture-local cumulative summary after every file.
Those timers overlap across workers. They are useful for attribution, not
additive wall time.

| Section | Invocations | Sum of wall seconds |
| --- | ---: | ---: |
| Test bootstrap (timezones/date symbols) | 11 | 0.531 |
| Surface and brightness setup | 661 | 0.132 |
| Fixtures and fake repositories | 661 | 0.098 |
| Router construction | 661 | 0.595 |
| Preference store and repository construction | 661 | 0.031 |
| `pumpWidget`, including provider mount, layout and paint | 661 | 24.471 |
| Initial harness settle | 661 (1,183 frames) | 24.214 |
| Scenario settles in the selected files | 673 | 22.695 |
| First Archivo load per applicable executable | 8 | 0.068 |
| Preference repository cleanup | 661 | 0.061 |

These widgets use fake data and the in-memory preference repository. The
router harness opens no Drift database. Provider initialization, build/layout
and paint share the first-pump measurement. The settle measurements include
the frames driven by timers or animations, plus rendering on those frames.
They do not estimate individual animation costs from their durations on the
fake clock. The ordinary reports expose file-load intervals separately.

Mounting and subsequent frames dominate these sections. Fixture pooling or
router reuse would introduce state sharing to recover little measured time.
The four Primer detail suites now avoid two empty pumps on the first mount.
When reopening a scenario with an existing harness, they still unmount it
and flush the next pump, so the provider scope and repository state are
fresh. Keep animation behavior and the complete route and assertion sequence.

### Driver Detail inset regression

The case asserts the app bar starts at 24, bottom list padding equals
32 + 48, and the end text stays at or above the 796 px boundary after the
drag. On Linux before the fix:

| Execution | Result |
| --- | --- |
| Named isolated case | Failed, bottom 800.1875 |
| Entire file in declaration order | Passed |
| Entire file randomized with seed 1 | Failed, bottom 800.1875 |
| Entire file randomized with seed 42 | Passed |
| Native shard index 1 of 2 | Failed, bottom 800.1875 |

The compact-hero tests loaded Archivo into the executable. Cases that
ran earlier or alone fell back to the test font and laid the body out
differently. Every Driver Detail mount now opts into the same Archivo
setup, including cases with direct router calls. The font helper keeps its
original at-most-once load per executable. All dimensions, insets, inputs
and matchers are preserved.

The same five Linux probes passed after the fix. The isolated Windows case
passed as well. These results explain the native shard failure from Phase 2
and confirm that the original accessibility boundary still holds.

### Edge worker profile

The first Node CPU profile sampled the Vitest parent, which was mostly
idle. The [worker profile](https://github.com/SergioArenas98/GridView_App/actions/runs/46878214034)
passes `--cpu-prof` to Vitest fork workers with `execArgv`. It covers the
same eight files with two workers, and produces one profile per isolated
worker. The following are file wall and inclusive CPU samples under the
canonical serializer. Inclusive stack measurements can overlap, and
asynchronous SQLite/crypto time may appear outside the initiating JS frame.
[Vitest profiling guide](https://vitest.dev/guide/profiling-test-performance).

| File relative to Edge test root | Before wall s | After wall s | Before canonical JSON inclusive CPU s |
| --- | ---: | ---: | ---: |
| `ingest/catalog-v2.test.ts` | 150.01 | 82.32 | 97.75 |
| `e2e/automatic-updates/controlled-source.test.ts` | 115.71 | 131.92 | 37.92 |
| `admin/identity/api.test.ts` | 60.99 | 32.14 | 42.80 |
| `ingest/catalog-v2-optional.test.ts` | 41.24 | 30.64 | 28.00 |
| `e2e/automatic-updates/gate.test.ts` | 39.59 | 46.60 | 20.20 |
| `identity/catalog/run-context.test.ts` | 37.47 | 44.92 | 26.44 |
| `sync/coordinated/identity-context.test.ts` | 31.24 | 36.71 | 20.36 |
| `season-batch/catalog-v2.test.ts` | 26.04 | 27.95 | 17.83 |

In the primary ingest suite, catalogue validation, batch generation and
export had 8.92 s, 7.26 s and 3.33 s inclusive samples, respectively.
Git corpus subprocess frames accounted for about 0.09 s in that worker.
Filesystem reads were at most 0.47 s across any of the eight workers.
Local SQLite appears in catalogue setup and storage callbacks. The stages
use in-memory Worker bindings or locally instantiated Durable Objects.
They are distinct from the separate Miniflare/workerd restart suite, whose
subprocess CPU is outside these Node profiles. Serialization of real
candidate releases and catalogue verification exercises the behavior
under test and remains in those paths.

### Edge changes and load sensitivity

- The ingest and administration cases that start from an already activated
  catalogue use a SQLite changeset produced once by the real seed, validation
  and activation path. Each case opens a fresh in-memory SQLite database,
  applies a private copy to the schema, and constructs fresh workflow, store
  and authority objects. Existing seed lifecycle tests still drive their own
  setup. Reopening snapshots in these tests requires no filesystem fixtures.
- The reviewed export and baseline batch for the ingest suite are prepared
  from the same activated template once. Each case receives deep-cloned JSON
  or a private byte copy where needed. The optional inventory suite generates its
  scenario-specific captures and batches. The shared ingest predecessor is a
  deterministic fixture cloned for each case. Publication, validation, receipt,
  rollback, reconciliation and mutation paths execute per case with fresh
  storage and sequencers.
- The Phase 1 Windows coverage runs failed the overflow assertion when no
  writes reached its fake client. Linux V8 coverage reproduced the same
  assertion at 3.11 s, beyond the real wall clock's 2,000 ms drain budget.
  Ordinary Linux shards passed. The overflow case now controls time to
  test intake and preservation independent of runner load. The separate
  timeout case advances from 1,999 to 2,000 ms, verifies the drain settles
  at the boundary, and retains the single-write assertion. No deadline,
  runner timeout or skip policy was raised.

The controlled-source and gate scenarios still build and publish real
changes at each checkpoint. The run-context and coordinated identity
suites still exercise runtime read/activation transitions. Generating
and validating the case-specific catalogues in the season-batch file
protects its generator and wire invariants. Cache reuse is limited to
inputs that precede these behaviors.

The [paired after worker profile](https://github.com/SergioArenas98/GridView_App/actions/runs/46889511425)
passed the same 176 cases and measured 237.67 s of case-report span,
versus 261.27 s before. Files targeted by fixture reuse were faster in
this pair, while several unchanged files took longer. This spread limits
what can be inferred for an ordinary shard from these profiled runs.

### Pre-merge provider-network correction

The independent review of PR #130 found that moving catalogue activation to
`beforeAll` had placed shared preparation outside the existing forbidden-fetch
mock. The identity API and recovery suites and both catalogue ingest suites
now install the guard before any suite hooks. Each case gets a fresh mock
for its own call assertions. The suite wrapper restores the original globals
in `finally`, including when fixture creation or teardown fails. Catalogue
changesets, per-case SQLite hosts and private fixture copies are preserved.

The four shared setup hooks were probed with an in-memory `data:` URL. All
four resolved before the correction and rejected with the suite-specific
message after it. An injected initialization failure also verified that
the original fetch was restored. These temporary probes leave the case
inventory unchanged. The cached ingest predecessor still reads synthetic
capture bodies through the generator's injected replay transport.
[Vitest suite hooks](https://vitest.dev/api/hooks#aroundall).

## Coverage scope

Linux coverage was collected on the intact tree before editing the affected
tests. Flutter reports tracked `lib/` entries in LCOV, split the same way
as Phase 1. Its bundled collector does not emit function counts. V8 covers
the same 329 tracked TS/MJS implementation and script files, excluding
declaration files. Instrumentation has no independent attribution for
workerd and separate-process code. The baseline Edge instrumented run
registered all 6,748 tests and retained its report despite the one overflow
failure. After the changes Edge coverage passed with 6,732 passes and 16
skips. The instrumented Flutter runs both passed with 3,423 passes and one
skip.

| Linux metric | Before | After |
| --- | ---: | ---: |
| Flutter lines (375 of 425 tracked Dart files reported) | 20,810 / 30,969 (67.20%) | 20,812 / 30,969 (67.20%) |
| Flutter branches | 6,655 / 10,725 (62.05%) | 6,657 / 10,725 (62.07%) |
| Flutter lines excluding generated files | 17,694 / 19,443 (91.00%) | 17,696 / 19,443 (91.01%) |
| Flutter branches excluding generated files | 5,656 / 6,624 (85.39%) | 5,658 / 6,624 (85.42%) |
| Edge lines | 15,701 / 17,916 (87.64%) | 15,701 / 17,916 (87.64%) |
| Edge branches | 13,247 / 15,450 (85.74%) | 13,246 / 15,450 (85.73%) |
| Edge functions | 3,022 / 3,334 (90.64%) | 3,022 / 3,334 (90.64%) |

Two Flutter lines and branches acquired hits in `media_load_outcome.dart`
and `standings_providers.dart`. Those files and their tests were untouched,
so the additional hits are observational differences. The one difference
in Edge is the guard at `src/identity/discovery/persist.ts:127`. The
baseline failure exhausted the budget before the first write and recorded
one hit on that branch. The overflow case expects admitted evidence to
reach the client, so the baseline hit came from the case failing its
intended assertion. The separate deadline case still protects the exact
two-second limit for an in-flight write.

The [per-source coverage comparison](baseline-runtime-linux/coverage.csv)
preserves hit counts and denominators for both Linux runs. Use the after
column and the same instrumentation settings as the starting point for
Phase 4.

Diagnostic coverage remains outside routine Full CI. Its reports are
for interpreting changed hit counts and reproducing edge cases. They
cannot establish functional equivalence without the ordinary case evidence
and review of the unchanged assertions.

## Ordinary suite equivalence

The ordinary Linux reports contain the same files and the same multiset of
case identities, multiplicities and outcomes. Comparing the complete triples
also checks that skips belong to the same cases. Both explicit two-way Flutter
partitions were disjoint by file and recombined to the same multiset.

| Corpus | Files before → after | Passed before → after | Skipped before → after | Failed |
| --- | ---: | ---: | ---: | ---: |
| Flutter | 190 → 190 | 3,423 → 3,423 | 1 → 1 | 0 |
| Edge API | 345 → 345 | 6,732 → 6,732 | 16 → 16 | 0 |

Flutter case fingerprint
`43d8196cfafbda9ba8c7ba75c91f14e83f06eb692e22d4572fde3b02d8addbfa`.
Edge case fingerprint
`2633886bb59373beb3f189321e961a227cab75e11f69c18206fcb7d2450155fb`.
The 85 canonical golden cases and 15 CI infrastructure tests retain their
Phase 2 configuration. No baseline images changed.

The diff preserves the assertions in each visual and catalogue case. The
deadline case keeps its existing cardinality assertion and also checks both
sides of the 2,000 ms boundary. The Windows instrumented follow-up passed
all 52 cases across the overflow, workerd restart, revision export and
primary ingest files. It used the corresponding locked Vitest release with
isolated V8 coverage. This is a targeted diagnostic. It does not characterize
the flake rate of the entire Windows suite.

## Hosted runtime and distribution

The figures below exclude queue time and separate the test command step
from the job, which includes checkout, cache, setup and report upload.
Jobs in the same post-change diagnostic run started within one second
of each other. These runs differ in host assignment and scheduling, so
compare repeats before attributing changes to the code.

| Configuration | Test step s (per runner) | Longest job s | Sum of job s |
| --- | --- | ---: | ---: |
| Flutter single, before | 264 | 298 | 298 |
| Flutter single, unchanged tree rerun | 273 | 309 | 309 |
| Flutter single, after | 347 | 383 | 383 |
| Flutter single, after repeat | 305 | 332 | 332 |
| Flutter explicit file split | 130 / 158 | 196 | 359 |
| Flutter explicit file split, repeat | 188 / 153 | 213 | 401 |
| Edge native split, before | 228 / 185 | 274 | 521 |
| Edge native split, after | 300 / 130 | 362 | 542 |

The [per-file timing comparison](baseline-runtime-linux/timings.csv)
includes the 535 suites. It records Flutter load durations, Vitest file
spans, cumulative case time and the slowest case observed in each file.
Use the raw reporter artifacts for the full sequence of case times.

Each explicit Flutter job received 95 files. The partitions registered
1,541 and 1,883 cases respectively. Total reported file-load intervals
increased from 214–227 s on the after single-runner jobs to 242–258 s
summed across the split jobs. These intervals include concurrent compiler
and scheduler time. They are distinct from the test-step wall times in the
table. Splitting saves time on the Flutter lane. In the after cohort,
the 362 s Edge job would still set a floor for Full CI. Across the two
comparisons, the extra runner cost is uncertain (359 versus 383 s and
401 versus 332 s), as is any overall feedback improvement. Full CI
retains one Flutter runner.

The first Edge shard contains both of the largest file spans in the after
corpus, controlled-source at 159 s and ingest catalogue at 95 s. Across
its 173 files, cumulative spans were 793 s versus 303 s for the 172-file
shard. Before they were 614 s versus 446 s. File-count parity therefore
conceals meaningful imbalance, and the sum of spans cannot predict job
wall under file concurrency. A two-way historical-duration split is a
candidate for a paired experiment using the same two runners. The active
plan retains native partitions and the existing file-completeness check
while there is limited evidence about stability across runner assignments.

The instrumented Edge report span fell from 683.59 to 607.45 s under the
same four-worker configuration. Flutter instrumented test steps were 312
and 391 s. The ordinary reports do not establish an overall runtime gain.
The host spread is visible in unchanged files and in the test-step times
of repeat runs.

## Action-runtime warning and caches

The hosted runner warns that actions targeting Node.js 20 are forced onto
Node.js 24. In Full CI the affected references include checkout v4, setup-node
v4, and v4 artifact upload/download. Evaluate a dedicated migration to
Node-24 action releases. Checkout v5 and setup-node v5 require Actions
Runner 2.327.1 or later. Preserve explicit checkout refs/history and
credential settings, `node-version: 22`, the exact npm resolver and the
lockfile cache key. Upload v5 and download v7 advertise Node 24. Verify
cross-job artifact names, reruns and report verification together. This
phase retains the action references so CI comparisons stay at the same
toolchain and scheduling controls. [Checkout](https://github.com/actions/checkout) ·
[Node setup](https://github.com/actions/setup-node/releases) ·
[Upload](https://github.com/actions/upload-artifact/releases) ·
[Download](https://github.com/actions/download-artifact/releases).

The master Gradle cache entry is 2,579,802,024 bytes (about 2.40 GiB).
The active basic cache uses build configuration and wrapper inputs plus
OS/architecture. Tests and fixture edits leave that signature stable.
Observe read-only restoration on the candidate and keep release/signing,
remote build cache and configuration cache outside these experiments.

## Evidence to carry into Phase 4

- Keep the candidate case fingerprints and Linux coverage denominators as
  the initial comparison. For each proposed consolidation, identify the
  retained fixture, assertion and regression, then document any expected
  hit-count change and verify the retained assertion directly.
- The prioritized Flutter files spend their measured time on rendering and
  settling frames. Start comparison at multi-screen widget cases that
  repeat the same observable behavior. Keep the system-inset case and use
  focused negative controls for accessibility and layout boundaries.
- Treat the pre-write timeout guard as a distinct scenario if explicit
  coverage is needed. The incidental hit in the failed baseline run only
  demonstrates that the loaded runner exhausted the real-time budget.
