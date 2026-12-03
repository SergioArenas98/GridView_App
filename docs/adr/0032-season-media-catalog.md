# 0032 - Season media catalog

- Status: Accepted (2026-11-29, product owner, M1 final acceptance with
  targeted clarifications)
- Date: 2026-11-29
- Authorization: accepts the **architecture** only. M3 (contract) and M4
  (backend generation and publication), M5 (Drift v3) and M6 (client
  synchronization) are implemented; see the "M4" and "M5 and M6
  implementation decisions" below. M7-M11 each require separate approval. No deployment,
  provisioning, acquisition or publication is authorized by this ADR.
  Statements about runtime behaviour describe the accepted target design.
  "Today" and "current" describe the code as it is.
- Supplements: [ADR 0005](0005-snapshot-conflict-and-freshness.md),
  [ADR 0007](0007-versioned-kv-publication-active-pointer.md),
  [ADR 0012](0012-304-with-missing-local-data-recovery.md),
  [ADR 0013](0013-per-resource-refresh-deduplication.md),
  [ADR 0014](0014-bootstrap-atomic-persistence-and-metadata-isolation.md),
  [ADR 0020](0020-provider-source-observation-and-reconciliation.md),
  [ADR 0026](0026-season-participation-semantics-and-derivation.md).
- Accepted amendments (recorded in the amended ADRs as 2026-11-29 amendments;
  the behaviour they describe is not implemented until M4 and M6):
  - [ADR 0025](0025-season-publication-authority-and-rollback-republication.md)
    D8: a rollback carries the active release's `media` document forward
    instead of the target's (D6).
  - [ADR 0015](0015-application-synchronization-policy.md) "First-use policy"
    and "Automatic scope": a successful first-use bootstrap is followed, in the
    same run, by exactly one season media catalog refresh, and the current
    season's catalog joins the automatic core set (D3).
- Design: [Media architecture](../technical/GridView_Media.md).

Labels used below: **Decision** = accepted with this ADR;
**Recommendation** = accepted default that a named phase must confirm;
**Open** = unresolved, owner or operational choice, assigned to a phase.
"Today" and "current" mean `master` at `522acb4`.

## Amendment of 2026-12-03

The owner deferred external imagery indefinitely. Production keeps its season
catalog empty. The upcoming UI/UX redesign treats the empty catalog as a
complete product state and has no dependency on photography. Preserve Worker
and R2 delivery, versioned catalog publication, synchronization, caching and
fallbacks. Keep the 57 acquired candidates in external custody and pause
acquisition, research and publication. Future eligible assets can enter
through the existing curated catalog and immutable object pipeline.

The source inventory retains optional provenance, licensing and historical
approval metadata. Processing and publication validate technical inputs and
the season catalog. The Worker does not consume the source inventory.
Operators select assets in line with applicable source terms and permissions.
This amendment supersedes the internal rights requirements in the historical
baseline and M3?M11 records below. The stale-bundle, immutable object and
withdrawal rules still apply.

## Context

GridView must show real driver portraits, season-specific constructor cars,
accurate circuit layouts and constructor logos in the redesigned Home,
Standings, Calendar, Explore and detail screens, including on a fresh
installation, without the user first opening each entity.

### Verified existing architecture (`master` at `522acb4`, after M2a and M2b)

Reusable and retained:

- The public `MediaAsset` contract (`docs/api/gridview-api-v1.yaml`): id,
  entity type/id, category, format, `variants` keyed by
  `thumbnail`/`card`/`detail`/`hero`, aspect ratio, version, attribution,
  licence, fallback category. The backend validator is closed
  (`src/contract/normalized/media.ts`).
- Offline tooling (`services/edge-api/scripts/media/`): the fail-closed rights
  gate (`rights.ts`, which refuses a second record for one `assetId` with
  `duplicate-rights-record`), deterministic sharp processing (`process.ts`),
  the input policy and schema-validated register (M2b), asset-scoped immutable
  keys `media/<owner>/<entity-id>/<asset-id>/<version>/<variant>.<ext>` (M2a),
  and `publishMedia`, which plans, refuses duplicate keys within a batch,
  checks immutability against an injected store (`head` plus content hash) and
  uploads only on request.
- Curated content: `content/media/media-rights.json` (authoritative, empty)
  and a `media-assets` registry schema used today only by the mock provider
  (`media-assets.mock.json`, status `mock`).
- Drift schema v2 (`lib/core/database/media_tables.dart`):
  - `media_assets`, primary key `id` alone; `version` is a plain column, so one
    local row exists per asset id;
  - `media_variants`, primary key `(mediaId, variantName)`, cascading with its
    asset;
  - four single-owner association tables (`driver_media`, `constructor_media`,
    `circuit_media`, `grand_prix_media`). In each, `mediaId` is the primary key,
    so an asset has at most one owner, and both foreign keys cascade.
  - Foreign keys are enforced on every connection (`PRAGMA foreign_keys = ON`).
- `MediaDao.replaceOwnerMedia`, the legacy per-owner writer: it deletes the
  owner's previous assets outright, clears any other owner's association for
  an incoming id, upserts the descriptor with `insertOnConflictUpdate`
  regardless of version, and rewrites its variants. It runs only when a
  detail resource carries a non-null `media` list. Production never does,
  because every provider-backed source publishes `media: null`.
  `mediaForOwners` reads in three queries; `watchAttributions` streams credits
  from every `media_assets` row.
- Client media path: `MediaSlotPolicy`, `MediaVariantSelector`,
  `MediaUrlPolicy`, one shared `MediaCache` (`gridview_media`, 30 days, 400
  objects), `MediaImageLoader`, `MediaLoaderScope`, `GvRemoteImage`.
- Synchronization:
  - `ResourceSync` commits domain rows and ETag metadata in one transaction and
    applies the ADR 0005 conflict rule per key: an older `sourceUpdatedAt` is
    refused (`conflict_older`); an equal one skips the domain write.
  - Per-key refreshes are deduplicated (ADR 0013).
  - `AppSyncCoordinator` runs staged plans (`SyncPlanner`) plus two bounded
    follow-ups: the release follow-up (`_followRelease`) and
    `_followHomeLatestResult`.
  - A resource whose stored `generatedAt` is earlier than the stored
    manifest's is due again once per run (`isBehindManifestRelease`).
  - A 404 is `RemoteFailure(notFound)`, after which cached data is preserved.

Publication facts that constrain the design:

- The sequencer keeps a document's `observedAt` (served as
  `meta.sourceUpdatedAt`) when its `snapshotRevision` is unchanged and assigns
  a fresh, strictly later one only to changed keys
  (`publication/sequencer/rules.ts`, ADR 0020 D1.10).
- Every document of a release carries one logical publication instant as
  `generatedAt`, strictly later than the release it replaces (ADR 0025 D4,
  amendment of 2026-10-14). Clients use it only to detect a newer release.
- Under the `calendar-horizon` freshness policy, which the `coordinated` and
  `none` provider modes use, a document's `staleAfter` is derived from the
  release's own calendar content. Identical content therefore gets the same
  absolute `staleAfter`, whenever it is republished
  (`publication/sequenced/freshness-horizon.ts`).
- Ordinary-publication admission rejects only a strictly older
  `sourceOrderingInput`; equality is admissible
  (`publication/sequencer/coordinator.ts`).
- Rollback copies every document named in the target's inventory verbatim and
  regenerates only volatile fields (ADR 0025 D8,
  `publication/sequenced/service.ts`). A version missing a base document is not
  a legal rollback target.
- `BootstrapData.mediaVersion` and `ContentManifest.mediaVersion` are
  `snapshotRevision` inputs (`publication/canonical/snapshot-schemas.ts`).
- Batch verification regenerates every document from the batch source and
  requires an exact match of the curated release labels, `mediaVersion`
  included (`ingest/batch-verification.ts`).
- Bootstrap's metadata is isolated (ADR 0014). It is presented as display-only
  freshness for bootstrap-materialized resources, read from its `staleAfter`
  and server flag, never its `sourceUpdatedAt` (Synchronization §3.1).

Verified gaps:

1. **Production publications carry no media.** Every provider-backed season
   source has `media: null` (enforced by `catalogProfilesMatch`), and curated
   season metadata types `mediaVersion` as `null`.
