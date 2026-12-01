# GridView Home refinement v2

- [Dark first viewport, 390 × 844](home-flutter-390x844-dark.png)
- [Dark full scroll with artwork](home-flutter-full-scroll-dark.png)
- [Dark full scroll without artwork](home-flutter-full-scroll-dark-no-art.png)
- [Championship Leaders close-up](championship-leaders-flutter-dark.png)

Run `flutter test --no-pub tool/primer_review/capture_home_refinement_v2_test.dart` from the repository root. The Flutter test engine renders the Home screen and shell with the same sample dashboard as Phase 8.1 and 24dp test insets. The full-scroll renders extend the 390dp-wide viewport to fit the content.

## Comparison

- The Belgian Grand Prix and all three preview sessions fit above the navigation bar. The championship section follows them and contains just one card per championship. Latest Result, Upcoming Events, and Explore keep their sequence and presentation. [Phase 8.1 Home](../home-refinement-v1/home-flutter-390x844-dark.png)
- Both cards use the Standings livery surface, palette, and diagonal cue. Home puts the portrait and car beside the leader data, with separate profile and season standings actions. Matched artwork makes the glow stronger. Missing artwork retains the same layout with a subdued surface. [Drivers Standings](../standings-polish/focalGlow/drivers-390x844-dark.png) · [Constructors Standings](../standings-polish/focalGlow/constructors-390x844-dark.png)

## Review limits

The car, portrait, and circuit illustration use the existing local review overrides. The Spa asset and its provenance are preserved in Phase 8.1. Dark and Light were checked in Flutter widget tests. [Spa geometry and publication conditions](../home-refinement-v1/README.md#spa-francorchamps-geometry-and-rights)
