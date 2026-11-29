# Jolpica development worktree closure audit — 2026-11-25

**Disposition: cleanup completed and verified on 2026-11-25.**
The owner confirms **2.0.0+9 is already published on Google Play**; code-8
records are historical and do not block closure. Authorization covers committing
the consolidated documentation, verifying preservation, removing the audited
Jolpica worktree and local branch, and recording the result. Credentials, private
backups, release artifacts, catalog evidence, other worktrees and deployed
infrastructure remain protected. No deployment, provider request, Console
operation, workflow dispatch or release modification is part of this cleanup.

## Final cleanup outcome

The 12 consolidated Markdown files were reviewed and committed on local master
as `78304c577bfbb741ff42ea38b486959e607b22de`. The owner-approved cleanup then
removed the Jolpica worktree contents, Git registration and directory, both
verified JSON worktree copies, and the local `feat/jolpica-egress-proxy` branch.
The remote branch was retained. No Git force option or broad cleanup was used.

Windows initially held the empty directory open after Git removed its contents
and registration. Gracefully closing the retired VS Code workspace (which
returned to `Gridview_project`) and stopping its local Dart MCP tooling released
the lock; the empty directory was then deleted nonrecursively. No lock remains.

Final verification confirms 38 to 37 registered worktrees, with all 36 other
linked worktrees unchanged. All 254 private archive files and 20 indexed U8
artifacts still match their recorded hashes. Both archived release copies and
main-checkout source outputs, plus the historical code-8 AAB/mapping, are
unchanged. R0 and P0 each load ten sources from the main checkout after removal.
Credentials, private backups, catalog evidence, release worktrees/artifacts and
deployed infrastructure were preserved. Neither raw U8 JSON was committed.

There is no unresolved worktree-closure blocker or release-status issue.
Previously documented evidence/custody limitations remain historical facts;
this cleanup opens no new investigation or release task. The main checkout is
ready for normal development. Documentation commits are local; nothing was
pushed. Execution and final verification records are retained in the private
archive, alongside the original audit inventory.

## Scope and Git findings

Target: sibling checkout `Gridview-jolpica-proxy`, branch
`feat/jolpica-egress-proxy`, HEAD `e295342e9e875541041755f51f08ceccf03ebe3d`.
Main checkout: `Gridview_project`; its `.git` owns the shared object database
and linked worktrees. The target's `.git` is a pointer. Never remove the main
checkout or shared Git directory during this cleanup.

The audit fetched origin. Initially local `master` was `8e13b08`, 69 commits
behind origin at `2fe5712`. It advanced independently during the audit; the
final comparison uses **local and remote master `f9e4fcff9ddefd5cb0a533d94bfc56d78a45a0cb`**.
That update includes logo/version commit `2e305af`; this audit did not make it.

| Check before consolidation | Finding |
|---|---|
| Target tracked/index changes | None; no conflicts or unmerged index entries |
| Target untracked files | Exactly `identity-u8-evidence.json` and `identity-u8-evidence-final.json` under `docs/operations/` |
| `master...HEAD` and `origin/master...HEAD` | 10 master-only commits, zero target-only commits |
| Remote Jolpica branch | `b0a8730`, four commits ahead of target; also contained in master |
| Integration | PR #111 merged at `627ff58` with ancestry preserved; PR #112/#113 fixes are on master |
| Stash | Empty |
| Target branch/HEAD reflogs | All 62 distinct recorded commits are master ancestors; no additional unmerged recovery commit found |
| Main checkout before these edits | Clean; consolidation prepared there as Markdown-only working changes |
| Ignored target files | 7,215 paths: dependencies/build caches plus local logs/evidence/tool output |

No tracked source or document is exclusive to the target relative to master.
Missing commits include catalog deadline/file-bound and instant fixes, release
documentation and the logo/version update. Do not release/deploy from the old
target just to close it. There are **38 registered worktrees**, including
detached identity/deployment and release checkouts. Only this named target was
audited comprehensively; do not bulk-prune the others.

## Permanent documentation and project files

