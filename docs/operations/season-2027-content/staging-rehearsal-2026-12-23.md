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
  release until an operator decides. See below.

## Grid 23 means a pit-lane start

| Round | Driver | Before | Now | Why they started from the pit lane |
| --- | --- | ---: | ---: | --- |
| 6 Monaco | Bortoleto | 16 | 23 | The car shut off before the formation lap ([Audi](https://www.audif1.com/news/2026/monaco-grand-prix-day-3)) |
| 9 Britain | Alonso | 21 | 23 | The car stopped on the formation lap ([Honda](https://honda.racing/f1/post/f1-2026-rd09-race)) |
| 21 Las Vegas | Lawson | 7 | 23 | Fuel leak repaired too late for the grid ([Speedcafe](https://speedcafe.com/f1-news-2026-las-vegas-grand-prix-liam-lawson-pit-lane-start-reason-why-racing-bulls-grid/)) |

Jolpica no longer uses Ergast's 0 for pit-lane starters. It orders them
["after the grid starters"](https://github.com/jolpica/jolpica-f1/blob/main/libraries/jolpica-schemas/src/jolpica_schemas/f1_api/alpha/shared.py)
and records the flag since
[jolpica-f1 #466](https://github.com/jolpica/jolpica-f1/pull/466), merged on
2026-12-21. The slot each driver left stays empty, so with 22 cars the first
pit-lane starter is 23. No FIA document was found for these three starts; the
sources are the teams, press reports and Jolpica's own code.

**Owner decision, 2026-12-23: accept the new positions and keep Jolpica's value
as it is.** Staging first. The app shows it as "Grid 23" in the driver's row.

## Accepted on staging, 2026-12-23

| Time (UTC) | Event |
| --- | --- |
| 13:47 | First run sees the three corrections and withholds the release |
| 15:08 | Second run stages them; publication is `blocked` |
| 15:10 | `accept-staged` applied to rounds 6, 9 and 21 |
| 15:22 | Third run publishes `pm1-0000000000024-159b24e9` (35 requests, 219 s) |

The new release changes the three grid positions, adds the six sprint results
(rounds 2, 4, 5, 9, 12 and 17) and moves its own timestamps. No other public
document changed. Race plus sprint points match both championship tables.
The app showed all six sprints on first open, on an emulator against staging.

## What production needs

Each step needs its own authorization. Done on 2026-12-23, see "Production"
below.

1. **Deploy `master`.** Production runs PR #147, which has no sprint results.
   `wrangler.toml` has not changed since, and `master` accepts production's
   active catalog (`8353d0ef`). This is one-way: once a run stores the sprint
   times, a Worker older than #148 cannot read the season record.
2. **Start a publication.** Neither the deployment nor the corrections start
   one. The next is the weekly refresh, about 2026-12-27. An operator
   hold followed by a release makes it due at the next hourly run.
3. **Two hourly runs** see and then stage the corrections. The current release
   keeps being served.
4. **Accept** rounds 6, 9 and 21 with `accept-staged`, after checking that the
   staged revisions are the ones accepted on staging (`d9846da7`, `a09eda68`,
   `05a77be3`).
5. **The next hourly run publishes.** Compare the public documents as above.

Corrections alone need steps 2 to 5; sprint results also need step 1. Users see
sprints only with an app release that includes them: 2.1.1 does not.

## Production, 2026-12-23

Authorized by the owner and done the same day, in the order above.

| Time (UTC) | Event |
| --- | --- |
| 16:00 | `master` `fa6c4d22` deployed as `07d8be01`; public output unchanged |
| 16:01 | Operator hold, then release: a publication is due |
| 16:17 | First run sees the three corrections and withholds the release |
| 17:17 | No step: the publication was due at 17:19 |
| 18:17 | Next run stages them; publication is `blocked` |
| 18:24 | All 23 rounds equal staging's revisions; `accept-staged` on 6, 9 and 21 |
| 19:17 | Publishes `pm1-000000000000a-cb56b42c` |

The published data changed as on staging: three grid positions, six sprint
results, and timestamps. Apart from media, bootstrap, home and status, which
carry staging's synthetic media or run times, production and staging return the
same data.

App 2.1.2 shows "Pit lane" when a grid number is beyond the count of
classified cars. Jolpica's `is_pit_lane_start` flag is only in its alpha API,
so a pit-lane start set before the final grid is not recognized: Alonso in
Barcelona 2026 started from the pit lane and is numbered 22 of 22.
