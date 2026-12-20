# Pinned Jolpica F1 values, captured 2026-12-20

The Jolpica F1 values the published identity files are generated from
(ADR 0033 amendment A1, owner rule of 2026-12-20). `values.json` keeps only
the fields the generator reads, exactly as Jolpica writes them. It holds no
response body: the complete operator capture of 2026-12-20 (53 requests, all
HTTP 200) stays in operator custody, as every capture does
(`test/season-batch/tracked-data.test.ts`). `values.json` records the URL,
byte length and SHA-256 of each of the 28 responses it was extracted from, and
the SHA-256 of the capture's `capture.json`.

| `values.json` key    | Jolpica request                       | Generates                                                                                      |
| -------------------- | ------------------------------------- | ---------------------------------------------------------------------------------------------- |
| `drivers`            | `2026/drivers/?limit=100`             | driver given and family name, full name (derived), code, number, nationality, date of birth    |
| `constructors`       | `2026/constructors/?limit=100`        | constructor name and nationality                                                               |
| `circuits`           | `2026/circuits/?limit=100`            | circuit name, locality, country, latitude, longitude; time zone (derived from the coordinates) |
| `races`              | `2026/races/?limit=100`               | 2026 display names (`raceName`); the event locators are checked against it                     |
| `circuitFirstSeason` | `circuits/<circuitId>/races/?limit=1` | `firstGrandPrixYear`: the season of the earliest championship race Jolpica records there       |

From `services/edge-api`:

- `node scripts/identity/jolpica-content.mjs --extract <capture root>` writes
  `values.json` from a complete custody capture, refusing any body that does
  not match the capture's recorded digest.
- `node scripts/identity/jolpica-content.mjs [--write]` checks (or rewrites)
  the published files against `values.json`. The repository test
  `test/identity/catalog/jolpica-content.test.ts` requires them to be equal.

## Licence

This data is from [Jolpica F1](https://github.com/jolpica/jolpica-f1) and is
available under
[CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/)
(ADR 0019). ShareAlike: `values.json`, and the GridView files adapted from
it, stay available under the same licence, with this attribution retained.
Jolpica F1 does not guarantee uptime, availability or correctness of the
data. GridView is unofficial and not affiliated with Formula 1 or the FIA.

Venue time zones are looked up at these coordinates in data from
[timezone-boundary-builder](https://github.com/evansiroky/timezone-boundary-builder)
by Evan Siroky, made available under the
[Open Database License (ODbL) 1.0](https://opendatacommons.org/licenses/odbl/1-0/),
through the `tz-lookup` package.
