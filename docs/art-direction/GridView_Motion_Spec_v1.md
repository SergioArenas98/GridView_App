# GridView motion specification v1

> Scope: the interaction craft added in visual-evolution round 5 on `design/visual-evolution-v1`. The component and surface rules stay in `GridView_UI_Component_Spec_v1.md`, which is the primary authority. The three preferences once marked *inferred* were confirmed by the owner on 2026-12-01 (see *Owner-approved decisions*).

GridView is a frequently used sporting information application. Motion explains a state change, answers a touch or keeps a selection in view. It never decorates, never delays, and never moves a sporting value through intermediate numbers.

## Tokens (`lib/core/theme/tokens/gv_motion.dart`)

| Token | Value | Used for |
| --- | --- | --- |
| `GvMotion.press` | 100 ms | reserved for press-in; the pressed fill itself lands at once (0 ms) |
| `GvMotion.release` | 140 ms | pressed fill easing away; the Settings radio dot growing in |
| `GvMotion.fast` | 120 ms | small state changes: navigation caption crossfade, scroll-edge fades, a freshly decoded image fading in |
| `GvMotion.medium` | 200 ms | selection indicators (navigation plate, selector plate) and the scroll that keeps a selection in view |
| `GvMotion.slow` | 320 ms | the one looping pulse left (loading placeholder), still under reduced motion |
| `GvMotion.out` | `cubic-bezier(0.23, 1, 0.32, 1)` | the single curve for everything that answers a touch (strong ease-out: starts at once, settles gently) |

`GvMotion.of(context, duration)` returns `Duration.zero` when the platform asks for no animation (Android "Remove animations", Flutter `disableAnimations`).

## What moves

| Element | Motion | Notes |
| --- | --- | --- |
| Bottom navigation plate | slides to the chosen destination, 200 ms, `out` | One plate, retargeted by an implicit animation, so rapid taps continue from where the plate is. The icon colour follows the plate's arrival, so a half-finished slide never shows a light icon on a light bar. Only the label colour eases; the weight switches at once, so no text is laid out again on every frame of the slide (found in the motion review and removed). |
| Navigation caption (icon-only form) | crossfade, 120 ms | Never a movement; the box keeps its height. |
| Segmented selector plate | slides, 200 ms, `out` | Same motion and token as the navigation. Option widths are known up front (equal shares, or each label at its heaviest weight), so selecting never shifts a neighbour. |
| Selector scroll | `ensureVisible` centres the selection, 200 ms, `out` | Moves with the plate. At first build it is instant. |
| Scroll-edge hint | fade, 120 ms | A soft fade on an edge that still has options behind it. |
| Pressed fill (rows, cards, actions) | in 0 ms, out 140 ms | Asymmetric: the answer to the touch is immediate, the release eases. Dense data rows get a surface change only, never a scale. |
| Settings radio dot | grows in, 140 ms, `out` | The ring changes at once. |
| Refresh action (Home, Calendar, Standings) | the icon turns while a refresh runs and finishes its turn when it ends | State-bound, not decorative. The existing caption ("Refreshing…") and notices still carry the result. |
| Newly decoded image | opacity fade, 120 ms, only for a fresh download | Existing behaviour, kept: no fade for a cached image or on rebuild or navigation; no layout shift. |
| Loading placeholder, Explore status sweep | existing pulse / sweep | Static under reduced motion. |

## What does not move

* **Route transitions and back.** The platform's own transitions are kept (no custom page transitions). The app does not opt in to Android predictive back (`enableOnBackInvokedCallback` is not set and no predictive page-transition builder is configured), and this round does not change that. Enabling it is a separate, release-configuration decision.
* **Shared-element transitions.** Evaluated and not implemented. A list row's portrait tile and a detail hero's portrait differ in crop and size, season-correct images differ per season, media may be missing, and detail routes can be opened in quick succession. A shared element would have to fall back in most of those cases, so the gain does not justify the risk. Revisit only with one stable shared image per entity.
* Sporting values (positions, points, times, gaps) never animate and never count through intermediate values.
* No staggered list entrances, no parallax, no shimmer, no entrance animation on rebuild.
* Bottom-navigation taps and list-row taps have no haptic feedback.

## Reduced motion

When the platform asks for no animation (`MediaQuery.disableAnimations`):

* the navigation and selector plates, the caption crossfade, the scroll to the selection, the scroll-edge fades, the pressed-fill release and the radio dot change at once (state is still shown);
* the refresh icon does not turn; it dims while a refresh runs;
* the loading pulse, the Explore sweep and the image fade follow their existing reduced-motion behaviour.

## Haptics

One use: `HapticFeedback.selectionClick()` when a Settings choice (language, theme, time display) *changes*. Re-choosing the current option is silent. The platform's touch-feedback setting governs it.

## Interruption and stability

* Every transition above is an implicit animation or a retargeting controller, so a second tap, a back navigation, a theme or language change, or a refresh finishing mid-transition continues from the current value. Nothing waits for an animation: the destination, the selection and the route change at once.
* Layouts are stable: the plate and the selector options have fixed geometry, the caption keeps its height, and the refresh icon rotates in place.

## Performance and validation

What was **measured** and what was **not**:

* *Measured (widget tests, not frame rates):* the plates settle on the 200 ms token and retarget when a second tap arrives mid-flight; with `disableAnimations` they land in the same frame; the pressed fill is present immediately and gone after the 140 ms release; the refresh icon turns while busy and rests upright afterwards (and dims instead under reduced motion); a changed Settings choice raises exactly one selection-click and re-choosing raises none.
* *Measured (emulator, profile build, staging flavour, API 36, Impeller over OpenGLES, 60 Hz):* the plate lands under the chosen destination or option in consecutive on-device screenshots taken right after a tap, rapid taps across the four destinations leave the final tap selected, and Back from a detail returns to the list with its selection and scroll position. Recording: `build/visual-refine5-20261201/device/r5-session.mp4` (local only).
* *Not obtainable:* frame-time statistics. On the emulator `dumpsys gfxinfo` and `SurfaceFlinger --latency` do not report Flutter's own surface (zero frames), and a `FrameTiming` logger added through a review-only entry point printed nothing in this environment, so no jank percentage is claimed. **Needs a physical device:** frame pacing at 60 and 120 Hz on a mid-range phone, the predictive-back gesture, real haptic feel, and the plate motion under a busy main thread.
* *Design-level:* animated properties are transform-like (a repositioned layer) and opacity, plus the selector's scroll offset; no animation controller exists for a static state (the refresh icon's controller is idle unless a refresh runs), and no dependency was added.

## Owner-approved decisions (confirmed 2026-12-01)

* *Owner-approved:* a strong ease-out for touch responses and a 200 ms indicator are preferred over longer or springy motion, from the brief's "short, interruptible transitions" and "natural deceleration".
* *Owner-approved:* dimming the refresh icon is an acceptable reduced-motion substitute for turning it.
* *Owner-approved:* the dark navigation plate may be a notch lighter than first reviewed so that it keeps a 3:1 contrast against its bar (it measured 1.9:1).
