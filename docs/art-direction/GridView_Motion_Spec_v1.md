# GridView motion specification v1

The motion below is part of the Visual Evolution V1 implementation merged
in [PR #122](https://github.com/SergioArenas98/GridView_App/pull/122).
Motion communicates selection, feedback and loading. Sporting values stay
stable through state changes. See the [component specification](GridView_UI_Component_Spec_v1.md)
for layout and fallback behavior.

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
| Newly decoded image | opacity fade, 120 ms, only for a fresh download | Existing behaviour, kept: no fade for a cached image or on rebuild or navigation; no layout shift. |
| Loading placeholder, Explore status sweep | existing pulse / sweep | Static under reduced motion. |

## Route and list behavior

* **Route transitions and back.** The app uses ordinary platform transitions. Android predictive back is outside the current configuration.
* Sporting values (positions, points, times, gaps) never animate and never count through intermediate values.
* No staggered list entrances, no parallax, no shimmer, no entrance animation on rebuild.

## Reduced motion

When the platform asks for no animation (`MediaQuery.disableAnimations`):

* the navigation and selector plates, the caption crossfade, the scroll to the selection, the scroll-edge fades, the pressed-fill release and the radio dot change at once (state is still shown);
* the loading pulse, the Explore sweep and the image fade follow their existing reduced-motion behaviour.

## Haptics

One use: `HapticFeedback.selectionClick()` when a Settings choice (language, theme, time display) *changes*. Re-choosing the current option is silent. The platform's touch-feedback setting governs it.

## Interruption and stability

* Every transition above is an implicit animation or a retargeting controller, so a second tap, a back navigation, a theme or language change, or a refresh finishing mid-transition continues from the current value. Nothing waits for an animation: the destination, the selection and the route change at once.
* Layouts are stable: the plate and the selector options have fixed geometry, the caption keeps its height, and the content stays reachable while selection changes.

## Performance and validation

Widget tests exercise immediate reduced-motion selection, retargeting on rapid
input, press and release feedback, and one selection haptic for a changed Settings
choice. The V1 emulator review used a staging profile build on API 36 at 60 Hz
to check selection and Back restoration. Physical-device frame pacing at 60 Hz
and 120 Hz and haptic feel still need device evidence.
