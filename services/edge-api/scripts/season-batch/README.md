# Season batch generator (offline, dormant)

## U7 private catalog generation

Bundled (default) and compare authority retain reviewed schema v1. Compare
does not authorize runtime output. Runtime generation is explicit:

```text
npm run season-batch:generate -- --capture <recorded-dir> --out <new-dir> --identity-mode runtime --installation-id <uuid> --catalog-export <local-u5-export.json>
```

Obtain that file separately using the authenticated U5 read-only export command.
The file must be valid UTF-8 JSON containing the complete U5 wrapper. Harmless
whitespace, line-ending, property-order and JSON escape differences preserve
its canonical commitment. A bare U4 lineage export is refused. The local reader
bounds it at 4 MiB, what `verifyCatalogFile` and the runtime pin accept (twice
one 2 MiB revision export), and refuses a larger file as
`catalog-export-oversized` without reading it in full. It independently checks U5's
`exportHash`, rebuilds the entire U3/U4 lineage, validates the complete registry,
profiles and supported sealed base, and binds installation and season before
constructing ports. It never downloads anything.

Schema v2 adds an identical closed `identityCatalog` to artifact and reviewed
manifest. `catalogHash`, projection and base digests use U3's `sha256:<hex>`;
`exportSha256` is exactly the verified U5 **`exportHash`**, copied verbatim with
its `sha256:` prefix. No hash of file bytes, pretty JSON, inner lineage, or the
hash string itself substitutes for that canonical wrapper commitment. Only
`strict-v1` is operational. The decoder recognizes the reserved future policy
name but generation and ingest refuse it.

For a v2 submission, additionally pass `--catalog-export`, `--installation-id`
and an explicit stable `--operation-id <uuid>` to `season-batch:submission`.
A batch generated with `--inventory-policy optional-driver-inventory-v1` also
needs the same `--inventory-policy` there: absent is strict, as in the
generator, and a strict context refuses an optional batch as
`catalog-reference-mismatch`. The Worker still applies its own trusted policy.
Retain that operation ID and the exact submission for uncertain-response retry.
The submission schema version must match both reviewed files. Its artifact and
manifest digests, predecessor fence, authentication and guarded publication
remain mandatory. Worker runtime admission independently pins the active
catalog under the existing season lease and reconstructs the U5 canonical
wrapper commitment from authoritative lineage/import closure. Old revisions cannot
authorize new operations. Completed identical receipts remain recoverable.

The fixture converter and frozen preparation accept `--catalog-export` and
`--installation-id` for v2 review. Provenance stays in the private reviewed
batch; neither public envelope files nor the frozen APK descriptor gain fields.
The Android project, signing configuration and application ID are unchanged.

See [the U7 operating report](../../../../docs/operations/GridView_Identity_Catalog_U7.md)
for compatibility gates, receipt recovery and local validation evidence.

Turns one **recorded** capture of Jolpica responses into a deterministic,
reviewable season artifact and manifest. It applies exactly the normalization,
curated mappings, assembly and validation rules the Worker's coordinated
runtime applies. Implementation Plan §14.0.46.

```text
npm run season-batch:generate -- --capture <capture-dir> --out <new-output-dir>
```

## What it never does

- **It sends no request.** The only transport replays the capture's recorded
  bodies. The CLI also disables `fetch` before loading the generator.
- **It reads no credential.** Its source reads no environment variable. The
  `git` child process it starts for provenance, and esbuild, inherit the
  environment as any process does.
- **It publishes nothing and is not an ingest.** Nothing here reaches the
  Worker, KV, a Durable Object or staging.
- **It is not part of the Worker bundle.** No `src` file imports it, and the
  dry-run bundle is unchanged.
- **It does not authorize a provider capture.** Recording a capture from the
  real provider is a separate, separately authorized step. No tool for it
  exists in this repository.

The capture directory and the output directory must both be **outside this
repository**, so a private capture or generated data cannot be staged by
accident. Both paths are compared after resolving symbolic links, junctions
and short names, so a link into the repository is refused. The output
directory must not exist, or must be empty. Both files are written, or
neither: a lone artifact left by a failed manifest write is removed.