2. **No season or participation context.** `MediaAsset` has no season;
   ownership is single-owner per asset.
3. **No first-session media.** Media exists only on four detail resources, and
   a successful first-use bootstrap ends the run.
4. **The redesigned slots read empty review-only providers**:
   `driverStandingsPortraitsProvider` keyed `(season, driverId,
   constructorId)`, `constructorStandingsArtProvider` keyed `(season,
   constructorId)`, `calendarCircuitArtProvider` / `homeCircuitArtProvider`
   keyed `(season, round, circuitId)` (visual branch
   `design/visual-evolution-v1`, unmerged).
5. **No delivery infrastructure:** no R2 bucket; production API on
   `workers.dev` with no custom domain in repository evidence.
6. **No approved media:** the rights register is empty.

## Decision

### D1 - One authoritative season media catalog (Decision)

Each season has one **SeasonMediaCatalog**: the media assets that season
uses, plus explicit contextual associations to existing GridView identities.
It is the only source the redesigned slots read. Asset descriptors are not
duplicated into bootstrap, collections or detail resources.

```
SeasonMediaCatalog {
  season: integer
  catalogVersion: string | null     // content-derived (D4); null = no curated catalog
  assets: MediaAsset[]              // the existing contract shape; unique ids;
                                    // exactly the assets the associations use
  driverPortraits:  [{ driverId, constructorId, mediaId }]
  constructorCars:  [{ constructorId, mediaId }]
  constructorLogos: [{ constructorId, mediaId }]
  grandPrixLayouts: [{ round, circuitId, mediaId }]
}
```

Associations (all **Decision**):

| Association | Identity (unique per catalog) | Asset must be |
| --- | --- | --- |
| Driver portrait | `(season, driverId, constructorId)` | `driver`/`driverId`, category `portrait` |
| Constructor car | `(season, constructorId)` | `constructor`/`constructorId`, category `car` |
| Constructor logo | `(season, constructorId)` | `constructor`/`constructorId`, category `logo` |
| Grand Prix layout | `(season, round)`; `circuitId` is an asserted attribute | `circuit`/`circuitId`, category `circuit_layout` |

- An association has no identifier of its own. It is its natural key within
  one season's catalog, and it points to exactly one asset id.
- Identifiers are GridView ids only, never provider ids.
- **Participation (ADR 0026):** a portrait is keyed by driver and team, not by
  a span. A mid-season transfer yields two associations, and a driver who
  leaves and rejoins one team in a season reuses one. Season-entry ids are not
  used, because spans can be re-derived and the portrait follows the team.
- **Strict context, no cross-context fallback:** a slot shows only the asset
  associated with its exact key. A layout is shown only when the asserted
  `circuitId` also equals the round's circuit in local sporting data. The slot
  never shows another season's, another team's or another round's asset.
  Category substitution happens only where a slot policy already names it (the
  Explore team row's car, then logo, both from the same season and
  constructor).
- **Dormant associations are legal.** The server does not filter a catalog
  against the sporting data of the release that carries it. An association
  whose subject is absent from that release (a driver who never raced, a round
  renumbered or a circuit replaced) matches no slot and is inert. Exact-key
  matching on the client is the guarantee. This keeps the `media` document
  independent of sporting data, so its revision changes only when curated
  media changes, and so it can be carried into a rollback verbatim (D6).
  Associations must still name ids in the reviewed identity catalog
  (ADR 0029-0031), which `validate:content` checks.

### D2 - Asset identity, version and sharing (Decision)

The question this answers: the 2025 and 2026 catalogs use Monza's layout, and
in 2027 the circuit is physically reconfigured. Fetching the 2027 catalog must
not change what 2025 or 2026 show.

**Asset identity.** A `MediaAsset.id` names one **visual subject**: what the
image depicts, in its historical context. Examples: Hamilton as a Ferrari
driver in a 2025 portrait, Ferrari's 2026 livery, Monza's circuit
configuration in use since 2000, or one logo design. `entityType`,
`entityId` and `category` are bound to the id forever. Ids are opaque: they
never embed a version, and nothing parses them.

**Asset version.** `version` (`v<N>`) is a **correction** of the same subject:
a better crop, a re-processed or higher-quality master, a colour fix, a
metadata or credit change, or a rights-driven substitute that depicts the same
subject in the same context.

- Each id has exactly one current version in curated content, because the
  rights register holds one record per id and the gate already refuses
  duplicates.
- Versions only move forward and are never reissued. Published objects are
  immutable (M2a).
- `id@version` is an **immutable descriptor**. Any change to any descriptor
  field (variants, URLs, attribution, licence, format, aspect ratio, fallback
  category) requires a new version.

**The rule that separates the two (Decision).** A new version replaces the
image for every catalog that references the id. If any referencing season must
keep the existing image, the change is a new subject and needs a **new id**.

| Change | Outcome |
| --- | --- |
| Monza reconfigured for 2027 | new id `monza-layout-2027`; 2025/2026 keep `monza-layout-2000` |
| `monza-layout-2000` v1 had a rendering defect | `monza-layout-2000` v2; 2025 and 2026 both receive it, correctly |
| Ferrari's 2026 livery | new id `ferrari-car-2026`; 2025 keeps `ferrari-car-2025` |
| New 2026 Hamilton photo, 2025 keeps the old one | new id `lewis-hamilton-ferrari-2026-portrait` |
| Old Hamilton photo's rights withdrawn; an equivalent licensed photo replaces it everywhere | new version of the existing id |
| A logo redesign | new id; seasons before it keep the old logo |

**Cross-season sharing.** A catalog references assets; it does not own them.
One asset may back many associations, in one season or many.

- The curated descriptor is defined once (D4), so two catalog files cannot
  disagree about it.
- Published releases can briefly disagree: each season is republished
  separately, so after a correction the 2025 active release can still carry
  v1 while 2026 carries v2. That is propagation, not conflict. Both versions
  depict the same subject, and the operator procedure (D12) republishes every
  referencing season.
- On the client, one `media_assets` row per id keeps the **highest** version
  it has seen while that row exists (D7). A slow or stale response for one
  season therefore cannot downgrade what another season upgraded.
- **Season isolation, precisely.** A response for season A can never alter
  season B's association rows. It **may** advance a shared asset descriptor
  that B also references. That is intentional, and permitted only because a
  version is, by the rule above, valid for every season that references it.

**Client handling of an incoming descriptor (Decision), compared with the
stored row for the same id:**

| Incoming | Effect |
| --- | --- |
| No stored row | Insert the descriptor and its variants |
| Lower version | Keep the stored, newer descriptor; write nothing for this asset |
| Equal version, identical descriptor | No-op |
| Equal version, **conflicting** descriptor | **Consistency failure.** The whole catalog response is rejected, with a bounded failure category (name fixed in M5). Nothing is applied: no descriptor, no variant, no link and no marker. The response is checked before or inside the single `ResourceSync` transaction, which rolls back. Local rows and metadata are preserved, and the resource is retried on the next run, once per run, never in a loop. A server that keeps publishing the conflict keeps failing visibly until it is fixed. |
| Higher valid version | Replace the shared descriptor and all its variants in the same transaction as the catalog's links |

"Identical" means equal after the same canonical normalization the contract
validator applies: every descriptor field, including every variant's URL and
dimensions.

**Scope of the monotonicity guarantee.** It holds only while the asset row is
retained. The orphan sweep (D7) deletes a row, and with it the locally
remembered version. A later response could then insert a lower version again,
for example a stale cached response for a historical season after the asset
had been swept. No lifetime guarantee is claimed after that history is gone,
and no tombstone or version-history table is added without a demonstrated
requirement. Preventing unauthorized version regressions is the job of the
authoritative side: the forward-only register, the immutable descriptor
objects (M9) and publication validation.

**Conflict detection.**

