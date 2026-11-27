# GridView · Drivers Standings V1

- [Dark Android viewport](drivers-v1-390x844-dark.png) · 390 × 844
- [Full standings scroll](drivers-v1-full-content.png)

The portrait cards take their scale and team color from the [North Star driver reference](../../references/reference_driver_standings.jpg). Home V2’s navy and graphite surfaces, GridView mark, Archivo, and steel-blue 12° selection tie the screen to the app. Each portrait sits on a team-colored livery cut, with a consistent column for the driver’s name, position and points. The opening view fits complete cards for Verstappen and Norris plus two compact entries. Compact rows keep the fixture’s order between illustrated entries. The header pins Drivers and Constructors above the list, and Standings stays selected in the four-tab bar.

The [repository’s fractional-points fixture](../../../../services/edge-api/test/fixtures/api/v1/standings/drivers-fractional.json) supplies the original seven entries. Alonso’s P7 and 63 points are an illustrative addition for this portrait review. The header labels the whole table “Mock data.”

The Verstappen, Norris and Hamilton PNGs use the imported artwork and its existing transparency. Alonso’s [canonical RGB portrait](../../../art-direction/references/driver_alonso_canonical_visual.png) uses a hand-traced outer alpha mask with approximate edges around some hair and clothing. The visible artwork, including the sponsor marks on Alonso’s uniform, uses the original pixels. All four portraits are for internal review, with publication clearance unresolved.

Open [index.html](index.html) in Chrome to scroll the table. The Standings tab returns to the top. The Constructors control, other destinations and driver actions show local preview dialogs. To regenerate the Alonso cutout and two screenshots, run `node capture.mjs` here with Node 24 and local Chrome. Set `CHROME` if the browser is installed elsewhere.
