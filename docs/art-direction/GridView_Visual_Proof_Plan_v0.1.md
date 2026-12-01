# GridView - Visual Proof and Workflow Plan

> **Superseded for production media** ([ADR 0032](../adr/0032-season-media-catalog.md), 2026-11-29). Production imagery comes from the season media catalog: real, rights-cleared driver portraits, season cars, constructor logos and circuit layouts. Faceted illustrations are not used in production and are never a fallback. The layout, placement and slot-geometry guidance in this document remains the reference.

**Version:** 0.1 / 2026-11-25\
**Status:** proposed execution plan, no implementation authorization.

## Core rule

Separate **asset reproducibility** from **UI quality**. An isolated image can be attractive and still unusable at real mobile size. A UI can be attractive with temporary mockups while its content assets remain legally uncleared. Test both, but keep decisions distinct.

## Track A - Prove the art guides (short evaluation, not a massive test suite)

**Inputs:** the exact ZIP `GridView_Art_Direction_Pack_v1.zip`, especially its six canonical image references and four MD guides. Keep it outside Flutter's publishable media assets.

1. Verify the files and relative links after extracting the ZIP. It contains the references, although an independently copied Markdown directory may not.
2. Generate **two new** driver portraits (choose visibly different faces/poses), one detailed **car** and one **circuit** from lawful verified geometry. Use the respective full guide + exact canonical reference, with one output per asset. Keep generation engine/model/version recorded.
3. If reproducibility is in doubt, repeat *one* driver using the same canonical reference in an independent session. The criterion is style match, not pixel identity.
4. Make one contact sheet: approved reference next to candidate, shown at full and **mobile** sizes, over two contrasting surfaces. Ask the user to approve/revise quickly.
5. Minimal automated checks: actual RGBA alpha (transparent corners and internal spaces); dimensions; no hardcoded background; no cutoff. Images that fail receive a single targeted retry, then record limitations. Check shapes manually: driver eyes abstract, car mechanical fidelity, circuit topology verified.
6. Store prompt / source image reference / source rights status / result / accepted or rejected reasons. Repeatability means another agent can follow the **same written contract** to obtain a visibly coherent asset without extensive manual prompting.

**Do not use** the canonical Alonso image as a ready-to-render transparent asset: it has an opaque RGB background. The originally approved cars exist as a four-subject composite; they are a style reference, not individual rights-cleared assets. The art guide itself already flags these facts.

## Track B - Create the UI concept, without modifying the released design

1. Attach the approved **three-screen mobile UI reference**, now split into `reference_home.jpg`, `reference_driver_standings.jpg`, `reference_constructor_standings.jpg`. Keep each crop and the full source as internal design references.
2. Read the current repository's **canonical Primer V2** docs and 45 real-font baseline captures. The earlier context pack predates the merge and is not authoritative.
3. Produce one actual **390x844 dark Android Home mockup** with a full-content extension. Use the current app's actual IA, navigational destinations and accurate/offline sample data. Render transparent concept illustrations floating in cards.
4. Deliver a side-by-side comparison: Primer V2 and the proposed Home. A concept is a visual image, not a description, dashboard or source diff.
5. After user selects the direction, make corresponding **Driver standings** and **Constructor standings** mockups. Compare compactness/readability over a full ranking, not just hero cards.
6. Light adaptation after the dark direction is selected; accessibility/small-screen spot checks later. Distinguish mockup fidelity from actual Flutter rendering.

## Tools and separation of roles

- **User + ChatGPT:** art direction, image generation experiments, selection of concepts, visual critiques and scope decisions.
- **Codex:** inspect repository, keep files and manifests controlled, verify alpha/dimensions, create static/Flutter *isolated* prototypes when authorized, attach screenshots from real device viewport, perform surgical code changes only after approval.
- **Stitch (optional):** visual exploration *if authenticated* and upload permission granted; avoid blocking on Stitch. It cannot be assumed to accept local PNG paths through the MCP's text-only inputs.
- **Impeccable + Unslop:** critique aids, not replacements for project-specific art direction. Respect actual plugin discovery and the documented parent-dir Impeccable hook issue; do not install/reconfigure silently.
- **Claude Code:** possible alternative, not an additional required reviewer or simultaneous implementation worker.

## Scope, repository safety and delivery criteria

- Keep release of current Primer V2 independent from exploration.
- Create a separate design worktree only with explicit authorization; otherwise keep speculative work in ignored/output locations.
- Do not overwrite production app widgets, theme tokens, current goldens, backends, credentials, media rights inventory or media publication state during concept generation.
- First review deliverable: baseline + one Home concept, not an app-wide visual migration.
- Any future pilot must preserve truthful sports data, offline state, loading/error handling, Android navigation, accessibility basics, and a strong no-image fallback.
- All prototype art remains concept-only until provenance, copyright, likeness and marks have been evaluated for publishing.

## Compact approval checklist

A candidate is ready for the next phase if: (a) its style matches canonical images, (b) alpha truly works on both themes, (c) source/shapes are not hallucinated, (d) the 390x844 UI looks clear and distinctively better than baseline, (e) the user explicitly approves its direction. No automatic multi-round perfection loop.
