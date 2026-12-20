# Curated published content, dataset 2026.12.20.1 (ADR 0033 step 5)

- Status: repository change only. Nothing was deployed, imported, activated or
  published. Steps 7 (staging) and 8 (production) of
  [ADR 0033](../../adr/0033-published-curated-content.md#implementation-sequence)
  each need their own approval.
- Curated on 2026-12-20 by the operator, from the sources below. The
  value-by-value record is [`review-record.json`](review-record.json); the
  repository test `test/identity/catalog/curated-content.test.ts` checks every
  published value against it.
- Proof: [`proof.md`](proof.md). Production reviewer dossier (draft):
  [`production-reviewer-dossier.md`](production-reviewer-dossier.md).

## What changed

All ten published identity sources (`source-spec.json`) now have status
`curated`. No `.mock.json` file changed: the mock provider and the tests keep
their fixtures.

| File                                                                                                             | Change                                                                                                                                                                                                                                                           |
| ---------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `content/registries/drivers.json`                                                                                | 34 rows. Names, code, date of birth, nationality and number from Jolpica as reviewed evidence (ADR 0033 D3); places of birth from formula1.com; per-field provenance; licence and ShareAlike notice. Jack Doohan is identity-only (see Decisions). No biography. |
| `content/registries/constructors.json`                                                                           | 11 rows. Nationality from Jolpica; names, country and 2026 colours by hand from formula1.com. Audi (`sauber`): German, `DE`, `#ff2d00`, no biography.                                                                                                            |
| `content/registries/circuits.json`                                                                               | 24 rows, all manual from formula1.com: name, zone, locality, country, length, first Grand Prix, lap record. Spa: 1:44.701, Sergio Pérez, 2024.                                                                                                                   |
| `content/seasons/2026/constructor-entries.json`                                                                  | 11 entries: full name, power unit, base, chassis and colour from formula1.com team pages.                                                                                                                                                                        |
| `content/seasons/2026/driver-entries.json`                                                                       | Curated empty list: the season roster comes from the provider and the catalog.                                                                                                                                                                                   |
| `content/registries/events.json`, `provider-mappings.json`, `provider-evidence.json`, `event-display-names.json` | Relabelled `curated` after review; no row changed. Every Jolpica mapping (33 drivers, 11 constructors, 24 circuits) and all 23 event locators match the 2026-11-23 capture.                                                                                      |
| `content/seasons/2026/season-metadata.json`                                                                      | `curated`, dataset `2026.12.20.1`.                                                                                                                                                                                                                               |
| `content/schemas/*`                                                                                              | Optional `fieldProvenance` (file) and `provenance` (row) with values `jolpica` or `manual`.                                                                                                                                                                      |

## Sources

| Source                                                                    | Used for                                                                                     | Custody                                                      |
| ------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------- | ------------------------------------------------------------ |
| Jolpica F1 `2026/drivers`, `2026/constructors`, `2026/circuits`, calendar | Driver identity facts, constructor nationality, mapping review                               | 2026-11-23 frozen capture (hashes in the record)             |
| FIA 2026 entry lists (8 events, Documents 10-13)                          | Race numbers, including reserves and FP1 drivers                                             | PDFs in the operator evidence archive, SHA-256 in the record |
| formula1.com driver, team and circuit pages; 2026 timetable               | Places of birth, team facts and colours, circuit facts, lap records, zones and display names | Fetched 2026-12-20, archive SHA256SUMS in the record         |

The Australian FIA entry list URL served an HTML page, not a PDF. It is kept
as `australian_grand_prix.not-a-pdf.html` and was not used.

## Decisions taken while curating

- **Numbers.** 2026 race numbers per the FIA entry lists: Norris 1 (the
  champion's number), Verstappen 3. This supersedes the earlier dataset
  decision that removed their permanent numbers (REMEDIATION-PLAN, ADR 0033 D3).
  The field stays `permanentNumber`; Norris's career number 4 is not shown.
- **Jack Doohan.** No 2026 Jolpica record and no 2026 entry. He keeps his
  identity (id and full name) for historical bindings; the parent revisions'
  unverified profile facts (number 7, date and place of birth, code) are
  removed.
- **Team principal.** Left `null`: formula1.com's "Team Chief" is not the same
  role across teams (Ferrari lists its CEO; Alpine lists two people).
- **Coordinates, corner count, direction.** Not published: no official
  source with a stable value. The parent revisions' fixture values are removed.
- **Rafael Câmara.** Family name keeps the diacritic (owner decision of
  2026-11-22), so `familyName` is manual for that row.
- **Lap-record holders outside the catalog** (Schumacher at Shanghai, Vettel at
  Sepang, Magnussen at Yas Marina): `driverId: null`, time and year kept.

## Zones and dates (from PR #139)

All 23 venue zones agree with the official 2026 timetable (114 of 115 sessions
agree to the minute). The one disagreement is the **Miami race**: the provider
says 20:00Z, the official timetable 13:00 local (17:00Z). Zones and dates are
not affected; the race time is provider data and needs an owner decision
(report it upstream, or override it under ADR 0033 D4). `US/Central` in the
timetable is the IANA link to `America/Chicago`, which the registry uses.

## Values not verified against an official source

- Places of birth for Yuki Tsunoda, Ryo Hirakawa and the reserves without a
  formula1.com page: left absent.
- Colton Herta and Paul Aron race numbers: FIA entry lists only (Jolpica has
  none).
- Jeddah facts: the 2026 calendar has no Saudi round, so the 2025 page was
  used.
- Ryo Hirakawa's date of birth: Jolpica only (formula1.com shows none).
- Everything left `null` above.

## How the import is built

One `import-base` per environment carries all of this and PR #139's changes:

```bash
cd services/edge-api
node scripts/identity/curated-base-import.mjs --environment staging \
  --parent-export <custody export of staging R2> --out <new directory> --commit <merged commit>
node scripts/identity/curated-base-import.mjs --environment production \
  --parent-export <custody export of production P0> --out <new directory> --commit <merged commit>
```

The builder reads the published files from the named commit (never the working
tree), sends nothing, and writes `import-base-request.json`, `rehearsal.json`
and `rehearsal-export.json` (local only). It refuses any parent that is not
the pinned active revision.

Code changes that the import relies on (owner approval asked in the PR):

1. **Curated profile refresh.** A base import whose every source is `curated`
   also carries the curated driver profiles to every driver whose profile is
   still exactly its sealed registry value. A runtime-approved profile that
   differs stops the import (`base-import-profile-conflict`). Imports with any
   non-curated source keep every profile, so old replays are unchanged.
2. **Predecessor base admission (transitional).** The deployed Worker admits
   the one pinned legacy base `sha256:923719d2…` (R2 and P0) while its own
   bundle is curated, so scheduled runs keep working between deploy and
   activation. Remove it once both environments run the curated revision.

## Remote steps still needed

Each line is a separate approval (ADR 0033 steps 7 and 8; Identity Catalog
Runbook §5-§9). Use a clean checkout of the merged commit. Always run
`--check`, then `--preview`, before a write.

**Staging (step 7)**

1. Record the active Worker version, catalog revision (R2, seq 3) and release
   id.
2. Deploy `master`. R2 stays admitted as the predecessor base, so ticks
   and manual runs keep publishing R2's content byte for byte.
3. Export R2 again and confirm its SHA-256 is unchanged against custody
   (`4706cbdf…`); otherwise rebuild from the fresh export.
4. Build the request with `curated-base-import.mjs --environment staging` and
   review `rehearsal.json` against [proof.md](proof.md).
5. Temporary admin configuration `IDENTITY_ADMIN_MODE = "review"` with
   individual credentials. Then `identity import-base --file …` (check,
   preview, write), `validate`, `activate`. Expect sequence 4, the bundle base
   `sha256:baa9b5c1…` and a new dataset label of the import date. Restore
   `read-only` and revoke the credentials.
6. Export the new revision to custody.
7. Republish through the 2026-12-16 route: a manual ingest window with
   provider sync off, regeneration from the step-2 capture with the new
   export (`--catalog-export`, now read up to 4 MiB), and a guarded submission
   against the expected predecessor release.
8. Switch the guard on: a PR setting `PUBLISHED_CONTENT_GUARD = "enforce"` for
   staging in `wrangler.toml`, then deploy it.
9. Verify every changed field through the API, then an emulator pass of the
   validation screens (light, dark, 200 % text).

**Production (step 8), after staging is verified and the
[dossier](production-reviewer-dossier.md) is signed**

1. Record the active Worker version, catalog revision (P0, seq 1) and release
   id.
2. Deploy the step 7 commit, which includes PR #134 (`aee48c69`). P0 stays
   admitted; check that the next `:17` tick still publishes nothing new.
3. Re-export P0 and compare it with custody (`313228fd…`).
4. Build with `--environment production`, review it against the dossier, then
   do import, validate and activate as in staging (preview first). Expect
   sequence 2. Restore `read-only` and revoke the credentials. Export to
   custody.
5. One guarded republication carrying the curated data and `raceStartTime`
   (D10).
6. Switch the guard on (`PUBLISHED_CONTENT_GUARD = "enforce"` for
   production, PR plus deploy).
7. Verify all public paths, and check that the next `:17` tick publishes
   nothing unexpected.

**Afterwards:** a PR removes the predecessor admission (`isPredecessorBase`)
and its tests.
