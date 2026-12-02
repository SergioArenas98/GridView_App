# CI governance and selective draft validation

## Active CI

The Phase 4 baseline runs Full CI on every draft and ready PR, on pushes to
`master`, and on merge group check requests. The [workflow](../../.github/workflows/pull_request.yml)
also handles `ready_for_review`, `converted_to_draft`, and `edited` events.
New PR runs supersede old ones for the same PR. Each master push and rerun has
its own concurrency group. Checkouts retain the event candidate. The planner,
Edge lanes and secret scan use the history they need. The top-level workflow
disables checkout credential persistence. The reusable offline proxy workflow
uses the checkout action's default persistence with read-only permissions.

`Plan CI` verifies the checkout and framework tests, resolves the candidate
SHA and tree, and starts the Flutter static and generated checks, one complete
Flutter test runner, Android debug build and policy, canonical golden freshness,
two native Edge shards under one matrix job, offline Jolpica proxy checks, and
secret scanning. Static checks regenerate localization, Dart code and Drift
schemas. The second Edge shard also runs type, lint, formatting, contract,
content and configuration validation and a media dry run. The Android lane
builds the dev APK and checks all variant policies without release credentials.
The workflow runs offline application tests with synthetic data.

The stable `Full CI` job runs with `always()`. It requires every named lane to
have succeeded and to have been requested in full mode. It checks its checkout
SHA and tree against the plan, then verifies that both candidate-bound Edge
manifests cover the complete tracked test-file set exactly once. It rejects a
missing, empty, stale or overlapping manifest. The ordinary gate verifies
reported success and file coverage. The separate Phase 4 corpus audit records
exact case identities, outcomes and skips.

## Proposed master ruleset

On 2026-12-02 I queried repository visibility and permissions, classic branch
protection, effective rules for `master`, and rulesets including inherited
ones. The repository is public, the authenticated owner has admin access,
`master` returned `protected: false`, the classic endpoint returned HTTP 404
(`Branch not protected`), and both rules queries returned empty lists. GitHub
supports branch rulesets for public personal repositories. [Available rules](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/available-rules-for-rulesets)

