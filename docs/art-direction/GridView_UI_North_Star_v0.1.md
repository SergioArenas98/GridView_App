# GridView - Mobile UI North Star

> **Superseded for production media** ([ADR 0032](../adr/0032-season-media-catalog.md), 2026-11-29). Production imagery comes from the season media catalog: real, rights-cleared driver portraits, season cars, constructor logos and circuit layouts. Faceted illustrations are not used in production and are never a fallback. The layout, placement and slot-geometry guidance in this document remains the reference.

**Version:** 0.1 - exploration draft, pending human review\
**Date:** 2026-11-25\
**Purpose:** future post-Primer V2 visual evolution; **not** a replacement for the released Flutter interface or a production spec.

## 1. What the user wants

The approved three-screen smartphone reference in `../../design-exploration/ui-north-star/references/reference_full_three_mobile_screens.jpg` is the desired **level of visual quality and composition**, not an interface to copy verbatim.

User-approved objectives:
- A genuinely **mobile** Formula 1 information app with a bold, polished, colorful, recognizable personality.
- Image-led composition using our own illustrated **driver busts, F1 cars, and circuit layouts** instead of the photos shown in the sample.
- Keep the functional Primer V2 baseline and publish it independently. This design evolution is a **new exploration**, not a blocked release or a mandate to start a full rewrite.
- Move **quickly**: iterate through actual mobile mockups; validate the main viewport, basic interactions and safety; avoid large premature golden matrices and repeated reviews of already approved elements.

**Important observation:** the attached reference is visually **dark/navy**, despite earlier descriptions of it as "light." The approved target is its **rich visual hierarchy, colorful team-specific imagery and clean layout**, not a blanket requirement to switch GridView's default theme or palette. Design the first concept in dark, then check light on the shortlisted concept.

## 2. Authority and compatibility

1. Existing current-repository `docs/technical/GridView_Design_System.md`, Primer V2 foundation, current Flutter widgets, data and accessibility contracts govern current functionality and baseline.
2. This UI north star governs **new visual concept exploration** and only becomes an implementation specification after explicit acceptance.
3. `GridView_Visual_Asset_Art_Direction.md`, `Driver_Portrait_Style_Guide.md`, `Car_Illustration_Style_Guide.md`, and `Circuit_Illustration_Style_Guide.md` govern illustrated media; they are **not** interface-layout guides.
4. Treat all generated or referenced media as **concept-only** until provenance, copyright, likeness, trademarks and media publication checks have been independently satisfied.
5. The older 2026-11-06 context pack predates the Primer V2 merge and must not override the current repository.

## 3. Reference breakdown - screen by screen

### Home (`reference_home.jpg`)
- Clear title/brand area with unobtrusive actions.
- One dominant **featured team/championship card**: few prominent figures, a large full-car artwork occupying its own space, generous clean margins.
- One immediately recognizable **upcoming race / circuit** card: short contextual text, track illustration, race metadata and a clear action.
- A deliberate rhythm of large visual moments and quieter supporting sections; avoid treating every module as an equally loud card.
- Content must be taken from GridView's existing domain, not arbitrary sample scores; unavailable fields stay unavailable.

### Driver standings (`reference_driver_standings.jpg`)
- A legible Drivers/Constructors switch; keep its semantics and real selected state.
- A vertically scrollable sequence of portrait-led cards: first name/surname, rank and points share the card with a **transparent bust layered over the card's own surface**.
- Team-color expression comes from accurate team/year relationships. Portraits can look different directions; keep text unobstructed.
- Important caveat: the pictured oversized cards would become inefficient for a full 20+ driver ranking. Prototype a prominent leading group and a deliberately denser continuation, without losing easy comparison or navigation.

### Constructor standings (`reference_constructor_standings.jpg`)
- Large but controlled team-color surfaces, geometric diagonal motifs and one floating **transparent car illustration** per featured row.
- Team name, position and points must remain readable, consistent and factually correct. Car artwork must not force tiny text or ambiguously combine multiple positions.
- Use a more compact continuation for full standings where appropriate, not an endless list of oversized hero tiles.

