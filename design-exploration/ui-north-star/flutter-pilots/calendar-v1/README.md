# GridView Calendar V1

- [Dark viewport, 390 × 844](calendar-flutter-390x844-dark.png)
- [Dark full season](calendar-flutter-full-scroll-dark.png)
- [Dark viewport with artwork unavailable, 390 × 844](calendar-flutter-390x844-dark-no-art.png)

Run the capture harness from the repository root.

```powershell
flutter test --no-pub tool/primer_review/capture_calendar_v1_test.dart
```

The Flutter test renderer uses the app router, Calendar screen and shared shell, with Archivo, Material icons and simulated 24dp Android top and bottom insets. The sample 23-round season extends the existing mid-season fixture. Its clock is pinned to 18 July 2026 at 12:10 UTC, and the Calendar selects round 13 through its normal relevant-event rule. The viewport captures include the full preceding round after a short scroll back. The dates and statuses are sample data. The full-season capture extends the viewport at the same 390dp width.

The featured card borrows the navy surfaces, steel-blue edge and 12° cut from Home and Standings. Compact cards keep round, date, event name, venue and the published status in a consistent order. The unavailable-art capture uses a failed fixture load, with the same card dimensions and detail action. Light is checked in the same harness.

The harness supplies the existing verified Spa layout only for the matching 2026 Belgian Grand Prix. The image stays in the review assets. © OpenStreetMap contributors. [Geometry source, verification and publication conditions](../home-refinement-v1/README.md#spa-francorchamps-geometry-and-rights)
