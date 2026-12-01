# GridView Home Flutter pilot

- [Dark, 390 × 844, with car artwork](home-flutter-390x844-dark.png)
- [Dark, full scroll](home-flutter-full-scroll-dark.png)
- [Dark, 390 × 844, without artwork](home-flutter-390x844-dark-no-art.png)

## Reproduce

Run from the repository root with the project's Flutter SDK and existing dependencies.

```sh
flutter test --no-pub tool/primer_review/capture_home_v1_test.dart
```

The Flutter test engine paints the real Home screen, router, and four-tab shell with bundled Archivo and 24dp top and bottom insets. The full-scroll image uses the same 390dp width and a viewport fitted to the full content. The fixture clock is 18 July 2026 at 12:10 UTC, with English copy and the device clock pinned to UTC. The Belgian weekend and latest result come from the Home test fixtures. The Ferrari leader and its points match the Constructors art review fixture. All values are sample data.

## Comparison

- Home follows V2's featured constructor, Grand Prix, and compact session sequence. Practice 1 and Sprint Qualifying fit above navigation in the sample viewport. The spotlight shows the confirmed championship lead with a standings action. The Grand Prix card uses round, venue, dates, format, status, and timing on a steel-blue surface with a 12-degree edge. [Home V2](../../concepts/home-v2/home-v2-390x844-dark.png)
- The constructor uses Standings' team palette, Focal Glow, and tinted chevron. Home places the car between the title and the rank, points, and standings footer. The subordinate sections use calmer surfaces and borders. [Standings Focal Glow](../standings-polish/focalGlow/constructors-390x844-dark.png)

## Limitations

- The car comes from the existing local review cache override, keyed by constructor and season. If the artwork is absent or fails, the card keeps its dimensions, controls, and data over a quieter glow. The production artwork map is empty pending clearance.
- The Grand Prix diagram slot accepts an event-matched review asset with verified geometry. No such asset was available for these captures.
- The Android dev build launched on an API 36 emulator. Its bundled fixtures did not resolve a current season, so the on-device check covered the season-unavailable screen and shell insets. The populated dashboard, Light theme, navigation, and 200% text were checked in Flutter tests.
- The existing Primer Home goldens are retained as historical baselines.
