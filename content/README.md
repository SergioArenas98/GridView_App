# Curated GridView content

Version-controlled curated data that the edge API merges with provider data.

Two separate sets of identity files live here ([ADR 0033](../docs/adr/0033-published-curated-content.md) D1):

- **Published identity files**, with no `.mock` suffix: the driver,
  constructor, circuit and event registries, the season entries, provider
  mappings and evidence, season metadata and the season's event display
  names. The Jolpica ports, the identity
  catalog's source set and its seeds and base imports read only these.
- **Mock development files** (`*.mock.json`): fixture data for the mock
  provider and tests. They may diverge from the published files and are never a
  source for a published environment. A published value is never corrected in
  place inside a mock file.

A third, small set is **staged**: `registries/*.development.json` holds
identities reserved for a later season and `seasons/2027/` is an empty
`development` scaffold. Nothing imports either. The published
registries are shared by every season, and a row that no bundled season maps is
refused (PR #151), so a new identity waits there until the reviewed change that
bundles its season moves it into the published registry. That move needs no new
2026 dataset version. Validation refuses a staged id that is already published.

Since dataset `2026.12.20.2` (ADR 0033 step 5 and amendment A1) every
published file is `curated`. Every field Jolpica F1 provides is generated from
the pinned values of one capture by `services/edge-api/scripts/identity/jolpica-content.mjs`;
the remaining manual values were reviewed against the FIA entry lists or
formula1.com on 2026-12-20. Both are recorded in
[`docs/operations/curated-content-2026-12/`](../docs/operations/curated-content-2026-12/README.md).
GridView is unofficial and not affiliated with Formula 1 or the FIA.

**Provenance.** A curated file may carry `fieldProvenance` (field to source,
for every row) and a row may carry `provenance` (its own exceptions). The
sources are `jolpica` (copied by the generator from the pinned Jolpica capture,
exactly as written), `derived` (computed by the generator from Jolpica values
only: a full name, a venue zone from the coordinates) and `manual` (entered by
hand from an official source, only where Jolpica has no such field). A
`jolpica` or `derived` value is never edited by hand: re-run the generator on
new pinned values instead. Each season has its own pinned values; a row of a
shared registry follows the first season that maps it.

**Licence (ADR 0019).** Values with `jolpica` provenance are adapted from
Jolpica F1 and available under CC BY-NC-SA 4.0 (so are `derived` values). That adapted material, and
any dataset derived from it, stays under the same licence with the
attribution retained (ShareAlike). Every file holding Jolpica data carries
this notice in their `note`; per-source attribution is in
`attribution/data-sources.json`.

Three checks keep mock data out of staging and production (ADR 0033 D2):

1. **Repository.** A test pins every published file's status, and proves on
   the bundle's module graph that no published path reaches a `*.mock.json`
   or `*.development.json` file. Every published file must be `curated`.
2. **Seed and base import.** An identity installation refuses a new seed or
   base import unless it is exactly the published source set with every
   source `curated` (`SOURCE_NOT_CURATED`, naming path and status only).
   `IDENTITY_CONTENT_POLICY` absent means curated-only. Only local
   development and tests set `mock-allowed`. Revisions sealed earlier (R0, P0,
   R2) stay valid history.
3. **Runtime publication.** With `PUBLISHED_CONTENT_GUARD = "enforce"`, a run
   whose pinned catalog carries a non-`curated` source fails with
   `content-not-curated` before any provider request or submission. Staging
   and production set it to `"off"` until each has activated its first
   curated catalog revision.

## Layout

```text
content/
├── schemas/           JSON Schema 2020-12 (source of truth for content shape)
│   ├── common.schema.json          shared $defs: ids, country codes, dates, media
│   ├── driver-registry.schema.json
│   ├── constructor-registry.schema.json
│   ├── circuit-registry.schema.json
│   ├── event-registry.schema.json     (curated eventSlug identity)
│   ├── event-display-names.schema.json (season display names, ADR 0033 D6)
│   ├── driver-season-entries.schema.json
│   ├── constructor-season-entries.schema.json
│   ├── media-assets.schema.json
│   ├── media-catalog.schema.json    (association-only season media catalog)
│   ├── data-source-attribution.schema.json  (per-source data attribution)
│   ├── provider-mappings.schema.json   (INTERNAL: curated provider-ID mappings)
│   ├── provider-evidence.schema.json   (INTERNAL: approved provider-ID corpus)
│   └── overrides.schema.json
├── registries/        stable identities (drivers, constructors, circuits, events)
├── seasons/2026/      season entries, provider mappings, provider evidence,
│                      event display names, overrides
├── seasons/2027/      empty scaffold, not bundled and not published
├── attribution/       the data-source attribution record the app renders
└── media/             media rights, descriptor source and season catalogs
```

Each content file carries a `kind` discriminator that selects its schema, an
optional `$schema` editor hint, and a `status`: `mock` or `development` for
non-authoritative development data, or, for a published identity file only,
`curated` once every row and every non-null field has been reviewed with its
provenance recorded.

## Rules

- Curated source files set `additionalProperties: false`; add a field to the
  schema before adding it to data.
- Public IDs are lowercase ASCII kebab-case; `countryCode` is uppercase ISO
  3166-1 alpha-2.
- Provider identifiers appear **only** in `provider-mappings.json` and
  `provider-evidence.json`. They must never appear in a public API fixture or
  response. See `../docs/operations/GridView_Provider_Mapping_Guide.md`.
- Optional values stay `null` or absent — never substitute `0` or `""`.

## Validation

Run from `services/edge-api` (ajv, JSON Schema 2020-12):

```bash
npm run validate:content
```

CI runs this via `npm run validate`. Failures report the file, instance path and
failing schema path.

Model and identity rules: `../docs/technical/GridView_Domain_Model.md`.

## Media source inventory

`media/media-rights.json` retains the historical inventory format for
operator tooling. It lists source master paths and technical identities.
Optional provenance, licence, credit and legacy approval fields describe
the source. The Worker builds its catalog from descriptors and associations.
Keep masters, credentials and confidential permission evidence outside Git.

`media/media-assets.mock.json` is non-authoritative development data served
from a non-routable `.local` host.

## Season media catalogs (ADR 0032)

- `media/media-assets.json` (`kind: media-assets`, `status: authoritative`) is the
  **single descriptor source**: every `MediaAsset` a season catalog may use,
  defined once. Add a descriptor after verifying its versioned objects at the
  delivery origin. Keep externally restricted candidates in local custody.
- `media/catalogs/<season>.json` (`kind: media-catalog`) lists one season's
  driver portraits, constructor cars and logos, and Grand Prix layouts **by asset
  id only**. No season has one yet. A season without a file publishes the empty
  catalog with a `null` `catalogVersion`; a file that lists nothing is an
  explicitly curated empty catalog.
- `catalogVersion` is **derived, never hand-edited**. `npm run validate:content`
  reports the expected value when the stored one is stale, including after a
  shared descriptor changes.
- `previousCatalogVersions` is **append-only**: when a catalog changes, append
  its old `catalogVersion`. A Worker may replace a published catalog only when
  it knows that catalog's version, so a stale deployment can never restore
  withdrawn or superseded media. A forgotten entry fails closed: publication
  keeps the published catalog until the entry is added.
- **Never delete a published catalog file.** To withdraw everything, empty its
  lists (an explicitly curated empty catalog, with its own derived version and
  the old one appended). A deleted file means "never curated" (`null`), which a
  Worker cannot use to replace a published catalog, so it would be held.
- The Worker bundles these files. A new catalog file must also be imported in
  `services/edge-api/src/media/bundle.ts` (a test refuses an unimported one).
  After deploying a media change, run the curated republication for every
  season `GET /internal/admin/media/drift` lists.
- `npm run media:catalog-review` lists every descriptor added, changed or removed
  since `origin/master` (or `--base <ref>`) and every season that references it.
  A new version of a shared descriptor changes the image for all of those
  seasons; if any must keep the old image, use a new asset id.

See `../docs/technical/GridView_Media.md`.

## Data-source attribution record

`attribution/data-sources.json` (`kind: data-source-attribution`) is the
**repository-owned, per-source attribution** GridView owes each third-party data
source ([ADR 0019](../docs/adr/0019-formula-one-provider-legal-gate.md)
decision 5; `../docs/technical/GridView_Provider_Evaluation.md` §7.6.2). The
Flutter app bundles this exact file and renders it on the Acknowledgements
screen; the public API documentation carries the equivalent notice. The edge
API bundles it too: the offline season-batch generator and the guarded staging
ingest credit a batch under it, the coordinated runtime credits each
automatic release under it, and the ingest refuses every batch unless it
calls the source `active` or `automatic`. It is never served as a file.

It credits **Jolpica F1** alone, with status **`automatic`** (since
`data-sources-v3`): GridView's service may retrieve its data on a schedule
and publish it once it passes validation and the publication guard, and
operator-run, reviewed batches remain possible. The app says so without
claiming live data or that any is shown. OpenF1 is not listed, because no
OpenF1 adapter exists.
Changing a status is part of an explicit activation decision, never a side
effect of editing this file.

Attribution is data rather than hard-coded strings, so a copyright notice,
warranty-disclaimer notice or creator designation a licensor supplies can be
added, and an entry removed at the licensor's request (CC BY-NC-SA 4.0
§3(a)(3)), without changing code. The source's name, licence name and notices
are shown as published; GridView's explanatory copy is localized in the app.

