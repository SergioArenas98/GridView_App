# GridView CI optimization

Phase 2 preserves the complete Flutter, Edge API, proxy and golden suites.
The [Phase 1 audit](https://github.com/SergioArenas98/GridView_App/pull/128)
contains the inventory, historical cohort and coverage limitations.

## Controlled comparison

The [benchmark run](https://github.com/SergioArenas98/GridView_App/actions/runs/46854302935)
used one checkout, [`d4dd114`](https://github.com/SergioArenas98/GridView_App/commit/d4dd11455accdce51ad96092058c01bcf63b89a2),
whose only difference from the Phase 1 application tree was the benchmark
workflow. Each job used its own standard `ubuntu-latest` runner, the same
Flutter 3.44.0, Node 22, npm 10.9.9, Java 17 and Gradle wrapper pins as the
existing CI. The seed and restore jobs ran sequentially so the latter could
read the first exact Gradle cache key. Other jobs began together. Initial job
start offsets were 3–4 seconds. Durations below come from the GitHub job and
step API and are recorded in seconds.

| Job or variant | Job wall | Test step | APK step | Setup or other measured work |
| --- | ---: | ---: | ---: | --- |
| Original Flutter | 841 | 333 | 338 | 6 Android policy |
| Original Edge | 511 | 414 | — | 40 npm install, 10 typecheck, 3 contract/content/fixture/Worker validation |
| Original canonical goldens | 64 | — | — | Six suites, zero drift |
| Original secret scan | 13 | — | — | Complete Git history |
| Split Flutter static / code generation | 125 | — | — | 2 pub get, remainder setup, format, analysis and three freshness checks |
| Split Flutter, one runner | 367 | 342 | — | 25 s outside tests, including reporting |
| Flutter native 2, shard 0 / 1 | 300 / 238 | 258 / 208 | — | 42 / 30 s outside tests. Shard 1 failed. |
| Split Android, no Gradle cache | 354 | — | 311 | 6 Android policy |
| Split Android, cold cache plus seed | 389 | — | 317 | 1 cache setup, 33 save, 6 Android policy |
| Split Android, restored cache | 217 | — | 102 | 53 cache restore, 1 post-action, 2 Android policy |
| Edge native 2, shards 1 / 2 | 323 / 217 | 265 / 142 | — | 43 / 41 npm install |
| Edge native 3, shards 1 / 2 / 3 | 168 / 372 / 120 | 113 / 302 / 67 | — | 40 / 50 / 41 npm install |
| Edge native 4, shards 1 / 2 / 3 / 4 | 130 / 229 / 138 / 112 | 77 / 170 / 82 / 60 | — | 43 / 34 / 41 / 40 npm install |

The original lanes used **1,429 runner-seconds (23:49)** and reached the
last job completion at **14:04** from run creation. Taking the independent
split measurements with the original Edge and security lanes gives a
same-cohort reconstruction of **8:34** and **1,434 runner-seconds (23:54)**.
That is a reconstruction from concurrent observations, not a second run.
The warm-cache job itself took **3:37**. In the benchmark it waited for the
seed job, so its completion time in that run does not represent warm PR wait.

### Decisions

- **Three Flutter/Android lanes.** Static checks share one Flutter setup.
  The ordinary suite and Android both use the same committed generated
  source, while the independent static job requires regenerated code to
  match. Build and policy stay together on the Android runner because the
  build creates `android/local.properties` and the wrapper. All four policy
  tasks still run after the development APK build.
- **Gradle v6.4.1, basic cache.** The immutable action commit
  `8da46b539cd8fe6ab27ca75128919a18d757604c` preserves the Gradle wrapper and Java
  pins. Logs confirm an exact warm restore of roughly 2.4 GiB. The 53 s restore
  is included in the observed 137 s net job saving against the uncached split
  runner. The basic provider keys by OS, architecture and build files,
  including the wrapper properties, with no restore-key fallback. PRs and
  merge groups are read-only, with writes limited to the exact `master`
  push context. Build scans, remote build caching, release credentials,
  dependency submission and configuration cache remain outside this setup.
  Production workflow hits depend on a trusted master run seeding its key.
  Cache size and post-job save duration are worth checking after rollout.
  [Release](https://github.com/gradle/actions/releases/tag/v6.4.1) ·
  [Basic provider](https://github.com/gradle/actions/blob/v6.4.1/docs/setup-gradle.md#basic-caching).
- **Two native Edge shards.** The unsharded JSON report registered 345 files,
  6,732 passes and 16 skips. For each of 2, 3 and 4 shards, the executed
  file sets were disjoint and their union matched the unsharded report.
  The exact multiset of relative file, Vitest full case name and outcome
  also matched. For two shards the file/case counts were 173/3,362 and
  172/3,386. Three shards increased the Edge critical lane to 372 s. Four
  lowered it to 229 s but cost 609 runner-seconds before static/validation
  work, versus 540 for two. With the intact Flutter suite taking 367 s,
  four would increase cost without shortening this cohort's Full wait.
  Put Edge typecheck, lint, formatting, all validators and the media
  safeguards on shard 2, the shorter allocation measured here.
- **One Flutter runner.** The native pair loaded all 190 files on each
  shard. The union covered 3,424 cases including the deliberate skip,
  with no overlap in visible case identities. In shard 1, the system-inset
  accessibility case in `driver_detail_primer_test.dart` measured 800.1875
  against a bottom limit of 796 and failed. The complete run passed.
  Doubling file startup also raised runner use from 367 s to 538 s in
  this comparison. Leave that test intact and defer alternate Flutter
  partitioning until the isolated case and startup cost are understood.

The benchmark used one controlled cohort. Runner noise and cold Flutter,
pub and npm cache behavior cannot be estimated from these Gradle pairs.
The cold Gradle run includes the setup cost of writing a cache. Ordinary
PR misses are read-only. Artifacts are temporarily retained by GitHub.
For reconciliation, fetch the [benchmark job and step metadata](https://api.github.com/repos/SergioArenas98/GridView_App/actions/runs/46854302935/jobs?per_page=100)
and use the artifacts named `edge-original`, `edge-<total>-<shard>`,
`flutter-original` and `flutter-shard-<index>`. Use job start and completion
to calculate runner usage and measure wait from run creation. Where a
reporter emits concurrent file durations, use its test-step wall for the
critical path.

### Final pipeline verification

The [verification run](https://github.com/SergioArenas98/GridView_App/actions/runs/46861458144)
used the final pipeline on a dedicated branch with the same application
tree and a read-only Gradle cache miss. The extra workflow on that branch
contains the negative probes and is absent from the implementation PR.

| Metric | Original controlled cohort | Final verification |
| --- | ---: | ---: |
| Wait to last job | 14:04 | **6:35** |
| Initial queue | 3 s | 2 s |
| Accumulated runner time | 23:49 | **27:15** |
| Planner / Full aggregate jobs | — | 7 s / 7 s |
| Flutter static job | Included in original Flutter | 141 s |
| Flutter test step | 333 s | 352 s |
| Android job / APK step | Included in original Flutter / 338 s | 369 s / 293 s |
| Vitest step, critical shard | 414 s | 273 s |
| Edge jobs, shard 1 / 2 | 511 s, unsharded | 339 s / 303 s |
| Canonical golden job | 64 s | 62 s |
| Secret scan job | 13 s | 10 s |
| Proxy job | Triggered separately on proxy changes | 22 s |

Wait fell by about **53%** while runner time increased by **3:26**, about
**14%**. The final job count includes separate proxy coverage, the planner
and report verification. Flutter remained critical at 375 s, 23 s of which
were outside its test step. Android spent 76 s outside APK compilation,
including all policy checks. Edge spent 66 s and 115 s outside its two test
steps, including the 46 s / 54 s dependency installs and second-shard
validators. The result is slightly above the 4–6 minute target. It is
consistent with the measured full Flutter runtime and read-only Gradle
cache miss. A warm Android cache can remove Android from contention without
shortening a Flutter-critical run on its own.

The [negative-control checker](https://github.com/SergioArenas98/GridView_App/actions/runs/46861458176/job/143391603990)
passed. It observed a real failed GitHub matrix, a successful matrix missing
one artifact, and a mismatched candidate marker. The production scripts
rejected all three. The overall probe workflow was red by design because
one synthetic shard deliberately exited nonzero. Positive Full CI on the
verification branch resolved both reports and the complete 345-file corpus.

## Routing, reports and cancellation

`Plan CI` checks out the same GitHub candidate as the other jobs and verifies
the checkout SHA. For a PR it verifies the candidate's two parents against
the event base and head, then diffs the base tree against the candidate tree.
All PR commits are represented. Renames are a deletion plus an addition, so
both affected areas feed routing. Pushes use the complete before/after range
after proving ancestry. Shared files, unknown paths, empty or unprovable
ranges, force pushes and merge-group events take Full. The narrow routes and
their union are exercised in `.github/ci/test_ci.py`.

The deployed planner uses **Full** for drafts and ready PRs, pushes to
`master` and merge-group candidates. It logs the eligible Fast lanes and the
choice of Full. The selective planning mode is opt-in in the CLI for testing
and is deliberately absent from the workflow invocation. When protection has
been verified, an explicitly approved workflow change can enable it for
drafts. Fast then gives only lane-level feedback and the Full aggregator
blocks until a Full candidate succeeds. `ready_for_review`, a new commit
and a base retarget trigger a fresh run. The GitHub `edited` event also
fires on title or body edits, which are coalesced by the same PR group.

Running jobs have read access and ordinary routines have no privileged
deployment inputs. New PR candidates share a per-number concurrency group.
Pushes and merge groups have unique groups per run attempt so a new push
does not replace another master check. Operational, release and rendering
workflows have separate triggers and no shared cancellation group.

The stable **Full CI** check runs after all lanes, including failures.
It requires successful job outcomes and Full mode for the exact checkout
SHA and tree. The two Edge shards must each upload a nonempty manifest
identified by the candidate SHA and shard number. A missing, extra or
stale report, unexpected file, or overlapping file set blocks the check.
Artifacts are scoped to a workflow run. Retrying failed jobs can reuse the
same candidate's successful shard evidence. The verified benchmark checks
case-level equivalence on the audited tree. For later changes the ordinary
gate checks file completeness and successful Vitest reports without imposing
a static case quota. Both jobs run their complete native partitions.

The Jolpica proxy's existing validate command runs in the reusable workflow
as a Full lane. CodeQL remains separately managed by GitHub. The secret
scan keeps a full checkout and also covers any future Fast route.

## Freshness guarantees

The three Flutter generation checks detect tracked diffs and untracked output
paths. Build and tool caches continue to follow `.gitignore`. Drift limits
its check to `drift_schemas/`, as before.

The Linux freshness gate and manual authoring workflow now share the same
discovery and rendering command. It discovers executable suites containing
`matchesGoldenFile` from the tracked Dart files and fails if there is no
recognized suite, or if calls move to an unrecognized helper. It removes
the tracked PNG outputs on a clean disposable checkout before rendering.
This proves which paths each run actually produced. Exact equality with the
tracked corpus catches undeclared new PNGs, orphaned baselines and missing
or misplaced paths. The check then requires a clean Git diff, exercises a
deliberate byte change through that guard and restores the sample. Manual
rendering reports additions, changes and deletions and exports the new
corpus for review. The existing 2% comparator and Linux zero-drift policy
continue to cover distinct failure modes.

The CI tests use disposable Git repositories and fixture outputs. They test
multi-commit PR candidates, a base that moved, a rename across boundaries,
deleted files in push ranges, fail-safe routing, a candidate that changed,
failed/skipped/missing jobs, incomplete manifests, generated-file additions,
unregistered goldens, orphaned PNGs, drift and empty renders.

## Proposed master protection

Apply these settings only after separate authorization. They allow one owner
to merge a successful PR without needing an unavailable second reviewer.

| GitHub setting | Proposed value |
| --- | --- |
| Branch | Classic protection for `master`, or equivalent active ruleset |
| Require a pull request before merging | On, zero required approving reviews |
| Require status checks to pass | `Full CI`, source GitHub Actions |
| Require branch to be up to date before merging | On (strict) |
| Allow force pushes / allow deletions | Off / off |
| Do not allow bypassing | On for classic protection, including administrators. Empty bypass list for a ruleset. |

Verify the named Actions context is unique, then exercise the rule on an
authorized disposable branch before relying on it. Confirm the owner can
open and merge a green PR and that an outdated base, red or skipped lane,
missing shard, direct push and force push cannot integrate a change.
Review changes to the workflow and aggregators explicitly. The source App
restriction alone cannot distinguish two Actions workflows emitting the same
check name.

The aggregator verifies the synthetic merge commit and its tree. Strict
mode requires updated PR evidence when the base advances. Enable Fast only
after proving the actual merge path requires fresh `Full CI` for the
eligible candidate. Prefer permitting merge commits only for the initial
protection trial and verify the resulting integrated tree against the
tested tree. GitHub may create a final merge SHA with different metadata.
Squash and rebase also create new commit identities. This design makes
tree-level claims about pre-merge evidence and supplies a separate post-merge
run on the real SHA. [GitHub required checks](https://docs.github.com/en/pull-requests/how-tos/merge-and-close-pull-requests/troubleshooting-required-status-checks).

## Later measurements

Before Phase 4, collect an instrumented Linux coverage baseline on a
dedicated execution using the Phase 1 denominators and test-report scope.
Keep routine PR tests uninstrumented. The repeated benchmark series for
long-term comparison should record runner image, dependency cache strata,
stage timing, candidate tree, queue and runner consumption separately.
