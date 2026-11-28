# Grand Prix detail hero V1

These Flutter captures use the real Grand Prix route, the existing Belgian Grand Prix Sprint fixture, bundled Archivo, and simulated Android insets. The fixture clock is 18 July 2026 at 12:10 UTC. The full-scroll capture shows the complete five-session schedule in event and device time and the existing results-pending state.

- [Dark, 390 × 844, with Spa](grand-prix-detail-390x844-dark-spa.png)
- [Dark, full scroll](grand-prix-detail-full-scroll-dark-spa.png)
- [Dark, 390 × 844, text-only](grand-prix-detail-390x844-dark-no-art.png)
- [Light, 390 × 844, with Spa](grand-prix-detail-390x844-light-spa.png)

The Light capture uses a pale steel-blue plane and keeps the track, event text, and circuit action distinct. The harness also checks the illustrated layout in Spanish at 320dp and 200% text. Without a decoded track map, the hero closes the artwork space and keeps the same facts and circuit link.

## Reproduce

Restore the [local review artwork](../../README.md#local-review-images) if needed. From the worktree root, run the opt-in capture harness with Flutter dependencies already resolved.

```powershell
flutter test --no-pub tool/primer_review/capture_grand_prix_detail_v1_test.dart
```

The harness writes its four images in this folder and supplies the Spa illustration from disk for the matching 2026 season, round 13, and circuit ID. The illustration is for internal review and lacks publication clearance. © OpenStreetMap contributors. [Spa geometry, provenance, and attribution](../home-refinement-v1/README.md#spa-francorchamps-geometry-and-rights)
