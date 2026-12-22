# 0033 - Published curated content

- Status: Accepted (2026-12-19, product owner decisions D1-D9 of the backend
  data remediation plan)
- Date: 2026-12-19
- Authorization: records decisions and the remediation sequence only. It
  changes no code, content data, catalog revision, Worker, schedule or
  publication. Every implementation PR and every remote step in
  [Implementation sequence](#implementation-sequence) needs its own approval.
  Identity Catalog Runbook §10 and the U11 single-operator rules still apply.
- Supplements: [ADR 0019](0019-formula-one-provider-legal-gate.md),
  [ADR 0022](0022-curated-provider-identifier-mappings.md),
  [ADR 0023](0023-multi-source-provider-coordination.md),
  [ADR 0026](0026-season-participation-semantics-and-derivation.md),
  [ADR 0028](0028-automatic-end-to-end-season-updates.md),
  [ADR 0029](0029-persistent-identity-discovery-and-reviewed-runtime-catalog.md),
  [ADR 0031](0031-identity-review-authority-and-catalog-cutover.md).
- Refines: ADR 0022 amendment A8 (weekend dates, D5 below). Each supplemented
  ADR carries a dated note that points here. None is superseded.
- Evidence: the 2026-12-19 real-data validation of `master` at `aee48c69`
  (staging debug APK and read-only production API requests). The report and
  screenshots are operator evidence and are not in the repository.

Labels: **Decision** = accepted with this ADR. **Future** = recorded, not
authorized, needs its own ADR or amendment. "Today" means `master` at
`aee48c69`.

## Context

The 2026-12-19 real-data validation compared every screen against Jolpica and
formula1.com. Results, points, standings order and all 23 rounds' session times
were correct. Four Google Play blockers and several smaller issues came from the
curated content and the publication shape, not from the provider or the app:

| Ref | Finding                                                                                              | Root cause                                                                                                                      |
| --- | ---------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------- |
| B1  | Spa lap record shows Verstappen 2020, 1:46.286. Correct: Sergio Pérez 2024, 1:44.701 (formula1.com). | Fixture value from `8ebaa085` (2026-07-18), never amended.                                                                      |
| B2  | Audi shows Swiss nationality, a green colour and a fixture biography.                                | Same fixture origin. `e43be64d` (2026-09-23) renamed the team and left every other property byte-identical.                     |
| B3  | Every event has `timezone: null`, so the Event and Both time preferences silently show device time.  | By design in `calendar-normalizer.ts`: Jolpica supplies no venue zone and no curated source exists.                             |
| B4  | Round 16 is called "Bahrain Grand Prix" although it is held at Sepang.                               | The event registry's `name`, which its schema calls a "Human-readable name for the reviewer", is published as `GrandPrix.name`. |
| M1  | No gaps in race classifications.                                                                     | ADR 0023 curator decision C-8.                                                                                                  |
| M2  | Lawson's standing has no team.                                                                       | ADR 0023 curator decision S-3 (two listed constructors give `null`).                                                            |
| M3  | Only 7 drivers, 6 constructors and 6 circuits have facts.                                            | Real identities were added to the mock files with `id` and `name` only (Provider Evaluation §8.8.1-§8.10).                      |
| M5  | Past sprint sessions read "status has not been confirmed".                                           | ADR 0028 D12 (race results only) and ADR 0022 A6 (`unknown` status).                                                            |
| M7  | Staging has not synchronized since 2026-11-24.                                                       | Owner decision 2026-11-23 (`wrangler.toml`): production is the only scheduled user of the Jolpica proxy.                        |

**How the mock data reached published environments.** The July 2026 mock
content (`content/registries/*.mock.json`, `content/seasons/2026/*.mock.json`)
was written for fixtures. `content/README.md` says it "must not be presented as
authoritative". From 2026-09-19 the real 2026 identities were added **into the
same files**, and Provider Evaluation §8.8.1 recorded that the existing physical
facts "are illustrative development data … not amended to match". The Jolpica
ports import these files directly (`curated-circuits.ts`,
`curated-participants.ts`, `providers/mappings/index.ts`). The identity catalog
seals them (`identity/catalog/source-spec.json`, `bundled-context.ts`).

The production seed P0 (dataset `2026.11.22.1`, activated 2026-11-23) lists ten
sources: six with `"sourceStatus": "mock"` and four with `"development"`. Its
notes say "NON-AUTHORITATIVE development data. Physical facts are
illustrative." No recorded decision accepted that for publication, and nothing
refuses it: the schema status vocabulary is only `mock | development`
(`content/schemas/common.schema.json`). Since the ADR 0031 cutover, a run reads
its facts from the **pinned catalog revision** (`identity/catalog/run-context.ts`),
so a corrected file in Git changes nothing published until a new revision is
imported, validated and activated.

## Decisions

### D1 - Mock development data and published curated content are separate

**Decision (owner D1).**

- **Separate sources.**
  - Published curated content lives in its own files, with no `.mock` or
    `.development` suffix.
  - The mock provider, fixtures and tests keep their own mock files. Those
    files may diverge freely and are never a source for a published
    environment.
  - A published row is never "corrected in place" inside a mock file.
- **A published status.**
  - The content status vocabulary gains `curated`.
  - `curated` means every row and every non-null field in the file has been
    reviewed under D3 and D4, with its provenance recorded.
  - `mock` and `development` keep their current meaning.
- **The published source set** is the catalog's source set (today
  `source-spec.json`). For season 2026 it is:
  - the driver, constructor, circuit and event registries;
  - season display names (D6);
  - provider mappings and evidence;
  - season metadata;
  - driver and constructor season entries.
