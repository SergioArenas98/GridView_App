# GridView - Circuit Illustration Style Guide

> **Superseded for production media** ([ADR 0032](../adr/0032-season-media-catalog.md), 2026-11-29). Production imagery comes from the season media catalog: real, rights-cleared driver portraits, season cars, constructor logos and circuit layouts. Faceted illustrations are not used in production and are never a fallback. The layout, placement and slot-geometry guidance in this document remains the reference.

**Version:** 0.8 - provisional style; track shape accuracy gate pending | **Date:** 2026-11-23\
**Family:** Faceted Track Map | **Subject:** portable circuit layout cutouts

## 1. Decision and canonical example

The chosen reference is `../../design-exploration/art-direction/references/circuit_simple_approved_layout.png`: a clean raised track diagram with dark asphalt, red bordering and a small start/finish mark. This is **visually approved as a direction**, not verified for route geometry. The later rendering with trees, stadium, tower and extensive landscape **was rejected as too busy** and is explicitly *not* the default for this guide.

Aesthetic goal: a recognisable circuit presented as a small, tactile, low-poly **track ribbon**; simple enough for a mobile card, more dimensional than a flat line.

## 2. Geometry is non-negotiable

- Track centerline, overall turns, relative straight lengths, direction and start/finish location must derive from **verified circuit data for the selected layout/year**, not from AI guesses or a decorative hand sketch.
- The supplied simple reference uses a stylized outline **that has not been checked against the actual Barcelona-Catalunya lap**; do not assume it is topographically correct.
- Preserve distinctive corners and track orientation *unless deliberately rotated*. A different camera perspective is allowed, but **cannot change track topology** or invent crossings and connections.
- Document layout version when circuits change; allow historical alternative configurations with correct identity labels.

## 3. Visual construction

- Continuous, crisp dark charcoal/asphalt ribbon with controlled width and slight visible sidewall/elevation effect.
- Sparse red/white kerbs or muted team-independent red accents; start/finish marker only where verified. Avoid visual noise and multiple false start markers.
- Very light faceting in sidewalls/edge bevel, restrained shadow within the shape. Flat simple top surface remains easy to scan at small scale.
- No thick green ground slab, platform, sky, photo background or scenic rectangle. Entire object is an **alpha cutout** including interior voids between adjacent track sections.
- Keep track visually clear and non-overlapping on light and dark cards; color of card itself is controlled by Flutter.

## 4. Environmental identity - strictly optional and currently on hold

The user tested extra trees, grandstand, buildings and tower around the circuit and **did not accept that result**. Do not include ambient objects by default. A future opt-in experiment might add **one to three verified, small, locally meaningful elements** (e.g., a recognizable paddock building or topographic rise) but only when they do not crowd the route and the user approves that direction. Do not introduce generic forests or fictional landmarks.

## 5. Viewpoint variation

Some circuits may be front/side-tilted isometric, others near top-down. The collection must still read consistently: similar apparent track width, limited height extrusion and equivalent visual detail. Rotation and modest tilt can be changed after correctly tracing the path, but never by redrawing the path from memory.

- Default 3/4 isometric tilt with slight raised track edges for hero/card view.
- More top-down angle for small informative maps where legibility is paramount.
- Keep whole lap and terminal corners within safe canvas margins; avoid forced cropping.

## 6. Source workflow (preferred)

1. Obtain a geospatially or technically credible route from a lawful source, such as self-surveyed data, appropriately licensed mapping data, or an explicitly permissioned circuit path; document source and geometry version. **OpenStreetMap-derived data is not automatically free of attribution or ODbL obligations.**
2. Normalize track direction/centerline and map coordinates in a simple local vector intermediate; flag missing data rather than invent turns.
3. Render a stable SVG/geometry layer from that path, with fixed extrusion, stroke, faceted bevel and limited kerb marks. If AI contributes artistic rendering, anchor it to the accurate vector geometry.
4. If using optional environmental cues, verify location and limit density; leave absent by default.
5. Export to transparent PNG RGBA or approved SVG pipeline; verify interior cutout alpha and line continuity.

## 7. Reusable production brief

> Produce a simplified **Faceted Track Map** illustration of `[CIRCUIT]` - `[LAYOUT VERSION/YEAR]`, based strictly on the attached **verified source path/vector geometry**. Maintain real track topology, straights, and characteristic corner sequence. Present a single complete dark-asphalt ribbon with subtle faceted edge extrusion, limited red/white kerb details and a verified start/finish marker. View `[NEAR TOP DOWN / GENTLE ISOMETRIC]`. **Truly transparent background including all inner cutouts.** No text, map labels, floating icons, vegetation, buildings, crowd, mountains or grandstands. No fictional turns. Clear mobile-card silhouette. If accurate source geometry is missing, **do not generate a purportedly accurate track map**; request a source path or explicitly label the sketch as conceptual.

## 8. Review criteria

- Overlay against verified map/path: same topology and relative proportions, sensible start/finish.
- At 150px width, circuit remains readable with no joined-up accidental overlaps.
- At 300px+ width, facet treatment is visible but subtle.
- PNG has true transparency inside and outside circuit; no glow, matte or rectangular background.
- Uses legally permitted source geometry and separately tracked provenance.

## 9. Open decisions

- Exact base geometry supplier and permitted redistribution / attribution.
- Max extrusion depth, color system, kerb policy across light/dark themes.
- Whether and when to revisit minimal landmarks: not approved at present.
- Initial track list and historical layout version strategy.