| Knowledge/files | Permanent home and disposition |
|---|---|
| Actual production path, failures, alerts, recovery and maintenance | Consolidated in existing `docs/technical/GridView_Backend_Operations.md`; cadence/decisions remain in `docs/release/automatic-updates.md` and ADR 0028 |
| Identity authority, inventory, exports, forward recovery and current pin deadline | Existing ADRs 0029-0031, catalog runbook/admin guide and U8/U11 records; current-use notes resolve stale status |
| Proxy contract and deploy/secret-transfer guidance | Keep `services/jolpica-proxy/`, templates/tests, transport wrapper and CI on master. README separates deployed service from temporary worktree; staging instructions no longer require this branch/path |
| Application/runtime/configuration/content/tooling | Already on master: edge source, `wrangler.toml`, lockfiles, curated content, identity CLI, recovery/publication scripts, Flutter/config and CI. No code/configuration changed in consolidation |
| Reviewed seeds, approvals and correction provenance | Keep committed R0/P0 seeds, ADRs, dated U2-U11 records and tracked baseline/preservation JSON/patches |
| Documentation navigation | Operations index and workflow README now identify current operation and historical records |
| Published release and historical artifacts | Production release plan records the owner's confirmation that 2.0.0+9 is published; code-8 evidence is retained as history, with no release blocker |

The Phase 5B mock/daily-cron baseline, Phase 2 proxy preparation, initial U11
NO-GO, uncommitted-source inventories and pre-correction U8 counts are **not
current instructions**. Keep them dated for provenance, rather than copying
them into a new operating guide. Configuration proposals/approval packets
document past gates; do not apply them as today's configuration. Frozen test
APKs describe fixed snapshots, not the production automatic-update path.

## Explicit disposition of both untracked U8 JSON files

Both indexes were parsed and inspected in full, including all ten evidence
groups in each. They record synthetic local U8 tests at `027da5d`, not live
provider acceptance, remote readiness or production credentials.

| File | Bytes | SHA-256 |
|---|---:|---|
| `identity-u8-evidence.json` | 23,815 | `28fac9e53d394f5ca5ced9577520da45bc3d917248dc76dabd0de582fbe9bc39` |
| `identity-u8-evidence-final.json` | 24,269 | `6d207ed8f43d3af51b873329bb6d17610ae4c17b93445f5d6e33cae63ccb03e7` |

- **Already committed:** U8 records R0/catalog/projection hashes/counts,
  7/8/9-request comparison parity, isolation, hold/drain, forward recovery,
  export/backup boundaries, capacity limitations and the SQLite SHM defect/fix.
  Initial 43 focused/6,246 full passes are superseded by corrected 44/6,247,
  six original skips and 143 Flutter passes. U11 separately records remote
  recovery/cutover; it does not turn these tests into production evidence.
- **Sensitive/local details:** both contain Windows username/absolute Temp
  paths, persistence paths, synthetic installation/revision IDs and hashes.
  No bearer value, password, signing key or private certificate was found in
  either index. `crossCredential` is a refusal outcome, not a secret. Retain
  them privately because they are machine-specific evidence.
- **Unique provenance:** exact run UUIDs, artifact names/lengths/hashes,
  activation/export checkpoints, table inventories and timing samples are not
  reproduced wholesale in committed prose. The final index supersedes the
  earlier one for acceptance. Keep both privately with those labels; they
  are not byte-identical duplicates.
- **Verification:** all **20** referenced raw artifacts exist and match their
  byte lengths/SHA-256. Restore records embed full manifests, including the
  131-file inventory and catalog export. Original standalone manifest paths
  are missing and both cited Temp backup roots are empty. No original SQLite,
  WAL or SHM payload was recovered. This is an evidence-preservation gap, not
  a production runtime dependency. Do not describe the archive as a restorable
  131-file operational backup.

**Decision:** do not commit either JSON. The owner has approved removal of the
worktree copies after private-copy verification. They are redundant for system-behavior prose;
their unique raw provenance is preserved privately rather than destroyed.

## Private custody, credentials and release artifacts

A current-user-only archive was created outside Git:
`~/.gridview/custody/jolpica-worktree-2026-11-25/`.

- `files/` retains original relative paths for **254 files / 29,103,528 bytes**:
  both indexes, all 181 `.wrangler/u8-evidence/` records, 61 ignored test logs
  and ten other local tool/generated files. Each copy matched its source
  SHA-256. Some logs/evidence also cover historical U5-U10 work.
- `file-manifest.json`, `u8-reference-verification.json`,
  `external-temp-references.json`, `ignored-paths.txt`, `worktrees-before.txt`,
  `git-status-before.txt` and `SHA256SUMS` record inventory and limitations.
  Copy verification is not a rerun of historical tests.