## 4. Shared mobile UI language

**Canvas:** 390 x 844 logical px Android portrait first, with realistic status/navigation insets. Reference screenshot has iPhone-like device frames; do not copy iOS chrome or a five-icon bottom bar. Preserve GridView's actual navigation model and label/target/accessibility contracts. Keep screen content scrollable; show the opening viewport and a full-content reference.

**Hierarchy:** one primary hero or featured visual per opening viewport; 1-2 strong numeric/text anchors; clear section transitions; meaningful whitespace. Content should look intentional without sacrificing timely information.

**Images:** production assets are transparent cutouts. Flutter owns the background, clip shape, overlay, livery geometry, text, buttons and shadows. Driver card = faceted bust; team card = faceted car; GP card = accurate faceted track. **Do not bake UI text, logos, positions or points into the PNG**. Maintain attractive *no-image* fallback because the current app can operate with no legally approved media.

**Color:** dark navy/near-black field with selective saturated accents and team-specific card color. The reference uses cobalt/blue for selection; this is an exploration idea, **not an automatically approved new GridView token**. Check current Primer V2 brand choices and preserve the established 12-degree cut unless a specific alternative is reviewed. No generic neon gradients/glass effect.

**Type:** keep Archivo as the baseline, make hierarchy and digit treatment confident, and use genuine tabular numerals in rankings. Contrast and size take priority over stylized microtext. Do not imitate the screenshot's unrelated third-party logo.

**Composition:** subject art can break the card's internal visual grid while respecting text zones, clipping boundaries, safe touch areas and scroll behavior. Vary positioning purposefully (car left/right; driver bust right or left as composition permits), not randomly.

**Interaction:** preserve existing destinations, real selection, loading/unavailable states, Back, predictable scrolling, readable actions, at least the existing 48dp interaction expectation, and working English/Spanish.

## 5. What is specifically NOT approved

- Literal cloning of the reference brand, copy, device frames, mock scores, exact nav count or possibly copyrighted interface artwork.
- Using the screenshot as a background bitmap in Flutter.
- Adding unlicensed driver likenesses, car logos or sponsor imagery to a live release.
- Replacing GridView's current color tokens, typography, navigation architecture or media pipeline wholesale before a selected prototype exists.
- Building a desktop dashboard, web landing page or marketing presentation instead of Android mobile screens.
- Treating AI-generated inaccurate circuit routes, team stats or car liveries as real domain data.

## 6. Initial concept screens and minimal acceptance

**Initial concept:** one Home at 390x844, dark theme, plus full scroll continuation, incorporating the approved-art-direction *concept* assets for a car and a circuit. This is to verify how illustrative media transforms the app.

**Next two proofs:** Driver standings and Constructor standings, each with at least three representative entries and believable full-list behavior. Include the approved faceted portraits and detailed faceted cars.

**Review against existing Primer V2:** original vs new side-by-side on a comparable device viewport. User evaluates (1) visual ambition, (2) readability, (3) Formula 1 identity, (4) recognizable GridView continuity, (5) implementation plausibility. Iterate the biggest 2-3 issues only.

**After choosing:** transfer design to a Flutter pilot in an isolated branch/worktree and smoke-test 390x844 dark, representative light, one smaller screen, basic accessibility and navigation. Do not create 90 new goldens during the concept phase. Before an actual release, return to proportionate required quality and legal gates.

## 7. Decisions still open

- Exact first Home hero emphasis: next Grand Prix vs championship/constructor leader, given GridView's current information hierarchy.
- Whether selected standings direction mixes large top-three cards and compact other rows or uses a uniform but smaller card pattern.
- Color/token exceptions to Primer V2, especially use of reference cobalt.
- Specific cutout scale, allowed overlap, and asset placement in the selected UI.
- Final cleared image source and publication rights, unrelated to concept approval.
