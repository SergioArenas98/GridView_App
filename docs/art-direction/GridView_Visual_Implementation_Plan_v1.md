# GridView visual implementation plan v1

> **Superseded for production media** ([ADR 0032](../adr/0032-season-media-catalog.md), 2026-11-29). Production imagery comes from the season media catalog: real, rights-cleared driver portraits, season cars, constructor logos and circuit layouts. Faceted illustrations are not used in production and are never a fallback. The layout, placement and slot-geometry guidance in this document remains the reference.

**Status** · Proposed sequence for a separately authorized Flutter pilot in `design/visual-evolution-v1`. The [component specification](GridView_UI_Component_Spec_v1.md) defines the visual direction and retained behavior. The existing [implementation plan](../technical/GridView_Implementation_Plan.md) remains the source for functional acceptance.

## Recommended sequence

1. **Set up a small internal preview.** Scope the new roles to the preview and reuse the Primer theme, `GvLiveryCut`, focus, navigation and selector widgets. Keep theme preferences and Android system-bar ownership. Pin one labeled fixture snapshot and clock through the existing fixture or review harness. Use the same season data for both tables, the Home leaders and the latest result.
2. **Implement Constructors first.** Change the ready Constructors list in `StandingsScreen`. Build one card frame with an optional image slot and keep the existing header, routes, controller, `StandingsRowView`, notices, refresh and empty/error views. Review mixed artwork and zero artwork. Standings already supplies the stable ranking and details actions, and the frame can serve Drivers next. Home depends on more temporal and partial-data states and has an open spotlight decision.
3. **Add Drivers, then Home.** Try illustrated driver cards for reported positions 1–3, including ties, with compact rows for the remaining classification. Apply the rule independently of portraits. Scroll a full grid before choosing this rule or a uniform shorter card. Promote the resolved constructor leader to the Home spotlight, keep the existing actions, and give the Grand Prix prominence when the lead is tied or unavailable. Keep the existing conditional modules, schedule subset and time formatting.
4. **Connect approved media.** Use the real local domain flows throughout the pilot and supply review-only art through local test or development wiring. Once new slots are approved, use a batched `MediaDao.mediaForOwners` lookup and reuse `MediaVariantSelector` and `GvRemoteImage` where suitable. Keep data loading, offline, refresh, freshness and error behavior independent of images. First-launch media coverage or season-specific assets need a separate product and data decision. [Media architecture](../technical/GridView_Media.md)
5. **Review on Android.** Take one 390 × 844-class Dark screenshot and scroll the full list. Check the same layout in Light and make one narrower or larger-text check with a long localized label. Verify contrast, focus and screen-reader labels, 48dp targets, and reachable content above the system bars. Switch tables, open details and go Back to verify selection and scroll. Run targeted existing widget and navigation tests, with a regression case for media fallback if needed. Preserve usual release checks. Use review screenshots during the pilot and defer broad golden regeneration.

## Open decisions and gates

| Decision | When it matters |
| --- | --- |
| Driver tier, neutral fallback and shared fixtures | Use the proposed rank rule and a surface-only fallback for the pilot. Confirm both on a full list with partial and zero artwork before expanding. Settle one labeled shared fixture before comparing screens. |
| Existing Light theme | Dark is the visual reference. Keep Light usable throughout. Review Light colors, text and focus contrast, transparent edges and selected states before rollout of the new design. |
| Verified circuit geometry | Required to depict a real layout. Verify topology, layout version, direction and any start/finish marker from a permitted source. The Home card and Flutter pilot can proceed with the no-diagram treatment. |
| Publication and licensing | Internal UI work can proceed with the fallback or review assets. Public artwork requires documented provenance, rights to adapt and distribute, and applicable likeness and marks clearance, plus attribution and the current media publication workflow. The authoritative inventory is empty at this review. Verify storage and delivery readiness before publishing any art. [Media rights inventory](../../content/media/media-rights.json) |

Keep each step reviewable in isolation. Start the next screen after reviewing the Constructors screenshot and navigation behavior.
