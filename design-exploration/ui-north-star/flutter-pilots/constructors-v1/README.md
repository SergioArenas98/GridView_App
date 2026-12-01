# Constructors Standings V1 Flutter pilot

The ready Constructors table now uses a reusable 188dp card with 16dp gutters, 12dp spacing, a 14dp radius, Archivo and 12° team-color planes. Each card is one details link. The app keeps its formatted standings data, season, table-level status and scroll behavior. The Constructors header uses GridView’s launcher mark and a steel-blue selector in Dark. The asset manifest adds only the mark for this pilot.

## Captures and comparison

- [Dark with two review cars](constructors-flutter-390x844-dark.png)
- [Dark with every artwork slot unavailable](constructors-flutter-390x844-dark-no-art.png)

Both show the real Flutter router, Standings screen and four-tab shell at 390 × 844 logical pixels, exported at 2× with simulated Android insets. The harness uses the concept’s fictional standings to make the layout comparison reproducible. It reads the existing cutouts directly from the concept directory with a fake local media loader. Normal app runs use the surface-only treatment until verified season-specific artwork is available.

Three full cards fit above navigation. The card proportions, points hierarchy, car placement and header alignment closely follow the concept. Plane colors come from each standing’s supplied team color, so their shades differ from the reference palette. The season label and bottom navigation use the real app’s conventions, including the existing oxide tab selection. [Constructors V1 reference](../../concepts/constructors-v1/constructors-v1-390x844-dark.png)

Light review used the same geometry, pale livery planes and dark lettering. The rank, name, points and details arrow were readable. The 320dp Spanish check at 200% text wrapped a long name and rendered fractional points and an unranked badge.

## Verification

Formatting, scoped Dart analysis and 234 targeted tests passed. Coverage included the Constructors detail round trip and scroll restoration, Drivers row rendering, refresh and offline standings behavior, keyboard activation, and stable card geometry with missing, loading, failed and offline artwork. Android system chrome and TalkBack need device validation. Existing goldens were outside the targeted run.

```powershell
flutter test --no-pub tool/primer_review/capture_constructors_v1_test.dart
```
