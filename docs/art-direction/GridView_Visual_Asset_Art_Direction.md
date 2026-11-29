# GridView - Visual Asset Art Direction

> **Superseded for production media** ([ADR 0032](../adr/0032-season-media-catalog.md), 2026-11-29). Production imagery comes from the season media catalog: real, rights-cleared driver portraits, season cars, constructor logos and circuit layouts. Faceted illustrations are not used in production and are never a fallback. The layout, placement and slot-geometry guidance in this document remains the reference.

**Version:** 1.0 draft | **Date:** 2026-11-23 | **Scope:** future visual evolution, not the published Primer V2 baseline\
**Owner:** GridView product/design | **Status:** driver portrait style approved; car direction selected; circuit direction provisional

## 1. Purpose and decision hierarchy

Create a coherent family of illustrative media for a **Flutter Android Formula 1 information app**. Assets should add color, recognizability and visual storytelling to an otherwise functional Primer V2 design without requiring a new interface architecture. This is a **media-art specification**, not a replacement for the app's canonical Design System or accessibility rules.

1. **Visual truth:** actual approved reference images in `../../design-exploration/art-direction/references/` take precedence over generic style labels.
2. **Product truth:** preserve accurate driver identities, car proportions, track geometry, and entity/season associations. Do not invent domain facts.
3. **Implementation truth:** respect existing media slots and fallbacks in `docs/technical/GridView_Media.md`, current UI theme tokens, and existing Flutter navigation.
4. **Legal truth:** **visual approval is not publishing approval**. No asset enters staging/production without a documented and independently evaluated rights basis, provenance and appropriate brand/likeness review.
5. **Speed:** iterate on 1-3 representative assets, compare visually at mobile size, then scale. Avoid exhaustive golden regeneration during concept exploration.

## 2. Shared visual grammar

- **Faceted geometry:** visible polygonal light/dark planes with deliberate edges, not automated photographic mosaic or glossy 3D render.
- **Clear silhouettes:** subjects must read at 40-80 logical px in small slots and at 200-350 logical px in hero slots. Use strong massing rather than microdetail.
- **Purposeful team and event color:** accurate, season-aware accents; preserve contrast on light *and* dark surfaces. Do not assign a global team color to historical content where historically false.
- **Controlled detail:** drivers are *abstracted* more aggressively than cars; circuits prioritize verified geometry over decorative accuracy.
- **Transparent cutouts:** all production-ready portraits, car artworks and track-layout artworks must contain **actual alpha transparency**. No colored/black/white matte, fake checkerboard, drop-shadow canvas, scenic backdrop, or rectangular crop disguised as transparency.
- **No embedded UI:** never bake labels, points, dates, rankings, buttons, race status, or drivers' names into illustration pixels. Flutter renders localized, accessible, live text separately.
- **No compulsory sponsorship:** avoid AI-hallucinated/garbled sponsor text. Real logos and product branding require separate rights review; if approved, use licensed artwork rather than generated pseudo-logos.
- **No fictional telemetry:** illustration can have racing character; it must not pretend to be a factual session diagram.

## 3. Category roles and maturity

| Category | Working name | Abstraction | Preferred silhouette | Decision |
|---|---|---|---|---|
| Driver portrait | **Faceted Minimalism** | High in facial details; identifying silhouette retained | Chest-up bust | **Art direction approved** after Alonso/Hamilton/Norris/Verstappen trials |
| Formula 1 car | **Faceted Realism** | Medium-low; detailed vehicle fidelity | Full car, 3/4 view | **Selected direction**, not yet production-mastered |
| Circuit layout | **Faceted Track Map** | Simplified rendering; *accurate* route | Whole lap, legible | **Provisional**; plain layout preferred; environment detail trial rejected |

These categories need not have equal polygon sizes or the same camera angle. They need shared faceted light logic, color discipline, and cutout presentation.

## 4. Asset masters and delivery

**Design targets** (not statements about already-generated files):

- Portrait master: approximately 1536x1536 PNG RGBA, transparent surroundings, with subject centered in a reusable safe canvas; portrait aspect ratio may be adjusted to avoid cropping.
- Car master: landscape PNG RGBA, preferred >= 1600 px across car silhouette, all four wheels and aerodynamic elements visible.
- Circuit master: landscape/square PNG RGBA or authored SVG with accurate traced geometry, plus PNG derivative if needed by pipeline.
- Optimize Flutter delivery as WebP/PNG variants, preserving alpha. Allow pixel dimensions and DPR to be determined by the repository's actual `thumbnail/card/detail/hero` pipeline, not guessed independently.
- Keep an original layered/vector file if manually authored; AI PNG alone is not an editable SVG. Never describe a raster PNG as genuine vector geometry.
- Use consistent **safe margins (5-10% of canvas)**, silhouette fully within canvas; no arbitrary baked-in backdrops. For vertical cards, allow the app's container to mask the torso bottom.
- Naming proposal: `driver_<stable-id>_<season-or-era>_<pose>_v01.png`, `car_<constructor-id>_<season>_<view>_v01.png`, `circuit_<circuit-id>_<layout-version>_<view>_v01.png`. Confirm actual IDs against repository data before use.