- `unverified-main-build/` additionally retains the later main-checkout AAB
  (65,994,940 bytes; SHA-256
  `3fdfb504052e25569e479f1a382b1fbe1ceb4ef0944e2bf840473cae0c420fb7`)
  and mapping with a separate manifest. It is not verified as the submitted
  Play artifact. No original output was changed.

Keep these existing stores **outside Git and outside deletion scope**:

| Store | Preserve |
|---|---|
| Main checkout's ignored `android/key.properties` and referenced upload keystore | Existing signing identity; absent from target's ignored inventory. Never print/commit passwords |
| `~/.gridview/credentials/`, `~/.ssh/` | DPAPI credentials, operation markers, SSH keys and host trust |
| `~/.gridview/private/`, `~/.gridview/continuity/` | Proxy operator values and recovery/continuity knowledge |
| `~/.gridview/custody/identity-staging/`, `identity-production/` | R0/R1/R2/P0 exports, manifests, DPAPI/GnuPG copies; R1/R2/P0 portable encryption/media custody remains incomplete and R0 media evidence needs reconciliation |
| `~/.gridview/evidence/`, `~/.gridview/frozen/` | Deployment/429/AU/U11/production/release evidence, captures, private helpers, audit/checkpoints and verifier records |
| `play-release-2026-11-24/release-2.0.0-8/` under evidence | Verified final AAB, mapping, association and hashes; AAB `279659ac…d8a0d` and mapping `0c982e93…745f2` rechecked |
| Main/release checkouts and outputs | Later code-9 source/build and exact submitted bundle, mapping, build/signing logs and upload receipts |
| VPS/cloud stores | Proxy `/etc` token/config, `/opt` deployment, Caddy/TLS/DNS, Worker secrets, KV and all DO namespaces; untouched |

The owner confirms that `2.0.0+9` is correct and already published. The code-8
artifact from `2fe5712` and its old submission JSON are historical evidence,
not unresolved release work. Both historical and later release artifacts remain
preserved; no release checkout is in deletion scope. Application ID/namespace
remain `com.sejuma.gridview`; signing remains existing ignored files. No Android
versioning, signing or Play investigation is reopened and no next versionCode
is proposed.

## Remaining dependencies and discard recommendations

- **Git ancestry is required; branch/path is not.** Corpus code reads
  `027da5da59bf6b8c75a3fc432ef4fdc691772528`,
  `6d39d4821a96269a257b708bc56a922d53c8f4cd` and
  `685b57e25ca84db14a7bf91a3a816a007c9d35a8` with `git show` and ancestor checks.
  These, recovery `6a60954`, production `9535a04` and release `2fe5712` were
  verified as master ancestors. Keep full history (CI `fetch-depth: 0`); no
  squash/rewrite or source ZIP substitution for Git-based corpus generation.
  Deleting a merged branch does not remove master-reachable objects.
- **Five private historical helpers name this path:** R1 review's
  `make-approve-new.mjs` / `make-approve-new-v2.mjs`, token rotation's
  `rotate-put.ps1` / `rotate-put-v2.ps1`, and genesis's
  `ops/prepare-first-batch.sh`. Retain them as past-operation evidence; their
  retirement for reuse is recorded in the private archive handoff. Future
  equivalents must resolve a clean reviewed checkout/tooling anew. Never rerun rotation/genesis to
  validate cleanup. They were not edited.
- No matching Windows scheduled task, process command-line reference, custom
  Git hook or `core.worktree` setting was found. This bounded inspection does
  not prove absence of unsaved editor sessions/external automation; close or
  confirm those at cleanup. Repository build/deploy scripts have no executable
  dependency on the Windows directory name.
- Worker cron, default-branch monitor and VPS systemd run independently of
  this checkout. Keep their source/configuration on master. Do not execute
  proxy service decommissioning as part of worktree removal.
- Other temp/release/privacy worktrees, remote Jolpica branch and the
  recovery-drill Worker are separate objects. No blanket cleanup is authorized;
  the drill's current remote state was not checked.
- After approval and archive verification, target-only dependencies,
  `.dart_tool`, Gradle/test build caches, generated registrants/types,
  `android/local.properties` and inert modernization templates can be discarded.
  Local evidence/log copies, including both JSONs, can leave the worktree while
  the private archive stays retained. No tracked historical document is
  proposed for deletion in this consolidation.