Proposed repository ruleset for owner approval, with the settings below
expressed using [GitHub's repository ruleset schema](https://docs.github.com/en/rest/repos/rules#create-a-repository-ruleset):

```json
{
  "name": "Master pull requests and Full CI",
  "target": "branch",
  "enforcement": "active",
  "bypass_actors": [],
  "conditions": { "ref_name": { "include": ["refs/heads/master"], "exclude": [] } },
  "rules": [
    { "type": "deletion" },
    { "type": "non_fast_forward" },
    {
      "type": "pull_request",
      "parameters": {
        "required_approving_review_count": 0,
        "dismiss_stale_reviews_on_push": false,
        "require_code_owner_review": false,
        "require_last_push_approval": false,
        "required_review_thread_resolution": false
      }
    },
    {
      "type": "required_status_checks",
      "parameters": {
        "strict_required_status_checks_policy": true,
        "do_not_enforce_on_create": false,
        "required_status_checks": [{ "context": "Full CI", "integration_id": 15368 }]
      }
    }
  ]
}
```

Check run `143677354784` confirms that `Full CI` is emitted by the
`github-actions` app (ID `15368`). The ruleset would require a PR with current
Full CI and preserve the owner's ability to merge their own eligible PR. It
would block direct pushes, force pushes and branch deletion, including for
the administrator. The repository currently enables merge, squash and rebase
methods. [Observed Full CI check](https://github.com/SergioArenas98/GridView_App/actions/runs/46940141187/job/143677354784)

GitHub accepts `success`, `skipped`, and `neutral` as passing required-check
conclusions. It uses test-merge-commit evidence when present and can use head
evidence otherwise. Strict mode adds a requirement that the branch be current.
The planner and aggregator attest their own checkout and artifact identity.
The eventual merge commit or rewritten commits can have different SHAs. Verify
the resulting tree and master Full CI separately. [Required-check behavior](https://docs.github.com/en/pull-requests/how-tos/merge-and-close-pull-requests/troubleshooting-required-status-checks)

### Security checks

Keep default CodeQL and repository secret scanning and push protection in place.
Default CodeQL ran both language jobs on the Phase 4 PR head, using a
GitHub-managed dynamic workflow. That setup also has a weekly schedule, and
the observed aggregate comes from `github-advanced-security` (ID `57789`).
The two successful analyses uploaded zero results while the aggregate stayed
queued. Those jobs are evidence of completed analysis, while the aggregate is
the PR scan-results status. Requiring either analysis job needs proof that it is
created on every eligible PR, including ones whose paths may yield no analysis.
Requiring the aggregate today could leave a clean PR waiting indefinitely.
GitHub's separate code-scanning ruleset can also block on pending or missing
results. Keep those checks visible and out of the initial mandatory list.
Reconsider only after testing representative PRs and incidents, including
trigger behavior, result availability and owner recovery. Scheduled scans alone
cannot supply per-candidate evidence. [Default setup](https://docs.github.com/en/code-security/concepts/code-scanning/setup-types) ·
[Scan results in PRs](https://docs.github.com/en/code-security/how-tos/manage-security-alerts/manage-code-scanning-alerts/triage-alerts-in-pull-requests) ·
[Code-scanning rules](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/available-rules-for-rulesets#require-code-scanning-results)

### Enforcement pilot and recovery

After explicit owner authorization, apply the same ruleset to one disposable
target branch or an isolated repository. Use the same `Full CI` name, expected
app, strict mode and zero reviewers. Make the workflow eligible for the pilot
base before testing. Record the effective rules, test merge SHA and tree,
check issuer, job conclusions and authenticated GitHub merge or push response
in each row. Seed the positive and negative variants with synthetic data and
diagnostic workflows that cannot reach `master` or an operational environment.

| Pilot scenario | Required GitHub observation |
| --- | --- |
| Up-to-date candidate with successful Full CI | Owner's eligible PR can merge without a second reviewer. Record the integrated tree and resulting SHA. |
| Failure, cancellation or omitted lane | Full CI is unsuccessful or missing. An attempted PR merge is rejected. Test an intentionally skipped **lane** as well as an intentionally absent aggregate. |
| Missing, failed, stale or overlapping shard evidence | Aggregator fails even if the remaining jobs are green. An attempted merge is rejected. |
| New/force-pushed head | Old evidence cannot authorize the new head. The replacement candidate needs current Full CI. |
| Advanced base or retargeted PR | Attempted merge is rejected until the head is current and the new candidate has fresh Full CI. |
| Direct push, force push, branch deletion | Authenticated owner attempts on the disposable target are rejected. Use a disposable ref even for the expected rejection. |
| Check from another source | It cannot satisfy the `github-actions` requirement. |
| Draft lifecycle | Draft is unmergeable. Transitioning to ready produces Full CI. Cover rapid ready → draft → ready on the same head with previously green Full CI. |

Recheck rules using the GitHub API after the pilot and after any separately
approved change to `master`. If an expected check is absent, confirm the PR
event, workflow path, check issuer, merge parents and concurrency cancellation
before rerunning. If the base changed, update the PR and validate that
candidate. Fix workflow errors on a PR and rerun the affected candidate. If the
gate can no longer emit valid evidence, keep merges paused and obtain explicit
owner authorization for any settings recovery. Record the effective rules
before and after recovery. Keep unconditional Full CI until GitHub enforcement
and draft lifecycle behavior are established. No remote enforcement pilot has
been authorized or executed at this stage.

## Selective rollout design

The current planner has a dormant `--allow-draft-fast` flag. Its active command
omits the flag. It diffs the candidate tree against the verified PR base tree,
with renames appearing as a deletion and an addition. A push checks the full
before/after range and ancestry. Missing, invalid or unprovable data results in
Full CI or an unsuccessful planner. The planner's classification is only a
recommendation in active CI.

| Ownership | Proposed eligible Fast lanes on a verified draft | Cross-dependencies and limits |
| --- | --- | --- |
| Reviewed prose allowlist | Planner, secret scan and `git diff --check` over the verified base-to-candidate range, plus applicable GitHub security checks | Use exact paths and inspect their readers. Phase 5 audit CSVs and other machine-consumed evidence stay Full. Verify the prose check in the rollout PR. |
| Isolated Flutter presentation | Flutter static and generated checks, complete Flutter tests, canonical golden freshness, secret scan | Flutter uses shared API fixtures, content attribution, bundled mock data, and generated outputs. Keep shared or uncertain paths Full. |
| Audited internal Edge modules | Both Edge shards and second-shard validators, secret scan | Start from the existing cache and logging roots and review imports, fixture reads, proxy call paths and build scripts. Inputs or outputs shared outside those boundaries use Full. |
| Android-only configuration | Flutter lanes, dev debug APK, all Android policies, secret scan | Flavor parsing, generated resources, manifests, backup, Firebase and release checks interact. Uncertain changes use Full. |
| Contracts, shared or generated data, locks, workflow changes, cross-area or unknown changes | Full CI | Includes OpenAPI, API fixtures, cross-layer chronology, identity seed and evidence under `docs/operations`, `content`, `config`, generated Dart/Drift, dependencies and build/release inputs. |

The dormant draft classifier currently treats broad `lib/`, `test/`, and
`drift_schemas/` paths as Flutter, and unions recognized categories. Narrow
those rules before activation. `test/support/fixtures.dart` reads Edge API
examples, and `test/settings/data_source_attribution_test.dart` reads the
curated content register. Identity test helpers and corpus scripts read
tracked and pinned seed material under `docs/operations`. The Edge automatic
update app gate can invoke the Flutter harness. These boundaries prevent a
general by-extension or by-directory classification. Use both paths on a
rename and recheck consumers when a selective file moves or is deleted.

Keep Full CI on `ready_for_review`, every subsequent ready update, master pushes
and merge groups. Route `edited` base changes to Full, and treat PR
force-push information as unproved whenever the synchronization payload does
not establish ancestry. Recheck candidate parents after each transition.
Retain the exhaustive release process in the implementation plan §15.8 and §24.

Expose selected feedback separately as `Fast CI` if the pilot supports it.
Keep `Full CI` unsuccessful for a selective run, with an explicit summary
that the draft intentionally ran selected lanes. Marking that required context
skipped or neutral could satisfy GitHub. Removing it entirely can leave an
earlier run's status visible. Check repeated ready/draft transitions, cancelled
runs and the window before new checks register, including a previous green run
on the same SHA. GitHub branch rules alone do not attest the freshness of a
PR lifecycle event for an unchanged candidate. If the pilot cannot prove the
transition behavior, defer the selective rollout.

### Trust boundary

For `pull_request` the candidate supplies workflow YAML and the Python gates.
The expected GitHub Actions app constrains the issuer, while a repository
workflow can still publish a job with the same name or change what that job
checks. Merge review must explicitly inspect workflow, action, planner,
manifest and case-selection changes, including changes to scripts these jobs
execute. Compare lane dependencies, checkout/ref and credential handling,
event triggers and all `always()` or condition expressions. Merge only the
reviewed head. Repository-level required check names do not pin workflow code.
Ruleset workflows anchored to an organization/enterprise source are a
separate capability. [Ruleset workflow scope](https://docs.github.com/en/enterprise-cloud@latest/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/available-rules-for-rulesets#require-workflows-to-pass-before-merging)

### Feedback measurements after approval

The table describes expected routing. Effective routing at the Phase 4 baseline
is Full for every row. Selective timings require an approved rollout.

| Change category | Selected checks | Full or Fast | Wait | Runner time |
| --- | --- | --- | --- | --- |
| Prose-only documentation | Planner, base-to-candidate diff check, secret scan, applicable security checks | Proposed Fast | Unmeasured | Unmeasured |
| Flutter presentation | Planner, Flutter static and complete tests, canonical goldens, secret scan | Proposed Fast | Unmeasured | Unmeasured |
| Internal Edge module | Planner, both Edge shards and validators, secret scan | Proposed Fast | Unmeasured | Unmeasured |
| Android configuration | Planner, Flutter checks, debug build and policies, secret scan | Proposed Fast | Unmeasured | Unmeasured |
| Shared API contract | All lanes and aggregate | Full | Unmeasured by route | Unmeasured by route |
| Mixed or unknown changes | All lanes and aggregate | Full | Unmeasured by route | Unmeasured by route |
| Draft-to-ready transition | Fresh Full CI for current candidate | Full | Unmeasured by transition | Unmeasured by transition |

After approval, time each route from event and Actions registration to its
visible feedback. Record runner seconds, selected checks, cache state and the
candidate tree. A two- to four-minute draft target is plausible only for some
routes. Complete Flutter and the long Edge shard can individually use most or
all of that budget. Require profiling and dependency equivalence evidence
before introducing finer-grained selection.