- **Overrides.** The current `overrides.mock.json` is fixture data. It is not
  in the published set: its values never reached the Jolpica path (Audi is
  published as `#52e252`, not the override's `#e30613`). A curated override
  file enters the set only through its own review.
- **Relabelling reviewed files.** Files whose rows are already reviewed today
  (provider mappings and evidence, season metadata, season entries) are not
  rewritten. Each is moved to its published name and relabelled `curated`
  only after a review confirms every row.
- **Biographies.**
  - A mock biography is never published. Biographies are GridView-authored
    text, not provider facts.
  - The first curated dataset publishes none: every biography is `null`.
  - Publishing one later needs authored, reviewed text. The app renders no
    biography today.
- **Dataset version.** Every change to the published source set issues a new
  `datasetVersion`, as the season metadata file's note already requires.

### D2 - A check refuses mock data in published environments

**Decision.** **Published environments** are staging and production. Local
development, tests and the e2e demonstration Worker may still use mock
content, and must say so in their configuration. The check is fail-closed at
three points:

1. **Repository.**
   - A test asserts that every source the catalog seals, and every file the
     published composition imports, carries `status: "curated"`.
   - It also asserts that no published-path module imports a `*.mock.json` or
     `*.development.json` file. Dormancy and composition are proven the same
     way as in ADR 0022 A9.
2. **Seed and base import.**
   - The seed builder and the base-import validator (ADR 0031) refuse an
     artifact for staging or production if any source has a
     `sourceStatus` other than `curated`.
   - The refusal names the source path and its status, never content.
   - The R0, P0, R2 and later revisions stay valid history. The check governs
     new artifacts.
3. **Runtime publication.**
   - In staging and production, a run whose pinned catalog revision carries
     any non-`curated` source fails before submission with a bounded reason.
   - Last-known-good stays published, as with every other publication guard
     (ADR 0025).
   - The guard is enabled per environment once that environment has an
     active curated revision.
   - Until then it is present but off. Today's revisions are mock-sourced, so
     enabling it earlier would stop production's hourly ticks.
   - The implementing PR must show that no scheduled production tick fails
     between its deploy and the activation of the first curated revision.

### D3 - Sources for curated fields

**Decision (owner D2).** Jolpica values may pre-fill curated data **only as
reviewed evidence**, and only for these fields:

- **Driver:**
  - `givenName`, `familyName`, `shortCode`, `dateOfBirth`, `nationality`;
  - `permanentNumber` and the season race number, which Jolpica supplies
    only as evidence. Both must be confirmed against the FIA 2026 entry
    list, because several 2026 numbers changed.
- **Constructor:** `nationality`.

"Reviewed evidence" has a precise meaning:

- **What software may do.** A tool may prepare a review sheet from a recorded
  Jolpica capture. It never writes a value into a published file.
- **What a curator does.** A curator approves each value. The approval records
  the provider resource, the capture date, the value and the corroborating
  official source, where there is one.
- **What remains.** The published file keeps per-field provenance (`jolpica`
  or `manual`) so the licence boundary below stays technically separable.
  ADR 0019 §6 describes that boundary.
- **Other fields.** Every other field is **manual curation from official
  sources** (formula1.com, FIA documents and team publications), with a
  citation in the curation evidence. That includes:
  - every **circuit** fact: locality, country, coordinates, length, corners,
    direction, first Grand Prix year, lap record and timezone;
  - constructor names, colours, base, power unit, principal and chassis;
  - the driver's place of birth and `countryCode`;
  - event display names.

  Jolpica's circuit `Location` and coordinates are not used, even as evidence.

- **Lap record.** The fastest race lap set in a Formula 1 Grand Prix on the
  circuit's current layout, as published by formula1.com. Values are
  re-checked after each season.

**Attribution and ShareAlike (ADR 0019 D5).**

- **Status of the values.** Values approved from Jolpica evidence are adapted
  material under CC BY-NC-SA 4.0.
- **Attribution.** It stays per-source data in
  `content/attribution/data-sources.json` and in the app and API attribution
  surfaces that already exist. No hard-coded string is added.
- **Licence notice.** The curated files that contain such values carry a note
  stating that the fields with `jolpica` provenance are adapted from Jolpica F1
  and available under CC BY-NC-SA 4.0.
- **The `content/` README** repeats this.
- **Excluded material.** ADR 0019's exclusions still apply: no logos, driver
  photographs or official branding. Neither the product nor any curated data
  is monetised.
- **Where the boundary falls.** No claim is made about the ShareAlike boundary
  for manually curated facts. Per-field provenance preserves both readings.

### D4 - Curated venue timezones

**Decision.**

- **The field.** Each circuit in the published registry carries a manually
  curated IANA zone (`timezone`, e.g. `Asia/Kuala_Lumpur` for Sepang).
- **Why a venue property.** A zone is a property of the venue, not of an
  event or season. Daylight saving time is handled by the IANA database.
- **The rule.** The zone is never inferred from a country name, coordinates or
  an offset, as the Domain Model §5.3 already requires.
- **Publication.** Season assembly copies the circuit's zone into
  `GrandPrix.timezone`, a field that already exists in the contract and is
  nullable.
- **No contract change.** `Circuit` does not expose the zone in this change.
  Adding it later would be an additive contract change with its own approval.
- **Verification.** For every round, each session's UTC instant converted with
  the curated zone must equal the local time on the official F1 event
  timetable. A mismatch blocks the content PR.
- **Missing zone.** It stays `null`, and the app keeps its device-time
  fallback with an explicit label (app change list below).

### D5 - Weekend dates derived from sessions once a zone exists

**Decision (owner D4).**

- **How the dates are set.** When an event has a curated zone:
  - `startDate` is the local calendar date of its earliest session start;
  - `endDate` is the local calendar date of its latest session start.
- **Why this is not manufacturing.** Both inputs are published evidence: the
  provider's session instants and the curated zone. This refines **ADR 0022
  A8**: no time is manufactured, and a date is derived only from instants and
  a zone that already exist.
- **Missing zone.** Without a zone both dates stay `null`.
- **Unaffected.** Session `endTime` stays `null`, and the A8 rules for absent
  or incomplete session blocks are unchanged.

### D6 - Per-season event display names

**Decision (owner D6).**

- **Permanent identity.** It is unchanged. `eventSlug` and the edition `id`
  (`2026-bahrain-grand-prix`) keep the 2026-09-19 curator decision (Provider
  Evaluation §8.8).
- **A new season-scoped file.** It gives every round of the published season a
  manually curated display name. Round 16 is expected to become "Bahrain
  Grand Prix in Malaysia", matching the recorded Jolpica `raceName`. The
  curator confirms the wording against the official 2026 calendar.
- **What is published.**
  - The display name is published as `GrandPrix.name`; the contract is
    unchanged.
  - The event registry's `name` returns to its schema meaning: a reviewer
    label, never published.
- **Coverage.**
  - The file must cover every round. A published season with a missing
    display name fails the content check rather than falling back to the
    reviewer label.
  - Jolpica's `raceName` stays recorded mapping evidence only (D3).
- **`officialName`.** It stays `null`. Sponsor-inclusive names are not
  curated.

### D7 - Gaps stay null for v1

**Decision (owner D3).**

- **Backend.** ADR 0023 C-8 is unchanged: every temporal gap is `null`.
- **App.** From the next Play release (2.1.0 on `master`) the app hides the
  GAP column instead of showing an empty
  one.
- **Future.**
  - Same-lap gaps from Jolpica's per-row `Time.millis` need their own ADR 0023
    amendment.
  - They also need an e2e rehearsal that proves whether a normalizer change to
    settled classifications is treated as a correction after settlement. If
    it is, the whole season is withheld (`automatic-updates.md` §3, O-5(a)).

### D8 - A driver's current team is resolved by the app

**Decision (owner D7).**

- **Backend.** ADR 0023 S-3 is unchanged: a driver standing listing more than
  one constructor publishes `constructorId: null`.
- **App.** For such a row, the app shows the constructor of the driver's season
  entry whose participation span (ADR 0026) covers the latest classified round.
  This is already published in the season driver entries; for Lawson it is
  `racing-bulls` from round 15.
- **Republication.** None is needed.

### D9 - Race results only for the next Play release

**Decision (owner D8).** ADR 0028 D12 is reaffirmed:

- no sprint, sprint qualifying, qualifying or practice results in the next
  Play release (2.1.0 on `master`), as in the published 2.0.0;
- session `status` stays `unknown` (ADR 0022 A6).

The app replaces "The session status has not been confirmed" for a past session
with no published classification. The new wording says the session has taken
place and that GridView shows race results only. It moves the strings
into the localization files.

### D10 - `raceStartTime` reaches production with the curated data

**Decision (owner D9).**

- **Today.**
  - PR #134 (`aee48c69`) is on `master` and live on staging since 2026-12-16
    (release `pm1-0000000000020-2d92fca6`).
  - Production has the older Worker.
  - The field appears only in a **new** publication, and production's
    automatic ticks publish nothing new after the last round.
- **The decision.** Production gets the PR #134 code in the same Worker deploy
  as the curated-content support. Both reach clients through **one** production
  republication.

## Implementation sequence

Each row is a separate approval. Remote steps use a clean checkout of the
reviewed commit (Identity Catalog Runbook, "Current use").

| #   | Kind            | Content                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                     | Publication            | Rollback                                                                                                                                                  |
| --- | --------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1   | PR (docs)       | This ADR and its dated notes.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                               | none                   | revert                                                                                                                                                    |
| 2   | Ops, staging    | **Freshness refresh (M7).** Set `crons = ["47 * * * *"]`, run `wrangler triggers deploy --env staging`, wait for one tick, restore `crons = []` and deploy the triggers again (`wrangler.toml`; Staging Edge Runbook §3). Confirm rounds 22-23 and the final standings match production.                                                                                                                                                                                                                                                                                                                    | automatic, one tick    | `crons = []`                                                                                                                                              |
| 3   | PR (code)       | **Source split and the check (D1, D2).** <br>• Published sources move to non-mock paths. <br>• The catalog source spec, ports and bundled context point at them. <br>• Mock files stay for the mock provider and tests. <br>• Add the `curated` status, the repository test (until step 5 it pins today's statuses), the seed/base-import refusal, and the runtime guard, present but off. <br>• Proof: a local regeneration from the 2026-11-23 capture is byte-identical to `pm1-0000000000020-2d92fca6`.                                                                                                 | none                   | revert                                                                                                                                                    |
| 4   | PR (code)       | **Timezones, dates and display names (D4-D6).** <br>• Circuit `timezone` in the registry and catalog schemas: a catalog schema version bump, with revision, parity and seed-validator tests. <br>• Season display-name file. <br>• Normalizer and assembly changes. <br>• `null` when absent.                                                                                                                                                                                                                                                                                                               | none                   | revert                                                                                                                                                    |
| 5   | PR (content)    | **Curated dataset `2026.12.x`.** <br>• Drivers: D3 evidence dossiers. <br>• Constructors, including Audi: German, `DE`, 2026 livery colours, no biography. <br>• Circuits, all manual: Spa lap record 1:44.701, Pérez, 2024; every other lap record re-checked; 24 timezones. <br>• 23 display names. <br>• Licence notes and per-field provenance; `curated` status. <br>• The repository test now requires `curated`.                                                                                                                                                                                     | via 7 and 8            | revert                                                                                                                                                    |
| 6   | PR (app)        | **App changes.** <br>• Hide the GAP column (D7). <br>• Lawson fallback (D8). <br>• Past-session wording (D9). <br>• Circuit placeholder without an outline. <br>• 200 % text layouts. <br>• "1 point" plural, one season-error title. <br>• The labelled event-time fallback. <br>Independent of steps 7-8 and required before the Play release candidate.                                                                                                                                                                                                                                                  | app release            | revert                                                                                                                                                    |
| 7   | Ops, staging    | **Staging release.** <br>• Record the active Worker version, catalog revision and release id. <br>• Deploy `master` with steps 3-5. <br>• Base import → validate → activate a staging catalog revision (Identity Catalog Runbook §5; ADR 0031). <br>• Republish through the 2026-12-16 route: manual ingest window with provider sync off, regeneration from the step-2 capture, guarded submission against the expected predecessor. <br>• Enable the runtime guard (D2). <br>• Verify every changed field through the API, then an emulator pass of the validation screens in light, dark and 200 % text. | new staging release    | ADR 0025 rollback republication to the recorded release; reactivate the parent catalog revision (Runbook §9); `wrangler rollback` to the recorded version |
| 8   | Ops, production | **Single production republication (D10).** <br>• Record the active Worker version, catalog revision and release id. <br>• Deploy the step-7 commit, which includes `aee48c69`. <br>• Base import → validate → activate the production revision (preview first). <br>• One guarded republication carrying the curated data and `raceStartTime`. <br>• Enable the runtime guard. <br>• Verify all public paths. <br>• Confirm the next `:17` tick publishes nothing unexpected.                                                                                                                               | new production release | as in step 7; `crons = []` stops production ticks without a code change                                                                                   |
| 9   | Release         | Play release candidate for 2.1.0, built from step 6 and checked against production. 2.0.0+9 stays live until then.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          | Play                   | per the production release plan                                                                                                                           |

## Consequences

- **Gains.**
  - Published facts become traceable to a curator decision, with provenance,
    and mock data can no longer reach a published environment unnoticed.
  - The Event and Both time preferences start working, and weekend date ranges
    appear.
  - Round 16 reads correctly without changing any permanent identifier.
- **Costs.** Curation is the largest cost:
  - 34 drivers in the current catalog, 25 of them raced in 2026;
  - 11 constructors;
  - 24 circuits;
  - 23 display names.

  Lap records and timezones need yearly re-checks.

- **Risks.**
  - **The catalog schema bump (step 4)** touches revision validation, so its
    tests are the main risk.
  - **The runtime guard (D2)** could stop production ticks if enabled before a
    curated revision is active. The sequence orders it after activation.
  - **The single republication** changes the ETag of every summary resource.
    Clients refresh once.
- **Unchanged.**
  - The contract, permanent identifiers, C-8, S-3, A6, D12 and the staging and
    production schedules.

## Future

- Same-lap gaps (D7).
- Sprint and qualifying results (D9, ADR 0028 D12).
- Exposing `Circuit.timezone`.
- Authored biographies (D1).
- Sponsor-inclusive `officialName` (D6).

## Dated notes

### 2026-12-20 - Step 5 implementation, pending owner approval

The step 5 PR ([record](../operations/curated-content-2026-12/README.md)) needs
two code decisions that this ADR did not state. Both are proposed for owner
approval in that PR:

- **Curated profile refresh in base imports.** A base import whose every
  source is `curated` also carries the curated driver profiles to drivers
  whose profile is still exactly their sealed registry value. If a
  runtime-approved profile differs, the import stops with
  `base-import-profile-conflict`. Without this, step 7 and 8 imports would
  change constructors and circuits but keep every driver's parent profile.
- **Transitional predecessor base (D2).** The Worker built from step 5 admits
  the one pinned legacy base of R2 and P0 (`sha256:923719d2…`) as well as its
  own bundle, so no scheduled tick fails between the deploy and the activation
  of the curated revision. It publishes the parent's own sealed content,
  byte-identical to today's code (local proof on the 2026-11-23 and
  2026-10-19 captures). A follow-up PR removes it after step 8.

The 2026 race numbers follow the FIA entry lists (Norris 1, Verstappen 3), as
D3 allows. The Miami race time differs from the official timetable
(provider 20:00Z, official 17:00Z): a D4 owner decision, not changed here.

### 2026-12-20 - Amendment A1: Jolpica-first content (owner rule)

The owner approved both step 5 code decisions above (profile refresh,
transitional predecessor base) and set a new rule: no manually entered data
except what is strictly necessary; a field Jolpica F1 provides is taken from
Jolpica, exactly as written. It amends D3, D4 and D6 for every published
identity file:

- **D3.** Driver names, code, number, nationality and date of birth;
  constructor name and nationality; circuit name, locality, country,
  coordinates and first Grand Prix year are copied by
  `scripts/identity/jolpica-content.mjs` from the pinned values (extracted from one
  complete capture that stays in custody) committed in
  [`jolpica-2026-12-20/`](../operations/curated-content-2026-12/jolpica-2026-12-20/README.md).
  A repository test requires the files to equal its output. Manual values
  remain only where Jolpica has no such field (the
  [record](../operations/curated-content-2026-12/README.md) lists them). Owner
  decisions: "Rafael Camara" as Jolpica writes it (supersedes the 2026-11-22
  diacritic decision); Jolpica spellings such as "RB F1 Team", "USA" and
  "Spa" as written.
- **D4.** A venue zone is derived from the Jolpica coordinates
  (`derived` provenance), using timezone-boundary-builder data under ODbL 1.0
  with its notice in the circuit registry, the source folder and the API
  reference. All 24 derived zones equal the zones checked against the official
  timetable. The Miami race time stays the provider's.
- **D6.** The display name is the Jolpica `raceName` ("Barcelona Grand Prix",
  "Brazilian Grand Prix"; round 16 is already "Bahrain Grand Prix in
  Malaysia"). The display-name file stays, generated, so no assembly code
  changes.

The dataset becomes `2026.12.20.2` (catalog corpus profile C2). C1 was never
imported. Steps 7 and 8 import C2 instead, still as one base import per
environment. Every file holding Jolpica data carries the CC BY-NC-SA 4.0 and
ShareAlike notice (ADR 0019 D5). The app-visible ODbL notice belongs with the
step 6 app release, which is the first app to show venue zones. It is not in
`content/attribution/data-sources.json`, because a new attribution version
would change every release's `attributionVersion` at deploy, before the one
republication.

### 2026-12-22 - Amendment A2: season-scoped corpus counts

The circuit, event and constructor registries are shared by every season. The
corpus check compared their total size with fixed numbers (11, 24 and 23), so a
row that only 2027 uses was refused even though it changes nothing in 2026.

- **Rule.** A corpus profile now counts the distinct constructors, circuits and
  events that **its own season's mappings** target. Every row of those three
  registries must also be mapped by at least one bundled season
  (`registry-unmapped-identity`). For one season this accepts exactly the
  counts it accepted before.
- **Effect.** One 2027 base import carries 2027's files and its new circuits
  and events. 2026 keeps its dataset version `2026.12.20.2`, its profile (C2),
  its projection hash and its output. The snapshot, revision and export formats
  do not change.
- **Fix.** Re-validating or exporting a revision whose import adds a season
  failed, because its parent has no such season. That season's version is now
  treated as new.
- **When rows are added.** A new row goes into the shared registry in the same
  change as the 2027 mappings that use it, with its Jolpica facts (A1). Not
  before: an unmapped row is refused, and any change to the bundled files
  changes the base digest.

Still true for the 2027 content change:

- **Drivers.** A base import may not create a driver or add a driver binding,
  and a binding names its season. Every 2027 driver therefore needs its own
  candidate review (ADR 0031), including those who raced in 2026. New drivers
  are not added to `drivers.json`; the profile still fixes its size.
- **Deploy order.** The new bundle has a new base digest, so runs pinned to the
  live 2026 base (`sha256:5625915e…`) stop until the 2027 import is activated.
  That change needs a transitional predecessor base for this digest, as step 5
  had for `sha256:923719d2…`.

- **Pin time blocks the driver reviews.** The catalog re-validates its whole
  lineage on every read, so each review slows every pin. Locally, a read took
  1.5 s after the 2027 import and 1.9 s after one driver review, about 0.45 s
  more per review. At that rate 22 reviews pass the 10 s pin deadline, and
  staging has measured slower than that (ADR 0031, amendment 2026-11-23). The
  follow-up recorded there (a pin cost independent of history) must land
  before the 2027 driver reviews.

**Capacity** (canonical bytes of the revision export, limit 4,194,304). Real
staging and production exports of 2026-12-22, with a synthetic 2027 larger than
a real season (26 events, 27 circuits) and corrections that rewrite every 2027
file and all shared registries:

| Lineage after             |   Staging | Production |
| ------------------------- | --------: | ---------: |
| Today                     | 2,007,176 |  1,660,622 |
| 2027 import               | 2,764,500 |  2,417,947 |
| One correction            | 3,366,376 |  3,019,823 |
| ... and 34 driver reviews | 3,946,722 |  3,600,169 |
| Spare                     |   247,582 |    594,135 |

The driver line is an estimate: 17,069 bytes each, from staging's one real
reviewed driver. A second correction on staging leaves room for only 20 driver
reviews, so it needs a lineage compaction first.