**Quality checks**: (a) actual alpha and pixel dimensions, (b) compare at real mobile slots, (c) recognizable identity/shape, (d) app fallback still works if missing, (e) provenance/rights separate. Do not confuse a pretty composite or its preview with an exportable cutout.

## 5. Placement rules

- Assets **float as layers inside Flutter-owned cards or headers**; the card supplies its own background, accent surface, clipping, accessibility label and interaction state.
- Driver portrait: adjacent visible name is required; the image normally decorative for accessibility when identity is already in text.
- Car: complement team identity, not imply specifications or a season unless verified.
- Circuit diagram: can convey factual route; when informative, supply accessible text/alternative representation.
- Do not compromise app without-media behavior. The existing media architecture deliberately permits no approved images and has offline-friendly fallbacks.
- Start with a light-theme mobile prototype at **390 x 844 logical px**, then check dark. Make one small-screen and one larger-text sanity check before shipping, but avoid exhaustive matrices during art exploration.

## 6. Rights, provenance, and publishing gate

The shared photos supplied in the design conversation are exploratory **references only**. Their copyright, commercial reuse permissions, model/likeness permissions and any logo approvals have **not** been established. Transforming an image, even radically, does not automatically clear these rights.

For each prospective production asset, retain:

| Field | Required evidence |
|---|---|
| `asset_id`, owner, season, category | Actual application owner and correct media slot |
| Source photo(s) and source URL(s) | Photographer/provider, original asset identity and archive date |
| Copyright license or written grant | Permitted adaptation and app distribution, territory, duration and attribution obligations |
| Personal likeness / privacy assessment | Distinguish informational driver profile from endorsements, advertising or store screenshots |
| Trademark / livery check | Marks included, legal basis and no suggestion of F1/team partnership |
| Attribution & share-alike | Required attribution text/link, derivative terms and distribution obligations |
| AI/tool provenance | Generator, date, transformations, original prompt reference, human inspection |
| Approval status | `concept-only`, `rights-review`, `approved-to-publish`, or `rejected` |

**Rule:** never mark `approved-to-publish` based solely on Creative Commons labeling or on the output being AI-generated. For live publication follow the repository's authoritative media rights inventory (`content/media/media-rights.json`), attribution and upload procedures. The 2026-11-06 context-pack described an empty approved inventory and no R2 media bucket; **verify the current repository and environment before any live work**. Do not change production systems during visual exploration.

## 7. Production workflow (fast, controlled)

1. Confirm canonical references and a rights-clear source strategy.
2. Generate **one** concept using the relevant category guide and reference image. Do not request multiple images inside one sheet when independent alpha assets are required.
3. Review one candidate at full size **and** in a realistic 390x844 Flutter card, in light and dark.
4. Adjust only the failed dimension (geometry, abstraction, expression, pose, or alpha) and try again; record what changed.
5. When approved, store exact master, prompt/settings, source provenance and a short visual QA note. Avoid generating 20 assets before proof of consistency.
6. Validate licensing separately; only then route the media through existing repository contracts and publishing gates.

## 8. Canonical references

See `../../design-exploration/art-direction/references/REFERENCE_MANIFEST.md`. The *approved Alonso polygonal portrait* anchors faces; three subsequently generated driver cutouts demonstrate cross-subject consistency. The **first four-part car/circuit composition** is the accepted *car style* reference, not the subsequent rounded/simplified car outputs. The **simple isolated track** is the selected circuit starting point. The later decorated circuit experiment is explicitly **not** a reference to copy.

## 9. Not yet decided

- Final license/likeness clearance for named athlete portraits and branded race cars.
- Production-ready fully transparent Alonso master (canonical visual example may have a baked dark background).
- Single preferred car camera viewpoint, acceptable season/livery detail, and real-world source geometry workflow.
- Circuit elevation/tilt range, true track tracing source and whether small location-specific cues should ever be tested again.
- Integration/publishing work: **not authorized by this document**.
