# Phase 17.1 · Integration stabilization

Completed on `design/visual-evolution-v1`. The original Android review and captures remain the Phase 17 record.

## Navigation

| Previously failing test | Cause and resolution |
| --- | --- |
| Driver Detail → Team Detail | The first team-name match was the static hero text. The test now taps the accessible participation link and checks that Red Bull receives the driver's resolved 2024 season. |
| Driver → Team → the same Driver | The same text match left the test on Driver Detail before the loop could run. The test now enters Team Detail through the participation link, checks its 2026 origin, and verifies that the return link pops to Driver Detail. One further Back returns to Explore. |
| Team → Driver → the same Team | The reverse leg tapped the static team heading, so Driver Detail stayed open. The test now taps the participation link, checks the incoming season on Driver Detail, and verifies that the link returns to the existing Team route. One further Back returns to Explore. |

The tests assert that the participation action exposes a tappable link to accessibility. The row now uses the shared tinted chevron in Dark and Light. Its hit target, focus behavior and navigation callbacks were retained.

## Home session timing

Home bootstrap and Home refresh can save a single featured session. The Grand Prix detail fetch replaces the local session list with the delivered weekend schedule. The selector ranked the available summary row correctly. The presentation treated that ranking as definitive before it had the schedule.

Home now keeps the known session time and Grand Prix link visible with **Next session unconfirmed** when the single available session lacks matching cached detail. Once Home sees the fuller schedule, it uses the same selector and time-zone formatting to label the next session. A cached detail with exactly one matching session can also confirm that session. A fallback to the latest session carries no next-session label. The check reads the existing local detail cache and issues no refresh.

The regression test sends the summary first, then the detail cache update, then the full Home schedule. It verifies that neither summary emission labels the race as next, and that the earlier Sprint becomes next once the Home schedule arrives.

## Gesture area

The Phase 17 screenshot captured Profile partway through the scroll. At 390 × 844 with a simulated 48dp bottom inset, the focused test scrolls the place of birth and About text fully above the inset and confirms both remain reachable. The existing padding is sufficient and the layout was retained. Verification for this pass used the Flutter widget harness.

## Changed files

- Home session presentation in `home_session_block.dart` and `home_formatting.dart`.
- Driver participation affordance in `driver_stint_row.dart`.
- Home label in `app_en.arb` and `app_es.arb`, plus the three generated `app_localizations*.dart` files.
- Focused checks in `entity_graph_navigation_test.dart`, `home_widget_test.dart`, and `driver_detail_primer_test.dart`.

## Verification

Scoped analysis and formatting passed. The selected screen and navigation run passed all 22 checks, including the three repaired tests. All 20 session selector and schedule-window tests passed. Both existing Driver Detail goldens passed without regeneration. No new screenshots were needed.

No remaining blocker was reproduced in this pass.
