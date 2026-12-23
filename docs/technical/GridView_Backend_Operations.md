# GridView Backend Operations

## Current production operation (consolidated 2026-11-25)

Production automatic updates are active. This section supersedes the dated
Phase 5B provisioning/status statements below. It describes committed behavior
and the retained execution records, not a new live inspection or permission to
deploy. Detailed cadence and acceptance decisions remain in
[automatic updates](../release/automatic-updates.md); identity provenance and
cutover history remain in [U11](../operations/GridView_Identity_Catalog_U11.md).

### Environment and data path

| Environment | Committed operation |
|---|---|
| Production, `gridview-api-production` | `coordinated`, Jolpica `direct`, cron `17 * * * *` UTC |
| Staging, `gridview-api-staging` | `coordinated`, Jolpica `direct`, deliberately unscheduled (`[]`) |
| Demonstration, `gridview-api-e2e` | Isolated controlled KV source, unscheduled; no live provider |

Production and staging each retain their own KV and four SQLite Durable Object
classes: `ProviderRateLimiter`, `SeasonPublicationSequencer`,
`ReconciliationLedger`, `IdentityCatalog`. Their namespaces, installation IDs
and identity credentials must remain distinct. Both use runtime catalog
authority, discovery `off`, identity administration `read-only` and
`optional-drivers` inventory. An unmapped inventory-only driver may be omitted;
every driver required by a classification or standings must resolve. Unknown
required identities withhold the season. Never infer identities from slugs.

