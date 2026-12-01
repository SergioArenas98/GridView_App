# GridView integrated Android review

Reviewed on 28 November 2026 in `design/visual-evolution-v1`. At the start of review, HEAD was `c01aa38`, following the main-tab implementation in `3a7c6b7`. The four detail redesigns and their review evidence were local, unstaged work. This phase added the review artifacts below.

## Android evidence

The actual dev debug APK ran on the Pixel 9 Pro XL AVD with Android API 36 and a 390 × 844 logical viewport. The captures are native emulator screenshots at 1170 × 2532. The DEV badge and debug ribbon identify the build. The app used the documented public staging read API, which provided a populated 2026 season. The bundled fixture mode lacks a season bootstrap and the local Worker was unavailable. One emulator stop interrupted the review. A read-only restart with 4 GB of guest memory and software graphics allowed the remaining checks to complete.

```sh
flutter run --no-pub --flavor dev --dart-define=APP_ENV=development --dart-define=DATA_SOURCE=remote --dart-define=API_BASE_URL=https://gridview-api-staging.sejuma18.workers.dev
```

- [Home · Dark · first populated launch](android-home-dark.png)
- [Qatar Grand Prix · Dark](android-grand-prix-dark.png)
- [Lusail Circuit · Dark · no diagram](android-circuit-dark.png)
- [Lewis Hamilton · Dark · no portrait](android-driver-dark.png)
- [Explore Circuits · Light](android-explore-light.png)
- [Calendar · Light · offline refresh](android-calendar-offline-light.png)

## Navigation

| Journey | Emulator result |
| --- | --- |
| A · Home → Grand Prix → Circuit → Back | Qatar round 22 opened Lusail International Circuit. The circuit linked to Qatar for the 2026 season. Android Back returned to the Grand Prix and app-bar Back returned to Home at the original scrolled position. |
| B · Standings → Driver → Constructor → Back | Drivers' Standings opened Lewis Hamilton and his participation link opened Ferrari, both for 2026. Android Back returned to Hamilton. The Ferrari roster link to Hamilton also returned to the existing Driver route, and the next Back restored Drivers' Standings at the same row position. |
| C · Explore → Driver, Team and Circuit | Opened Arvid Lindblad, Aston Martin and Suzuka from their respective categories. Each Back returned to its category. Switching among the three categories restored their independent scroll positions. Loading Suzuka's facts expanded its card while keeping its top edge at the same screen position. |
| D · Calendar → Grand Prix → Back | Calendar initially brought Qatar into view as the next event. After scrolling, Qatar opened round 22 of 2026 and Back restored the same offset. The calendar row and detail retained the source's unknown status. The Next label described calendar relevance. |

## Cache, media and verification

- The first offline launch without a populated cache showed **Season not available** and recovered through **Try again** after reconnecting. After warming the cache, an offline cold launch displayed the 2026 Home. Calendar refresh reported **Couldn't refresh — showing saved data**. The next-event shortcut and the cached Qatar and Lusail detail links remained usable.
- The APK's Flutter assets contained branding, Archivo and the existing development JSON fixtures. The asset declarations in `pubspec.yaml` and the built archive contained no exploration images. The default review providers are empty. Review loaders match portraits by driver, constructor and season, cars by constructor and fixture season, and the Spa diagram by circuit, season and round. Test fixtures rejected mismatches and preserved content after media failure. The Ferrari and Aston Martin concepts have unverified model years and were absent from the Android runs.
- Scoped Dart analysis passed across the four detail presentation areas and their focused tests. The selected Flutter checks finished with **37 passed and 3 failed**. Passing cases included Home offset and duplicate taps, exact historical standings season and restoration, Explore offsets, Calendar anchoring and retry, persistent offline data, and artwork matching. These were widget and repository tests run separately from Android. Prior artwork captures remain in their original review folders.

## Findings

| Severity | Finding |
| --- | --- |
| Medium · data presentation | On a fresh staging bootstrap, Home called the Qatar race the next session. Grand Prix Detail showed Practice 3 at an earlier time, and Home updated to Practice 3 after the detail loaded. The initial Home capture records the discrepancy. |
| Medium · verification | Three cases in `test/navigation/entity_graph_navigation_test.dart` tap the first occurrence of the team name. In Driver Detail that occurrence is now the static identity text. The Android run exercised the actual participation link and successfully verified the back stack. |
| Low · visual | Driver Detail's constructor action still uses the large high-contrast circular arrow, while Grand Prix, Circuit and Constructor Detail use tinted chevrons for their entity links. Grand Prix Detail also uses a graphite page behind its panels while Driver and Circuit use navy. |
| Low · system inset | On the Driver capture the gesture indicator crosses the bottom of the partially visible Profile row. The body can scroll past the indicator. |

Archivo, the GridView mark, steel-blue tab and category selection, Focal Glow and angled accents read consistently across the sampled screens. The unknown-state outline stayed consistent across Home, Calendar and Grand Prix Detail. The staging fixture did not exercise every live and completed status accent.

No blocking app navigation defect was reproduced. Before the next local checkpoint, update the three navigation tests to target the actual link and rerun them. Triage Home's next-session label during partial schedule loading. Keep the chevron, surface and inset findings together for a separately approved visual pass.
