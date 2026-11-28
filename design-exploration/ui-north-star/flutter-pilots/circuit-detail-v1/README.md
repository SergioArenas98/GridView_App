# GridView Circuit Detail V1

- [Dark Spa viewport, 390 × 844](circuit-detail-390x844-dark-spa.png)
- [Dark full page with facts, lap record and related Grand Prix](circuit-detail-full-scroll-dark-spa.png)
- [Dark viewport after an artwork load failure, 390 × 844](circuit-detail-390x844-dark-no-art.png)
- [Light Spa viewport, 390 × 844](circuit-detail-390x844-light-spa.png)

The Flutter test renderer opens the actual Circuit Detail route above Home so Back is present. It uses bundled Archivo, simulated 24dp Android top and bottom insets, the existing circuit profile and Belgian Grand Prix fixtures, and a clock pinned to 18 July 2026 at 12:10 UTC. The full-page image extends the viewport at the same width to show the scrollable content in one image. The fixture values and event status are representative review data.

## Reproduce

With Flutter dependencies already resolved, restore the [local review artwork](../../README.md#local-review-images) if needed and run from the worktree root.

```powershell
flutter test --no-pub tool/primer_review/capture_circuit_detail_v1_test.dart
```

## Artwork

The capture uses the original verified Spa-Francorchamps PNG from the Home review. The existing Calendar review override matches the circuit ID, season 2026 and round 13. Flutter contains the complete lap at its source proportions. The map panel appears after decoding, so missing or failed artwork leaves the circuit name, facts and event accessible in a shorter page.

© OpenStreetMap contributors. The source geometry and verification are documented in the Home pilot. The PNG is for internal review and stays outside release assets. Public distribution requires review of attribution placement and any applicable ODbL share-alike obligations. [Spa geometry, verification and publication limitations](../home-refinement-v1/README.md#spa-francorchamps-geometry-and-rights)
