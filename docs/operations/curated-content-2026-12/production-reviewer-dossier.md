# Production reviewer dossier: curated base import (ADR 0033 step 8)

> **DRAFT. Not submitted, not stored, not approved.** The reviewer completes
> and signs it before step 8. Step 7 (staging) must be active and verified
> first. Everything below the sign-off line stays unchanged once signed.

## 1. What is reviewed

One `import-base` request for the production installation
`98f14de8-d974-423a-bb78-dafe6251164a`, built by
`scripts/identity/curated-base-import.mjs --environment production` from the
published files of dataset `2026.12.20.2` (ADR 0033 step 5 and amendment A1)
at the merged commit, onto the active production
revision P0:

| Field                  | Value                                                                                                  |
| ---------------------- | ------------------------------------------------------------------------------------------------------ |
| Parent revision        | `75c87f54-aa21-48ea-bef0-1248c0f6815a`, sequence 1                                                     |
| Parent content hash    | `sha256:0a1b093a150605221606bb7dd65d7204d074ec4fef031537af100f5c0ab7de91`                              |
| Parent dataset         | `2026.11.22.1`, base `sha256:923719d2…` (legacy layout)                                                |
| Parent export used     | custody export of 2026-11-23, file SHA-256 `313228fd…24e6`                                             |
| Source commit          | _fill in: merged commit of the Jolpica-first PR (40 hex)_                                              |
| Request file SHA-256   | _fill in from the builder output_                                                                      |
| `baseArtifactHash`     | _fill in from the builder output_                                                                      |
| `operationId`          | _fill in; a fresh v4 UUID, used once_                                                                  |
| Expected child base    | `sha256:5625915ee7dfb5c9385c9bcc750decf9b6b48dcb991e60fe43ba8f870e9e6170` (equals the deployed bundle) |
| Expected dataset label | `YYYY.MM.DD.1`, the import date (allocated by the Worker)                                              |
| Rehearsal              | `rehearsal.json` from the same builder run; [proof](proof.md)                                          |

## 2. Support evidence cited

The request cites the production reviewer dossier stored with P0,
`sha256:78e0ee40f1e96fdb0b646ab8c51cfeb9ca3077c5c05552666e98ea1b70ef481f`
(created 2026-11-23 by `product-owner`, roles reviewer and activator), the
way staging R2 cited its stored dossier. **Owner decision of 2026-12-20: cite
`78e0ee40…`; the owner signs this dossier as the reviewer.**

A new stored dossier is not possible without changing production first:
production stores a dossier only at seeding (done) or through the `evidence`
operation on a discovery candidate, and production discovery is off with no
candidates. The alternative is the 2026-11-22 staging route (temporary
`review` admin mode plus discovery `shadow`, one sync, a dossier on a
candidate). It adds a production state change and a provider sync; the owner
did not choose it.

This document is the human review behind the citation. The request's support
rationale names the review record at the source commit.

## 3. Reviewer checks

Tick each one against the files at the source commit and the builder output.

- [ ] `rehearsal.json`: `parent` is P0 as above; `child.baseEqualsDeployedBundle`
      is `true`; `child.lineageBytes` ≤ 2,097,152 (rehearsal: 1,660,610);
      `identities` 34 drivers and 95 bindings before and after, binding
      targets unchanged; `child.sourceStatuses` is `["curated"]`.
- [ ] `changes` in `rehearsal.json` lists exactly the field changes of
      [proof.md](proof.md#field-level-changes-per-driver-team-and-circuit):
      30 drivers, 9 constructors, 24 circuits, no event.
- [ ] `node scripts/identity/jolpica-content.mjs` at the source commit
      reports every published Jolpica field equal to the pinned values, and
      `jolpica-2026-12-20/values.json` names the 2026-12-20 capture
      (`capture.json` `sha256:7fb5e321…`).
- [ ] Driver values: names, code, number, date of birth and nationality as
      Jolpica writes them (Rafael Camara without diacritic; Norris 1,
      Verstappen 3); Herta and Aron numbers from the FIA 2026 entry lists;
      `review-record.json` shows each manual source value.
- [ ] Audi (`sauber`): German, `DE`, `#ff2d00`, no biography. No biography in
      any published file.
- [ ] Constructors: names exactly as Jolpica writes them ("RB F1 Team",
      "Alpine F1 Team", "Cadillac F1 Team", "Haas F1 Team").
- [ ] Circuits: name, locality, country, coordinates and first Grand Prix year
      as Jolpica writes them; every lap record matches formula1.com; Spa
      1:44.701, Sergio Pérez, 2024. Corner counts and direction absent.
- [ ] Zones: 24 IANA zones derived from the coordinates, all 23 rounds
      matching the official 2026 timetable. Miami race time kept (owner
      decision of 2026-12-20).
- [ ] Display names: 23 Jolpica `raceName` values; round 16 "Bahrain Grand
      Prix in Malaysia", "Barcelona Grand Prix", "Brazilian Grand Prix".
- [ ] Licence: every file holding Jolpica data carries the CC BY-NC-SA 4.0
      attribution and ShareAlike notice (ADR 0019); the circuit registry
      carries the ODbL 1.0 notice of the zone data.
- [ ] Known unverified values accepted as listed in the
      [README](README.md#values-not-verified-against-an-official-source).
- [ ] Staging step 7 is active, its guarded republication is verified, and
      staging serves the same documents as the production rehearsal (the
      proof shows they are identical).

## 4. Sign-off

|                            |                               |
| -------------------------- | ----------------------------- |
| Reviewer                   | _name / principal_            |
| Date (UTC)                 |                               |
| Decision                   | approve / reject              |
| Support choice (section 2) | `78e0ee40…` / candidate route |
| Notes                      |                               |

## 5. After sign-off (each a separate approval)

See [README, remote steps](README.md#remote-steps-still-needed). The request is
sent only with `--check`, then `--preview`, then for real, under a temporary
admin configuration with individual credentials, and the committed
`read-only` configuration is restored afterwards.
