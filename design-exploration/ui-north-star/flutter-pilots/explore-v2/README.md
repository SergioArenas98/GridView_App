# GridView Explore V2

All four screen images are Flutter captures at 390 × 844 logical pixels in Dark, with simulated Android insets.

- [Drivers with review portraits](drivers-flutter-390x844-dark.png)
- [Teams with unverified car concepts](teams-flutter-390x844-dark.png)
- [Circuits with the verified Spa layout](circuits-flutter-390x844-dark.png)
- [Drivers with artwork unavailable offline](drivers-flutter-390x844-dark-no-art.png)
- [Explore V1 and V2 side by side](explore-v1-v2-side-by-side.png)

V2 borrows the clipped Focal Glow surface and 12° accent from Standings and the tinted chevron from Home. Driver busts extend to the lower card edge. Teams use a wide, uncropped car area below the constructor name. Circuits reserve a trailing slot for the full lap. Cards lead with identity and keep a few useful facts visible. Long names wrap, and narrow or large-text layouts place the art below the copy. The images can load or fail without moving the text or changing the detail target.

The fixture uses a sample 2026 season. The Drivers capture uses a subset in the original relative order to show three portraits in the first viewport. The Teams capture labels the Ferrari and Aston Martin images as unverified car concepts. The test harness alone supplies those two images through a local catalogue override. Their model years and liveries are unverified. The Spa layout matches its circuit and event edition. © OpenStreetMap contributors. [Spa geometry and attribution](../home-refinement-v1/README.md#spa-francorchamps-geometry-and-rights)

## Reproduce

From the worktree root, run:

```powershell
flutter test --no-pub tool/primer_review/capture_explore_v2_test.dart
```

The harness uses the real Explore routes, app shell and Flutter layouts. It reads the archived V1 captures for the comparison and writes only to this directory. The tests also exercise an offline cache miss and the portrait layout in Light at 320dp with 200% Spanish text.