| Where | Check |
| --- | --- |
| `validate:content` (M3) | one descriptor per id; every association's asset exists, matches the association kind's entity and category; association keys unique per catalog; `catalogVersion` equals its derived value (D4) |
| Upload (M9) | `publishMedia` writes an immutable descriptor object per `id@version` next to the variants. The existing `head` plus content-hash check then refuses a changed descriptor at an existing version, and a new version whose entity, entity id or category differs from the previous version's descriptor. The object store is the durable history Git does not provide. |
| Review (M3 tooling) | a new version lists every season catalog that references the id, so the reviewer confirms the change applies to all of them |
| Client (M5) | the descriptor table above; an equal-version conflict rejects the whole catalog. A malformed version token, or a duplicate asset id within one catalog, makes the whole catalog contract-invalid. |

**Alternatives compared:**

| Model | What it guarantees | What it costs | Verdict |
| --- | --- | --- | --- |
| A. Distinct ids per historical subject; version = correction; one current version per id | Different historical subjects never share an id; corrections reach every season deliberately and reviewably | The "every referencing season" rule; a correction or withdrawal needs each referencing season republished | **Chosen.** It fits the existing register, keys and local schema unchanged |
| B. Explicit `id@version` references; versions coexist | Each catalog pins its exact image | `(id, version)` keys in `media_assets`, `media_variants` and every link table; a register keyed by `(id, version)`, which the gate refuses today; attribution per version; each catalog re-pinned by hand to receive a correction. Version would mean both "correction" and "different subject". | Rejected: more state, no extra guarantee under A's rule |
| C. A globally advancing version with no subject constraint (what the earlier draft implied) | Nothing about history | A 2027 change at `v2` silently rewrites 2025 and 2026 | Rejected: cannot guarantee historical correctness |

### D3 - API, outcomes and first-session synchronization (Decision; amends ADR 0015)

**Resource.**

- New season-scoped resource `GET /v1/seasons/{season}/media` returns
  `{ data: SeasonMediaCatalog, meta: SeasonSnapshotMeta }`, with the standard
  ETag, 304 and `Cache-Control` behaviour.
- `MediaAsset` is reused unchanged. The detail resources' `media` fields stay
  in the contract and stay `null` from the provider path, so nothing writes
  both sources for one slot.
- `/v1/content/manifest` and bootstrap keep `mediaVersion`, which now echoes
  the current season's `catalogVersion` (D5).

**Not embedded in bootstrap (final product decision).** Media
synchronization never delays or gates sporting data.

**Client resource.** `SeasonMediaSyncResource(season)` with key `media:<year>`.
It is an automatic core resource only for the current season, in the
`exploreAndContent` stage. For any other season it is on demand. It is a
normal `SyncResource`, served by the existing `ResourceSync` and
`AppSyncCoordinator`; no coordinator, scheduler or blocking startup stage is
added.

**First-launch scheduling (amends ADR 0015 "First-use policy").**

1. With no usable first-screen cache, the run plans bootstrap only, as today.
2. Bootstrap commits, and the UI renders from Drift. Nothing waits on media.
3. If bootstrap succeeded (200, or a valid 304), the run then executes one
   follow-up step, `_followSeasonMedia`, modelled on `_followHomeLatestResult`.
   It builds `SeasonMediaSyncResource` for the season that bootstrap just
   materialized. It runs that single resource only if it is due and not yet
   attempted in this run. It never re-plans the run, never adds another
   resource, and respects cancellation.
4. After a failed bootstrap no media step runs. The minimal recovery plan stays
   minimal, as for `_followHomeLatestResult`.

A first launch therefore performs two logical resource refreshes, bootstrap
then the catalog, instead of one. The catalog refresh is normally one HTTP
request. The existing bounded ADR 0012 recovery can add one more where it
applies (a 304 with the local representation missing). ADR 0015's consequence
"Startup issues one request on an empty cache" becomes "two logical refreshes,
the second never blocking".

**Failure and retry.** A failed catalog request (network, 5xx, timeout,
contract-invalid, 404) is a failure outcome for `media:<year>` only. The run
still completes. Screen statuses are already resource-scoped, so no sporting
screen shows a loading or error affordance for it (M6 verifies this). There
is no in-run retry, no backoff timer and no loop. The next startup, foreground
or manual run finds `media:<year>` due (no successful record) and retries it
once through the ordinary core-set plan. A rate-limited response is not
retried immediately (ADR 0015).

**Later runs (amends ADR 0015 "Automatic scope").** `media:<year>` for the
current season is due under the ordinary rules: no record, server stale flag,
`staleAfter` passed, or behind the manifest's release. The release follow-up
therefore converges it in the run that discovers a new publication. Manual
refresh includes it.

**Freshness policy (Open, decided in M4).** The `media` document needs its
own explicit `staleAfter` policy. The sporting calendar horizon is not assumed
to suit curated media. Media changes only through a deployed catalog and a
publication, and every release already makes it "behind the release" once.
M4 chooses the policy and records its trade-offs: request volume, how fast
withdrawals propagate, and whether an expired catalog may raise a user-visible
notice (it must not raise a sporting staleness notice).

**ETag ownership and 304.**

- The `media:<year>` metadata row owns its validator and provenance. Bootstrap,
  the manifest and other seasons never write it (ADR 0014).
- A 304 records the validation only.
- If the season's catalog marker row (D7) is missing, the ADR 0012
  missing-local-data recovery applies: one unconditional refetch,
  repository-owned.

**Stale and out-of-order writes.**

- Concurrent requests for one key are deduplicated (ADR 0013).
- The conflict rule refuses a response whose `sourceUpdatedAt` is older than
  the stored one (`conflict_older`, local rows untouched). An equal one skips
  the domain write.
- The response's `season` must equal the key's season, or the payload is
  contract-invalid.
- A season's links are replaced in one transaction, and asset upserts follow
  D2's descriptor table (D7). A late response for season A therefore cannot
  touch season B's links, and cannot downgrade a shared descriptor whose row
  is retained.

**Season switching.**

- At a season transition the run re-plans as today. The new season's
  `media:<year>` has no record, so it is due and fetched in that run.
- The previous season's catalog rows and metadata are preserved untouched, and
  that catalog becomes an on-demand resource (ADR 0015 "Season transitions").

**Historical seasons.** A season-scoped screen showing a non-current season
refreshes that season's `media:<year>` through the existing on-demand
feature-controller path, only when it is missing or due. One request covers
the whole season, never one per entity.

**The five catalog states (Decision).** A missing document and a document
whose `catalogVersion` is `null` are **not** equivalent:

| # | Server state | Wire | Client effect |
| --- | --- | --- | --- |
| 1 | An older publication with **no `media` document** (before M4) | 404 `RESOURCE_NOT_AVAILABLE` | failure outcome; local rows preserved; retried on the next run |
| 2 | A published `media` document for a season with **no curated catalog file** | 200, `catalogVersion: null`, all lists empty | success: replace with empty; marker row records `null` |
| 3 | An **explicitly curated empty catalog** (a catalog file with no associations, for example after every asset was withdrawn) | 200, `catalogVersion` = the derived digest of the empty catalog (non-null), all lists empty | success: replace with empty; marker row records the digest |
| 4 | A **populated catalog** | 200, derived `catalogVersion`, assets and associations | success: replace the season's links transactionally (D7) |
| 5 | A **temporary retrieval or validation failure** (network, 5xx, timeout, contract-invalid payload, D2 consistency failure) | — | failure outcome; local rows preserved |

States 2 and 3 render identically: no media for that season. They stay
distinct, because 2 means nothing was ever curated and 3 means curation chose
nothing. A 304 is a validation of whichever state the device already holds:
metadata only, with ADR 0012 recovery if the marker row is missing.

- A transport or availability failure never erases valid local media.
- A deliberate withdrawal is always a successful catalog that no longer lists
  the item, never an error or a missing resource.
- Under D5's continuity rule, a season that has once published a catalog never
  answers 404 again under a post-M4 Worker. So a 404 can never stand in for a
  withdrawal and keep withdrawn links alive indefinitely.

**No per-entity requests.** Providers read the stored catalog in batched
queries (D7), and widgets trigger no requests. Image bytes load only for
visible slots, with the existing loader and no off-stage prefetch.

### D4 - Curated sources bundled with the Worker (Decision)

- **One descriptor source.** `content/media/media-assets.json`, an authoritative
  instance of the existing `media-assets` registry schema, holds every
  published `MediaAsset` descriptor once. M3 extends that schema's `status` to
  allow `authoritative`. `publishMedia` produces the fragments, and M4 tooling
  merges them into this file.
