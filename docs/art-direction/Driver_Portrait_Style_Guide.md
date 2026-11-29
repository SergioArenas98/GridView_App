# GridView - Driver Portrait Style Guide

> **Superseded for production media** ([ADR 0032](../adr/0032-season-media-catalog.md), 2026-11-29). Production imagery comes from the season media catalog: real, rights-cleared driver portraits, season cars, constructor logos and circuit layouts. Faceted illustrations are not used in production and are never a fallback. The layout, placement and slot-geometry guidance in this document remains the reference.

**Version:** 1.0 - approved visual language (production clearance pending) | **Date:** 2026-11-23\
**Family:** Faceted Minimalism | **Subject:** Formula 1 driver bust portraits

## 1. Canonical appearance

Start from `../../design-exploration/art-direction/references/driver_alonso_canonical_visual.png`: the **final Alonso image with eyes reduced to dark abstract polygonal planes**. This is the approved art-direction sample; **it is not an alpha-ready production master**. Three additional driver examples in the references folder establish consistent treatment across different faces, hair, skin tones, team colors and camera angles.

**Visual formula:** recognizable face + angular naturalistic facial silhouette + deliberately nonliteral eyes + restrained racing uniform + coherent low-poly shading + transparent cutout.

This is neither a photographic filter, ordinary vector portrait, semi-realistic comic painting, faceless mask, nor an emoji/avatar caricature. The distinguishing feature is the **contrast between preserved identity cues and omitted eye microdetail**.

## 2. Form and identity

- Build face and clothing from **irregular, clearly visible polygonal planes** (triangles and multifaceted quads). Use some larger facets on cheeks/forehead/torso and smaller facets where geometry changes quickly (nose, lips, beard edge, ears).
- Preserve *recognizable but abstract* head proportions, jaw, cheeks, beard/stubble outline, nose silhouette, brows, hair shape, hairstyle, and age cues. Preserve natural skin tone; do not homogenize driver faces.
- **Eyes: omit iris, pupil, catchlight, eyelashes and photorealistic sclera.** Reduce each eye region to a few dark connected planes beneath the brow. This must look intentional, not as though the eyes are gouged out or blurred.
- Brows are recognizable large forms. Mouth and lips simplified into dark/light facets; neutral expression, slight smile or determined expression are all permitted. Do not draw photorealistic teeth, pores or tiny beard hairs.
- Hair should be shaped into angular locks or planes; haircuts, braids, curly hair, cap, and headwear should remain distinguishable. Tattoos and jewelry can be discreet identifying cues only when verified and legally appropriate.
- Driver identity must be recognizable through combined face shape, hairstyle, headwear, clothing palette and body angle, without dependence on exact sponsor marks.

## 3. Facet and lighting grammar

- Flat to softly graded **per-facet** color, clean polygon borders **without black ink outlines**.
- One coherent, soft upper-front or upper-side key-light direction across a batch. Shadows formed by darker polygons, not painted blur overlays.
- Moderate darks on eye sockets and under cheekbones; controlled highlights along cheek, bridge of nose and temple.
- Avoid shiny 3D/plastic surfaces, wet reflections, harsh neon rim lighting, illustrated brushwork, watercolor, photocollage and generic portrait retouch.
- Preserve natural value/contrast hierarchy so facial structure is legible at 80px.

## 4. Poses - standardized diversity

All assets are **head-and-shoulders / bust**, including complete hair or cap, neck, shoulders and upper chest. Variation is **welcome**: front-facing, slight 3/4 left or right, almost profile (within approx. 60 degrees), chin lifted, head modestly tilted, slight look up/down. These are **creative targets**, not rigid numerical enforcement.

- Avoid dramatic profile angles that hide the majority of the identifying face, unless expressly selected for a hero image.
- Avoid every driver using the same pose. Distribute angles intentionally across a roster.
- Do not rotate a completed raster image to fake a different 3D viewpoint or mirror asymmetrical logos/tattoos.
- Give extra negative-space margin on the side the head is facing when composition requires it.
- Head scale across the roster: visually comparable (~55-65% of total cutout height), with natural variation for cap and hairstyles. Do not force identical facial geometry.
- Bottom of torso ends as a clean polygonal silhouette; optional subtle stepped/angled reduction, never fog or a rectangular black gradient.

## 5. Color and uniform

- Skin tones and hair tones remain accurate and individually distinct; team colors appear primarily on uniforms and cap/headwear.
- Team uniform structure may be simplified, but silhouette must read as racing suit, not generic streetwear.
- Use correct **season/era** if depicted. Do not invent sponsors, numbers, or team affiliations. Do not trust AI-generated typography/logos; omit or replace with separately rights-cleared approved vectors when allowed.
- The subject must be detachable from dark, light, team-color and image backgrounds. **All pixels outside the subject must have alpha=0.** A black-looking PNG viewer background is not evidence of correct transparency.

## 6. Canvas and export

- Master target: ~1536x1536 or a portrait equivalent; PNG RGBA with real transparency.
- Keep head/cap entirely inside frame. Allow 5-10% margin; torso and shoulders not truncated unexpectedly.
- Use the same visual size across prototypes and realistic mobile slots. Produce smaller WebP/PNG variants through existing media tooling later.
- No background, floor, frame, smoke, illustration text, number, fake shadow plate or UI.
- Driver details and identifiers remain Flutter text and domain data.

## 7. Reusable production brief (template)

> Create an **original Faceted Minimalism** bust illustration of `[DRIVER]`, for an independent motorsport information app. Use the approved Alonso canonical image and collection references for **art direction**, not to duplicate another face. Keep `[IDENTITY CUES]` with a `[POSE: front / 3/4 left / 3/4 right / mild profile / chin raised]`. Render angular low-poly facial planes with intentionally **featureless dark faceted eyes, no irises/pupils/catchlights**, simplified brows/nose/lips and crisp tonal polygons. Wear a `[SEASON-ACCURATE GENERIC OR LICENSED RACING UNIFORM]` in `[APPROVED PALETTE]`. Full bust, complete silhouette and safe margins. Lighting from upper-front; understated polygonal shadows. **Actual transparent alpha background, no backdrop, no text, no logos unless independently approved**, no photorealism, no waxy/painted texture, no comic outlines. Export a single isolated PNG RGBA asset. This is concept art until media rights and likeness review are complete.

**Reference image rule:** upload exact approved canonical image alongside the source identity references. If the system cannot use them, say so rather than pretending consistency has been guaranteed.

## 8. Reject / revise if

- Eyes contain irises, realistic sclera, eyelashes or catchlights.
- Face is too photographic, stylized as a superhero comic, made of uniform tiny triangles, or loses identity.
- Subject has a visible rectangular background or opaque halo.
- Hair, uniform, jersey or facial structure belongs to a different driver.
- Clipped cap/hair, mismatched lighting, involuntary deformation, fake readable branding or season mismatch.
- A screenshot shows transparency but the exported alpha channel is opaque.

## 9. Small acceptance test

Review **three contrasting drivers** and **three pose directions** side-by-side at 250px and 64px on both light and dark card backgrounds. If recognizable and a coherent family, proceed. No exhaustive tests per concept. Before actual publication, independently validate rights and app pipeline contracts.
