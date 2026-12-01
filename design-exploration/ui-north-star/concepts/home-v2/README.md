# GridView · Home V2

- [Dark viewport](home-v2-390x844-dark.png) · 390 × 844
- [Full Home scroll](home-v2-full-content.png)
- [V1 and V2 together](home-v1-vs-home-v2.png)

## What changed

1. Deep navy and graphite now set the tone from header to navigation. A steel-blue 12° tab cut marks Home, while saturated team colors stay with the team content.
2. Ferrari’s spotlight has a reason drawn from the mock results. Leclerc placed third at Monza. The bottom strip pairs Ferrari’s constructor rank and points with a standings action.
3. The hero is 44 pixels shorter and the faceted car still spans the card. Tighter vertical spacing reveals Practice 1, Sprint Qualifying and the Sprint above the tab bar.
4. The race card gives the date and sprint format a dedicated column beside a near-monochrome faceted track labeled “Track placeholder.” The local Spa data contains venue facts and coordinates. The artwork uses the V1 crop and has unverified geometry.
5. A two-column latest-result row pairs the event and winner in one glance. The schedule, championship leaders and Explore keep their compact, aligned rows.

The offline snapshot reuses [V1’s repository fixtures and artwork](../home-v1/README.md), including the [classified Monza mock result](../../../../services/edge-api/test/fixtures/api/v1/results/race-timing.json). Both illustrations are temporary internal assets. The Ferrari cutout retains sponsor marks and its publication rights are unresolved.

## Open or capture

Open [index.html](index.html) in Chrome. Scroll to explore Home or tap its tab to return to the top. Other actions show their route in a local preview dialog. To reproduce the PNGs, run `node capture.mjs` in this directory with Node 24 and local Chrome. Set `CHROME` if the executable is installed elsewhere. The comparison reads the original V1 PNG directly.