- **Association-only season catalogs.** `content/media/catalogs/<season>.json`
  lists one season's associations by `mediaId` and holds no descriptors. They
  are validated by a new `media-catalog.schema.json` and by `validate:content`
  (D2). The generator joins the associations with the descriptor source to
  emit each season's `assets`.
- **Verified delivery objects.** Add a descriptor after uploading and verifying
  its immutable objects (D9). Provenance and licence fields are informational.
- **`catalogVersion` is derived, never hand-edited.** It is a digest of the
  season's emitted catalog (D1). Its input rules (Decision):
  - the `catalogVersion` field itself is **excluded** from the input;
  - the input is the season, the resolved asset descriptors and the four
    association lists, after the closed contract normalization;
  - ordering is canonical: assets by `id`; driver portraits by `(driverId,
    constructorId)`; cars and logos by `constructorId`; layouts by `round`.
    Object keys are serialized in canonical order, so reordering equivalent
    input never changes the version;
  - every association change and every field of a referenced descriptor
    (including variants, version and attribution) changes it. A correction to
    a shared asset therefore changes every referencing season's version, and
    batch verification and drift detection (D12) see it;
  - a season **with** a catalog file that lists nothing gets the digest of the
    empty catalog (state 3 in D3). Only a season with **no** catalog file has
    `null` (state 2).

  The exact serialization, hash algorithm and string representation are fixed
  in M3, reusing the existing canonical serialization and hashing utilities.
  `validate:content` recomputes the value and refuses a stale one.
- The Worker bundles the descriptor source and catalogs as imports, as it
  already bundles season metadata (`sync/coordinated/outcome/metadata.ts`).
  There is no new store, binding or second pointer. Changing media therefore
  needs a reviewed Worker deploy, as changing season metadata does.
- The JSON holds metadata and URLs only, never images.

### D5 - Publication: one document, one authority (Decision)

- `generateSnapshotSet` emits one additional season document, `media`, from the
  bundled catalog for that season. A season with no catalog file gets the
  explicit empty catalog (`catalogVersion: null`). All four producers call
  `generateSnapshotSet`, so batch verification regenerates the identical
  document. The document is not filtered against sporting data (D1).
- `curatedSeasonMetadata.mediaVersion` becomes `string | null`, equal to the
  bundled `catalogVersion`. Batch verification's existing exact-match rule then
  refuses a batch generated against a different catalog
  (`curated-metadata-mismatch`), as for any curated change.
- **Provider data stays independent.** Provider sources keep `media: null`,
  and the catalog never enters `ProviderSeasonSource`.
- **Provenance isolation.** A media-only change alters exactly three revisions:
  `media`, plus `bootstrap` and `content:manifest`, which echo `mediaVersion`.
  Every sporting document keeps its revision and therefore its
  `sourceUpdatedAt`. Why bootstrap changes, and why that is not sporting
  freshness, is explained in D12.
- **Legality of older versions:** `media` is **not** added to the base
  document list, so every existing version stays a legal rollback target.
- **Continuity rule (Decision).** Once a season's active release carries a
  `media` document, every later release of that season carries one:
  - ordinary publication, because the post-M4 generator always emits it;
  - curated republication, because it emits it by construction (D12);
  - rollback, because the active document is carried forward (D6).

  The sequenced service refuses a candidate without `media` when the active
  release has one (bounded reason `media-document-required`, exact name in
  M4). This is what makes a post-M4 404 impossible for a catalog-bearing
  season (D3). The continuity rule guarantees a `media` document's
  **presence**, not its **content**. On its own it does not prevent every
  catalog regression; D6 "Regression boundaries" sets out the other cases.
- **Cache invalidation:** the `media` document joins the per-document purge
  mapping (`cache/purge.ts`) for `/v1/seasons/{season}/media`. Image objects
  need no purge, because their URLs are immutable.
- **No independent active pointer** for media; ADR 0025's single authority is
  kept.

### D6 - Rollback and withdrawal (Decision; amends ADR 0025 D8 for one document)

**Rollback composition.** A rollback to target version T, while version A is
active, writes a new `pm1-…` version through the unchanged ADR 0025 D8 path
(provenance resolution, guards, `prepare`/`finalize`, fresh volatile fields).
Its documents are:

1. every document in T's inventory **except `media`**, with `data` copied
   verbatim, exactly as D8 requires today;
2. **except one field:** `mediaVersion` in `bootstrap` and `content:manifest`
   is set to the carried catalog's `catalogVersion` (or `null` when nothing is
   carried), so the echo cannot contradict the catalog;
3. **`media` copied verbatim from A**, when A has one. When A has none, the
   rollback has none, even if T had one. A withdrawn catalog is never
   resurrected from history.

Nothing is regenerated from the Worker bundle, and no provider is contacted.
The candidate is a pure function of (T's documents, A's `media` document), so
it is deterministic and independently reproducible. Historical immutable
documents are read, never modified. The new version is written alongside them,
as for any rollback.

**Interactions:**

| Concern | Effect |
| --- | --- |
| Immutable snapshot sets | T and A are unchanged; the new version is a new immutable set |
| Publication sequencer | Unchanged protocol. `media`'s revision equals A's, so its `observedAt` and `sourceUpdatedAt` are retained. `bootstrap` and `content:manifest` follow the ordinary two-case rule. No second active pointer |
| Canonical regeneration and verification | Rollback has never regenerated; it validates every document with the closed contract validators and commits a manifest that includes `media`. M4 adds a test that the rollback's `media` `data` is byte-equal to A's |
| Publication identity and timestamps | A new version from `prepare`; `generatedAt` is the new logical instant on every document. Under `calendar-horizon`, `staleAfter` derives from T's calendar as today |
| Associations whose subjects are absent from T | Dormant (D1): they match no slot. Nothing is filtered or rewritten |
| Targets created before catalogs existed | Legal targets as today. The rollback carries A's catalog, so clients see no change in media |
| Explicit withdrawals | Already reflected in A's catalog, so they survive any rollback |
| Previously cached client metadata | `media:<year>` arrives as a 200 (new version, new ETag) with an equal `sourceUpdatedAt`: rule 3 skips the domain write and adopts the new `generatedAt` and `staleAfter`. Local media is unchanged |

**Consequence (explicit).** A rollback cannot undo a media change. A media
mistake is corrected forward, by editing the curated catalog and running a
curated republication (D12). This is deliberate: rollback exists to undo bad
sporting data, and media has its own forward path.

**Alternatives compared:**

| Alternative | Why not chosen |
| --- | --- |
| Copy T's `media` verbatim (ADR 0025 D8 unchanged) | Resurrects withdrawn assets. For a pre-M4 T it produces no catalog, so clients get 404 and keep withdrawn links indefinitely |
| Carry A's catalog filtered against T's sporting data | The `media` revision changes, so clients rewrite links for nothing, and the filter must be specified over documents rather than sources. Exact-key matching already makes dormant links inert |
| T's catalog minus a bundled withdrawal ledger | A new authoritative artifact to keep in sync; resurrects superseded versions and non-rights removals; rollback output depends on the executing Worker's bundle |
| Regenerate `media` from the executing Worker's bundle | A rollback could then publish unreleased media changes, and its output would depend on the Worker version rather than on stored releases |
| Rollback publishes an empty catalog | Safe for rights but erases all valid media on every client |
| Rollback publishes no `media` document | 404, which clients treat as temporary, so withdrawals are never delivered |

**Examples** (season 2026; H = `lewis-hamilton-ferrari-2026-portrait`, F =
`ferrari-car-2026`):

| Release | How it was made | `media` | Client effect |
| --- | --- | --- | --- |
| R10 | pre-M4 ordinary | none | `media:2026` → 404; local preserved (nothing yet) |
| R11 | first post-M4 ordinary | `catalogVersion` c1, empty | 200 empty; marker row stored |
| R12 | curated republication | c2: H, F | 200; links for H and F; images load |
| R13 | curated republication withdrawing H | c3: F | 200; H unlinked and swept; credit gone |
| R14 = rollback to R10 | sporting from R10; `media` = c3 from R13 | c3, same revision | 200 skipped by rule 3; F stays, H stays withdrawn |
| R14′ = rollback to R12 instead | sporting from R12; `media` = c3 | c3 | same: H is not resurrected |
| (variant) active is R10, rollback to R9 | no catalog ever published | none | 404 as before; nothing to withdraw |

