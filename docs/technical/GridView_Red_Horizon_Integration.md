# Red Horizon production integration

The approved Red Horizon Lab is the presentation reference. Production remains
the authority for scheduling, publication, offline data and navigation. The
integration branch is `feat/red-horizon-foundation-home`, based on
`866032632757bb09171e3cdcfdda5850360588b2`.

## Roadmap

Integrate the foundation and Home, then review Home with the owner before
starting Season Atlas. Continue with Standings, the three-destination Adaptive
Capsule, Race Weekend, Driver Profile, Constructor Profile, Circuit Detail,
Settings and integrated application verification. Complete localization,
dedicated accessibility validation and performance optimization follow the
integration. Final real-data validation and release preparation follow those
passes.

## Home data mapping

Read-only staging GETs confirmed a 2026 season, 23 calendar entries, both
standings tables and a final 22-row Las Vegas race classification for round 21.
The responses are published snapshots. The calendar did not populate weekend
dates or zones. Six rounds reported the sprint format, zero driver entries
reported a race number, and six constructors supplied a primary colour.
The standings endpoints returned row arrays with no source-round field.
Device behavior continues to use the current clock and production season rules.

| Home element | Source and availability | Presentation |
| --- | --- | --- |
| Season, focus and circuit | Current-season bootstrap, Home summary and normalized calendar/circuit rows. Staging confirmed round, venue and circuit identity. Locality and country depend on circuit materialization. | Use production focus and chronology. Omit absent venue details and dates. |
| Programme and countdown | Home exposes a featured session; a locally cached event detail can provide the programme. Staging returned five Las Vegas detail sessions with starts and null ends. | Render supplied sessions and time preferences. Count down only to a confirmed upcoming start. Leave unavailable programme and end times explicit or omitted. |
| Race Strip | Calendar contains the actual season rounds, result flag and GP format. Calendar dates and zones were null in the inspected staging examples. | Use round order and published chronology when available. Keep unknown lifecycle distinct from completed and mark confirmed sprint formats. |
| Race Ticker | Drift result projection enriches cached race rows with names and team colours. Staging confirmed Las Vegas positions, points and winner elapsed time, with gaps missing in the sampled trailing rows. Race numbers are not part of this projection. | Show a classification preview with its status and only available timing. Suppress unsupported gap graphics and numbers. Use the existing event route for the full result. |
| Sprint and qualifying | The deployed result contract is race-only. The programme supports sprint and qualifying session types. A staging GET with a sprint result selector was rejected. | Keep session navigation through the existing Grand Prix detail, show confirmed sprint format on the strip, and omit separate sprint and qualifying classifications. |
| Championship Grid | Normalized drivers and constructors tables carry position, points and season team colours. Staging confirmed 25 driver and 11 constructor rows. | Preserve source order and independent availability. Derive points differences only from confirmed ranks and comparable rows. |
| Application states | Home Riverpod state and per-resource sync metadata. | Show initial loading, partial/stale state, refresh and recoverable failure with existing retry. Preserve cached content and separate publication status from technical errors. |
| Destinations | Existing router and stable season/round/entity keys. | Preserve the production shell, event and settings routes and standings branch. |

## Emulator review

The existing staging debug flavour runs the genuine staging API at
`https://gridview-api-staging.sejuma18.workers.dev`. Review used
`GridView_R3_API36_Play`, Android API 36, 1080 × 2400 pixels, 420 dpi and font
scale 1.0. The debug package is `com.sejuma.gridview.staging`. On this run its
version is `2.1.0-staging` with code `11`.

The staged calendar had no end dates or zones, and the published results
stopped at Las Vegas. Qatar and Abu Dhabi details had dated session starts and
no classifications or session ends. Home initially showed the relevant event
with missing session information. After resolving Abu Dhabi through the
existing detail route, the production chronology showed Las Vegas and no
upcoming events. The geometric cover avoids depicting another venue as Miami.

On a cold cache, the latest event links to its classification when the
calendar reports a result. Opening the existing detail route caches the
document. Home can then show the final Las Vegas classification, including
Max Verstappen's elapsed time and the published points. Unavailable race
numbers and timing gaps leave the corresponding controls and graphics
omitted. The championship summaries preserve the delivered table order and
use points differences only when comparable ranks exist. An absent standings
source round stays absent.

The production bottom navigation and staging banner remain visible during
review. A cold offline launch reopened the cached dashboard and final
classification with a recoverable refresh notice. Network access was restored
after the check. Complete localization, dedicated accessibility validation and
performance profiling remain scheduled after integration.

## Verification

- Production baseline before edits: 326 focused tests and clean static
  analysis.
- Integrated Home: 382 focused tests and clean static analysis. The
  screen-golden and bundled-font pass covered 59 checks, with the Home and
  primary-shell goldens updated for the intentional visual change.
- Android: staging debug build, safe update of the locally installed staging
  package, real-data Home and Grand Prix navigation, Details-to-Home return,
  Settings and saved appearance, championship difference modes, and cached
  cold launch offline. Home was compared with the approved Lab and left open
  on the reference emulator in dark appearance after reviewing both themes.

An installable review APK is available from the standard Flutter output at
`build/app/outputs/flutter-apk/app-staging-debug.apk`. Existing Android
toolchain compatibility warnings were present during the successful build.

## Assets and Android identity

Home uses the Lab's original generated Miami artwork only for a matching
circuit. The geometric film covers other venues. The Exo 2 variable faces ship
with their SIL Open Font License and a registered licence entry. The Lab
atmosphere shader and radial fallback ship with the foundation. The Lab media
catalog, map, replay fixtures and other prototype assets stay outside the app.

The existing production application ID and namespace are
`com.sejuma.gridview`. The branch declares `2.1.0+11` in `pubspec.yaml`.
The historical ignored local Gradle file showed `2.1.0` and code `12` before
the debug build. Neither value establishes the highest registered Play version.
The existing release build still reads `android/key.properties` when present.
The review build uses the existing staging debug flavour and Android debug
signing.
