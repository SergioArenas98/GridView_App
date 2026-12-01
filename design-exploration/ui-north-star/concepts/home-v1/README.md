# GridView · Home v1

- [Dark Android viewport](home-v1-390x844-dark.png) · 390 × 844
- [Full Home scroll](home-v1-full-content.png) · 390 × 1546
- [Comparison with Primer V2](home-v1-vs-primer-v2.png) · two 390 × 844 panels

## Design

The approved Home reference pairs a dominant car with a quieter circuit card. Here, a Ferrari spotlight opens Home on a burgundy and scarlet 12° livery cut. The cutout fills the lower half of the card and leaves the constructor name, position and points clear. The next Grand Prix uses the same cut on a cooler navy surface. Both cards and the first session fit above the four-tab Android navigation. The rest of the schedule, championship leaders, latest result and Explore use compact rows. GridView’s launcher mark, Archivo width variations and the red selected tab carry the app identity through the new composition.

The screen shows the mock 2026 snapshot dated July 18. Ferrari is the spotlight at third with 245 points. McLaren and Max Verstappen remain the championship leaders. All five session starts are shown in UTC. The secondary upcoming list is omitted because the Home fixture contains only the featured event. Data comes from the [Home fixture](../../../../assets/dev_fixtures/home.json), [Belgian weekend fixture](../../../../assets/dev_fixtures/grand-prix-2026-13.json), [constructor standings fixture](../../../../services/edge-api/test/fixtures/api/v1/standings/constructors.json), and [latest result fixture](../../../../services/edge-api/test/fixtures/api/v1/results/race-timing.json).

## Illustrations and comparison

- **Ferrari** is a hand-masked RGBA cutout of the [approved composite](../../../art-direction/references/cars_first_approved_composite.png). It retains the reference’s sponsor marks and approximates some silhouette edges. The model year and livery accuracy are unverified. This is an internal concept asset with publication rights unresolved.
- **Track art** is a cropped RGBA derivative of the [approved simple circuit illustration](../../../art-direction/references/circuit_simple_approved_layout.png). The crop removes a stray fragment at the right edge. The card labels the image “Concept illustration.” Its geometry and start/finish mark are unverified, and it serves as a placeholder beside the Belgian event. Publication rights are unresolved.
- **Comparison** uses the [Primer V2 Dark Home HTML reference](../../../prototypes/primer-v2/cross-screen-refinement/cross-theme-54b/home-dark-inset.html) with the bundled Archivo, the same Belgian mock weekend and matching Android insets. The specified real-font Flutter capture folder was unavailable. Git shows no changes to the Home widgets, theme, shared widgets or router after the Primer V2 adoption (`f4bf7d1`) through the branch base (`3b1d469`). The later logo commit affects Android launcher resources. The original capture’s exact commit was unavailable.

## Open or reproduce

Open [index.html](index.html) directly in Chrome. Scroll the Home content and tap Home to return to the top. Other destinations and actions display a small preview dialog. They represent their app routes while this prototype covers Home.

Run the following from this directory with Node 24 and local Chrome. Set `CHROME` to the browser executable if Chrome is installed elsewhere. The capture script reads the repository’s font, references and launcher artwork, blocks web page requests, and writes the derived images and screenshots here.

```powershell
node capture.mjs
```

For the next review, compare the balance of the Ferrari spotlight and the race card. Replacing the placeholder with a verified Spa layout would show how much more information the track art can carry at this size.