**Withdrawal procedure.**

1. Remove the asset's associations from every season catalog, remove its
   descriptor and exclude the master from any future upload inventory.
2. Deploy the Worker. Then, for **every** season whose active release
   references the id, run a curated republication (D12). The drift check (D12)
   lists the seasons still serving it. A withdrawal is complete only when that
   list is empty.
3. Clients that sync a republished season drop the links. The orphan sweep
   removes descriptors no season or owner references (D7), and the credit
   disappears reactively.
4. Device-cached bytes become unreachable and are evicted by the cache policy
   (30 days or 400 objects).
5. R2 objects for `id@version` are deleted only once no active release of any
   season references them and the retention window has passed. They are
   deleted immediately if a rights holder requires it.

**Three delivery layers, removed separately.** Deleting an R2 object does not
remove every copy:

| Layer | What holds a copy | What removes it |
| --- | --- | --- |
| Device cache | `MediaCache` on each device | Normal eviction (30 days or 400 objects) once no descriptor references the URL. While one does, cached bytes keep displaying. |
| CDN / edge cache | Cloudflare edge copies of image responses, served with `max-age=31536000, immutable`, plus any cached catalog API responses | Cache purge by URL. Origin deletion alone does not invalidate them, and an immutable year-long lifetime means they would otherwise persist. |
| R2 origin | The object | Object deletion |

M9 must define the urgent-withdrawal procedure across all three: catalog
republication, purge of every affected image URL and of the catalog route,
origin deletion, and the retention window for ordinary withdrawals. M9 must
also confirm what a purge can and cannot reach, for example caches outside
Cloudflare.

**Replacement and correction:** a new version, or a new id (D2), published
alongside the old objects. The same republication and retention rules apply.

**Limits of offline enforcement (stated plainly):**

- A device that stays offline keeps showing withdrawn media from its cache
  until it reconnects and syncs that season's catalog. Nothing can reach it
  sooner.
- Historical seasons are on demand. A device that never reopens a past season
  keeps that season's withdrawn links in Drift, displayed only if the season is
  opened. When it is opened, cached rows render first and the on-demand
  refresh then replaces them, so a withdrawn image can appear briefly.
- Image bytes already in the device cache stay displayable while a descriptor
  references them, even after the R2 object is deleted. Deleting the object
  and purging the edge stop further downloads only.
- The hard guarantee is therefore: an online client that syncs the affected
  season converges within one run. Everything else is eventual.

**Regression boundaries (Decision; safeguards defined in M4).** Three
mechanisms could put withdrawn or superseded media back. They are distinct,
and only the first is solved by this ADR:

| Case | What happens | Safeguard |
| --- | --- | --- |
| **Sporting rollback** (ADR 0025 D8) | Carries the active `media` forward; never restores a withdrawn catalog | This ADR (composition above) |
| **Ordinary publication from a stale curated bundle**: a Worker deployed with an older descriptor source or catalog than the one already published, after a correction or withdrawal | The generator would emit the older `media`, re-publishing withdrawn assets or superseded versions. The continuity rule does not detect this: a document is still present. | **Required in M4.** M4 must make it impossible for an ordinary publication to silently undo a completed withdrawal or correction. Candidates: refuse a generated `media` that is older than the active one by a curated ordering marker; or let only curated republication change `media`, with ordinary publications carrying the active document forward; or a deploy-time check that the bundle is not behind production. M4 chooses one, and records the operational prerequisite. |
| **Worker code rollback** | Code from before M4 serves no `media` route and publishes no `media` document, so clients see 404 and preserve their rows. Code after M4 with an older bundle is the stale-bundle case above. | Operational prerequisite (M4 runbook): no Worker code rollback across M4, or to an older curated bundle, while a withdrawal or correction is in force, unless the M4 safeguard covers it. Recovery is redeploying current code and republishing. |

The continuity rule (D5) guarantees only that the document exists. It is not
claimed to prevent every catalog regression.

### D7 - Local persistence (Decision; exact DDL in M5)

- **Reuse** `media_assets` (primary key `id`, one row per subject) and
  `media_variants` unchanged. No image bytes in Drift. Under D2, the existing
  asset table is sufficient: coexisting versions are never needed locally.
- **New tables (schema v3, additive):**
  - `season_driver_portraits(season, driverId, constructorId, mediaId)`, PK
    `(season, driverId, constructorId)`;
  - `season_constructor_media(season, constructorId, kind, mediaId)` with
    `kind ∈ {car, logo}`, PK `(season, constructorId, kind)`;
  - `season_grand_prix_layouts(season, round, circuitId, mediaId)`, PK
    `(season, round)`;
  - `season_media_catalogs(season, catalogVersion)`, PK `season`: the marker
    that a season's catalog was materialized, possibly empty. It is the ADR 0012
    "local representation", so an explicit empty catalog is distinguishable
    from one never stored.
- Three link tables remain the simplest correct shape. A single polymorphic
  table would need nullable key columns, or a stringly composite key, to
  express three key shapes.
- **Foreign keys:**
  - each link table's `mediaId` references `media_assets(id)` with
    **`ON DELETE RESTRICT`**, so SQLite itself refuses to delete an asset that
    any season still references;
  - there are no foreign keys to sporting rows, because season entries are
    replaced wholesale and a cascade would silently drop links; sporting ids
    are validated slugs instead.
- **Ownership:** a season's catalog owns that season's link rows and marker
  only. It owns no asset. Legacy owner tables own their own rows. Asset rows
  are shared and belong to no writer.
- **Version-monotonic asset upsert**, shared by both writers, exactly as D2's
  descriptor table defines it. Insert or higher replaces the descriptor and
  all its variants. Lower or equal-identical writes nothing. Equal-conflicting
  throws a consistency failure that rolls back the writer's whole transaction.
  Versions compare numerically (`v10` > `v9`). Monotonicity holds only while
  the row exists (D2).
- **Transactional season replacement**, inside the existing `ResourceSync`
  transaction and only after the conflict rule accepts the response:
  1. upsert the catalog's assets (monotonic);
  2. delete the season's link rows;
  3. insert the new ones and upsert the marker;
  4. run the orphan sweep.

  Any failure rolls back to the previous catalog.
- **Legacy writer coexistence:** `replaceOwnerMedia` changes in M5. It
  deletes only its own owner's association rows, uses the monotonic upsert,
  and then runs the sweep. It never deletes an asset directly, so a legacy
  write can never remove or downgrade an asset a catalog references. Production
  does not call it today, because detail `media` is always `null`.
- **Orphan sweep:** delete `media_assets` rows referenced by none of the four
  owner tables and none of the three season link tables. Variants cascade. It
  runs in the same transaction as every media write, so attribution never
  shows an orphan.
- **Reads:** for a season, at most three link queries plus one asset query and
  one variant query, batched by `mediaId`. No N+1. Results feed providers keyed
  exactly like the review-only providers (D8).
- **Attribution** keeps reading `media_assets`, so the credits of every stored
  catalog appear on the acknowledgements screen, and withdrawal removes them
  reactively when the sweep runs.
- **Migration:** `if (from < 3)` creates the four tables. There is no data
  migration, because production holds no media rows. Downgrade is unsupported,
  as for every Drift version.

### D8 - Visual integration (Decision; implementation in M7)

The redesigned screens stay as designed. M7 gives the existing providers
production bodies that read the persisted catalog for the exact key they
already use:

- `driverStandingsPortraitsProvider` → `season_driver_portraits`;
- `constructorStandingsArtProvider` → cars;
- `calendarCircuitArtProvider` / `homeCircuitArtProvider` →
  `season_grand_prix_layouts`, shown only when `circuitId` matches (D1).

Each builds its request through `requestForAsset` and the existing selector.
The review harness keeps overriding the same providers. No layout, framing,
placement or styling change. Closed per-slot category lists are added to
`MediaSlotPolicy`. Faceted illustrations are excluded and are never a
fallback.