An hourly tick plans due observations from the ledger. Before provider traffic,
it acquires the season lease and pins the reviewed catalog context for that
run. The current pin deadline is **10 seconds per attempt**, with at most one
identical retry, within the existing 240-second coordination budget
([ADR 0031 amendment](../adr/0031-identity-review-authority-and-catalog-cutover.md#amendment-2026-11-23-pin-deadline)).
Catalog failure stops admission; it does not select bundled fallback.

The hardened HTTP client owns request reservations, pacing (3.5 seconds by
default), decoding, size limits and refusal handling. Its direct transport sends canonical Jolpica requests to
`https://api.jolpi.ca`. For rollback, the retained proxy transport forwards
authenticated GETs to the configured HTTPS origin. Caddy terminates
TLS; the Node service listens only on loopback and sends allowed paths to the
fixed Jolpica origin over IPv4. It adds no scheduler, data cache, normalization,
retry or fallback. See the [proxy contract](../../services/jolpica-proxy/README.md).
The VPS copy runs from `/opt/gridview-jolpica-proxy`; the Windows development
worktree is not its runtime directory.

Validated observations pass mapping, reconciliation/settling, whole-season
publishability, no-change and intent gates, D14-D16 protections and sequencer
prepare/finalize. The public API keeps the last committed release until
finalize. The Flutter app renders Drift data immediately and revalidates expired
data on launch/resume; the backend cron does not push results into a closed app.
Only race results are supported in 2.0.0; the full weekend schedule does not
imply qualifying, practice or sprint results.

Polling begins on the first hourly tick at/after scheduled race start +90 min,
continues hourly through +10 h 30 min, then backs off to +15 h, +24 h and daily
to day 14. Inside the initial window a first result normally needs two matching
observations; the last check and later checks can publish the first result
immediately. This reduces transient short results but does not prove field
completeness. Calendar, standings and inventory cadence and correction rules
are specified in automatic updates §§2-3. A nothing-due tick sends no requests.

### Failures, alerts and first response

| Signal | Required response |
|---|---|
| Provider 429 | Preserve refusal facts and `Retry-After`. The limiter holds every Jolpica caller for 60 s to 6 h; later reservations defer without sending. Do not reset holds or repeatedly probe. |
| Proxy 502/503/504, timeout, TLS/auth failure | Inspect Node/Caddy service health and sanitized failure events. `X-GridView-Proxy-Error` distinguishes proxy failures; only upstream produces 429. No automatic direct fallback. |
| Incomplete/invalid payload, missing required identity | Keep the last release; inspect the observation and reviewed identity evidence. Follow the identity review/validation/activation procedure for a correction. |
| Staged post-settlement correction or publication guard refusal | The whole season can remain withheld. Inspect reconciliation state; use operator verification/disposition under the runbook. Never clear a block to force publication. |
| Uncertain publish/admin response | Inspect the original operation receipt, ledger publishing disposition and sequencer transition. Timeout is not proof of failure; do not invent a new mutation ID. |

The public monitor in `.github/workflows/automation-monitor.yml` runs from the
default branch hourly at **:47 UTC**, with production heartbeat checks on and
simulation off. It reads status/calendar/the pending event without secrets or
provider traffic; it flags a missing/older-than-3 h heartbeat, missing results
after 12 h, or unavailable public resources. A passing public API alone does
not establish that automatic updates are healthy. Intentionally stopped
staging can have a stale heartbeat; never restart it to make a check green.

The product owner handles GitHub failure-email alerts and staged corrections.
The retained 2026-11-24 manual production drill records owner-confirmed email
receipt; this does not establish scheduled-email delivery. GitHub delays and
automatic disabling after inactivity remain limitations. Check the scheduled
workflow is enabled during the monthly billing review. Diagnosis uses persisted
`sync.coordinated.observation`, heartbeat failures, `reconciliation.attention`
and `publication.*` events. Production invocation logs and traces are disabled;
ordinary successful public requests are not logged. Retain necessary incident
evidence privately before the recorded seven-day log retention expires.

### Maintenance and recovery

- For an emergency transport rollback, stop manual provider traffic and record
  the failure. From `services/edge-api`, run
  `npm exec -- wrangler rollback <verified-proxy-version> --env <environment>`.
  Verify the target is at 100%, still selects `proxy`, and has its original
  bindings. Independently confirm the schedule is empty in staging or
  `17 * * * *` in production and check public status and published data.
  Preserve limiter holds and reconciliation state. If version rollback is
  unavailable, deploy a reviewed, current revision with only the target's
  transport restored to `proxy`. Reconcile that environment in Git before the
  next deployment.

- Keep the proxy service, DNS/TLS renewal, Node/OS updates and restricted
  SSH/firewall under the private operator procedure. Use loopback `/healthz`
  for process health; public health is blocked and local health never calls
  Jolpica or proves provider authentication. Preserve redaction and disabled
  access logs. Provider diagnostics consume budget and need a bounded plan.
- Staging and production have separate limiter objects and may share a
  Jolpica quota under `workers.dev`. They share the VPS outbound IP in proxy
  mode. Before any staging or manual provider run, coordinate traffic and
  existing holds with production.
- For an authorized stop, set the target environment's cron to `[]` and deploy
  its triggers. Schedules are separate from Worker versions. To withhold
  publication use the reconciliation hold and drain/inspect active work; a
  hold alone does not stop every already admitted operation.
- Manual batch fallback needs an authorized forward deployment with
  `PROVIDER_MODE=none`, retaining all classes/bindings, plus a fresh reviewed
  v2 batch from the verified export of that installation. In `coordinated`
  mode ingest refuses with `provider-mode-coordinated`. Do not repeat genesis.
- Bad publication recovery uses a hold, guarded rollback/republication and
  explicit release of the hold. Code rollback does not restore DO data or
  schedules. Never remove/rename a deployed class or deploy an old build that
  lacks current exports. Runtime-only identity history requires a compatible
  forward reader and preserved public identity references.
- A catalog revision export is **not** an operational backup. The U11 G5
  recovery drill reconciles catalog/ledger/sequencer PITR, KV and external
  audit/checkpoints. Retain exports, hashes, DPAPI copies and separately verified
  portable copies under `~/.gridview/custody/`. R1/R2/production P0 portable
  encryption/removable-media custody is still pending in the inspected local
  records. Never claim U8's synthetic cold copy substitutes for this recovery.
  As recorded in U11 Addendum M, capture compatible checkpoints together,
  then restore catalog, ledger, sequencer and KV in that order under containment;
  this is not one atomic backup. Restore/restart requires an explicitly enabled
  recovery gate, absent from committed environment configuration. The KV tool
  refuses source/committed namespaces; its isolated drill is not permission or
  a ready command for restoring production in place.
- Season rollover and new datasets require reviewed calendar/identity content,
  mappings, provenance and validation; cron does not curate the next season.
  The 2027 work and history-independent catalog pin performance remain open;
  see [Season 2027 alongside 2026](#season-2027-alongside-2026).

### Season 2027 alongside 2026

**Prepared 2026-12-22, not executed.** Every deployment, import, genesis and
publication below needs its own authorization. Finish staging before production.
Steps 2 to 4 were rehearsed on staging on 2026-12-23 with made-up 2027 content
and a separate scratch catalog, then undone; see
[the record](../operations/season-2027-content/staging-rehearsal-2026-12-23.md).

**What stays separate and what does not.** Releases, sequencer state, ledger
and lease are per season, so `/v1/seasons/2026/...` keeps serving 2026
throughout. Two things are global:

- `meta:current-season`. **The first committed 2027 publication moves it to
  2027.** From then on the `current` aliases serve 2027 and the hourly cron
  updates 2027 only. 2026 stays readable but no longer updates by itself.
- The Jolpica rate limiter and holds, shared by both seasons' runs.

So do not publish 2027 until 2026's last corrections have settled and the
owner accepts the switch. A later committed 2026 publication moves the pointer
**back** to 2026.

**1. Reviewed content (one PR, no remote change).** Capture the 2027 Jolpica
calendar and inventories, with the circuit history of every listed circuit, in
the format of the 2026-12-20 capture. Build the content from it, in
`services/edge-api`:

```sh
node scripts/identity/season-content.mjs --season 2027 \
  --dataset <YYYY.MM.DD.N> --capture <capture root> --out <new folder>
```

It sends nothing and writes only the new folder. `approval.md` there is the one
list to approve: linked drivers, teams, circuits, calendar and added registry
rows. New drivers, and known drivers whose name or birth date changed, are
listed apart for individual review. If it lists questions first (exit code 2),
answer them in a `--decisions` file and run it again. After the owner approves
the list's digest, run it with `--approve <digest>`: only then are the files
`curated`, and any change since gives another digest. Then:

- copy the generated files over `content/`. They cover the mappings, evidence,
  metadata, display names and the new circuit and event rows. Fill the manual
  fields from the templates in
  [`season-2027-content/`](../operations/season-2027-content/README.md), which
  lists every one of them;
- delete the staged `*.development.json` files whose rows are now published;
- commit the generated `values.json` under `docs/operations/` and add 2027 to
  `pinnedSeasons` in `scripts/identity/jolpica-content-files.mjs`. Then
  `node scripts/identity/jolpica-content.mjs` must exit 0: it checks each
  season against its own capture, and each shared registry row against the
  first season that uses it;
- add 2027 to `src/content/bundled-seasons.ts` and `source-spec.json`, and add
  its reviewed corpus profile (its counts are at the end of `approval.md`). Each
  profile counts only the circuits and events its own season maps, so 2026
  keeps its `datasetVersion`, profile and output. A registry row that no
  bundled season maps is refused, so move the rows in the same change as the
  2027 mappings that use them.

The import then links every returning driver; a mismatch refuses it (ADR 0031,
amendment 2026-12-22). Each new driver needs its own candidate review after it.

**2. Identity catalog.** Import, review, validate and activate the base import
in the target installation
([identity runbook](../operations/GridView_Identity_Catalog_Runbook.md)). Check
the export size against its 4 MiB limit first. Two things to know:

- **The Worker with 2027 bundled refuses the catalog active until then**
  (`unsupported-runtime-base`), so every 2026 run fails between the deployment
  of step 1's code and the activation. Published data keeps being served. Do the
  deployment, import, validation and activation between two hourly ticks. The
  same rule makes activation forward-only: a Worker built before the 2027
  content refuses the new catalog.
- `curatedImportTargets` in `scripts/identity/curated-base-import.ts` still pins
  the revisions that were active before the 2026-12-20 import. Update the
  parent of each environment in the content PR, or the builder stops.

**3. Configuration.** Add 2027, never replace 2026:

| Environment | `SEASON_PUBLICATION_CUTOVER_CONTROL` | `SEASON_BATCH_INGEST` |
|---|---|---|
| Staging | `activate:2026,genesis:2027` | `2026,2027` |
| Production | `genesis:2026,genesis:2027` | `2026,2027` |

Deploy it together with step 1's code. A `SEASON_BATCH_INGEST` that names an
unbundled season refuses **every** batch, 2026 included
(`ingest-misconfigured`); in production every listed season also needs its own
`genesis:` item (`genesis-control-required`). A Worker built before list
support treats a control list as malformed and answers 500, so never deploy
older code with these values. `wrangler rollback` restores the old values with
the old code.

**4. Genesis.** Check that `GET .../cutover/status?season=2027` answers
`uninitialized` with phase `genesis`, and that 2026 still serves. Then send one
`POST .../cutover/genesis` with
`{ "season": 2027, "genesisIdentity": "<recorded id>", "confirmGenesis": true }`.
It records 2027 with no release: `/v1/seasons/2027` answers
`503 SNAPSHOT_NOT_READY`, and nothing about 2026 or `current` changes. If the
answer is lost, read the status before repeating the identical request.

**5. First publication (this activates 2027).** A genesis season has no
separate `activate:` request; that phase is only for a seeded season. The cron
follows the current season, so it never makes 2027's first release. Use one of:

- under `coordinated`: `POST /internal/admin/sync/full?season=2027`;
- under `none`: a reviewed batch with `expectedActiveVersion: null`
  (`coordinated` refuses batches).

**6. Verify.** 2027 status is `active`; `/v1/seasons/2027` and `current` answer
2027; `/v1/seasons/2026` is unchanged; the next cron tick reports season 2027.

**Stopping.** Before step 5, redeploy the previous configuration: 2027 stays a
season with no release. To remove the genesis record as well, take a recovery
bookmark of the 2027 sequencer object before step 4 and restore it (rehearsed on
staging 2026-12-23; needs a temporary deployment with
`RECOVERY_RESTORE = "enabled"`). Do not restore the live catalog this way. After step 5 the first release cannot be rolled back;
place a reconciliation hold on 2027 and fix forward. Returning `current` to
2026 needs a new committed 2026 publication; an unchanged run publishes none.

Tooling and CI use repository-relative paths, Flutter `.fvmrc`, Node 22 and
npm 10.9.9. Identity corpus generation additionally requires full Git history:
retain its pinned commits and merge ancestry; see the
[closure audit](../operations/2026-11-25-jolpica-worktree-closure-audit.md).
Neither deleting a Windows worktree nor deleting a merged branch decommissions
the proxy, stops cloud schedules or changes an already uploaded Play artifact.

## Historical Phase 5B operational baseline

The sections below retain the original staging model and subsequent design
records. For current mode, cron, secrets, catalog deadlines and production
status use the consolidated section above and the dated U11/release records.

## Local Commands

The edge toolchain is Node 22 and **npm 10.9.9** - the exact version
`services/edge-api/package-lock.json` was resolved under, declared as
`packageManager` in `package.json` and installed and asserted by the CI edge job
before `npm ci`. Regenerate the lockfile only with
`npx --yes npm@10.9.9 install --package-lock-only`; see
`services/edge-api/README.md` for why npm 11 must not be used.

```text
cd services/edge-api
npm install
cp .dev.vars.example .dev.vars
npm run typecheck
npm run lint
npm run format
npm test
npm run validate
npm run dev
```

No local command provisions Cloudflare resources or deploys a Worker.

## Staging (Phase 5B)

The edge API is deployed to Cloudflare Workers staging:

- Worker `gridview-api-staging` at
  `https://gridview-api-staging.sejuma18.workers.dev` (`workers_dev`, no custom
  domain or route).
- KV namespace `gridview-snapshots-staging`
  (`1d0fb55486a745a1ad12e03d9f04942b`) bound as `GRIDVIEW_DATA`.
- `ENVIRONMENT = staging`, `PROVIDER_MODE = mock` (deterministic mock provider,
  no live Formula 1 source), `PUBLIC_BASE_URL` set for scheduled purge.
- Cron `17 3 * * *` (03:17 **UTC** daily; Cloudflare crons are always UTC).
- Observability enabled with persisted logs.
- Durable Object bindings `SEASON_PUBLICATION_SEQUENCER` and
  `PROVIDER_RATE_LIMITER`, both first provisioned by the 2026-09-12 deployment
  (version `985115b7-abb3-4346-8845-d8ff41c80cf6`). Since 2026-09-15 (version
  `cccdcf11-0eb0-44cf-8854-1ceb0eb30e2c`) the sequencer is looked up, and since
  the 2026-09-16 activation (version `c297d260-c81b-4110-bdf2-7572e1206af3`) it
  is authoritative for season 2026; the rate limiter still is not looked up at
  all — see
  [Staging cutover preparation](#staging-cutover-preparation-adr-0025-d12--provisioned-still-disabled)
  and [Outbound pacing](#outbound-pacing-and-the-hardened-boundary).
- The single required secret is `ADMIN_TOKEN`, set with
  `wrangler secret put ADMIN_TOKEN --env staging` (interactive; never committed,
  printed or passed as a CLI argument).

Deploy is a normal `wrangler deploy --env staging`, except that one changing the
live `SEASON_PUBLICATION_CUTOVER_CONTROL` or `SEASON_PUBLICATION_AUTHORITY` is
cutover-sensitive and never routine (runbook section 6). Since the 2026-09-16
activation-phase deployment, `master` and live staging both carry
`activate:2026` with `sequencer`, so a staging deploy of `master` is ordinary
under that gate again; any deploy that changes or omits either value stays
cutover-sensitive. Run Wrangler as `npm exec -- wrangler …`, or
as `npm.cmd exec -- wrangler …` in Windows PowerShell (runbook, opening
notes). A non-deploying
`wrangler deploy --dry-run --env staging` bundles and resolves bindings without
uploading. Temporary mock seeding variables
(`MOCK_PROVIDER_SOURCE_UPDATED_AT`, `MOCK_PROVIDER_CONTENT_VERSION`) are used only
to make the first published release deterministic and must never be committed as
permanent `[env.staging.vars]`. Full procedure and verification:
`../operations/GridView_Staging_Edge_Runbook.md`.

Production is not deployed in Phase 5B — no production Worker, KV, custom domain
or DNS route exists.

## Administrative Authorization

Administration uses an injected `ADMIN_TOKEN`. Locally it lives in `.dev.vars`;
in staging it is a Cloudflare Worker secret. It is never committed. Authorization
is:

```text
Authorization: Bearer <ADMIN_TOKEN>
```

Missing and invalid tokens return the same generic unauthorized shape. Public
routes do not expose CORS behavior for internal routes.

Cloudflare Access remains a Phase 5B+ hardening option.

## Internal Routes

- `POST /internal/admin/sync/full`
- `POST /internal/admin/sync/resource`
- `POST /internal/admin/rebuild/home`
- `POST /internal/admin/rollback`
- `POST /internal/admin/cache/purge`
- `GET /internal/admin/quota`
- `GET /internal/admin/sync/status`
- `GET /internal/admin/publication/cutover/status`
- `POST /internal/admin/publication/cutover/seed`
- `POST /internal/admin/publication/cutover/activate`
- `POST /internal/admin/publication/cutover/genesis`
- `GET /internal/admin/publication/standings-predecessor`
- `GET /internal/admin/reconciliation`
- `POST /internal/admin/reconciliation/hold`
- `POST /internal/admin/reconciliation/release-hold`
- `POST /internal/admin/reconciliation/clear-block`
- `POST /internal/admin/reconciliation/disposition`
- `POST /internal/admin/reconciliation/verification`
- `POST /internal/admin/provider/jolpica/egress-identity`: staging and `coordinated` only. It sends one `GET https://api.jolpi.ca/test/` through the coordinated runtime's limiter and hold. It writes nothing, and answers closed facts about the address Jolpica F1 saw (2026-11-05 investigation).
- `POST /internal/admin/provider/jolpica/calendar-once?season=YYYY`: staging and `coordinated` only. It sends one `GET https://api.jolpi.ca/ergast/f1/{season}/races/?limit=100` (the first request of every run) through the same limiter and hold, then stops: no other resource, and no change to the ledger, releases, KV or public data, so never a publication. Like any provider request it counts against the rate limiter, and a `429` persists the limiter's existing upstream hold as intended (at least 60 s, longer under `Retry-After`). It answers closed facts (status, cache status, colo, ray, race count; for a 429 the refusal layer and fingerprint) for comparison with the GitHub runner's `calendar-once` measurement (2026-11-05).

- `POST /internal/admin/media/republish?season=YYYY`: curated media republication (ADR 0032 D12). Sequencer-active seasons only; the season is required. It republishes the active release's sporting documents verbatim with the Worker's bundled `media` document, at the active release's own ordering input, and contacts no provider. `skipped: idempotent` when the active `media` document already equals the bundle's. Refused with `media-bundle-behind`, `curated-metadata-mismatch` or `no-active-version` before any write. 200 when applied or skipped, 409 otherwise.
- `GET /internal/admin/media/drift[?season=YYYY]`: read-only. Per season, whether the active release's `media` document equals the bundle's (`needsRepublication`), both catalog versions and whether the bundle is behind the active catalog. A withdrawal or correction is complete only when no season needs republication.

No state-changing route uses `GET`. None of these appears in the public
OpenAPI document, and every response is `Cache-Control: no-store`.

**Season media runbook prerequisites (ADR 0032 D6, M4).**

- Changing media is a curated-content change: edit `content/media/`, append the
  superseded `catalogVersion` to the catalog file's `previousCatalogVersions`,
  merge, deploy the Worker, then run `media/republish` for every season the
  drift report lists. Ordinary publications converge the same way, later.
- A Worker built from an older bundle cannot replace a newer published catalog:
  ordinary publication holds the active catalog (log
  `publication.media.held`, cause `bundle-behind`) and republication refuses.
  Recovery is redeploying current code. Do not roll the Worker code back across
  M4 while a withdrawal or correction is in force: pre-M4 code serves no media
  route and its publications carry no `media` document, so clients get 404 and
  keep withdrawn rows, and the published catalog the safeguard compares against
  is lost. Recovery is redeploying current code and republishing every season.
- An expired or withdrawn permission is never newly published (cause
  `rights-not-current`); an already-published catalog that contains it must be
  withdrawn through the procedure above.

The three `publication/cutover` routes are the staging cutover preparation
surface (ADR 0025 D12). They are **disabled by default** and refuse every
operation while `SEASON_PUBLICATION_CUTOVER_CONTROL` is unset or
`SEASON_PUBLICATION_AUTHORITY` is not `sequencer` — which is what development
and production leave them as. Live staging has carried season 2026's seed
phase since 2026-09-12 and `sequencer` since 2026-09-15 (version
`cccdcf11-…`), and the seed committed season 2026 as `seeded` there on
2026-09-15. Since 2026-09-16 live staging carries `activate:2026` (version
`c297d260-…`), and one authenticated activation request committed the
`seeded → active` transition that day. A further seed is now refused with
`phase-not-permitted`, and an identical activation retry returns
`already-active` — see
[Staging cutover preparation](#staging-cutover-preparation-adr-0025-d12--provisioned-still-disabled).

`POST /internal/admin/publication/cutover/genesis` (added 2026-10-20, not
deployed) is the production genesis of ADR 0025 D12, "Amendment (2026-10-20)".
It takes `{ season, genesisIdentity, confirmGenesis: true }`. It runs only under
`SEASON_PUBLICATION_CUTOVER_CONTROL = "genesis:<season>"` with the
`sequencer` authority, in production or staging, and only for a season with no
legacy pointer and no sequencer state. It records the season as `genesis`:
authoritative, with no release. The season's public reads answer
`503 SNAPSHOT_NOT_READY` until its first guarded season batch
(`expectedActiveVersion: null`) commits, or, under `coordinated`, its first
automatic run publishes. Production and the demonstration Worker commit
`genesis:2026`; staging's season was born by the seed and activation.

## Synchronization Flow

```text
scheduled/manual trigger
  -> read sync state + quota state
  -> calculate due jobs
  -> skip provider if no job is due
  -> call mock provider for due jobs
  -> generate complete public snapshot set
  -> validate and publish through the versioned publisher
  -> record sync/quota state
```

> **Design note (Phase 9B-6b, integrated in code, disabled by default).**
> [ADR 0025](../adr/0025-season-publication-authority-and-rollback-republication.md)
> authorizes routing this flow's final publish step through one
> `SeasonPublicationSequencer` Durable Object per season instead of writing
> `active:{season}` directly. As of 2026-09-08 that path exists in code
> (`SequencedPublicationService`), selected by a `PublicationAuthorityMode`
> composition boundary read from `SEASON_PUBLICATION_AUTHORITY`. Both the
> cron-triggered `scheduled` handler and the manual
> `/internal/admin/sync/full`/`/internal/admin/sync/resource` path call the
> **same** composed publisher, so when the mode is `sequencer` they call the
> same sequencer for the same season — which is what closes the
> two-unserialized-callers gap recorded in
> [ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md)'s
> D1.10 note. **The mode is `legacy` by default, and only live staging sets it
> otherwise** (since 2026-09-15). There, `SequencedPublicationService` still
> delegates to `SnapshotPublisher` for every season that is not `active`.
> Since the 2026-09-16 activation, staging season 2026 **is** `active`, so its
> publication and rollback run through the sequencer and write no legacy
> pointer, while every other season still writes `active:{season}` as described
> below. If an operator does set the
> mode to `sequencer` and no sequencer binding is reachable, the composition
> **fails closed** rather than reverting to `SnapshotPublisher`: publication,
> rollback and the operator cache purge each return their bounded
> `sequencer-authority-unavailable` outcome, public reads return the bounded
> `503`, and no legacy pointer is read or written on any path — scheduled,
> admin or public. An absent or unrecognised value is a different case and
> keeps the default-off legacy behaviour exactly. Nothing is activated until
> the staging provisioning + cutover gated by ADR 0025 D12 "Activation
> boundary" and
> [`GridView_Implementation_Plan.md`](GridView_Implementation_Plan.md)
> §14.0.11 is separately authorized — of which only the **repository-side
> preparation** exists as of 2026-09-10: a declared staging binding, a
> default-off cutover control and an authenticated operator runner, with
> nothing deployed, provisioned, seeded or activated.
>
> **Staging provisioning (2026-09-12) supersedes the deployment statements at
> the end of the paragraph above**, which were true when written and remain the
> 2026-09-10 record, not a description of current state. Staging provisioning
> completed in version `985115b7-abb3-4346-8845-d8ff41c80cf6`, which
> provisioned and bound **both** Durable Object bindings,
> `SEASON_PUBLICATION_SEQUENCER` and `PROVIDER_RATE_LIMITER`. Provisioning did
> not enable publication authority: `SEASON_PUBLICATION_AUTHORITY` remains
> unset, so the mode is still `legacy`. `SEASON_PUBLICATION_CUTOVER_CONTROL`
> remained unset in that deployed version; a later, separately authorized
> `wrangler deploy --env staging` (2026-09-12) has since deployed
> `seed:2026` for `env.staging`, replacing that version with
> `00012c06-6c09-4b2f-b24c-02d6e51ec08d` at 100% traffic and closing season
> 2026's admission — see
> [Staging cutover preparation](#staging-cutover-preparation-adr-0025-d12--provisioned-still-disabled)
> for the season-2026 admission closure. Activation still waits on operator
> checkpoint construction and approval, the seed and a separately authorized
> activation (*superseded 2026-09-15: the checkpoint is approved and season
> 2026 is seeded, so only the activation remains — see the same section*)
> (*superseded again 2026-09-16: the activation-phase configuration is
> deployed, season 2026 is activated and authoritative, and the
> post-activation verification has passed*); a production-readiness assessment
> and any production decision are later boundaries. See
> [Staging cutover preparation](#staging-cutover-preparation-adr-0025-d12--provisioned-still-disabled)
> for the current state.
>
> When the mode *is* selected, the Integration slice raises these bounded
> operational events (ADR 0025 D11):
> `publication.sequencer.committed` / `.rejected` / `.superseded`,
> `publication.sequencer.candidate_cleanup`, `rollback.sequencer.provenance`
> (a bounded provenance classification) and `rollback.sequencer.rejected`.
> Each carries only `season`, the candidate `releaseVersion`, a bounded
> outcome/reason and a bounded classification — never a stored ordering value,
> a document body or a storage key.

Policy categories:

- `season-calendar`
- `event-schedule`
- `profiles`
- `standings`
- `results`
- `home-rebuild`

GridView v1 is not a live-timing product; no second-by-second refresh behavior
is implemented.

## Quota Behavior

The internal quota model is **per source** and holds an extensible collection
of the windows that source actually publishes, plus last provider
success/failure, retry-after, usage by job category and a derived warning
level. OpenF1 publishes per-second and per-minute limits; Jolpica publishes
per-second and per-hour limits; neither publishes a daily figure, so no daily
bucket is modelled. The mock provider's limits are explicitly test-only.

Every count is a **GridView-local counter** derived from each project's
published limits. Neither adopted source returns rate-limit headers
([GridView_Provider_Evaluation.md](GridView_Provider_Evaluation.md) §8.6), so
nothing is read from a response.

Records are stored under `quota:provider:<sourceId>`, and a write whose state
names a different source than its key is rejected rather than relabelled.
`GET /internal/admin/quota` returns `data.sources`, keyed by canonical source
id, with `null` for any source that has no modelled state. There is no
source-neutral quota object, because there is no longer a single quota.

The pre-Phase-9B-1 global `quota:provider` record is read as a narrow fallback
for the **mock** source only. Its daily and per-minute figures are discarded
rather than reinterpreted as a limit any source publishes, and **its warning
level is discarded with them** — that level was derived from those figures, so
it cannot outlive them; carrying a legacy `critical` forward would skip every
job forever, since skipping means no provider attempt and no attempt means the
fallback is never replaced. The migrated level is `unknown` until the first
attempt evaluates one from policy-backed windows. Last provider success and
failure, usage by job category and `Retry-After` do survive: an active
`Retry-After` is a provider instruction and still blocks the next request,
while an expired one blocks nothing. The legacy record is never written again
and never deleted automatically.

Warning levels follow [GridView_Backend_Scheme.md](GridView_Backend_Scheme.md)
§16.1: sustained windows escalate at 30%, 15% and 5% remaining; a burst window
reaching zero once is normal pacing pressure and does not escalate, while
repeated burst saturation stays observable; a provider rate-limit rejection is
critical and preserves `Retry-After`.

### Refreshed before scheduling

Warning level, window usage and `Retry-After` are all **time-dependent** but
persisted, so the stored state is refreshed against the current source policy
and clock **before any scheduler gate reads it**. The refresh rolls expired
windows forward, clears an expired `Retry-After` and re-derives the warning
level. It consumes no quota, makes no provider request, increments no usage
counter, touches no request metric, and is pure and deterministic under a fixed
clock.

This is what stops a source freezing permanently. Only a provider attempt used
to roll a window over, but a stored `critical` blocked the scheduler from
making one, so the state that caused the block was the only thing that could
have cleared it. A level with no current cause is now removed, while a
genuinely current one is retained and still blocks. The refreshed state is
persisted whenever it differs from what was stored, **even when no job runs**,
so the admin quota surface cannot keep reporting an expired critical state.

### Scheduled versus manual behaviour

| Condition | Scheduled | Protected manual recovery |
|---|---|---|
| Active `Retry-After` | Blocked | **Blocked** — a direct provider instruction binds both |
| Current `critical`, reserve has capacity | Blocked | **Allowed**, spending the reserve |
| Current `critical`, reserve exhausted | Blocked | Blocked |
| `high` | Low-priority jobs (`profiles`, `home-rebuild`) skipped | Same |

§16.1 reserves part of the **longest sustained window** — Jolpica's hour,
OpenF1's minute — for manual recovery. Capacity no operation can reach is not
reserved capacity, so an explicit operator run may spend it while it lasts, and
is refused once that window has zero remaining. Manual recovery is a typed
planning input driven by `SyncRequest.trigger`, not inferred from a forced job
list. Every manual trigger arrives through the admin-authenticated router;
there is no public synchronization route, and public reads never consume
provider quota.

### Outbound pacing and the hardened boundary

Phase 9B-2 added the per-provider rate limiter and the hardened outbound HTTP
boundary ([ADR 0021](../adr/0021-hardened-provider-boundary-and-durable-object-rate-limiter.md)).
**No provider request is sent**; what exists is the seam every adapter must
use. *(2026-09-24: only dormant, fixture-tested Jolpica ports use it, in tests;
none is registered or reachable from the Worker.)*

Pacing is a **Cloudflare Durable Object, one identity per real source**
(`jolpica`, `openf1`), reached with `idFromName(sourceId)`, so the budget is
global rather than per isolate or per Cloudflare location. It reserves across
every published window at once, all-or-nothing, and answers immediately - it
never sleeps or holds a request waiting for capacity. A deferral carries a
deterministic `retryAt`; acting on it is **G5 event-aware scheduling, which
remains open**.

Fail-closed everywhere: if the binding is absent - as it is in production,
which has never been deployed - or the object or its storage fails, the
reservation resolves to `unavailable` and **no request is issued**. A storage
failure is absorbed inside the object rather than thrown, because an exception
escaping the serialized section would terminate and reset the shared limiter
for every caller.

Staging's namespace exists - the 2026-09-12 deployment provisioned it - but
nothing reserves through it: no registered adapter exists and no production
module constructs the hardened client. What keeps staging off the network is
`PROVIDER_MODE = mock` plus the absence of any live adapter, not this binding.

Persisted limiter state distinguishes **absent** from **invalid**. A missing
record means a genuinely new source and starts with full capacity. A record
that exists but is unusable - written for another source, or holding anything
that is not a finite, non-negative integer millisecond - blocks that source
with a bounded `state-corrupt` reason: no reservation is granted and no request
is issued. The limiter never restores capacity by guessing what invalid data
meant, and it never repairs, deletes, resets or relabels the record. The source
stays blocked until the state is fixed out of band; there is deliberately no
automatic recovery and no administrative repair route.

Cancellation is handled at two distinct points. A caller already cancelled when
the request is entered **reserves nothing**: there is no live request to acquire
capacity for, and reserving first would spend the single global per-source
budget on something that will never be sent. A caller that cancels **while the
reservation is in flight** keeps the granted slot, because releasing it would
race. Neither sends a request, so neither is an attempted provider request.

**A reservation is not a provider attempt.** A locally deferred or
limiter-unavailable outcome means nothing left GridView, so it increments no
request ledger, no quota usage and no provider success or failure timestamp. An
upstream HTTP 429 is the opposite: a request was attempted and rate-limited,
and it is accounted as such.

### Multi-source coordination

Phase 9B-4 added the coordination seam above the adapters
([ADR 0023](../adr/0023-multi-source-provider-coordination.md)). **No provider
adapter exists, no port is registered in production wiring and no provider
request is possible**; what exists is the mechanism a future pair of adapters
will be driven through, and the mock provider still serves the synchronization
path unchanged.

An operator reading a coordination run sees, per resource: which sources were
considered, which one was selected and under which declared role, whether each
source's request was actually attempted, and a bounded closed reason when it
was not. Jolpica is the `reconciled` source and OpenF1 the `provisional` one;
selection consults the declared role and nothing else, so provisional data can
never overwrite reconciled data, and a provisional candidate is only ever
returned for a resource OpenF1 is capable of serving.

**OpenF1 is skipped, and that is the expected steady state.** Eligibility is an
already-decided input, not something the coordinator calculates, and **no
maximum-session-duration bound is recorded anywhere in the repository**. A
skipped source performs no reservation, issues no request and increments no
attempted-request accounting, so `source-locked` in a coordination log is
normal rather than an incident.

**Partial coordination does not publish.** The coordinator never writes an
active pointer. A completed run whose every planned resource produced a
candidate is assembled into one complete season and handed to the existing
publisher exactly once; anything else - a cancelled run, a rejected plan, an
unavailable resource, a missing required resource, a calendar round without a
race classification - is withheld with a bounded reason, and the previous
active release keeps serving. A publisher failure is not retried or
compensated, so last-known-good survives it too.

> **Note 2026-09-27.** "The existing publisher" is now the guarded sequenced
> publication, never `SnapshotPublisher` (ADR 0023 D11, amended; Implementation
> Plan §14.0.27). A coordinated candidate is compared with the authoritative
> release (ADR 0026 D14, D15) and bound to it in sequencer `prepare` (D16). A
> season without active sequencer authority fails as
> `guard-authority-not-sequenced`, with no legacy fallback. The coordinated
> path is still dormant: nothing constructs or runs it.

`retryAt` on a deferred contribution is carried as **data only**. Acting on it
is **G5 event-aware scheduling, which remains open**, and no persisted
provenance or provisional/reconciled record state exists - that is **G9**,
which also remains open.

**A plan is untrusted input.** The coordinator validates the plan object itself
before anything runs: closed root shape, a season bounded to the supported
domain, `resources` required to be an actual array and read by index rather
than through a caller-reachable iterator, and every reflection and property
access inside containment. A malformed or hostile plan - a throwing `ownKeys`
trap, a throwing getter, a non-iterable `resources`, a symbol-keyed or
prototype-borne field on an entry - becomes a bounded `plan-rejected` run with
no port call, no accounting and no hostile detail in any log line. A plan whose
season could never be read reports `season: 0`, outside the supported domain
and therefore unambiguous.

**`SnapshotValidator` is structural, not a deep contract validator.** It checks
snapshot metadata, the required top-level shape of each document and provider
neutrality of the body. It does not validate a driver's fields, a standing's
points or any other per-field contract detail. Deep normalized-contract
validation is an **adapter** responsibility, and a real Jolpica or OpenF1
adapter must not be registered or enabled until its normalized outputs pass the
authoritative contract validators. That is an activation gate on G1 and on the
adapter work, not a control running today
([ADR 0023](../adr/0023-multi-source-provider-coordination.md) D14).

Outbound requests are pinned to fixed HTTPS origins and documented path
prefixes, are GET-only, use `redirect: "manual"` and reject every 3xx, carry a
10-second whole-operation timeout, accept only JSON media types, and cap the
decoded body at 2 MiB using both `Content-Length` and bounded streaming.
Nothing is retried automatically. Jolpica receives a reviewed constant
identifying `User-Agent`; neither source authenticates, and no caller header,
cookie or `Authorization` is accepted or forwarded.

Structured events cover reservation allowed, reservation deferred, limiter
failure, request completed, request failed and provider 429. They carry only
bounded fields - operation, canonical source id, bounded failure category, HTTP
status, duration, limiting window kind, `retryAt`, integer remaining counts and
whether a request was attempted. They never carry a body, a full URL, a query
string, a header, a `User-Agent`, a provider-controlled message, a raw
exception or a Durable Object storage key or id.

### Failure accounting

Provider-fetch failures and post-fetch failures are accounted separately.

- A **fetch** error records exactly one failed or rate-limited provider
  attempt, preserving any supplied `Retry-After`.
- A successful fetch records exactly one successful attempt, before any later
  work can throw.
- A **generation, validation, storage or publication** exception after that
  success fails the synchronization as `snapshot-publication-failure` without
  recording a second attempt and without rewriting provider quota as a provider
  failure, so `lastProviderSuccessAt` stands and request metrics, quota
  timestamps and the reported outcome agree.
- In every case the previously active snapshot is preserved, and internal
  exception bodies are never surfaced publicly or logged.

### A rejected publication is not automatically a successful run

`publish` returns four statuses, and a rejection is the publisher declining a
candidate it examined - a different fact from an operational failure. Exactly
one rejection is benign:

| Publication rejection                       | Synchronization consequence |
| ------------------------------------------- | --------------------------- |
| `older-source-updated-at`                   | Benign completed no-op      |
| `contract-validation`                       | Failed synchronization      |
| `active-version-incomplete`                 | Failed synchronization      |
| Any integrity or malformed-snapshot refusal | Failed synchronization      |
| Any future rejection reason                 | Must be classified explicitly; there is no permissive default |

A candidate older than what is already serving is the pacing system working:
completion advances under the existing documented semantics, due jobs are
marked successful and no `sync.failed` line is emitted.

An integrity refusal fails the run — overall status `failed`,
`lastCompletedAt` does not advance, no due job is marked successful, one
`sync.failed` line instead of `sync.completed`, and the publisher's own precise
bounded reason preserved. Last-known-good is untouched because nothing
published, and the publication's own status stays `rejected` in the result and
in stored sync state: a declined candidate and a broken dependency are
different facts, and an operator has to be able to tell them apart.

Recording an integrity refusal as a completed run advanced `lastCompletedAt`
and marked every due job successful, so the next cadence saw nothing due and a
season that could not be published looked healthy until someone read the
publication status by hand.

The mapping is one exhaustive switch over the closed reason union with no
default, so a new reason is a compile error rather than something that silently
takes the success path. An `applied` publication whose post-commit `previous`
maintenance failed is still a completed run — the release is serving — and its
`sync.completed` line carries the bounded `pointerMaintenance` disposition so
the degraded rollback path is visible without reading storage.

## Version transitions and rollback

Every version records the exact set of document names generation produced
([GridView_Backend_Publication.md](../technical/GridView_Backend_Publication.md)).
Completeness, rollback eligibility, cache invalidation and the operator purge
are all derived from that one set, never from the collection documents, which
are known to omit documents a version really carries.

`active:{season}` is the commit point. Everything before it may fail without
changing what serves; everything after it may fail without un-moving the
pointer. `previous:{season}` is written **after** the commit, so a failed
publication can no longer overwrite the one version a default rollback reaches.

| Situation | Result | Operator action |
| --- | --- | --- |
| Rollback target equals the active version | `skipped`, `idempotent`, HTTP `200` | None. No pointer moved and the existing rollback target is preserved. |
| Target carries no inventory, or one that is malformed | `rejected`, `missing-version-inventory`, HTTP `409` | Roll back to a version that records a well-formed one, or republish. Nothing is reconstructed heuristically or repaired. |
| The outgoing active version has a malformed inventory | `rejected`, `missing-version-inventory`, HTTP `409` | Republish the affected season so it records a well-formed inventory, then retry. No pointer moved, nothing purged. |
| Target inventory is empty | `rejected`, `rollback-target-missing`, HTTP `409` | Choose another target. |
| Target is missing an inventoried document | `rejected`, `rollback-target-incomplete`, HTTP `409` | Choose another target. No pointer moved, nothing purged. |
| Any storage read before the commit fails | `failed`, `storage-read`, HTTP `409` | Retry once storage recovers. Both pointers are unchanged. |
| The active-pointer commit fails | `failed`, `storage-write`, HTTP `409` | Retry. Both pointers are unchanged and nothing was purged. |
| The post-commit `previous` write fails | `applied`, `pointerMaintenance: 'failed'`, HTTP `200` | **The transition applied.** The rollback target is stale, so a default rollback would land on the wrong version — roll back explicitly by version until a later successful transition repairs it. |
| The post-commit purge fails | `applied`, `cachePurge: 'failed'`, HTTP `200` | The transition applied. Re-run the manual purge. |

No storage or purge failure escapes rollback as an exception, and no raw storage
message reaches a response or a log line.

### Design change: rollback republication and authoritative lookup (Phase 9B-6b, integrated in code, disabled by default)

[ADR 0025](../adr/0025-season-publication-authority-and-rollback-republication.md)
replaces the direct pointer-flip rollback above with **republication**. As of
2026-09-08 this exists in `SequencedPublicationService.rollback`, but the
`PublicationAuthorityMode` boundary is `legacy` in every deployed environment,
so **the table above is exactly how `/internal/admin/rollback` behaves today**.
The republication path runs only when `SEASON_PUBLICATION_AUTHORITY=sequencer`
is set and the season has been seeded and activated — neither of which any
environment has done.

While a season is being cut over, `/internal/admin/rollback` for **that** season
returns `rejected` / `season-paused-for-cutover` with HTTP `409` and moves no
pointer, because admission is closed before any publisher is reached. No
environment sets the control, so this cannot occur today.

The republication design: rollback reads a selected historical version's stable
public data, copies it into a **new** immutable version without contacting a
provider, recomputes volatile publication/freshness fields and per-key
timestamps against the currently active revision, and commits through the
same `prepare`/`finalize` protocol as ordinary publication — never a direct
write to `active:{season}`. Provider independence is unchanged: no rollback
path, before or after this change, ever contacts a provider.

This changes rollback's operational failure profile, not just its mechanism:
today's rollback needs only one working KV pointer write; the republication
design needs enough KV write availability to create a **complete new version
and inventory** before any commit is attempted, so a partial KV-write outage
that would have tolerated today's single pointer write may not tolerate the
richer rollback. Any pre-commit failure still leaves the current release
serving, unchanged in effect from today's table above.

Rollback moves **no** global pointer: it does not change `meta:current-season`
and does not rewrite the content-metadata sidecar, so its result reports
`pointerMaintenance: 'not-required'`. It does allocate a fresh immutable
version, and the republished representation therefore carries a **different
`ETag`** from the historical target it restores — a client holding the old
validator gets a `200` with the freshly assigned `meta.sourceUpdatedAt` rather
than a `304` that would keep the superseded body.

Once the sequencer is activated, an operator's rollback request resolves its
default target from the Durable Object's own durable operation history rather
than from an independent read of `previous:{season}`, and every rollback
result additionally depends on the Durable Object being reachable: if the
authoritative lookup fails, the request returns the existing bounded
fail-closed shape rather than falling back to a legacy KV pointer, exactly as
the public read path does (ADR 0025 D6).

**One new operator-visible rejection exists in that design**: a rollback
target must have **resolvable source-ordering provenance**, not merely a
complete inventory and readable documents. That value comes from the target
version's own internal `__publication_metadata` record, or — for a release
predating it — from a single uniform `meta.sourceUpdatedAt` across every
document its inventory names. **Which of the two applies is decided by the
target's version identifier, not by whether the record happens to read back.**
Versions created by the sidecar-aware protocol are allocated by the sequencer
during `prepare`, never minted by the caller, in a reserved `pm1-…` namespace
(ADR 0025 D3, D4); for one of those, a record that does not read back is
treated as *not currently readable* rather than *never written*, and the
document fallback is **not** available to it. A target whose record is absent
in that namespace, or malformed or unreadable in either, or whose legacy
timestamps are missing or inconsistent, is **rejected before the operation
begins**, with a bounded reason (for example
`rollback-source-ordering-unavailable`) and no raw storage key or stored value
in the response or the log. A rejection of that kind on a `pm1-…` target may
simply be propagation lag, so retrying the same target later is reasonable;
it is never resolved by supplying a timestamp. The currently active release keeps serving,
untouched, exactly as for any other pre-commit rejection. An operator is never
asked to supply the missing ordering value by hand; the response is to select
a different, complete target. **None of this is implemented.**
Today's rollback table above remains accurate until the Mechanism, Integration
and cutover steps ADR 0025 gates are each separately authorized.

### Staging migration and recovery obligations (design, not implemented)

Cutover (ADR 0025 D12) requires a one-time, operator-controlled migration that
seeds each season's Durable Object state from the last valid
`active:{season}`/`previous:{season}` KV values, verified against the
imported version's own inventory before the authority mode switch. The two are
verified to **different standards**, and the runbook must say so: the selected
active version's inventory, documents and source-ordering provenance are
mandatory and any failure aborts that season's cutover, while the optional
previous version is best-effort — its failure never aborts the migration, and
it is then seeded as `null` rather than committed as a rollback target the
migration has just failed to validate. This is
future runbook content: the step-by-step procedure belongs in
`../operations/GridView_Staging_Edge_Runbook.md` and is written when the
Mechanism and Integration PRs exist to run it against, not in this design
pass. Recorded here only so the obligation is not lost: the runbook must
cover the migration procedure itself, verification of the imported state,
the authority-mode switch, and the rollback-of-the-deployment path (reverting
to KV-pointer authority) if cutover verification fails.

## Staging cutover preparation (ADR 0025 D12) — provisioned, still disabled

Added 2026-09-10; staging provisioning added 2026-09-12; season-2026
admission closed 2026-09-12; seed authority deployed and season 2026 seeded
2026-09-15; activation phase deployed and season 2026 **activated** 2026-09-16
(all below). The "still disabled" in this heading is now historical — it
referred to publication authority, not the cutover control — and the heading
text is kept unchanged so existing links to it keep resolving. Live staging has
selected `SEASON_PUBLICATION_AUTHORITY = "sequencer"` since 2026-09-15, and
since the 2026-09-16 activation season 2026 is `active` and **authoritative**,
so staging resolves season 2026 through the sequencer and every other season
through the legacy pointers. Production is untouched.
`SEASON_PUBLICATION_CUTOVER_CONTROL` is live in staging as `activate:2026` —
see "Activation phase deployed and season 2026 activated (2026-09-16)" below.

**Staging provisioning (2026-09-12).** One `wrangler deploy --env staging`
from the operator-recorded source tree at the reviewed `master` commit
`ea8b68a0f106f36913d386064645b79cf1c10e1b` produced version
`985115b7-abb3-4346-8845-d8ff41c80cf6` (~10:01 UTC, 100% of staging traffic),
replacing `5c24d00e-dc4e-46cf-a4d4-99b09e97e12a`, the Phase 5B build of
2026-07-20. By layer:

- **Provenance:** the operator verified that local `HEAD`, its upstream and
  `origin/master` were all at `ea8b68a` immediately before deploying, and
  records that commit as the deployed source tree. Cloudflare records the
  version's source only as `Upload`, with no tag, deployment message or git
  commit, so it does not attest the tree; the bindings and variables it
  reports match the committed `env.staging` configuration. See
  [ADR 0025 D12, "What staging provisioning supplies"](../adr/0025-season-publication-authority-and-rollback-republication.md#what-staging-provisioning-supplies-2026-09-12).
- **Worker code:** the deployed source tree includes every edge change merged
  on `master` since the July build, not just the cutover surface; only modules
  reachable from the Worker entry point are bundled
  ([Implementation Plan §14.0](GridView_Implementation_Plan.md#140-phase-9a-status)).
- **Durable Object infrastructure:** two bindings, neither present before —
  `SEASON_PUBLICATION_SEQUENCER` and `PROVIDER_RATE_LIMITER` — with their
  staging namespaces. Provisioned, not used: no code path in the deployed
  configuration looks either one up, and nothing shows either class has been
  invoked.
- **Provider path:** closed, because `PROVIDER_MODE = mock` and no live
  adapter exists — not because of the rate-limiter binding.
- **Publication authority:** disabled (`SEASON_PUBLICATION_AUTHORITY` absent);
  legacy KV pointers remain authoritative.
- **Cutover control:** absent, so no season's admission is closed.
- **Checkpoint, seed, activation and smoke verification:** none. No deployed
  endpoint was called and no provider request was made; verification was
  read-only Cloudflare inspection, with `ADMIN_TOKEN` confirmed as the only
  staging secret by name only.
- **Production:** not deployed, changed or contacted; no production Worker
  exists on the account.

The PR #20 review-correction commit changes `wrangler.toml` comments and
documentation only — its semantic configuration is identical to `ea8b68a` —
so it needs no redeployment, and `985115b7-…` remains the staging record.

**Admission closure (2026-09-12).** The authenticated operator explicitly
selected **season 2026** as the named staging cutover season — never inferred
from a KV pointer, a calendar or a provider. This repository's
`services/edge-api/wrangler.toml` declares, under `[env.staging.vars]` only:

```
SEASON_PUBLICATION_CUTOVER_CONTROL = "seed:2026"
```

This configuration was **prepared in the repository only** when first
written. **A separately authorized `wrangler deploy --env staging` has since
deployed it**, from operator-recorded source revision
`d3de839a7b297c060e6e4ee7cf1d9974a198be93` (verified as local `HEAD`,
upstream and `origin/master` immediately before deploying; Cloudflare records
only source `Upload` and does not attest the commit), replacing staging
version `985115b7-abb3-4346-8845-d8ff41c80cf6` with
`00012c06-6c09-4b2f-b24c-02d6e51ec08d` at 100% of staging traffic. **Season
2026's legacy publication and rollback admission is now closed** in deployed
staging. Deploying the value did not construct or approve a checkpoint, did
not seed the sequencer, did not activate sequencer publication authority, and
did not contact a provider. `SEASON_PUBLICATION_AUTHORITY` remains absent
(declared nowhere), so legacy KV pointers remain authoritative and
`PROVIDER_MODE` remains `mock`; the `GRIDVIEW_DATA`, `PROVIDER_RATE_LIMITER`
and `SEASON_PUBLICATION_SEQUENCER` bindings, the `ADMIN_TOKEN` secret (by name
only), the cron trigger and observability configuration were all preserved
unchanged; production is untouched, and no application endpoint or smoke test
was called. No later deployment has replaced this value. Phase 9B-6 and both
halves of gap G-i remain open.

**Temporary reopening configuration (2026-09-13) — prepared, not deployed.**
The read-only D12 checkpoint audit found that none of the 57 retained
season-2026 versions records an exact `__inventory`, so a seed from the active
version would fail `active-inventory-unavailable`, and no existing release may
be given a reconstructed or backfilled inventory. The reopening configuration
(PR #23) therefore omits `SEASON_PUBLICATION_CUTOVER_CONTROL` from
`[env.staging.vars]` in `wrangler.toml`; the declaration above is the
2026-09-12 file, and remains the live value. Deploying the reopening
configuration would reopen season 2026's legacy publication and rollback
admission, so only a separately authorized, time-bounded deployment may do it,
for exactly one inventory-bearing publication. Admission must then be
re-closed with `seed:2026` — by the reclosure configuration, prepared after
the reopening configuration and before any reopening deployment, which
restores exactly that value and is not deployed — and the new version and its
inventory verified, before the staging-client reset,
checkpoint construction or seed; the list below resumes only after that and a
re-run of the checkpoint audit. Procedure and operator warnings:
[staging runbook §6](../operations/GridView_Staging_Edge_Runbook.md#6-deploy-staging).

**The recovery window (2026-09-13) supersedes two statements above**: "No
later deployment has replaced this value" and "prepared, not deployed". Both
were true when written. The window ran under separate authorization, which
also covered rotating `ADMIN_TOKEN`:
- One deployment of `master` `d50ef2f8daa6e0292274e97a5effe231951cc9fd`
  (version `38b5169a-6e3b-4e44-aed1-89ef74c0995c`, 18:29:21Z UTC) reopened
  admission and rotated the secret.
- Exactly one authenticated manual full synchronization (request
  `995967b7-9b7a-46dc-97dc-d7c18fdb5beb`) published
  `20260913183106443-4f683541` (`applied`, mock provider only) with its exact
  `__inventory`. It moved `active:2026` to that release and `previous:2026` to
  `20260912031739186-f641607c`.
- One deployment of `549bb5f3f3ee3963727a816b96fa39752355e9cd` (version
  `c35f99c0-9e89-4dd7-8fbe-449d295fb567`, 18:31:58Z UTC) restored
  `seed:2026`.

`SEASON_PUBLICATION_AUTHORITY` stayed absent and `PROVIDER_MODE` stayed
`mock`. No checkpoint, seed, activation, client reset or smoke test occurred,
and production was untouched. Before item 1 below, each still separately
authorized: merge the reclosure configuration, so `master` carries `seed:2026`
again; reset the staging app data on the emulator and the reference phone,
and record durable evidence of the reset; and re-run the checkpoint audit.
Full record:
[staging runbook, "Recovery window record (2026-09-13)"](../operations/GridView_Staging_Edge_Runbook.md#recovery-window-record-2026-09-13).

**Client reset narrowed (2026-09-13).** The reclosure configuration is merged
(PR #24, `ca5142a`). The reference phone named above is the former DNP-NX9,
now permanently decommissioned from staging and **not** reset — no erasure is
claimed. The remaining eligible clients — the `gv_phase8c2_verify` emulator
with every restorable snapshot, and the new reference phone — still need
verification or a separate reset before the checkpoint audit is re-run. See
[ADR 0025 D12, "What the client decommissioning record supplies (2026-09-13)"](../adr/0025-season-publication-authority-and-rollback-republication.md#what-the-client-decommissioning-record-supplies-2026-09-13).

**Client-baseline evidence recorded (2026-09-14).** This supersedes the
paragraph above, which was true when written. The operator's Honor 400 Pro is
the same HONOR DNP-NX9. It was reintroduced, so its decommissioning record is
invalid and no different new phone exists. The eligible staging clients are
the `gv_phase8c2_verify` emulator and that phone. Season 2026's client
baseline is recorded through `authorized-client-baseline-reset` in
[ADR 0025 D12, "What the authorized client-baseline reset supplies (2026-09-14)"](../adr/0025-season-publication-authority-and-rollback-republication.md#what-the-authorized-client-baseline-reset-supplies-2026-09-14).
Before item 1 below, each separately authorized: merge that record, then
re-run the checkpoint audit.

What remains, in order, each separately authorized:

1. operator checkpoint construction and approval, as ADR 0025 D12's
   checkpoint-timing rule specifies;
2. the seed;
3. the separately authorized activation confirmation and mutation resumption;
4. smoke and latency verification;
5. any later production decision.

**Seed authority deployed and season 2026 seeded (2026-09-15).** This
supersedes the list above, which was true when written.
- The client-baseline record merged (PR #28), the checkpoint audit re-ran
  and passed, and the operator approved the exact checkpoint.
- Under separate authorization, staging version
  `cccdcf11-0eb0-44cf-8854-1ceb0eb30e2c`, from `master` `6069224`, made
  `SEASON_PUBLICATION_AUTHORITY = "sequencer"` live with `seed:2026`
  unchanged.
- Under a further separate authorization, one authenticated seed request
  (`c889bfd3-364a-461a-a709-33b8bdf9eb9f`, 2026-09-15T20:33:07.492Z UTC)
  committed season 2026 as `seeded` on its first attempt, under the approved
  fingerprint. The season is neither active nor authoritative.
- The legacy pointers and public responses are unchanged, and no activation
  receipt exists.
- `wrangler.toml` now commits `activate:2026` in place of `seed:2026`. It is
  not deployed.
- Deployed, `activate:2026` keeps season 2026's publication and rollback
  closed until the sequencer positively reports the season `active` and
  authoritative. An unreadable or `unavailable` authority fails closed. After
  a successful activation, publication and rollback run through
  `SequencedPublicationService`, with no further configuration change. The
  legacy `active:2026` and `previous:2026` pointers are not written.

Record:
[ADR 0025 D12, "What the season-2026 seed supplies (2026-09-15)"](../adr/0025-season-publication-authority-and-rollback-republication.md#what-the-season-2026-seed-supplies-2026-09-15).

What remains, in order, each separately authorized:

1. a cutover-sensitive staging deployment of `activate:2026`;
2. the activation confirmation, re-presenting the approved checkpoint exactly
   with `confirmActivation: true`, whose success alone resumes season 2026's
   publication and rollback through the sequencer;
3. smoke and latency verification;
4. any later production decision.

**Activation phase deployed and season 2026 activated (2026-09-16).** This
supersedes the list above and the "It is not deployed" statement before it,
both true when written. Each step ran under its own separate authorization.

- **The deployment.** One cutover-sensitive `wrangler deploy --env staging` of
  `master` `36b0fd21c31c78a7b213f5c542f4367f8471c1e0` (operator-recorded;
  Cloudflare records only `Upload`) replaced version
  `cccdcf11-0eb0-44cf-8854-1ceb0eb30e2c` with
  `c297d260-c81b-4110-bdf2-7572e1206af3` at 100% traffic, between
  `2026-09-16T16:02:49.010Z` and `2026-09-16T16:03:09.042Z` UTC; the new
  version was created at `16:03:01.459Z`. It moved the control from
  `seed:2026` to `activate:2026` and kept `SEASON_PUBLICATION_AUTHORITY =
  "sequencer"`. No other configuration change was intended or made.
- **The deployment activated nothing, and no rollback was required.**
  Immediately afterwards season 2026 was still `seeded`, phase `activate`,
  `admissionClosed: true` and `authoritative: false`.
- **The activation.** Exactly one authenticated `POST` to
  `/internal/admin/publication/cutover/activate`, never retried, started
  `2026-09-16T16:22:11.2531640Z` and completed `16:22:11.3570831Z` UTC. It
  returned HTTP `200` with `Cache-Control: no-store` (request
  `48bc9ea7-87bf-42a6-ae1e-da45e3dbf9fa`). The request body was 481 UTF-8
  bytes, SHA-256
  `ca3766731417914103aff9b9801bcffb8e2c6d9d89b6b67064541bc5707f0fa7`. The
  receipt reported `kind` `activated`, `outcome` `activated`, `cutoverState`
  `active`, `season` `2026`, `activeVersion` `20260913183106443-4f683541`,
  `previousVersion` `null` and the approved fingerprint
  `cutover1:38f726065f8cbb7f46525c213013936b9673cdccbb0128ca45a0ecfccd7c9ac2`.
- **`CutoverActivationReceipt` is the HTTP response shape, not a stored
  object.** The system persists no separate activation-receipt record and no KV
  receipt key. The durable proof is the authority record's transition to
  `active`, with `authoritative: true`, the unchanged fingerprint and the
  committed versions.
- **Resulting state.** Two bounded read-only observations minutes apart
  returned identical authoritative state: `active`, `authoritative: true`,
  `admissionClosed: false`, same versions and fingerprint. **The activation
  alone resumed the mutators — no third deployment was required.** The legacy
  `active:2026` and `previous:2026` pointers are present and unchanged but no
  longer authoritative. No publication, rollback, synchronization, purge or
  cron run was triggered; the 58 retained versions, the synchronization record
  and the public ETags were unchanged.
- **Post-activation verification passed the same day**, read-only: the official
  smoke ran once unmodified for 41 checks and exit code 0 (60 requests, 59
  public `GET`/`HEAD` and one `405`-asserting `POST` that reaches no handler);
  ETag, `HEAD` and `304` behaviour was correct on three routes; twelve
  overlapping requests returned twelve `200`s with no `429` or `5xx` and one
  stable ETag per route; combined **p95 94.7 ms** against the internal
  cached-public-API target of p95 at most 300 ms; and 163 local fallback tests
  passed across eleven files. Final live state was byte-identical to its
  baseline, with the KV key set identical by name (2328 keys: 2321 snapshot, 7
  non-snapshot).
- **Limitations.** Cron configuration was inferred unchanged because no
  deployment occurred, not read. KV listing is eventually consistent. The
  Wrangler version list is rolling and capped. **No live failure was
  injected**, so fallback behaviour is proven by tests, not by live injection.
  The latency sample is bounded and client-observed, establishes **no monthly
  availability**, and is **not** a before-and-after comparison. The provisional
  60 requests-per-minute figure is **not implemented as a Worker per-IP
  limiter**.

Record:
[ADR 0025 D12, "What the season-2026 activation supplies (2026-09-16)"](../adr/0025-season-publication-authority-and-rollback-republication.md#what-the-season-2026-activation-supplies-2026-09-16)
and
["What the post-activation verification supplies (2026-09-16)"](../adr/0025-season-publication-authority-and-rollback-republication.md#what-the-post-activation-verification-supplies-2026-09-16).

**What remains, separately authorized:** a **production-readiness assessment
and an explicit operator decision**. Production has never been deployed, has no
KV namespace, sequencer binding, admin token or provider configuration, and is
not authorized for deployment by anything above.

### The two configuration values

| Value | Effect |
|---|---|
| `SEASON_PUBLICATION_AUTHORITY=sequencer` | Selects the sequencer authority. Absent, empty or unrecognised resolves to `legacy`; set with no reachable port fails closed as sequencer-unavailable, never back to legacy. |
| `SEASON_PUBLICATION_CUTOVER_CONTROL=seed:<season>` | Closes that season's legacy publication and rollback admission, and permits **only** seed preparation. |
| `SEASON_PUBLICATION_CUTOVER_CONTROL=activate:<season>` | Keeps admission closed for that season, and permits **only** the separate activation confirmation. |
| `SEASON_PUBLICATION_CUTOVER_CONTROL=genesis:<season>` | Keeps admission closed for that season, and permits **only** genesis. |
| A comma-separated list, for example `activate:2026,genesis:2027` | Each season has its own phase. No spaces, no empty item, and no season twice: anything else is malformed. |

Both are required, together with the staging runtime environment and a reachable
sequencer port, before any cutover operation is possible. A malformed non-empty
control is a bounded configuration failure, never a silent disable.

### The internal operator routes

All three sit behind the existing `ADMIN_TOKEN`, answer `Cache-Control:
no-store`, and appear in **no** public OpenAPI document.

| Route | Method | Purpose |
|---|---|---|
| `/internal/admin/publication/cutover/status?season=YYYY` | `GET` | Read-only. Reports `disabled`, `unavailable`, `uninitialized`, `seeded` or `active`, from the sequencer alone — never inferred from a legacy pointer. |
| `/internal/admin/publication/cutover/seed` | `POST` | Runs D12 steps 2-10 against the operator checkpoint in the body and commits a durable `seeded` state. Returns an operator receipt. |
| `/internal/admin/publication/cutover/activate` | `POST` | Runs D12 step 11 only. Requires the receipt's checkpoint re-presented verbatim plus `confirmActivation: true`. |

The request body for both `POST` routes carries a `checkpoint` naming the
season, the exact `activeVersion`, an optional `previousVersion`, an opaque
`migrationIdentity` and one `historicalFloorEvidence` variant. There is **no
field for a source ordering input and none for a fingerprint** — the version's
own sidecar or its validated uniform documents supply the provenance, and the
fingerprint is derived from the checkpoint. `activate` additionally requires the
literal `true`; no truthy stand-in is accepted.

**The A3.5 standings predecessor gate** (added 2026-09-29; ADR 0023 A3.5
item 2). `GET /internal/admin/publication/standings-predecessor?season=YYYY`
is read-only and sits behind the same `ADMIN_TOKEN`. It examines only the
release the sequencer reports `active` and authoritative, and answers `200`
when both standings tables are non-empty exactly when the release has a
classified race round, or `409` with one closed reason otherwise. A Worker on
the legacy authority is refused as `authority-not-sequenced` without reading
anything. It cannot tell which round a published table describes. The
procedure and its limits are in the staging runbook.

**The reconciliation operator routes** (added 2026-10-05; ADR 0020 "E2"). They
inspect a season's coordinated reconciliation ledger and act on it, behind
the same `ADMIN_TOKEN`:

| Route | Method | Purpose |
|---|---|---|
| `/internal/admin/reconciliation?season=YYYY` | `GET` | Read-only inspection: hold, durable block, disposition, backlog and each round's review state and revision hashes. No lease, no write. |
| `/internal/admin/reconciliation/hold` | `POST` | Places the operator hold. |
| `/internal/admin/reconciliation/release-hold` | `POST` | Releases it; publication becomes due. |
| `/internal/admin/reconciliation/clear-block` | `POST` | Clears a durable block; publication becomes due. |
| `/internal/admin/reconciliation/disposition` | `POST` | T12 for one staged round. Publishes nothing. |
| `/internal/admin/reconciliation/verification` | `POST` | T11-T11c for one staged round (PR-E3, ADR 0020 "E3"): **one** Jolpica request through the coordinated runtime, recording a candidate, a competing correction or a failed attempt, with the OD-7 comparison against the published document (counts, driver IDs, field names, no values). Decides and publishes nothing. |

Each mutation names its season, a lowercase UUID v4 operation ID (a resend is
`already-applied`) and the version it inspected. It runs one fenced ledger
operation under the season lease. In `coordinated` mode,
`POST /internal/admin/rollback` also requires an operator hold (OD-3).
**No environment binds the ledger**, so every one of these answers `503`
`reconciliation-unavailable` today. The answers, the procedures and the
staging daily review are in the staging runbook. The
`reconciliation.attention` line those reviews look for is written only by
the coordinated orchestration. Since 2026-10-06 the scheduled handler is
wired to it, but behind a gate that needs the unbound ledger, so no Worker
writes the line yet. **No alert delivery exists.**

### Operational expectations

| Situation | Result |
|---|---|
| No control set | `status` reports `disabled`; `seed` and `activate` return `refused`/`disabled` with HTTP `409`, having read nothing. |
| Control set, authority mode unset | Every operation returns `refused`/`authority-mode-not-sequencer`. |
| Control set, no reachable port | Every operation returns `refused`/`sequencer-unavailable`. |
| Not staging | Every operation returns `refused`/`environment-not-staging`. Production can never run one. |
| Wrong phase | `seed` under `activate:` and `activate` under `seed:` both return `refused`/`phase-not-permitted`. |
| Malformed control | HTTP `500`, "The service is not correctly configured.", `failureCategory: configuration`. Fix the variable. |
| Active artifact unreadable, invalid or without resolvable provenance | `failed` with a bounded reason, **no** Durable Object state written, legacy pointers untouched, and the season retryable from the start once the data problem is fixed. An unreadable inventory, document or provenance sidecar is retried within the bounded budget first; a malformed sidecar, an absent one on a `pm1-…` version, or missing/non-uniform legacy timestamps fail at once. |
| Previous artifact unreadable or invalid | The seed still succeeds, with `previousVersion: null` and that version's timestamps omitted from the high-water mark. Roll back by naming a version explicitly until a later transition repairs the default target. |
| Seed retried with the identical checkpoint | `already-seeded` (or `already-active`), with nothing rewritten. The retry reuses the committed seed and its high-water mark — however much later it runs, and even if the first response was lost — without re-reading the legacy artifacts; the receipt reports `activeProvenance: committed-seed`. Two overlapping identical attempts resolve the same way: one `seeded`, the other `already-seeded` on the first one's high-water mark, after exactly one extra read-only recovery. |
| Committed seed for this checkpoint cannot be reconciled | `failed` / `committed-seed-incoherent`: the durable state under this fingerprint is corrupt, incomplete, or not one this checkpoint could have produced. Nothing is written or repaired; investigate before any further act. |
| Seed retried with a different checkpoint | `failed` / `conflicting-cutover-seed`. Resolving it is an explicit operator decision — abandon or restart the seeded attempt; it is never applied over. |
| Activation with an altered receipt | `failed` / `cutover-fingerprint-mismatch`, seeded attempt untouched. |
| Activation retried identically | `already-active`, unchanged. |

**Two things this preparation does not give you.** It does not prove that a
publication or rollback admitted *before* the control was deployed has drained —
no sleep is a substitute, and the operator accounts for known in-flight
operations before approving a checkpoint. And it does not satisfy D12's
pre-cutover historical-floor precondition: the evidence variants are recorded
and validated, not established, and a `listVersions` scan is never accepted as
proof of historical completeness.

## Cache Purge

Local/development uses an in-memory fake purge adapter; staging and production
use the Cloudflare Cache API adapter. Publication computes the affected public
URLs from exact inventories - the published version's and the version it
replaces - and purges only those URLs. A purge the adapter reports as failed is
reported as failed: the URL list on a result is the set that was submitted, not
a claim that every entry was evicted.

**Purge completeness is not numeric-URL completeness.** A CDN keys on the
request URL, and the public router serves the same document under several: the
canonical numeric season, an explicit `season=current`, an **omitted** `season`
that defaults to `current`, and the path form `/v1/seasons/current`. Those are
separate cache entries. When the affected season is the current one, publication,
rollback and the operator purge all expand invalidation - through one shared
mechanism - to every alias the router accepts for the affected documents:
`/v1/bootstrap`, `/v1/home` and the driver, constructor and circuit profile
routes in both their omitted and explicit-`current` forms, plus
`/v1/seasons/current`. `/v1/content/manifest` carries no season and needs none,
and the remaining season routes accept no query and no `current` segment, so they
have exactly one URL each. Nothing about routing, cache keys, TTLs or the public
contract changes - only which URLs an invalidation covers.

**A replacement release also purges what it withdraws.** Publication invalidates
the union of the incoming version's inventory and the exact inventory of the
version it replaces in that season, so a route the new release drops - a driver
who left the grid, a cancelled round, results reclassified as absent - is
invalidated rather than left serving a withdrawn body until its TTL expires. The
union goes through the same expansion, so a withdrawn route on the current season
covers its canonical URL and both aliases. A season with no active version has
withdrawn nothing and is an ordinary first publication; an existing version whose
inventory is missing, malformed or unreadable reports `cachePurge: 'failed'`
rather than being read as an empty surface. The ten base documents cannot be
withdrawn, because a version missing one of them is rejected before the commit
point.

A season known **not** to be current keeps numeric-only invalidation, because its
aliases belong to whatever season is current. Current-season identity is read
from the stored pointer, never from a clock; if it cannot be read the aliases are
purged anyway, since over-invalidating costs one cache miss and under-invalidating
serves a withdrawn release. A publication that moves the current-season pointer
additionally purges the alias URLs the outgoing season was served through, from
that season's own inventory; if that inventory cannot be read the purge reports
`cachePurge: 'failed'` rather than a success it cannot stand behind, still
post-commit and still without reverting the pointer.

**Rollback purges a wider set than it validates.** Whether a version is a legal
rollback target and which public responses may still carry the outgoing
version's representation are two different questions. Completeness is decided
over one version's exact inventory; cache invalidation is decided over the
**union** of the outgoing active version's and the target version's exact
inventories, mapped to public routes, plus the season-wide routes whose
representation depends on the active pointer. It is not gated on `hasResults` at
all — a round's results URL is purged whenever either version carries it, because
otherwise a final classification cached from the newer version would keep being
served at a URL the rollback restored to a meaningful absence. The union covers
orphan profile details, added and removed profiles, and rounds present in only
one of the two calendars. It is deduplicated and sorted deterministically, and
one rollback issues exactly one purge request, after the commit. An outgoing
active version carrying no inventory contributes nothing to the union rather
than blocking the recovery it is being rolled back from. One carrying a
*malformed* inventory refuses the rollback before the commit instead, because
moving the pointer over a surface that cannot be described would silently drop
every route only that version carried.

**`POST /internal/admin/cache/purge` covers the whole active release.** It maps
the active version's exact inventory through the same public-route expansion, so
the season detail, both standings, all three collections, the content manifest
and every driver, constructor, circuit, Grand Prix and results route are
included - together with their current-season aliases when the season it is
purging is the current one. It moves no pointer and writes nothing. With no active version it
returns `207` with `no-active-version`; with an active version whose inventory
is missing or malformed it returns `207` with `missing-version-inventory`, and
whose inventory cannot be read at all it returns `207` with `storage-read`; a
purge adapter that fails, throws or rejects is contained and also returns `207`.

**A stored inventory is validated once, at one boundary.** KV returns whatever
JSON a key holds, so an inventory can deserialize to a number, a string or an
array carrying a non-string. Every reader - the replaced-version read, the
outgoing-current-season alias read, both rollback reads, the operator purge read
and the completeness check - passes through
`src/publication/version-inventory.ts` before anything spreads the value, maps
it to a route or builds an alias from it. A malformed value never escapes as a
thrown error: discovered **before** a commit point it rejects the operation with
`missing-version-inventory` and leaves both pointers untouched; discovered
**after** one it degrades only the purge, reporting `applied` with
`cachePurge: 'failed'`. No new status or reason was introduced for it. See
`GridView_Backend_Publication.md` for the full phase table.

A purge failure is returned (`207`) and logged, but never corrupts or reverts the
active snapshot pointer — reader correctness relies on weak-ETag revalidation, not
on purge success. The rollback purge runs after the pointer write, so a purge
that fails, throws or rejects still reports the rollback as applied with a
bounded `cachePurge: 'failed'`. Purge covers only the URLs GridView derives, not
arbitrary downstream caches.

## Structured Logging

Logs are structured JSON events for request completion, sync, publication,
rollback, cache purge, quota-related outcomes and validation failures.

Allowed fields include request ID, operation, route template, HTTP status,
duration, season, release version and failure category. Phase 9B-4 adds ten
bounded coordination fields (`providerSourceRole`, `coordinationResource`,
`jobCategory`, `coordinationStatus`, `coordinationOutcome`,
`coordinationMissing` and the integer run counts), all closed enum members or
integers. A coordination line never carries a provider payload, a public
snapshot body, an entity identity, a transport reference, a raw exception or a
duplicate of the mapping-failure detail below. Phase 9B-3 adds five
bounded provider-mapping fields (`providerMappingEntity`,
`providerMappingField`, `providerMappingFailure`,
`providerMappingKeyProblem` and the internal
diagnostic `providerMappingValue`), emitted only under
`failureCategory: provider_mapping_unresolved`. The first four are closed
enum members; the fifth is the exact provider identifier, bounded by the
curated schema and truncated again before it is written. It is the one
internal diagnostic field a provider identifier may reach, it exists so an
operator can find the entity to curate
([mapping guide](../operations/GridView_Provider_Mapping_Guide.md)), and it
never enters a public response, an OpenAPI example, a fixture, a published
snapshot or a client-visible cache key. No mapping record, registry dump,
upstream payload or exception body is ever logged. A provider `429` (`provider.request.rate_limited`, 2026-11-05) adds bounded
diagnostic fields: the refusal layer, body class, `Retry-After` form, server
class, body media type and cache status (closed enum members), the colo and a
well-formed `cf-ray`, and a fingerprint (`providerRefusalHeaderMarks`: response
header *names* from a fixed list, comma-joined; `providerRefusalOtherHeaders`:
the count of other names, never the names; `providerRefusalTitle`: a closed
`<title>` class; `providerRefusalBodyBytes` and `providerRefusalBodySha256`:
the length and SHA-256 digest of at most 4 KiB read). No header value, body
text or address is logged; the digest identifies a refusal template without
revealing it. `test/providers/refusal-logging-policy.test.mjs` holds these
fields to that and runs the staging tail checker over them. Authorization headers,
tokens, provider bodies, full public responses and stack traces are not logged;
the logger redacts sensitive keys (`authorization`, `adminToken`, `token`,
`secret`, `providerKey`, `apiKey`, `password`) to `[redacted]`.

On staging, structured logs are verified against the live tail with
`npm run check:staging-observability`. Cloudflare's tail additionally renders the
request `authorization` header value as `REDACTED`, so the admin token never
reaches the log stream. The helper flags only real credential material — an
actual token or `Bearer` value, a non-redacted `authorization` field value,
provider mappings, stack traces or internal KV keys — and treats the words
`authorization`/`unauthorized`, an `authorization_failed` category and an HTTP
`401` as benign. Its findings report a category and structured field path only,
never the matched value.

## Scheduled Handler

The cron-triggered `scheduled` handler runs the same orchestration as the manual
admin sync (`SynchronizationService.run` → `SnapshotPublisher.publish`): it reads
KV sync/quota state, skips when no job is due, updates sync/quota metadata, and
preserves the active release on any failure (the `active:{season}` pointer is
written only on the full success path). It logs operational metadata only. It is
verified by `test/sync/scheduled-handler.test.ts` and
`test/sync/synchronization.test.ts` (the safe local mechanism — no remote trigger,
no cron change). See `../operations/GridView_Staging_Edge_Runbook.md` §13.

That is the `mock` and `none` path, and it is unchanged. In `coordinated`
mode (selected nowhere), the scheduled handler and
`POST /internal/admin/sync/full` instead call one entry point,
`runCoordinatedSync` (Implementation Plan §14.0.41). It checks every
coordinated dependency, and only then hands the run to the reconciliation
orchestration (ADR 0020, C3/C4).

- **Scheduled** runs serve only due work and advance due times.
- **Manual** runs are forced publication runs that move no due time.

The reconciliation ledger is unbound, so today every coordinated run is
refused before anything is composed:

- a manual run answers `503` `coordinated-runtime-unavailable` with
  `ledger-unbound`;
- a scheduled run writes one `sync.coordinated.withheld` warn line.

Once a ledger is bound, a run the orchestration handles writes one
`sync.coordinated.observation` line, and `sync/full` answers `200` with its
closed outcome. The orchestration is **wired, not active**.

## Staging decisions (settled in Phase 5B)

- Single Cloudflare account; no `CLOUDFLARE_ACCOUNT_ID` disambiguation needed.
- Staging KV namespace id committed in `wrangler.toml`.
- Admin routes are protected by the `ADMIN_TOKEN` bearer check; Cloudflare Access
  remains an optional future hardening layer.
- Staging cache purge uses the Cloudflare Cache API adapter.
- Cron schedule `17 3 * * *` (UTC).

## Production Prerequisites

Before any production deployment (out of scope for Phase 5B):

- A production KV namespace id in `[env.production]` and the production
  `ADMIN_TOKEN` secret.
- Whether Cloudflare Access protects admin routes.
- The real Formula 1 provider: legal approval, credentials, and a `PROVIDER_MODE`
  other than `mock`/`none`.
- A production cache-purge mechanism and, if used, a custom domain / route + DNS.
- Confirmation that no mock override variable is present in production config.
