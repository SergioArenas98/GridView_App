# GridView - UI North Star Starter (v0.1)

This starter records the **new target UI reference** and proposes a fast proof workflow. It is deliberately separate from the previously delivered `GridView_Art_Direction_Pack_v1.zip` (illustrations).

- `docs/art-direction/GridView_UI_North_Star_v0.1.md` - first draft of a mobile UI reference guide.
- `docs/art-direction/GridView_Visual_Proof_Plan_v0.1.md` - two-track minimal validation plan for art assets and UI prototypes.
- `design-exploration/ui-north-star/references/reference_full_three_mobile_screens.jpg` - original user-provided target reference saved as an internal design image, not a template to distribute/copy.
- `design-exploration/ui-north-star/references/reference_home.jpg`
- `design-exploration/ui-north-star/references/reference_driver_standings.jpg`
- `design-exploration/ui-north-star/references/reference_constructor_standings.jpg`

**Status:** DRAFT - for human/agent review only. No Flutter changes, no claim that the design is approved for implementation or any external release.

**Use:** download/unzip the folder, give it along with the earlier Art Direction Pack to Codex. Codex should first inspect and reconcile against the *current* Flutter repository, not blindly overwrite files. Do not put third-party inspiration screenshots into publishable Android assets.

## Local review images

`GridView_Visual_Evolution_Review_Assets.zip` is a verified local backup in the checkpoint owner's Downloads folder. It contains 73 images, including the six original illustration references and four original UI references. Its SHA-256 is `d7f166fd77859fb99d3b55faf0750e1854d5a56c264fe68230a39fde9a90c950`. On a clean checkout, extract it at the worktree root so its `design-exploration/` paths are restored. Keep any copies you already have in place.

| Restore path | Used by |
| --- | --- |
| `design-exploration/art-direction/references/` | The car, circuit, and driver style guides, the visual asset art direction and proof plan, and the browser and Flutter portrait captures. The [reference manifest](../art-direction/references/REFERENCE_MANIFEST.md) records the exact images and their provenance and rights caveats. |
| `design-exploration/ui-north-star/references/` | The UI North Star and visual proof plan. |
| `design-exploration/ui-north-star/concepts/` | The web previews and capture scripts use the `assets/` files in each concept directory. Home V2 also reads the Home V1 capture. The component specification links to the Home V2 capture. |
| `design-exploration/ui-north-star/flutter-pilots/` | The pilot galleries and the opt-in Flutter harnesses in `tool/primer_review/`. Home, Calendar and Explore use the Spa PNG at `home-refinement-v1/artwork/spa-2026-faceted-layout.png`. Explore V2 reads the Drivers, Teams and Circuits captures under `explore-v1/` for its comparison. [Spa provenance, source checksum and attribution](flutter-pilots/home-refinement-v1/README.md#spa-francorchamps-geometry-and-rights) |

The Flutter capture commands in the pilot READMEs are optional local review tools. Run them explicitly after restoring the images and resolving Flutter dependencies. The web capture scripts require Node.js and Chrome, with `CHROME` available to point to a different Chrome binary. Image links in review documents require the restored files. The app and the standard Flutter test suite run independently of this archive.

Concept cars, driver portraits, the Spa review illustration, third-party references and captures containing them lack publication clearance. Keep them in local design review and outside the Flutter release asset bundle.

## Detail capture inputs

The local archive above contains the artwork required by the detail capture harnesses. Restore these paths from the worktree root before running the opt-in captures.

| Capture harness | Local artwork input |
| --- | --- |
| Grand Prix Detail V1 and V2, Circuit Detail V1 | `design-exploration/ui-north-star/flutter-pilots/home-refinement-v1/artwork/spa-2026-faceted-layout.png` |
| Driver Detail V1 | `design-exploration/ui-north-star/concepts/drivers-v1/assets/alonso-concept-cutout.png` and `design-exploration/art-direction/references/driver_hamilton_trial.png` |
| Constructor Detail V1 | `design-exploration/ui-north-star/concepts/constructors-v1/assets/ferrari-concept.png` and `design-exploration/ui-north-star/concepts/constructors-v1/assets/aston-martin-concept.png` |

The Grand Prix harnesses also use the Material Icons font cached by the installed Flutter SDK. Grand Prix Detail V2 reads the tracked race and weekend API fixtures and mock registries.

The second checkpoint records the harnesses and review notes. The detail and integration PNGs generated after the first checkpoint remain in the review worktree. Image links to those captures need the local files. The seven updated screen golden PNGs also remain local, so a clean checkout carries the earlier golden baselines.