## Approved cleanup procedure — executed

1. Review and commit **only consolidation Markdown files in the main checkout**,
   including this report. Keep raw JSON, archives, release files and secrets
   unstaged. Check the staged diff, whitespace and documentation links; integrate
   into local master before removal. No remote push is part of this cleanup.
2. Recheck refs, target status, worktree inventory and pin ancestry. Require
   zero target-only commits and no new work beyond the two approved JSONs.
   Rehash private copies and source indexes; extend preservation on any change.
   Confirm signing/release/custody stores stay outside the target and private
   helper path references are historical only, as recorded in the handoff.
   Keep all release checkouts and artifacts. The owner has resolved release
   status; no additional release investigation is required.
3. Final owner confirmation was received on 2026-11-25 for this worktree,
   both JSON worktree copies and the **local** branch. Preserve the remote
   branch; remote deletion is outside the approved procedure.
4. Close shells/editors/builds using the target. From the main checkout, run
   the following **only after steps 1-3**, with exact-path/hash checks complete.
   Do not use `git clean`, recursive shell deletion or `--force`.

   ```powershell
   $mainPath = (Resolve-Path -LiteralPath '.').Path
   if ((Split-Path -Leaf $mainPath) -cne 'Gridview_project') { throw 'Wrong checkout' }
   $targetPath = (Resolve-Path -LiteralPath '../Gridview-jolpica-proxy').Path
   $expectedPath = Join-Path (Split-Path -Parent $mainPath) 'Gridview-jolpica-proxy'
   if ($targetPath -cne $expectedPath) { throw 'Unexpected deletion target' }
   git merge-base --is-ancestor feat/jolpica-egress-proxy master
   if ($LASTEXITCODE -ne 0) { throw 'Branch not contained in master' }
   $observedStatus = @(git -C $targetPath status --short)
   if ($LASTEXITCODE -ne 0) { throw 'Cannot read target status' }
   $expectedStatus = @(
     '?? docs/operations/identity-u8-evidence-final.json',
     '?? docs/operations/identity-u8-evidence.json'
   )
   if (Compare-Object $expectedStatus $observedStatus) { throw 'Target inventory changed' }
   $archivePath = Join-Path $env:USERPROFILE '.gridview/custody/jolpica-worktree-2026-11-25/files'
   foreach ($relative in @('docs/operations/identity-u8-evidence.json', 'docs/operations/identity-u8-evidence-final.json')) {
     $sourceHash = (Get-FileHash -LiteralPath (Join-Path $targetPath $relative) -ErrorAction Stop).Hash
     $archiveHash = (Get-FileHash -LiteralPath (Join-Path $archivePath $relative) -ErrorAction Stop).Hash
     if ($sourceHash -cne $archiveHash) { throw 'Evidence archive differs' }
   }
   # Step 2 must also verify the complete archive, not just these indexes.
   # Only these two individually approved evidence-file removals follow:
   Remove-Item -LiteralPath (Join-Path $targetPath 'docs/operations/identity-u8-evidence.json')
   Remove-Item -LiteralPath (Join-Path $targetPath 'docs/operations/identity-u8-evidence-final.json')
   git worktree remove $targetPath
   if ($LASTEXITCODE -ne 0) { throw 'Removal refused; inspect, do not force' }
   git branch -d feat/jolpica-egress-proxy
   if ($LASTEXITCODE -ne 0) { throw 'Branch deletion refused; inspect, do not force' }
   git worktree list
   git status --short --branch
   ```

5. Verify the target is absent and main docs/history/pins/private manifests
   remain available. Keep all archives/release/custody stores. No cloud restart,
   deploy, secret rotation, service removal, Play operation or other-worktree
   deletion belongs in this procedure.

## Focused validation

Consolidation changes **12 Markdown files** in the main checkout. Scope and
`git diff --check` pass; all **58 local Markdown links** resolve. The cleanup
PowerShell block was syntax-checked before authorized cleanup. All **254 archived source copies**
match their manifests, and all **20 indexed evidence artifacts** match their
original lengths/hashes. Both ten-source R0/P0 corpora load successfully from
the main checkout using the retained Git pins. Before removal the target had exactly
the two original untracked JSONs and no tracked change; final verification confirms
the worktree and local branch are now absent. Historical test counts
are retained observations, not newly rerun tests. Live provider, staging,
production and Play checks are outside this documentation change.