**Detail screens (product decision, Decision).** Driver, constructor, circuit
and Grand Prix detail screens must eventually read the season media catalog
too.

- M7 fixes the exact season and participation selection rules from the
  existing navigation and domain context. For example, the season a detail
  screen was opened for, and the driver's constructor in that season.
- When the context is missing or ambiguous (several constructors in one
  season with no team in context, or no season in context), the slot shows
  the existing placeholder. It never substitutes media from another season,
  team or round.
- Existing layouts and image presentation are preserved. Visual polishing
  stays in the final visual phase.
- Until M7, detail screens keep their owner-based slots, which are empty in
  production.

### D9 - Storage, delivery and activation (Recommendation; provisioning deferred to M9)

- **Delivery:** Cloudflare R2 serves immutable, versioned public URLs with
  long-lived `Cache-Control: public, max-age=31536000, immutable`. The two
  options:
  1. **A public bucket on a custom domain.** No Worker involvement, no binding,
     the simplest serving path. It requires a Cloudflare zone, which the
     repository does not show.
  2. **A Worker route with an R2 binding.** Works on the existing `workers.dev`
     host, at the cost of Worker invocations and a binding.

  `r2.dev` URLs are not a production option. The domain is chosen in M9.

  **M9 decision (2026-11-29):** option 2, a `/media/*` route on the existing
  API Worker with an optional `MEDIA_BUCKET` binding. No zone exists, Workers
  Paid already covers the requests, and with no edge cache on `workers.dev` an
  urgent withdrawal is an object deletion. Descriptor objects live at
  `media/descriptors/<asset-id>/<version>.json`, keyed by id alone so an earlier
  version is found even when a later one names another entity. Provisioning
  stays a separate, authorised step (GridView_Media.md §18).
- **Upload and verification:**
  1. `publishMedia` gains a real store adapter for staging first (production
     stays refused by default);
  2. every put is followed by a head and content-hash verification;
  3. the immutable descriptor object per `id@version` is written and checked
     (D2);
  4. the object inventory, with hashes, becomes the upload record;
  5. the descriptor source is updated only after its objects are verified;
  6. publication activation is the release that ships that catalog (D5, D12).
- **Device cache unchanged:** one shared cache, and the immutable URL is the
  invalidation boundary. The limits (30 days, 400 objects) are revisited only
  with measurements.

### D10 - Master storage and the importer boundary (Recommendation; finalized in M8)

- **Masters live outside Git** in a private operator workspace: masters,
  acquisition inventories and processing output. Committed to Git: the rights
  register (the approval authority), the descriptor source, catalogs and
  schemas. Never images: `inventory-isolation.test.ts` is unchanged. The
  workspace's location and structure are deferred to M8.
- **The contradiction M2b recorded is resolved in M8.** `sourceFile` is
  register-relative, and the canonical register lives under `content/`, which
  may hold no images. Recommendation:
  1. add an explicit masters root to the CLI (`--masters <dir>`), defaulting
     to the register's directory so M2b behaviour is unchanged;
  2. extend the rights record with `sourceSha256`, so a master in an external
     workspace is pinned by content;
  3. reword the schema note that allows committed owned masters.

  **M8 (2026-11-29):** implemented as recommended. `sourceSha256` is optional
  in the schema and required by publication whenever `--masters` is given. The
  workspace layout and importer commands are in GridView_Media.md §18.

  This keeps one source inventory and reproducible processing, because the
  same master hash gives the same output on the canonical platform.
- **Importer (operator-run, separate stages):**
  1. source discovery;
  2. candidate identification;
  3. mapping to GridView ids and season context, including the D2 decision
     between a new version and a new id;
  4. acquisition authorization per source;
  5. downloading;
  6. master validation, reusing M2b's `inspectMasterInput`, not a parallel
     validator;
  7. provenance recording (source URL, reference page, observation time,
     source SHA-256, HTTP validators);
  8. select masters for publication according to the source terms and permissions;
  9. processing;
  10. publication.

  Generic fallback images, such as a source's silhouette placeholder, are
  detected by hash and dimensions and refused. Identity is confirmed by
  manual review. A source URL or a 200 response is evidence of neither
  identity nor permission.
- **Network requirements for the future downloader** (none exists):
  - an allowed-host list;
  - HTTPS only;
  - redirects followed manually and re-validated per hop, with a hop limit;
  - private, loopback and link-local address refusal;
  - connect and read timeouts;
  - a streaming byte cap equal to the input policy;
  - bounded concurrency;
  - 403 and 429 stop the host and honour `Retry-After`;
  - ETag/Last-Modified revalidation;
  - no arbitrary-URL proxy, no user-triggered transformation.

### D11 - Initial scope (Decision)

Designed for historical seasons; 2026 is the first complete catalog. Priority:
driver portraits, constructor cars, Grand Prix layouts, constructor logos.
Flags, tyre compounds and other categories are future extensions, only with a
product requirement. SVG stays unsupported. Controlled vector rasterization is
an **Open** question, not a commitment. No Faceted illustrations.

### D12 - Media-only curated republication (Decision: requirement and design; implementation in M4)

**Why.** A coordinated tick with nothing due publishes nothing, so a deployed
catalog change would otherwise wait for the next sporting change, which
off-season can be weeks away. Corrections and withdrawals (D6) need a
prompt, per-season path.

**Operation.** An authenticated admin operation, `republish-curated-media`,
behind the existing protected administration boundary (ADR 0009). It applies
to one season and takes no documents or timestamps from the operator.

**Preconditions (refused with bounded reasons, before any write):**

1. The season's authority is the sequencer with `cutoverState: 'active'`.
   Legacy-authority seasons are refused.
2. The active release A exists, and its inventory and every document are
   readable and valid (the rollback-completeness reads).
3. A's curated labels other than `mediaVersion` (`contentVersion`,
   `attributionVersion`, `seasonLabel`) equal the Worker's bundled curated
   metadata. Otherwise it is refused (`curated-metadata-mismatch`): a curated
   content change needs a regenerated publication, not this operation.
4. **Idempotency is judged on document presence and canonical content, never
   on version values alone.** The result is `skipped: idempotent`, with
   nothing written, only when A **has** a `media` document whose canonical
   `data` equals the document the bundle produces. A missing `media` document
   is never equal to anything. A pre-M4 A therefore always gets its first
   `media` document, even when the bundle's `catalogVersion` is `null` (state
   2 in D3) and A's `mediaVersion` echo is also `null`.

**Composition (deterministic):**

- **Sporting documents:** every document in A's inventory except `media`, with
  `data` copied verbatim. In `bootstrap` and `content:manifest`, only
  `mediaVersion` is set to the bundled `catalogVersion`.
- **`media`:** built from the bundled catalog by the same function
  `generateSnapshotSet` uses.
- **Volatile fields**, as for every release: the logical publication instant as
  `generatedAt`. `staleAfter` comes from the configured freshness policy; under
  `calendar-horizon` it is the same absolute horizon A's unchanged sporting
  content already had.
- **`sourceOrderingInput`:** A's committed value, unchanged. No new source
  observation exists, so the ordering input does not move.
- **Protocol:** `operationKind: 'ordinary-publication'`, which admits an equal
  ordering input, so no Durable Object change is needed. The ordinary
  `prepare`/`finalize` runs with A as expected predecessor; the participation
  and predecessor guards apply unchanged, and pass because sporting data is
  identical. Purge follows the existing mapping. The caller logs a bounded
  `publication.curated-media` operation and outcome.
- **No provider request** of any kind.

**Resulting timestamps:**

| Document | `snapshotRevision` | `sourceUpdatedAt` | `generatedAt` | `staleAfter` (`calendar-horizon`) |
| --- | --- | --- | --- | --- |
| calendar, standings, home, drivers, constructors, circuits, season, grand-prix:* | unchanged | **retained** | new release instant | unchanged absolute horizon |
| `media` | changed (or new) | fresh | new release instant | the explicit M4 media policy (D3) |
| `bootstrap` | changed (echo) | fresh | new release instant | unchanged absolute horizon |
| `content:manifest` | changed (echo) | fresh | new release instant | one hour, as always |

