# GridView Constructor Detail V1

- [Dark · Ferrari concept · 390 × 844](constructor-detail-390x844-dark-ferrari.png)
- [Dark · Aston Martin concept · 390 × 844](constructor-detail-390x844-dark-aston-martin.png)
- [Dark · Full page · Ferrari concept](constructor-detail-full-scroll-dark-ferrari.png)
- [Dark · No artwork · 390 × 844](constructor-detail-390x844-dark-no-art.png)
- [Light · Ferrari concept · 390 × 844](constructor-detail-390x844-light-ferrari.png)

## Reproduce

From the repository root on `design/visual-evolution-v1`, use the existing Flutter environment.

```sh
flutter test --no-pub tool/primer_review/capture_constructor_detail_v1_test.dart
```

The harness opens the real Constructor Detail route with deterministic 2026 fixture profiles, representative championship figures and simulated 24dp Android top and bottom insets. It writes the PNGs alongside this file. The full-page capture uses a taller viewport at the same width and crops to the last content and bottom inset.

## Artwork

The Ferrari and Aston Martin images are existing Faceted Realism concepts for internal review. Their model years and bodywork are unverified. The fixture season selects the review variant and does not establish the car's model year. The harness supplies each local cutout through the existing review provider keyed by constructor and fixture season.

Production uses the compact hero when season-matched artwork is unavailable. A published constructor logo can appear separately as a stable identity mark. The concept files remain in the original exploration directory outside the release asset bundle.

```sh
flutter test --no-pub test/screens/team_detail_primer_test.dart
```