**`version`** (`data-sources-v3` today) identifies the exact content of the
`sources` array: every entry and every field, in order. Any change to that
content, including a link, a notice or a status, needs a new version, and a
version is never reused. `npm run validate:content` enforces this through the
append-only `ISSUED_ATTRIBUTION_VERSIONS` digest table in
`services/edge-api/scripts/lib/attribution-rules.mjs`; the failure message
prints the digest to pin. A release built from a reviewed season batch, or
published automatically, carries this value as its `attributionVersion` (the
content manifest exposes it), and the guarded staging ingest refuses a batch
credited under any other version.
The mock provider's `attributionVersion` (`1`) is unrelated to it, so a release
carrying `1` contains no data credited here.

**`status`.** `data-sources-v1` called Jolpica F1 `dormant`. `data-sources-v2`
(O-9, decision pack DP-7) changes only that, to `active`: data from it may reach
GridView, but only through operator-run, reviewed batches; no Worker retrieves
it automatically. The app's wording for `active` says so, and claims no data is
shown, because a Worker bundling this record accepts batches before the first
one exists and keeps serving the mock dataset until then.

`data-sources-v3` (owner decision 2026-11-03, release gate AU-4) changes only
the status again, to `automatic`, and supersedes the batches-only wording for
Jolpica F1: a GridView Worker may request its data itself, on a schedule, and
publish it without an operator once it passes validation and the publication
guard; a batch is still possible. The app's wording for `automatic` describes
both paths, the lag and later corrections, and still claims neither live data
nor that any is shown, because it must hold before an environment's first
automatic publication and in one that publishes batches only.

