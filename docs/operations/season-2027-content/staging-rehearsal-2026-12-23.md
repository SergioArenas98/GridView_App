# Staging rehearsal of season 2027, 2026-12-23

Staging only. Code: `master` at `a7f8c670` plus the synthetic staging media
commit every staging deployment carries. The 2027 content was made up (the 2026
capture relabelled, with Bahrain International, Portimão and Istanbul Park). It
was never pushed, never entered the live catalog and never served to users.

## Result

| Step | Result |
| --- | --- |
| Deploy `master` | 168 of 169 public documents byte-identical, ETags included. `/v1/status` differs only in its age counter |
| Hourly run | One scheduled run completed: 29 Jolpica requests, all answered 200 |
| 2027 import and correction, scratch catalog | Accepted. 32 returning drivers linked automatically |
| 2027 genesis | `created`, and `already-genesis` when repeated. 2027 answered 503 `SNAPSHOT_NOT_READY`; 2026 and `current` unchanged |
| Rollback | 2027 back to `uninitialized` and 404, scratch catalog back to empty, 2026 byte-identical |

## Measurements on staging

Times are inside the catalog object (wall / CPU, ms). "Operator" is the whole
CLI command.

| Operation | Wall | CPU | Operator |
| --- | ---: | ---: | ---: |
| Catalog read, code before #152 | 3,567 | 3,372 | |
| Catalog read, current code, first | 961 | 515 | |
| Catalog read, current code, second | 261 | 186 | |
| 2027 import: submit | 605 | 454 | 2,790 |
| 2027 import: validate | 717 | 625 | 1,978 |
| 2027 import: activate | 515 | 428 | 1,801 |
| 2027 correction: submit | 573 | 405 | 2,419 |
| 2027 correction: activate | 533 | 394 | 1,892 |

The catalog reads are from the live staging catalog. The imports are from the
scratch catalog, which has no 2026 history, so expect the live ones to be
slower. Scratch lineage after the 2026 seed, the import and the correction:
820,632, 1,656,116 and 2,171,546 bytes of the 4,194,304 limit.

## How it was isolated

1. The Worker was pointed at a new, empty identity installation, with
   `PROVIDER_MODE = "none"`, no cron and `RECOVERY_RESTORE = "enabled"`.
2. Recovery bookmarks were taken of that catalog and of the 2027 sequencer
   object before anything was written.
3. The seed goes in under the current code. A Worker with 2027 bundled only
   accepts the 2027 file layout.
4. Both objects were restored to their bookmarks, the operator credentials were
   disabled again and the committed configuration was redeployed.

## What it found

- **The operator CLI refused every 2027 import.** Its review check rejected any
  new driver link, although the Worker creates those links itself for returning
  drivers since #151. Fixed in `scripts/identity/base-import-guard.mjs`.
- **The app did not show a finished sprint the first time its round was
  opened.** It asked for the race before the sprint session was known, then
  never asked again. Fixed in `grand_prix_detail_providers.dart`.
- **A Worker with 2027 bundled refuses the catalog active until then.** See
  step 3 of the procedure in Backend Operations.
- `wrangler dev` cannot run this import: its SQLite refuses rows over 2 MB. The
  real platform accepts them.
- **Three settled 2026 grids changed at Jolpica**, which blocks every new 2026
  release until an operator decides: Monaco (Bortoleto 16 to 23), Britain
  (Alonso 21 to 23) and Las Vegas (Lawson 7 to 23). Sprint results reach the
  API only with a new release, so staging and production still answer 404 for
  them. A local Worker running the staging code published all six sprints, and
  race plus sprint points match both championship tables.
