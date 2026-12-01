# GridView - Car Illustration Style Guide

> **Superseded for production media** ([ADR 0032](../adr/0032-season-media-catalog.md), 2026-11-29). Production imagery comes from the season media catalog: real, rights-cleared driver portraits, season cars, constructor logos and circuit layouts. Faceted illustrations are not used in production and are never a fallback. The layout, placement and slot-geometry guidance in this document remains the reference.

**Version:** 0.9 - preferred direction selected; production standard pending | **Date:** 2026-11-23\
**Family:** Faceted Realism | **Subject:** full Formula 1 car cutout

## 1. Canonical reference and decision

The **first generated composite** in `../../design-exploration/art-direction/references/cars_first_approved_composite.png` is the user's selected reference. The two large cars (green Aston Martin and red Ferrari) were preferred over the later separated images because they **retain the recognizability and structural complexity of the real machines**. Treat that composite as *style evidence only*, not as an individual car with clean alpha. Do not copy its circuit illustrations as the approved track standard.

**Art direction:** believable car geometry rendered through deliberately visible angular color planes. The car remains technical and credible, not a simplified toy.

## 2. The car must remain physically recognizable

Preserve plausible silhouette and placements of: long nose, detailed multi-element front wing, exposed wheels and tires, suspension arms, halo and cockpit, sidepods/inlets, engine cover, floor edges, rear wing and endplates. The perceived wheelbase and width must not become squat or miniaturized. Maintain space between the car's separate structural members. Do not fuse wheels or wings into a single triangular wedge.

Use photos or other imagery only when legally usable; verify season/model accuracy before a production asset is approved. AI generations **are not engineering-grade or guaranteed model-accurate**.

## 3. Facet grammar

- **Larger angular surfaces** on bodywork; **smaller but still clean planes** on aerodynamic components. Tires should show subtle faceting without losing roundness; do not turn them into cartoon octagons.
- Geometry formed through the car's *actual surfaces*, not a triangular texture pasted over a flat photo.
- Use restrained reflections and realistic dark underbody shadows **on the car itself**. No studio floor, diffuse cast shadow extending beyond silhouette, glows, speed trails or background.
- Keep bright, accurate-ish team-color regions and deep charcoal/black mechanical elements. Avoid oversaturated highlights and glossy product-render look.
- Finish is graphic/digital rather than airbrushed or painterly. The approved first cars have substantially more detail than the driver portraits; this is intentional.

## 4. Camera and pose

- Initial baseline: full **front-three-quarter**, approximately 25-45 degrees off the longitudinal axis; car visible from front nose to rear wing. The approved concept has nose toward the lower-left.
- Variations permitted: reverse three-quarter, side profile, slight elevated three-quarter when composition demands. Keep elevation modest; avoid top-down schematic for car hero assets.
- Do not make all cars the same frame by copying a silhouette and recoloring it. Constructors, eras and models must remain individually distinguishable when known.
- Fit full front/rear wing, all wheels and car silhouette inside canvas with 5-10% external padding. No forced crop in the original master.

## 5. Branding and model/season fidelity

- Team colors alone do not authorize reproduction of sponsor marks. Separate review for logos, numbers, trademarks and car liveries is needed.
- The approved exploratory image **contains readable and possibly inaccurate brand artwork**. It is a visual study, **not a rights-cleared production image**.
- If artwork cannot be legally cleared, use simplified sponsor-free livery emphasizing permitted color blocks and car identity. Do not invent legible sponsor words or use counterfeit logo approximations.
- Record car identity, constructor, year/season and source reference in asset metadata. Season-specific bodywork and liveries must not be casually mixed.

## 6. Export

Single complete isolated car, transparent **RGBA**, preferred >=1600px width before delivery optimization. Landscape framing, no floor/background/sky/lighting plate. Preserve crisp borders and empty alpha between wings, suspension and tires. Ensure cutouts do not have black/white halos on both dark and light themes. Never export a four-part collage as a single constructor image.

## 7. Reusable production brief

> Create one isolated, full-body **Faceted Realism** Formula 1 car illustration inspired by the **first approved Aston Martin/Ferrari style reference**. Subject: `[CONSTRUCTOR]`, `[SEASON/MODEL]`, seen in `[FRONT 3/4 / REVERSE 3/4 / SIDE]` view. Accurately preserve a plausible F1 silhouette: long nose, proper split front wing, exposed tire proportions, halo, suspension, realistic sidepods and rear wing. Render sculpted bodywork using controlled polygonal facets, with dense faceting only on detailed aerodynamic parts. Colors `[APPROVED CAR PALETTE]`, black mechanical elements and restrained reflection. Keep the full car within safe margins, on a **genuinely transparent alpha background**. No cast shadow, track, studio set, landscape or UI. **No logos or readable sponsor text unless independently licensed/approved.** Single high-resolution PNG RGBA. No toy proportions, melted components, large chunky wheels, fake cockpit, glossy CGI or paint-filter effect. Concept-only until rights review.

## 8. Quick validation

1. Compare at 320px and 700px wide against the approved first-composite example.
2. Check real-car silhouette and 4 visible tires placement (depending angle), wings, nose, halo and suspension.
3. Check team/season association and no fake text.
4. Confirm real alpha outside and *between* physical pieces; inspect on dark and light cards.
5. Approve art quality separately from rights and publication status.

## 9. Open decisions

- Which season(s) and exact models form the initial production set.
- Precise viewpoint distribution across teams.
- Whether sponsor-free variants are acceptable and which team visual elements require permission.
- Source and licensing strategy for reference photos and identity-sensitive livery elements.
