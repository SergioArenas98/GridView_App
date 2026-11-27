# GridView Home refinement

- [Dark viewport with artwork, 390 × 844](home-flutter-390x844-dark.png)
- [Dark full scroll with circuit and driver artwork](home-flutter-full-scroll-dark.png)
- [Dark full scroll without artwork](home-flutter-full-scroll-dark-no-art.png)
- [Flutter crop of the Spa circuit card](grand-prix-flutter-spa-dark.png)

Run `flutter test --no-pub tool/primer_review/capture_home_refinement_v1_test.dart` from the repository root. The Flutter test engine paints the real Home screen and shell with the existing sample dashboard and 24dp system insets. The sample fixture supplies the displayed round and dates. The full-scroll captures extend the 390dp viewport to show the championship leader.

The circuit card uses localized compact dates and a 162dp illustration slot. The driver card uses the existing Standings review portrait matched by driver ID, constructor ID, and season. Missing and offline media leave the data and actions available. The portrait slot retains a subdued livery shape.

## Spa-Francorchamps geometry and rights

- **Source.** © OpenStreetMap contributors. The input was the 30 main-course raceway ways from Spa-Francorchamps relation 284560, version 23, retrieved on 26 November 2026. The exact API response SHA-256 is `3f589d1d17fa8cd98855d19b2e2dd5995b933ceb6460a16a7a8caaeff96d7bc6`. The pit lane was excluded. [Relation](https://www.openstreetmap.org/relation/284560) · [OSM API response](https://api.openstreetmap.org/api/0.6/relation/284560/full.json)
- **Verification.** The 329 distinct centerline vertices connect into one clockwise lap without crossings. The projected length is about 6.994 km, within 10 m of the official 7.004 km. The outline was compared with the 2026 F1 Grand Prix layout in the FIA document, including La Source, Eau Rouge and Raidillon, the Kemmel Straight, and the final chicane. The drawing rotates and slightly foreshortens the same centerline. The start marker follows the OSM start node and the sparse curb accents are illustrative. [FIA Belgian Grand Prix circuit map, version 4, 16 July 2026](https://www.fia.com/system/files/decision-document/2026_belgian_grand_prix_-_competition_notes_-_circuit_map_pit_lane_drawing_emergency_exits_map_and_red_zone.pdf)
- **Use.** OpenStreetMap data is available under ODbL 1.0. This review package attributes the map data here. Public use requires a review of attribution placement and applicable ODbL share-alike conditions for derived data. The FIA map was a verification reference. The [transparent map PNG](artwork/spa-2026-faceted-layout.png) and the existing driver portrait are supplied through local review overrides, outside release assets. [OpenStreetMap licensing](https://www.openstreetmap.org/copyright) · [Attribution guidelines](https://osmfoundation.org/wiki/Licence/Attribution_Guidelines#Static_images)