**Validation and regeneration:** the closed contract validators run on every
document, as for rollback. The operation also asserts that every copied
document's `data` equals A's apart from the `mediaVersion` echo. Re-running it
against the same A and the same bundle yields byte-identical `data`. The next
ordinary publication regenerates `media` from the same bundle, gets the same
revision, and causes no churn.

**Sequencing and rollback compatibility:** the expected-predecessor binding
makes a concurrent coordinated tick and a republication race cleanly. One
commits, and the other fails before commit with no effect. A republished
release is an ordinary release: it can be a rollback target, and a later
rollback carries its `media` forward (D6).

**Why bootstrap changes, and why that is not sporting freshness.** Bootstrap
embeds `mediaVersion`, a revision input, so its revision changes and the
sequencer assigns it a fresh `sourceUpdatedAt`. That value is bootstrap's own,
isolated provenance (ADR 0014):

- it is never projected onto per-resource records;
- the display-only presentation of bootstrap-materialized freshness reads
  bootstrap's `staleAfter` and server flag, not its `sourceUpdatedAt`
  (Synchronization §3.1), and under `calendar-horizon` that `staleAfter` is
  unchanged;
- Home's embedded `freshness` data is copied unchanged.

Every sporting document keeps its own `sourceUpdatedAt`, the value that orders
and states sporting freshness. The new `generatedAt` identifies the release,
which ADR 0005 never treats as source recency. It does make every core
resource "behind the release" once, so active clients re-request each core
resource once. That is the cost of any release.

Dropping the echo was considered, which would leave bootstrap untouched. It
was rejected: batch verification relies on `mediaVersion` as a curated label,
and the echo is an existing contract field that should not silently go stale.

**Drift check (Recommendation, M4).** A read-only admin report lists, per
sequencer-active season, whether the active release has a `media` document
and whether its canonical content equals the bundled catalog's, with both
`catalogVersion` values for reference. A difference, or a missing document, is
a season that needs a curated republication.
The withdrawal and correction procedures finish only when the report is
clean.

## Alternatives considered

| Alternative | Why not chosen |
| --- | --- |
| Add season/team fields to `MediaAsset` and keep entity-owned media | Changes every entity schema; keeps the single-owner limit; detail and collection writes would race over one owner |
| Media descriptors on bootstrap and collection summaries | 4-5 copies of each descriptor; every media change rewrites sporting documents' revisions and provenance |
| Catalog embedded in bootstrap | Rejected by product decision; couples curated and first-use payloads and duplicates the catalog |
| Separate media publication with its own active pointer | A second authority; rollback, purge and convergence become cross-pointer problems |
| Catalog in KV/R2 read at request time instead of bundled | A new mutable store and coordination problem for no gain at 2026 scale |
| Hotlinking or proxying a source CDN | No permission, no immutability, breaks the URL policy and cache model |
| Explicit `id@version` references (D2 model B) | Composite keys everywhere for no guarantee model A lacks |
| Server-side filtering of catalogs against sporting data | Couples the `media` revision to sporting data and complicates rollback; exact-key matching already makes absent subjects inert |
| Single polymorphic link table | Nullable or stringly keys for three key shapes; weaker constraints |
| Foreign keys from links to driver/constructor rows | Season entries are replaced wholesale; cascades would drop links |
| Cascading link deletes from `media_assets` | A stray asset delete would silently drop live links; `RESTRICT` makes it impossible |

## Consequences

- Sporting and media data stay independent end to end. Media never blocks a
  sporting publication or the app's sporting rendering, and a media change
  never refreshes a sporting document's provenance.
- A first launch performs two logical refreshes; ADR 0012 recovery may add one
  HTTP request. Later runs add one refresh for the current season while it is
  due (a 304 when unchanged).
- Media changes need a reviewed Worker deploy and then a publication: the next
  ordinary publication, or a curated republication for each affected season.
- Corrections and withdrawals of a shared asset need every referencing season
  republished. The drift check makes that verifiable.
- A rollback cannot revert media. Media is corrected forward.
- ADR 0025 D8 gains a one-document exception, and ADR 0015's first-use and
  automatic-scope policies gain one resource. Both amendments are accepted
  and recorded in those ADRs. Neither is implemented before M4 and M6.
- Stale curated bundles and Worker code rollbacks remain regression risks
  until M4 adds its safeguard (D6).
- `replaceOwnerMedia` must become orphan-aware and version-monotonic before
  catalog rows exist.
- The redesigned providers become production code. Their keys are already
  correct.

## Migration and backward compatibility

- **API:** additive: one new path and schema. The existing
  `RESOURCE_NOT_AVAILABLE` 404 is reused. Older apps never call the route, and
  `mediaVersion` was already in the manifest and bootstrap.
- **Publication:** versions without `media` stay legal snapshot rollback targets.
  The continuity rule applies from the first release carrying the catalog.
- **Batches:** a batch generated before the bundled catalog changes is refused
  and must be regenerated, as for any curated change.
- **Drift:** additive v3, with no data migration.

## Testing and acceptance criteria (per phase)

- **Contract and curated content (M3):**
  - schema and fixture validation;
  - `validate:content` refuses a duplicate descriptor id, a category or
    association mismatch, a duplicate
    association key; an association naming an id outside the identity
    catalog; a stale `catalogVersion`;
  - `catalogVersion` is deterministic and independent of input order;
    excludes itself; changes on every association and descriptor change;
    is `null` only without a catalog file, and the empty-catalog digest is
    non-null;
  - the reviewer report lists every catalog referencing a changed id.
- **Backend (M4):**
  - the generator emits `media` deterministically, and batch verification
    regenerates it;
  - a media-only change leaves every sporting document's `sourceUpdatedAt`
    unchanged (asserted through the sequencer);
  - rollback carries A's `media` verbatim, for targets with and without
    `media`, and carries none when A has none;
  - the continuity refusal;
  - curated republication: preconditions; idempotent skip only for an equal
    present document; the first null-version document is published, not
    skipped; retained sporting timestamps; unchanged `calendar-horizon`
    `staleAfter`; a predecessor race with an ordinary tick; no provider call;
  - the stale-bundle safeguard refuses (or neutralizes) a publication that
    would undo a withdrawal or correction;
  - the explicit media freshness policy;
  - 404 for a release without `media`; purge mapping; drift report.
- **Drift (M5):**
  - migration v2→v3;
  - transactional replace and rollback on failure;
  - descriptor handling: insert, lower, equal-identical, higher, and an
    equal-version conflict that rejects the whole catalog with nothing
    applied;
  - a swept asset's version is forgotten (documented, not prevented);
  - `RESTRICT` refuses deleting a referenced asset;
  - orphan sweep across all seven tables;
  - shared assets across seasons, including a stale lower-version catalog
    after a higher one;
  - legacy writer cannot delete or downgrade a catalog asset;
  - explicit empty catalog with marker; attribution reacts; no N+1.
- **Sync (M6):**
  - a first launch issues bootstrap, then exactly one catalog request;
  - a failed catalog request leaves sporting screens free of error and loading
    states, and is retried on the next run only;
  - 200, empty 200, 304, 304 with a missing marker, 404 and failure each
    produce the effect in D3;
  - `conflict_older` refusal; season transition; on-demand historical season;
    offline restart keeps the catalog; no new coordinator.
- **Presentation (M7):**
  - exact-key matching, including a mid-season transfer and a layout whose
    circuit changed;
  - detail screens select by season and participation context, and show the
    placeholder when the context is missing or ambiguous;
  - dormant associations render nothing;
  - no cross-context fallback; placeholder behaviour unchanged;
  - dark and light themes; semantics; canonical goldens through the existing
    workflow.
- **Staging slice (M10):** one portrait, one car and one layout with permitted
  or synthetic media, end to end, plus:
  - cold and warm cache;
  - an urgent withdrawal across device cache, edge purge and origin deletion;
  - a correction shared by two seasons;
  - a withdrawal followed by a rollback;
  - a curated republication;
  - a physical-device check.

## Open decisions