This record is not a legal conclusion about commercial use, it does not
complete the production licence review, and activating it authorizes no
deployment, capture or submission.

## Provider-identifier mapping registry

`seasons/<year>/provider-mappings.json` (`kind: provider-mappings`)
maps an **exact** provider identifier to a GridView public ID that already
exists in one of the curated registries. It is **internal**, and it is
**dormant**: nothing consumes it at runtime. Only the dormant, fixture-tested
Jolpica ports resolve it, in tests.

A mapping is keyed on five things together — season, source (`jolpica` or
`openf1`), entity kind, exact provider field and exact provider value — and is
matched by exact typed equality. Nothing is trimmed, case-folded, slugged,
transliterated or fuzzy-matched, and integer `1` is never string `"1"`. There
is no `mock` source: the mock provider emits GridView-owned identities and must
not have a mapping.

## Venue time zones and event display names

[ADR 0033](../docs/adr/0033-published-curated-content.md) D4-D6:

- **Venue zone.** Each circuit in `registries/circuits.json` carries a manually
  curated IANA `timezone` (`ianaTimezone` in `common.schema.json`). It is never
  inferred from a country, coordinates or an offset. Season assembly copies it
  into `GrandPrix.timezone`; the public `Circuit` does not expose it.
- **Weekend dates.** With a zone, `GrandPrix.startDate` and `endDate` are the
  venue-local dates of the earliest and latest session start. Without one,
  the zone and both dates stay `null`.
