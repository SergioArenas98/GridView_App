# GridView Explore V1

- [Drivers, Dark](drivers-flutter-390x844-dark.png)
- [Teams, Dark](teams-flutter-390x844-dark.png)
- [Circuits, Dark](circuits-flutter-390x844-dark.png)
- [Drivers with artwork unavailable, Dark](drivers-flutter-390x844-dark-no-art.png)

## Reproduce

Run from the worktree root.

```powershell
flutter test --no-pub tool/primer_review/capture_explore_v1_test.dart
```

The Flutter test renderer uses the real router, Explore screen and four-tab shell with Archivo, Material icons and simulated 24dp Android insets. It writes 390 × 844 PNGs from a fixed sample 2026 snapshot and clock. The fixture is labeled in the app. The test also checks Light and Spanish at 200% text on a 320dp viewport.

Driver portraits reuse the existing review catalogue and require the matching driver, constructor and season. Teams use a compact livery treatment. The review car slot requires an exact constructor and season match. The existing concept car cutouts have unverified model years, so the Teams capture uses the no-art layout. The only diagram is the verified Spa-Francorchamps map, matched by season, round and circuit. © OpenStreetMap contributors. [Geometry source, verification and publication conditions](../home-refinement-v1/README.md#spa-francorchamps-geometry-and-rights)

The unavailable-art capture simulates an offline cache miss. The row and text bounds stay fixed, and the details link remains tappable. At narrow widths or large text sizes, the optional art space gives way to text. Review artwork is read from local files by the harness.
