# Season 2027 content: manual fields

Everything Jolpica F1 provides is generated (ADR 0033 amendment A1). These are
the only values a person types in the 2027 content PR. Nothing here is
published, and neither the Worker nor the app reads this folder. The whole
procedure is in
[Backend Operations](../../technical/GridView_Backend_Operations.md#season-2027-alongside-2026).

## To fill in

| What | Fields | Values | Template | Goes to |
| --- | --- | ---: | --- | --- |
| 3 new circuits: `bahrain-international`, `portimao`, `istanbul-park` | `lengthMeters` | 3 | [`circuits.template.json`](circuits.template.json) | the circuit's row in `content/registries/circuits.json` |
| The same 3 circuits | `lapRecord`: `timeMillis`, `year`, `driverId` | 3 records | same file | same row |
| 11 teams | `fullName`, `shortName`, `colorPrimary`, `powerUnit`, `base`, `chassis` | 66 | [`constructor-entries.template.json`](constructor-entries.template.json) | replaces `content/seasons/2027/constructor-entries.json`, then `status` becomes `curated` |

- `lengthMeters` is a whole number of metres. The app draws a bundled outline
  only when it is within 2.5 % of this length.
- `lapRecord.driverId` is a GridView driver id, or `null` when the holder has
  none. Leave the whole `lapRecord` out if it is not verified.
- `colorPrimary` is lowercase `#rrggbb`.
- The source for 2026 was the team and race pages of formula1.com. Record the
  page and fetch time of each value, as
  `../curated-content-2026-12/review-record.json` does for 2026.
- Add only the circuits the 2027 capture really lists.

**The team fields are not visible to users yet.** The published 2026 season
entries have `null` in all of them: `constructorSeasonEntries` in
`services/edge-api/src/providers/jolpica/participants-normalizer.ts` does not
read the curated file (ADR 0026 D8). The names and colours users see come from
the shared `content/registries/constructors.json`. The 66 values are therefore
not required to publish 2027: an empty `entries` list passes the import checks.

## Only if the capture needs it

| Case | Manual fields |
| --- | --- |
| A team with no GridView id | New row in `content/registries/constructors.json`: `id`, `shortName`, `countryCode`, `colorPrimary` |
| A team with a new short name or colour | `shortName`, `colorPrimary` in the same shared registry. This also changes how 2026 is shown |
| A circuit not staged | `id`, `countryCode` and the circuit fields above. The app also needs its outline, or it shows none |
| A Grand Prix not staged | `id` and `name` in `content/registries/events.json` |
| `approval.md` lists questions | The answers, in the `--decisions` file |

New drivers are not part of the content PR. Each has its own candidate review
after the import.

## Already done, or left empty

- `countryCode` of the three new circuits (`BH`, `PT`, `TR`) is staged in
  `content/registries/circuits.development.json`.
- Name, locality, country, coordinates, time zone and first Grand Prix year
  come from the 2027 capture.
- As in 2026, `teamPrincipal`, `colorSecondary`, `driverLineup`, `cornerCount`
  and `direction` stay empty.

The PR also needs three entries that are not content fields: the dataset
version, the owner's approved digest, and the 2027 entry in `pinnedSeasons`.