Every file is read within a strict byte bound, on one open handle and
into a buffer allocated for that bound. `capture.json` must be at most
1 MiB. Each body must be at most its declared `byteLength`, which is itself
capped at the HTTP client's 2 MiB response limit. A larger file is
refused as `capture-manifest-oversized` or `capture-body-oversized`. It is
never read in full, and nothing is written. There is no stat-then-read, so
replacing a file between the two cannot bypass the bound.

The CLI prints the summary and the capture digest. Check that digest against
the capture you meant to replay: `capture.json` has no external integrity
anchor of its own.

## Capture format

`<capture-dir>/capture.json`, plus exactly the body files it names, and
nothing else:

```json
{
  "kind": "gridview-jolpica-capture",
  "schemaVersion": 1,
  "season": 2026,
  "observedAt": "2026-03-16T12:00:00.000Z",
  "classificationRounds": [1, 2, 3],
  "responses": [
    {
      "url": "https://api.jolpi.ca/ergast/f1/2026/races/?limit=100",
      "status": 200,
      "contentType": "application/json; charset=utf-8",
      "file": "calendar.json",
      "byteLength": 4312,
      "sha256": "<64 hex>"
    }
  ]
}
```

- **`observedAt`** is the instant the capture was complete. Every
  clock-dependent rule runs at that instant.
- **`classificationRounds`** must be exactly the rounds whose race anchor is
  at least five hours old at `observedAt`. That is the batch capture rule,
  `isBatchCaptureEligible`: the coordinated runtime's former first check,
  which ADR 0028 D5 deliberately left unchanged for batches (the runtime now
  asks from race start + 1 h 30 min).
- **`responses`** holds:
  - the six season-level requests: races, circuits, drivers, constructors,
    driver standings and constructor standings;
  - one `/{round}/results/?limit=100` per classification round;
  - each URL exactly as the hardened HTTP client builds it.

## Fail-closed checks

The first problem refuses the whole capture with one closed reason (exit 1),
and no file is written:

| Stage        | Refusal                                                                                                                       |
| ------------ | ----------------------------------------------------------------------------------------------------------------------------- |
| Manifest     | Malformed manifest, an unknown field, a URL outside `https://api.jolpi.ca/ergast/f1/{season}/`, a repeated URL or file        |
| Body files   | A missing, extra, non-regular or oversized body file, a size or SHA-256 mismatch, any non-200 recording                       |
| Replay       | A request with no recording, a recording requested twice, a recording never requested                                         |
| Coordination | A run that did not complete. Every resource is selected only from a payload the ports validated (ADR 0024).                   |
| Assembly     | Any assembly gap: unavailable resource, missing round classification, A3.5 standings incoherence, inconsistent references     |
| Eligibility  | Declared rounds ≠ eligible rounds at `observedAt`                                                                             |
| Output       | Snapshot generation failure, a runtime snapshot validator issue, an invalid D14/D15 participation guard, a duplicate document |

## Output

Both files are canonical JSON: keys sorted by UTF-8 byte order, two-space
indentation, LF line endings and one trailing newline. The same capture,
commit and curated content always yield byte-identical files.

- **`artifact.json`** (`gridview-season-batch`) contains:
  - `release`: the version label, `generatedAt`, `sourceUpdatedAt`, and the
    curated content and attribution versions;
  - the assembled `source`;
  - every generated snapshot document, sorted by name.

  `source` regenerates exactly those documents through `generateSnapshotSet`.
  The artifact carries no provenance, so the same capture yields the same
  artifact from any commit that produces the same data.

- **`manifest.json`** (`gridview-season-batch-manifest`) contains:
  - `use: "review-only"` and `review.status: "unreviewed"`;
  - the generator commit and whether the tree was clean;
  - each recorded response's URL, status, size and SHA-256, and the capture
    digest;
  - the artifact's SHA-256;
  - per-document SHA-256s, counts, the classified rounds and the
    participation fact count;
  - the Jolpica attribution record it is credited under.

The generator refuses a dirty working tree unless `--allow-dirty-tree` is
passed, and records that choice as `treeClean: false`.

## How the artifact differs from a Worker publication

The documents follow the same rules, but not every byte matches what the
Worker would publish for the same responses:

- The release label is `<observedAt>-batch`. The runtime uses
  `<clock>-coordinated`, and the sequencer assigns the committed version at
  `prepare` anyway.
- `generatedAt` and `sourceUpdatedAt` are both `observedAt`. The runtime takes
  `generatedAt` from its clock. It takes `sourceUpdatedAt` from
  `nextOrderingInput`, which never goes backwards past the season's last
  ordering input.
