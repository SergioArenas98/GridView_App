# Grand Prix detail V2

These 390dp Flutter captures use the real detail route, bundled Archivo, and simulated Android insets. The illustrated page uses the existing Spa fixture and shows event-local time and the device’s UTC clock. At the pinned fixture time, Practice 1 is next and retains its Scheduled status.

- [Dark full-scroll page with Spa and pending results](grand-prix-detail-full-scroll-dark-pending.png)
- [Dark Sessions timetable](grand-prix-detail-sessions-dark.png)
- [Dark Race results from the existing mock API fixture](grand-prix-detail-results-dark-mock.png)
- [Light Sessions and pending Results](grand-prix-detail-sections-light.png)

Light uses pale day bands and a single darker steel-blue accent on the next session. The timed rows, existing labels, and pending Results surface remain readable in the 320dp Spanish review at 200% text. The completed capture uses `results/race-timing.json` and `grand-prix/standard-weekend.json` from the existing API contract fixtures, with names from the mock registries. Those values are mock data. The local review has no verified published classification fixture. Focused widget tests cover both Sprint and Race together.

## Reproduce

Restore the [local review artwork](../../README.md#local-review-images) if needed. From the worktree root, with Flutter dependencies already resolved, run:

```powershell
flutter test --no-pub tool/primer_review/capture_grand_prix_detail_v2_test.dart
```

The command writes the four captures here. Spa artwork is loaded only for the matching review fixture. © OpenStreetMap contributors. [Spa provenance and attribution](../home-refinement-v1/README.md#spa-francorchamps-geometry-and-rights)