- **Display names.** `seasons/2026/event-display-names.json` gives every
  mapped round the name it is published under as `GrandPrix.name`. It must
  name every mapped event exactly once; a missing name fails the content
  check. The event registry's `name` stays a reviewer label, and no
  `eventSlug` changes: round 16 at Sepang is `bahrain-grand-prix`, named
  "Bahrain Grand Prix in Malaysia".
- **Reaching an environment.** Staging and production read these values from
  their pinned catalog revision, so a change here is published only after a
  new revision sealing it is imported and activated.

## Grand Prix event registry

`registries/events.json` (`kind: event-registry`) owns every
`eventSlug`. A curator creates each slug in a reviewed change; an accepted slug
is **immutable** and is never renamed, repointed at another event or reused. No
adapter derives, normalizes or mints one. `GrandPrix.id` stays
`{season}-{eventSlug}` and is built elsewhere, never here.

**The registry holds the 23 identities a curator approved on 2026-09-19** for
the 2026 calendar observed that day (`../docs/technical/GridView_Provider_Evaluation.md`
§8.8). No slug was derived from a provider name. Because event resolution fails
closed, an event with no curated identity has a missing mapping target and no
calendar containing it can resolve. As with the media-rights register, **do not
add a record here to make a build or a test pass**: automated tests build
synthetic registries inside the test run, outside `content/` entirely.

An event mapping is keyed on a **provider locator**, not an identifier, because
Jolpica publishes none: the complete tuple of the file's season plus `round`,
exact `raceName` and exact `circuitId`. A record never repeats its season, so a
locator can never disagree with its own file. Every component must match
exactly; no subset, fuzzy or normalized match exists. Season 2026 carries 23
event mappings, one per observed locator. No deployed or application path
consumes them.

`seasons/<year>/provider-evidence.json` (`kind: provider-evidence`)
records every provider identity this repository already has evidence for.
`npm run validate:content` fails unless each one is either mapped or explicitly
acknowledged as unmapped with a written reason, so a coverage gap is always
visible and a mapping can never be invented for a value the repository never
recorded.

The document envelope is checked at runtime as well as by the schema: the
resolver accepts only `kind: provider-mappings` with `schemaVersion: 2`.
Version 1 was an incompatible per-provider grouped shape carrying opaque mock
identifiers, so an unknown, missing or older version fails closed rather than
being partially interpreted.

Construction is all-or-nothing: a duplicate, ambiguous, dangling or malformed
record means **no** index is exposed, not a partially usable one. Adding a
mapping never creates, renames or repoints a public ID — if no canonical
identity exists yet, add it to the registry first.

Every mapping carries an `evidence` note pointing inside this repository. As
with the media-rights register, **never commit a contract, a credential, a
confidential document or a raw provider payload.**

Procedure, including how to read an unmapped-identity signal:
`../docs/operations/GridView_Provider_Mapping_Guide.md`. Decision and
rationale: `../docs/adr/0022-curated-provider-identifier-mappings.md`.

## Note 2026-12-19: published curated content

[ADR 0033](../docs/adr/0033-published-curated-content.md) separates the mock
development data described above from published curated content.

- **Status.** Published files carry `status: "curated"` and have no `.mock`
  or `.development` suffix.
- **Refusal.** Staging and production refuse every other status.
- **Mock files.** They remain fixtures for the mock provider and tests, and are
  never corrected in place to serve publication.
- **Provider-derived values.** Some curated fields may hold values approved
  from Jolpica evidence: driver facts and constructor nationality.
  - Those values are adapted material under CC BY-NC-SA 4.0, attributed to
    Jolpica F1 through `attribution/data-sources.json`.
  - Each such field keeps its `jolpica` or `manual` provenance.

Until that work lands, the statements above about mock status remain accurate
for every file in this directory.
