# GridView Driver Detail V1

- [Dark · Fernando Alonso · 390 × 844](driver-detail-390x844-dark-alonso.png)
- [Dark · Full page](driver-detail-full-scroll-dark-alonso.png)
- [Dark · No artwork · 390 × 844](driver-detail-390x844-dark-no-art.png)
- [Light · Fernando Alonso · 390 × 844](driver-detail-390x844-light-alonso.png)
- [Dark · Lewis Hamilton · 390 × 844](driver-detail-390x844-dark-hamilton.png)

## Reproduce

From the repository root on `design/visual-evolution-v1`, use the project's existing Flutter environment.

```sh
flutter test --no-pub tool/primer_review/capture_driver_detail_v1_test.dart
```

The Flutter widget harness opens the app's Driver Detail route with representative 2026 profiles, simulates 24dp Android top and bottom insets, and writes the PNGs alongside this file. The full-page capture uses a taller viewport at the same width and crops to the last content and bottom inset. The championship figures are fixture values.

The existing Alonso transparent cutout and Hamilton trial are loaded from the local review directories through the fake media cache. The harness opts them into the existing review provider for exact season, driver and constructor tuples. Review images stay in their original directories outside the release asset bundle.

```sh
flutter test --no-pub test/screens/driver_detail_primer_test.dart
```
