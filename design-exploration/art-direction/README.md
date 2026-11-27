# GridView - Visual Asset Art Direction Pack

**Date:** 2026-11-23 | **Status:** design specification, **not** production release material.

Contents:

- `docs/art-direction/GridView_Visual_Asset_Art_Direction.md` - shared art direction and asset workflow.
- `docs/art-direction/Driver_Portrait_Style_Guide.md` - **approved** low-poly minimal driver portraits with featureless eyes.
- `docs/art-direction/Car_Illustration_Style_Guide.md` - **selected** detail-preserving low-poly car direction; needs further validation.
- `docs/art-direction/Circuit_Illustration_Style_Guide.md` - **provisional** accurate-geometry-first track layouts; no obligatory scenery.
- `design-exploration/art-direction/references/REFERENCE_MANIFEST.md` - exact image references, approval status and caveats.
- `design-exploration/art-direction/references/*.png` - images from the design conversation, for **internal comparison only**.

## How to incorporate

Copy these paths into a controlled GridView Flutter design branch/worktree **after inspecting the repository's current state and existing art direction layout**. Do not blindly overwrite existing files. The markdown documents reference images via relative links. Do not copy the assets into production `assets/` or public media/R2 buckets by default.

There is **no implementation change**, no Flutter dependency change, no Test/Golden change, and no remote media publication in this pack.

## Decision status

- Driver portraits: visual style approved, **legal clearance NOT approved**.
- Cars: early concept selected; production-quality accuracy, alpha and rights pending.
- Circuit layouts: simple base approved provisionally; exact route tracing and rights pending.
- Other visual design: Primer V2 remains existing UI baseline. This pack specifies **illustration media only**.

## Next recommended task

Make a **single 390x844 mobile card/hero mockup** with one candidate of each category, using dummy/offline content and the current GridView theme as background. Do not produce all driver portraits or implement media publication until that visual trial and legal source strategy have been reviewed.