| Decision | Owner | Phase |
| --- | --- | --- |
| `catalogVersion` serialization, hash algorithm and representation (D4) | Engineering | M3 |
| Detail-screen season and participation selection rules (D8) | Product owner + engineering | M7 |
| Explicit freshness policy for the `media` document (D3) | Engineering + product owner | M4 - **decided**, see below |
| Stale-bundle safeguard against undoing a withdrawal or correction (D6) | Engineering + product owner | M4 - **decided**, see below |
| Urgent-withdrawal procedure: edge purge, origin deletion, retention (D6) | Product owner + operator | M9 |
| Delivery: custom domain (requires a zone) versus Worker route + R2 binding | Product owner (infrastructure, cost) | M9 |
| Masters root and `sourceSha256` register extension; operator workspace location and structure | Product owner + operator | M8 |
| R2 object retention window after withdrawal or replacement | Product owner (rights) | M9 |
| Category substitution per slot beyond the existing team-row car → logo | Product owner (visual) | M7 |
| Controlled vector rasterization | Product owner | Future |
| Rights for any real asset | Product owner / rights holders | Before M11 |

Closed at acceptance (2026-11-29): same-session fetching (D3), the media-only
update path (D12), both amendments, and whether detail screens use the
catalog (D8: they do).

## M4 implementation decisions (2026-11-29)

- **Media freshness (D3).** The `media` document's `staleAfter` is always
  `generatedAt` + 24 hours (`MEDIA_STALE_SECONDS`), under both freshness
  policies, including rollback and republication. Convergence is
  release-driven (every release makes `media:<year>` behind the manifest once);
  the daily expiry is a backstop costing at most one conditional request per
  device per day. It is not sporting freshness and must not raise a sporting
  staleness notice.
- **Stale-bundle safeguard (D6).** Each curated catalog file carries an
  append-only `previousCatalogVersions` list (not part of the digest). A Worker
  may replace the active `media` document only when the active
  `catalogVersion` is `null`, equals the bundle's, or is listed there. An
  older bundle does not know a later version, so it cannot replace it. An
  **ordinary publication holds** media instead of refusing (it carries the
  active document forward, as rollback does, and logs
  `publication.media.held`), so media never blocks sporting data;
  **curated republication refuses** (`media-bundle-behind`). A forgotten list
  entry fails closed. The Worker-code-rollback case stays an operational
  prerequisite (`GridView_Backend_Operations.md`).
- **Continuity** is refused as `media-document-required`. A release whose
  inventory or `media` document cannot be read is never treated as having
  none (`guard-predecessor-unavailable`).
- **Operator surface:** `POST /internal/admin/media/republish?season=YYYY` and
  `GET /internal/admin/media/drift`, sequencer authority only. Republication
  does not move the current-season pointer.
- **Scope limits:** the hold, continuity and carry-forward rules apply to the
  sequenced authority, which every deployed environment uses. The legacy
  publisher (local development) publishes the generated document as is.

## M5 and M6 implementation decisions (2026-11-29)

- **Drift v3** (`lib/core/database/season_media_tables.dart`) exactly as D7,
  with a `mediaId` index per link table so the orphan sweep and `RESTRICT`
  checks stay cheap. `SeasonMediaDao` owns the season tables; the shared
  monotonic upsert and the orphan sweep live in `MediaDao`.
- **Failure category** for an equal-version descriptor conflict:
  `media_version_conflict` (reported once as an invalid remote contract).
  Asset versions outside `v<N>` are refused as invalid entities.
- **Contract check placement:** the repository runs
  `seasonMediaCatalogProblems` on every `200` before `ResourceSync`, so a
  contract-invalid catalog is an `invalidResponse` failure and never reaches
  the database.
- **Legacy writer:** an id reused by `replaceOwnerMedia` at the same version
  with a different descriptor (for example another owner) is now a conflict,
  as D2 requires; an ownership move must carry a higher version.
- **On demand:** `SeasonMediaRepository.refreshSeasonMediaIfDue` is the single
  historical-season entry point (M7 screens call it); the current season stays
  owned by the coordinator.
- **Run settlement:** `media:<year>` never runs inside a stage. After a
  successful bootstrap (`_followSeasonMedia`) and in ordinary runs (where it
  is planned and evaluated like any core resource, then deferred), the
  coordinator publishes `AppSyncCompleted` first, refreshes the catalog
  without emitting a running state, then publishes a final completed state
  with the media outcome. No screen's refresh status waits on the catalog.
- **Observability:** `media:` keys report under their own bounded feature,
  `media`. A `404` is an ordinary state and is not reported.
- **ADR 0012 recovery limit (pre-existing, shared by every resource):** after a
  `304` with the marker missing, the unconditional refetch goes through the
  normal conflict rule, so if the stored record still holds the same
  `sourceUpdatedAt` the domain write is skipped. The marker can only go missing
  through external tampering, so this is recorded, not changed.

## Revised implementation roadmap

Each phase is a separate branch from verified `origin/master` with its own
review, CI and approval. Nothing below is authorized by this ADR.

| Phase | Scope | Out of scope |
| --- | --- | --- |
| **M3** Contract and curated schema | OpenAPI path and `SeasonMediaCatalog` schema; closed backend validator; authoritative `media-assets` status; association-only `media-catalog.schema.json`; derived `catalogVersion`; `validate:content` cross-checks with the register and identity catalog; reviewer report; fixtures; Flutter DTO | Any runtime behaviour |
| **M4** Backend generation and publication | Bundled descriptor source and catalogs; `media` document in `generateSnapshotSet`; `mediaVersion: string \| null`; batch regeneration; continuity refusal; rollback carry-forward; `republish-curated-media`; drift report; 404 for older releases; purge mapping; route; explicit media freshness policy; stale-bundle safeguard and its runbook prerequisites | Real assets (catalogs stay empty) |
| **M5** Drift v3 | Three link tables and the marker table; `RESTRICT` links; D2 descriptor handling including equal-version conflicts; orphan-aware `replaceOwnerMedia`; global orphan sweep; batched reads | Network |
| **M6** Synchronization | `SeasonMediaSyncResource` (automatic for the current season); `_followSeasonMedia` after a successful bootstrap; on-demand historical seasons; D3 outcome and five-state semantics; Synchronization §11 updated as implemented | A new coordinator |
| **M7** Visual integration (on the visual branch after it merges master) | Production bodies for the existing providers; slot policies; detail screens read the catalog with M7's selection rules | Layout or styling changes |
| **M8** Operator workspace and importer | Masters root; `sourceSha256`; provenance inventory; network-safe downloader (D10); reuse of M2b validation | Publication |
| **M9** Delivery | R2 bucket, domain or route decision, store adapter with verification and immutable descriptor objects; urgent-withdrawal procedure (edge purge, origin deletion, retention); staging only | Production publication |
| **M10** Staging vertical slice | One portrait, one car and one layout, permitted or synthetic, end to end; correction, withdrawal-plus-rollback and curated republication drills; device verification | Production |
| **M11** 2026 catalog and completion | Rights-cleared 2026 assets; remaining visual work and polish with real media; canonical goldens; integration to `master`; separately authorized production publication | — |

At acceptance (2026-11-29) the roadmap gained the following, with the phase
order unchanged:

- M3: the single descriptor source and the derived version.
- M4: the continuity rule, curated republication, the drift report, the
  explicit media freshness policy and the stale-bundle safeguard.
- M5: the marker table, `RESTRICT` and equal-version conflict handling.
- M7: detail-screen catalog use.
- M9: immutable descriptor objects and the urgent-withdrawal procedure.
- M10: the drills.

## Superseded guidance

The Faceted illustration direction is superseded for production media.
Specifically: the art-direction documents on the unmerged visual branch
`design/visual-evolution-v1`, under `docs/art-direction/`:
`Car_Illustration_Style_Guide.md`, `Circuit_Illustration_Style_Guide.md`,
`Driver_Portrait_Style_Guide.md`, `GridView_UI_Component_Spec_v1.md`,
`GridView_UI_North_Star_v0.1.md`, `GridView_Visual_Asset_Art_Direction.md`,
`GridView_Visual_Implementation_Plan_v1.md` and
`GridView_Visual_Proof_Plan_v0.1.md`, plus
`GridView_Illustration_Production_Plan_v1.md`, which is untracked in that
worktree. Those files are not on `master`, and the visual worktree is not
modified by M1. They must be marked superseded, not deleted, when that branch
is integrated (M7). Their layout and placement guidance remains the reference
for slot geometry.