- So every document's `meta` differs. The guarded staging ingest
  regenerates its documents from `source` at its own clock, with the capture
  instant as the ordering input. It does not publish these documents.
- The plan is the runtime's publication plan as a manual run: every eligible
  round, with no cadence slots. The runtime builds its plan from anchors kept
  in the ledger.

## What it does not apply

The runtime accepts a classification only after several checks, using the
reconciliation ledger's history: settling confirmations, staged corrections
and review locks. A single capture has no such history. **Human review of the
manifest stands in for it.** The D14-D16 publication guard still applies to
any future guarded publication.

Generated data is derived from Jolpica F1 (CC BY-NC-SA 4.0). Keep it private
until its use is decided.

## Frozen test-data APK (test only)

Two more offline tools turn a reviewed batch into a test-only staging APK.
The full procedure, including the separately authorized capture, is
`docs/operations/GridView_Frozen_Test_APK_Runbook.md`.

- `npm run season-batch:fixtures -- --batch <dir> --out <dir> --manifest-sha256 <hex> --origin <provider-capture|synthetic>`
  (`fixtures-cli.mjs`, `fixtures.ts`). It requires the batch directory to hold
  exactly `artifact.json` and `manifest.json`, the manifest to be the reviewed
  bytes and generated from a clean tree, the artifact and every document to
  match their digests, and the documents to regenerate exactly from the
  artifact's `source`. It maps each document to the file name
  `FixtureGridViewApi` loads, as `{ data, meta: { ...meta, requestId } }`,
  exactly the Worker's public envelope, and validates each against the OpenAPI
  contract. It adds `frozen-dataset.json`, which lists every file with its size
  and SHA-256 and tells the app what the data is. `status.json` is not
  produced: the Worker computes `/v1/status`. All files are written, or none
  (17 closed refusals in `fixtureConversionFailures`, plus CLI refusals).
- `npm run season-batch:frozen-apk -- --batch <dir> --manifest-sha256 <hex> --origin <provider-capture|synthetic> --fixtures <dir> --work <dir> --out <dir> [--commit <rev>] [--prepare-only]`
  (`frozen-apk.mjs`). It verifies the fixture directory against its
  descriptor, reconverts the batch and requires the fixture directory to be
  exactly that conversion, byte for byte, exports the committed tree with `git archive` into `--work`,
  replaces only the export's `assets/dev_fixtures/`, runs
  `test/frozen_data/bundled_fixtures_test.dart` there and builds
  `flutter build apk --debug --flavor staging` with `APP_ENV=staging` and
  `DATA_SOURCE=fixture`. The production flavor and release signing are never
  used, and nothing is written inside the repository.

`--origin` is declared by the operator and never inferred. A `synthetic`
batch keeps the app's "Sample data" label and credits no source.

## Submission builder (guarded staging ingest)

`npm run season-batch:submission -- --batch <dir> --manifest-sha256 <hex> --expected-active-version <version> --out <file>`
(`submission-cli.mjs`, `submission-guards.mjs`, `submission.ts`). For the first
release of a season in `genesis`, which has no release to name (ADR 0025 D12,
"Amendment (2026-10-20)"), pass `--first-release` instead of
`--expected-active-version`; the body then carries an explicit
`"expectedActiveVersion": null`. The builder turns one
reviewed batch into the exact request body of
`POST /internal/admin/season/ingest`, the guarded staging ingest in
`src/ingest/`. It first runs **the Worker's own batch verification**
(`verifySeasonBatch`) on the batch, so a batch the Worker would refuse is
refused here with the same closed reason and no file is written. It never
overwrites a file, refuses a batch or output inside this repository, sends
nothing and reads no credential. It reports whether the local attribution
record's status for the source admits a batch: the Worker refuses every batch
while its own record calls the source neither `active` nor `automatic`.

The ingest never publishes the submitted documents. It requires them to be
exactly what its generator makes of the submitted `source` at the batch's own
instant, then regenerates them from that `source` at its own clock. The
procedure, the responses and the Workers Free CPU risk are in the staging
runbook, section 6, "Guarded season-batch ingest". The batch file formats are
defined once, in `src/ingest/batch-format.ts`, and canonical JSON in
`src/ingest/canonical-json.ts`.
