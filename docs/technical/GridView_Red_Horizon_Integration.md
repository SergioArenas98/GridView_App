# Red Horizon production integration

The approved Red Horizon Lab is the presentation reference. It lives outside
this repository at `../../GridView_Design_Lab/proposals/gridview-red-horizon/`,
relative to `Gridview_project`. Production remains
the authority for scheduling, publication, offline data and navigation. The
integration branch is `feat/red-horizon-foundation-home`, based on
`866032632757bb09171e3cdcfdda5850360588b2`.

## Simplification in 2.1.3 (2026-12-23)

This section supersedes the matching parts below.

- The appearance control is only in Settings; no other header has one.
- The Home cover has no weekend timeline, status or session name. It keeps its
  height (`home_cover_height_test.dart`), a countdown while the next session is
  ahead, and the session time. A cancelled or postponed event says so in place
  of the time.
- The classification header shows only its figures and FINAL or PROVISIONAL.
- Circuit Detail is gone. `CircuitSection` closes Race Weekend and owns the
  on-demand refresh of `circuit:<id>:<season>`; a failure there never affects
  the programme or the results. `/circuits/:circuitId` redirects to Calendar.
- The Standings leader has no gap rail.
- The licence page and the Terms of use link are gone from Acknowledgements.
  The notices are recorded in [`data-notices.md`](../legal/data-notices.md).

## Home visual fidelity correction (2026-12-15)

The corrected Home adapts the Lab's Dynamic Cover, Weekend Timeline, Race Strip,
Race Ticker and Championship Grid directly. It keeps the Lab's scroll layouts,
angular surfaces, typographic hierarchy and entrance animations. Android
staging and debug identification sits beside the wordmark. The production shell
still has four destinations and Home still provides the Explore shortcuts.
The end of the Race Strip opens Calendar. Full Result opens the results area of
the existing Grand Prix detail.

On December 15, staging listed 23 rounds and had published classifications
through round 21, Las Vegas. The final two rounds had unknown sporting status.
Their detail documents supplied race starts on November 29 and December 6.
The calendar omitted weekend dates and zones. The integration refinement
below supersedes the earlier process of obtaining full programmes by opening
Race Weekend.

The Las Vegas result has a published winner time, driver identities and some
team colours. The visible classification lacks verified racing numbers and most
trailing timing gaps. Home suppresses those marks while keeping points aligned.
Earlier winners are omitted unless the result data is available to Home. The
championship source round is absent, so the grid caption shows the season.
A venue without approved art uses the existing atmospheric treatment.

The owner approved Home before starting the Season Atlas integration. The review uses the existing
staging debug package and the same reference emulator as the Lab. The original
integration evidence below describes the earlier revision.

## Final Home integration refinement (2026-12-15)

After successful bootstrap or a normal current-season sync, the app
coordinator can hydrate one relevant Grand Prix programme and one latest race
classification. Both use the existing repositories, Drift cache, resource
keys, ETags, cancellation and request coalescing. Home's widget and cache
streams issue no requests. The app reads available information immediately
and keeps it during refreshes and failures.

The first programme read is eligible without visiting Race Weekend. Later
checks use the server's freshness or manifest release, with retries tied to
a calendar or manifest check or manual refresh. A fresh programme is reused
on manual refresh. Cached classifications retain their release-based rule.
When a newer published race cannot be loaded, the ticker labels the earlier
cached classification and links to its own round. The schedule and
classification use their own freshness records.

Home distinguishes a future schedule, an undated calendar candidate, an
elapsed schedule and a confirmed completed event. A confirmed finish with no
classification shows that results are pending. The Race Strip counts only
settled rounds, and an empty upcoming list can coexist with an unconfirmed
season finish. Season completion requires the published season status or a
complete calendar whose rounds are settled or cancelled. The cover can keep
the most recent elapsed programme visible while the ticker shows the last
published result.

Each run checks at most one programme. If it reveals another relevant event
whose programme is absent, that programme is eligible on a subsequent sync.
Dates, times, timing gaps, racing numbers and standings source rounds remain
absent when the sources omit them. The ticker compresses its timing area when
values are missing and keeps the points aligned across its cells. The cover
uses the existing atmospheric fallback when eligible artwork is unavailable.

On `GridView_R3_API36_Play`, a cold staging start loaded the five Abu Dhabi
session starts and the final Las Vegas classification directly on Home.
The Race Strip showed 21 of 23 rounds complete and no upcoming events. Qatar
and Abu Dhabi showed elapsed schedules with sporting completion unconfirmed.
The online dashboard reported stale data because the published records had
passed their freshness window. An offline process restart kept the programme
and result visible with a refresh-failure notice. Network access and the
original emulator cache were restored after the review.

The staging debug APK was rebuilt with the existing staging application ID.
Static analysis and 477 focused regressions passed, covering synchronization,
offline cache, calendar chronology, Home states and existing navigation.
The post-race golden was inspected and regenerated on Linux with Flutter
3.44.0. Two renders produced the same image. All 40 screen golden checks
passed in the Linux review copy, and all 11 Home and shell golden checks
passed against the working-tree baselines on Windows. The debug build
retained the existing Android toolchain warnings.

## Season Atlas integration

Season Atlas replaces the Calendar branch screen at `/calendar`. The branch
retains its four-destination shell and the existing Grand Prix detail routes.
Home's round blades select the exact season and round in the Atlas branch.
Returning from Grand Prix detail restores the shared selection, calendar or
globe view and camera. The panel remains fixed while the globe and Precision
calendar trade places.

The production screen ports the Lab's Orbital shader and both textures,
Natural Earth vectors, verified circuit outlines, Precision calendar painter
and loupe, Race Command panel, rolling numeral, round rail, and flight and
gesture logic. The compact header carries the staging identity and opens the
existing manual refresh from its summary. The selected leg is the only globe
connection. Daylight and night illumination follow the active appearance.

| Atlas element | Production source and treatment |
| --- | --- |
| Season and rounds | The current-season Calendar stream supplies actual round numbers and event order. Stepping and the rail use list positions so a missing round number does not break navigation. |
| Geography | Use valid coordinates from the matching stored circuit when available. Otherwise, use the bundled centroid and outline for a verified circuit ID or explicit alias, or a verified venue point when an edition outline is unavailable. An unmapped round stays selectable and the globe holds its camera. Country and season distance totals appear when coverage supports them. |
| Weekend dates | Draw a bar for distinct published weekend bounds, including real overflow into the next month. A confirmed race start supplies one diamond when the range is unavailable. Use the declared event zone for the race day, with UTC when that zone is unavailable. A lone published date also stays a single point. Rounds without a confirmed race or calendar date retain selectable cells in the undated area. |
| Race Command | Take venue name and locality from the persisted circuit. Show a race start only when one is cached, with the existing time preference and clock label. Sprint format is taken from the event. An omitted fact does not reserve a readout row. |
| Results and lifecycle | Use published calendar result flags, explicit sporting status, and a matching cached classification. The selected round watches only the existing local result stream. Home's cached latest race can supply the same winner to the other view. Elapsed schedules remain distinct from completion. Provisional classifications retain their status. |
| Sync and states | Reuse Calendar's cached data, freshness, scoped failure and manual coordinator entry point. Empty and first-load failures use the Red Horizon state treatments. The globe, calendar and detail links remain available over cached content during refreshes and recoverable failures. |

The staging read on 2026-12-16 returned a 2026 season with 23 rounds and six
sprint weekends. Calendar summaries omitted weekend dates and zones. The
circuit collection omitted coordinates. Cached detail sessions supplied the
dated portion of Precision on the review device. Las Vegas (round 21) was the
latest published classification, with Max Verstappen as its cached winner.
Qatar and Abu Dhabi retained elapsed schedules without classified results.
The original review lacked globe points for Madring and Sepang. Both points
were added in the data fidelity follow-up below.

Routes and repositories still use the existing server resource keys and
eligibility rules. Selecting a round reads local programme and classification
data. Visiting Race Weekend uses its ordinary on-demand synchronization.
Geographic totals, names, time captions and winner readouts depend on the
supplied evidence. Bundled circuit outlines identify venues and may represent
an earlier configuration. The natural-earth and imagery credits and the
circuit licence ship with the assets and appear in the app licence listing.

### Season Atlas verification

The staging debug APK was built and installed on `GridView_R3_API36_Play`.
The approved Lab and staging were compared on the same 1080 × 2400 viewport
at 420 dpi and font scale 1.0, using Miami for the paired globe comparison.
Both appearances showed the approved daylight and nighttime textures,
Angular panel geometry, and the same Precision calendar and loupe
treatment. The retained four-destination shell, staging identity and
freshness notice accounted for the visible production chrome. The calendar
showed four dated rounds on the review cache, with the other 19 below the
month ruler. Unknown locality, session time and winner fields collapsed in
Race Command.

On the emulator, Home opened Las Vegas in Atlas with its cached winner.
Globe flights, pan and two-contact pinch operated with real venue markers.
Calendar cells, arrows, the timeline and panel swipes advanced the selection.
Switching views preserved the panel and flew to Miami after a Calendar
selection. Madrid remained selectable without a mapped venue or cached
programme. Its panel opened the existing Race Weekend route, and Android
Back restored the same Calendar view and round. A cold offline launch kept
Home, Atlas, the saved classification and round selection usable. The
emulator's network settings were restored after the check.
The staging app was left on the dark globe view with Las Vegas selected.

Static analysis reported no issues. All 179 focused tests passed, including
month overflow, sporting states, preserved cached content and navigation.
All 48 screen golden checks passed on Linux with Flutter 3.44.0, and 15 Home,
Calendar and shell golden checks passed on Windows. The four Calendar
baselines were refreshed for the intentional screen change. The staging
debug build retained the existing Android toolchain warnings.

### Season Atlas data fidelity follow-up

Staging `/v1/seasons/2026/calendar` and `/v1/bootstrap` both returned 23
`GrandPrixSummary` entries. Every `startDate`, `endDate` and `timezone` was
null. The shared OpenAPI and Dart summary types carry those optional fields
and no session list or race start. The calendar repository maps summary dates
directly. `CalendarDao.replaceCalendar` leaves detail-owned sessions in
place for surviving events. `CalendarDao.watchCalendarEntries` joins each
event to its local sessions and circuit after cache writes.

Jolpica normalization retains the race's UTC start as the `race` session and
leaves the weekend bounds null. Grand Prix detail exposes those sessions,
and the detail DTO maps session instants into UTC for persistence. The
existing Home and bootstrap materializers also store one featured session
when supplied. Both staging responses carried round 22's race start,
`2026-11-29T16:00:00Z`. Sampled detail documents for Madrid and Sepang carried
race starts and programmes. Atlas reads those instants only when the normal
sync policy has cached them. Published session starts establish the days on
which those sessions are scheduled. Only the API's weekend bounds establish
the full calendar range. A passed race start continues to describe schedule
chronology independently of sporting completion.

The published Bahrain-branded edition is round 16 at `sepang`. The FIA
calendar confirms the relocation. The approved Lab's Bahrain feature is
`bh-2002`, the separate Sakhir venue, and its layout remains keyed to the
Bahrain International Circuit identity. Round 14's `madrid` identity is
Madring, distinct from round 7's Barcelona-Catalunya. Neither production
circuit detail contained coordinates. Atlas uses the two venue points from
the same MIT-licensed source as its bundled map, identified independently as
`my-1999` and `es-2026`. Each gets a globe marker independently of whether
its race-edition outline can be verified. The panel omits the outline for
both. [FIA 2026 calendar](https://www.fia.com/events/fia-formula-one-world-championship/season-2026/2026-fia-formula-one-world-championship) · [Formula 1 Madring venue](https://www.formula1.com/en/racing/2026/spain) · [Venue point source](https://github.com/bacinger/f1-circuits/blob/87649744a60a3b20b646d39408e9043d32af1418/championships/f1-locations-2026.json)

The reference emulator initially had five race dates. Opening round 16 in
Race Weekend exercised the existing detail sync and added a sixth. The review
cache finished with zero confirmed weekend ranges, six confirmed race dates
only (rounds 14, 16, 18, 21, 22 and 23) and 17 undated rounds. All 23 circuit
identities resolve to globe points. Sepang and Madring have point coverage
without an edition outline. Qatar and Abu Dhabi still show elapsed schedules.

The calendar coverage integration below implements the proposed summary
field. The preceding counts describe the staging release before that change.

Focused static analysis, all 90 regression tests and the 15 Home, Calendar
and shell golden checks passed. The staging debug APK was rebuilt and
installed on `GridView_R3_API36_Play`. The emulator review covered the two
globe markers, the Calendar in both appearances, and the same six race dates
and cached Las Vegas result after a cold offline launch. The original network
settings were restored and the app was left in dark Calendar with Abu Dhabi
selected. The build retained the existing Android toolchain warnings.

### Calendar date coverage integration

`GrandPrixSummary.raceStartTime` is an optional UTC timestamp. The snapshot
generator derives it from a valid, non-cancelled race session and uses the
same projection in Calendar, bootstrap, Home summaries and circuit detail.
Unknown starts are null. OpenAPI and runtime publication validation accept
omission and null and reject invalid or non-UTC values. Both absence and null
retain the original canonical revision bytes. A real timestamp participates
in the existing revision, publication and HTTP cache machinery. The API
schema version and endpoints remain the same.

Drift v4 adds one nullable timestamp column owned by the Calendar and
bootstrap summary writes. The migration changes no existing rows. Detailed
session writes preserve the summary column, and summary writes preserve the
session rows. A stored race session is authoritative even when its start is
cancelled or unavailable. Without a race session, chronology can use the
verified summary instant under the existing rules. Precision shows the race
day as a diamond unless published weekend bounds support a bar. A race day
does not establish sporting completion. Race Command shows Malaysia with
Sepang International Circuit while retaining the Bahrain Grand Prix identity.

Local verification regenerated the documents from the digest-verified
normalized source of the 2026-11-23 capture. The actual Worker served both the
archived documents and the regenerated documents from isolated in-memory
publications. The old Calendar and bootstrap collections had no compact race
starts. The regenerated versions each delivered all 23, with no confirmed
weekend ranges. The Flutter check used the real HTTP client, repositories,
and Drift writes, then reopened the database without a network client.
Precision retained all 23 diamonds from the regenerated release and the one
date available from the archived release's featured session. No provider or
individual Race Weekend requests were needed. The backend checks recorded
2,156 passes and three skips across the main run and the two suites rerun
with longer timeouts. All 97 focused Flutter tests and 15 Home, Calendar
and shell golden checks passed. Focused Dart analysis, API type checking and
OpenAPI lint also passed.

#### Production rollout decision (2026-12-19)

Production does not return `raceStartTime` yet. The owner decided on
2026-12-19 ([ADR 0033](../adr/0033-published-curated-content.md) D10):

- The PR #134 code reaches production in the same Worker deploy as the
  curated-content support.
- Both reach clients through **one** production republication, step 8 of the
  ADR 0033 sequence.

No production deployment or publication has been made for it.

#### Staging rollout on 2026-12-16

The owner approved deployment and activation on staging. The scoped backend
commit is `e65525c3`. The detached staging deployment tree at `593e4636` also
retains the existing staging-only synthetic media catalog. Its catalog digest
is unchanged. The staging identity catalog's active R2 revision verified the
reused 2026-11-23 capture. Regeneration made no provider requests. The
candidate matched all 462 classified driver and constructor pairings in the
active release, preserving rollback coverage in both directions.

Worker `958e8cbb-977d-47c9-a9cd-6d7b8f3d5874` opened the documented manual
ingest window with provider sync disabled. The guarded submission used
manifest `427ab648696dfb95f323b85def0f8e5fcdffdd235d4012702fbbdc2b28219c65`
and the expected predecessor. Staging activated
`pm1-0000000000020-2d92fca6` at `2026-12-16T18:38:04.990Z`, retained
`pm1-000000000001f-f893cfbe` as the previous release, and purged 264 URLs.
Worker `ae6d6a2a-c6ae-43e0-980b-fc5c78a0852e` restored the original
coordinated mode and empty cron schedule. The prior Worker version
`19aeb867-e304-45cc-82b8-ed28bc77fe31` remains available for code rollback.
No production targets were used.

The staging Calendar and bootstrap each returned all 23 verified UTC race
starts, with zero published weekend ranges. The old Calendar ETag received
the new representation with HTTP 200. Its replacement ETag received HTTP 304.
The previously installed staging APK accepted the new response and saved its
validator. The v4 migration marks already-synced calendar resources for a
one-time body refresh so that upgrading from that client can materialize the
new field even at the same revision. It keeps cached events, sessions, results
and provenance. The flag clears on a successful write and normal conditional
requests resume.

The rebuilt `2.1.0-staging` debug APK was installed in place on
`GridView_R3_API36_Play` at 1080 × 2400 pixels, 420 dpi and font scale 1.0.
An offline v3-to-v4 upgrade preserved 23 events, 30 cached sessions, four
classifications and their 88 result rows. Reconnecting filled all 23 summary
dates under the already-saved Calendar ETag and cleared the migration flag.
A separate clean Android profile opened Home and Precision without visiting
Race Weekend. All 23 race dates matched the staging response, and all 23
survived a cold offline restart. The QA profile was removed after restoring
the emulator's original profile and connectivity.

Precision shows 23 race-date diamonds, zero confirmed weekend ranges and
zero undated rounds. The published capture supplies no event time zones, so
the ruler uses UTC. Its classifications end at Las Vegas, leaving Qatar and
Abu Dhabi as elapsed schedules. Older clients still read the staged payload,
and the archived-response check covered the optional field's absence. The
final migration and Home/Calendar regression run passed all 62 tests and
static analysis was clean. The original profile's Home showed the season
strip and cached Las Vegas winner. The final APK was left open on the dark
Precision calendar with Abu Dhabi selected.

## Standings integration

The existing `/standings` destination and season-specific routes render the
approved Baseline and Championship Tower hybrid. Production reuses the Lab's
64 dp contextual header, 46 dp pinned display controls, angular leader slab
and rail, classification panel, value animations and 28 dp pinned headings.
The Lab's clipping logic applies to painting and hit testing beneath the
pinned controls. The existing four-destination bar continues to include
Explore. Staging and debug labels sit in the expanded contextual header.

| Screen data | Production mapping |
| --- | --- |
| Position and order | Drift standings in published `order_index` order, with delivered ranks, ties and unranked entries. The first delivered row gets the slab when it holds P1. Additional tied leaders retain P1 in the classification. |
| PTS, GAP and INT | Published fractional-capable points. GAP subtracts the row's total from the published leader's total. INT uses the preceding delivered ranked row. Equal points display LEVEL. Differences without a verified reference display an em dash. |
| Wins and provisional flags | Nullable values from each standing. Confirmed zero wins count. Mixed provisional flags stay on their respective rows and a common provisional state uses one notice. |
| Identities and accents | The cached driver name and short code, the standings row's constructor ID and the same season's stored constructor branding. Missing names use the existing localized fallback. Missing team affiliations and colours are omitted. |
| Driver numbers | Agreement across the locally stored season entries for the standing's constructor establishes a race number. A supplied permanent number can appear as an identity number with an explicit label. Conflicting race numbers stay hidden without a verified source round. |
| Header season and omitted fields | The resolved or explicitly selected season supplies the header context. Neither standings resource identifies its source round or provides comparable prior-round tables. Round and race provenance, position movements and round-specific constructor lineups are omitted. |

Read-only staging requests for snapshot content version `2026.11.22.1`
returned 25 drivers and 11 constructors. All rows supplied ranks and wins.
Of the 25 driver standings, 24 supplied a constructor ID. The 28 season roster
entries supplied seven short codes, five permanent numbers and zero race
numbers. Six of 11 constructor summaries supplied a primary colour. Both
tables reported the same source update timestamp, 2026-11-22 at 21:31:19 UTC.
That timestamp describes dataset freshness and supplies no sporting round.

Standings still reads the two separately materialized cached collections and
their resource metadata. The current-season coordinator owns sync. Existing
pull-to-refresh targets the current-season core set or the chosen historical
championship as appropriate. Selection, mode changes, and optional identity
lookups use saved data. Loading, materialized empty tables, missing identities,
provisional flags, refresh failure, offline failure and staleness retain
separate presentation states. Cached rows stay visible and actionable during
refresh and recoverable failures.

Home's two Championship Grid actions use the existing exact-season routes.
The Tower opens existing profile routes with the originating season. The
championship, points mode and scroll offset are remembered within the app
session. The appearance tile changes the existing saved theme preference.

### Standings verification

The staging debug APK (`com.sejuma.gridview.staging`, `2.1.0-staging`, version
code 11) was built and installed in place on `GridView_R3_API36_Play`. The app
and approved Lab were compared at 1080 × 2400 pixels, density 420, with font
scale 1.0. Review covered both championships in light and dark, all three
points modes, header condensation and row clipping. The runtime appearance
change exposed a pinned heading that kept the previous palette. The
production delegate now refreshes its ink when the palette changes.

The driver and constructor profile round trips restored the active mode and
visible row bounds. Both Home Championship Grid actions opened their
corresponding 2026 tables. The Precision calendar still displayed all 23
verified race dates. Both tables loaded their saved staging rows after a cold
restart with airplane mode enabled and Wi-Fi disabled. The reference
emulator's network settings were restored after the check. The installed
build was left open on Standings in dark appearance with Drivers and PTS
selected.

Static analysis reported zero issues. The focused run passed 247 tests
covering Standings, route compatibility, cached data, Home and Season Atlas.
The Tower tests were rerun with the runtime heading-colour check. Nine
Standings goldens were regenerated on Linux with Flutter 3.44.0, matched
byte-for-byte on the repeat generation, and passed against the final code.

## Adaptive Capsule integration

The production shell uses the Lab's Adaptive Capsule for Home, Atlas and
Standings. The port carries forward the original glass gradients, rim
painters, depth, 13 dp backdrop blur, line icons, inset selection treatment
and 280 ms width animation. The shell shares one Red Horizon atmosphere and
uses the Lab's 240 ms fade and lift between its retained go_router branch
navigators. Only the active destination takes input and exposes focus and
semantics during a transition.

The primary Atlas label and the Home Race Strip's Season Atlas link lead to
the existing `/calendar` branch. Race Weekend links retain
`/calendar/:season/:round`, including the results query. The two
season-specific Standings routes and the existing profile, circuit and
Settings routes still resolve in their original navigators. An active
Capsule tap preserves its valid route. Invalid Standings route recovery
continues to reset that branch.

The Home Explore section was removed from populated and empty Home.
Legacy `/explore`, `/explore/drivers` and `/explore/teams` links redirect to
the season-agnostic Standings branch. `/explore/circuits` redirects to
Atlas. The deprecated collection pages have no production route. Driver,
constructor and circuit services and shared components remain available to
the contextual screens.

Home and Standings extend beneath the glass. Home subtracts the measured
Capsule inset when sizing the Dynamic Cover and leaves 24 dp above the
Capsule after its final section. Standings uses the approved bottom veil
and 20 dp after its final row. Atlas uses the measured Capsule inset to keep
its Race Command panel and calendar above the glass. These insets include
the platform bottom safe area and grow with the Capsule.

### Adaptive Capsule verification

The staging debug APK (`com.sejuma.gridview.staging`, `2.1.0-staging`, version
code 11) was installed in place on `GridView_R3_API36_Play`. All three
destinations were compared with the Lab in both appearances at 1080 × 2400
pixels, density 420, and font scale 1.0. The comparison covered the
floating geometry, selection lens, translucency and content visible
under the Capsule. Home's cover condensed while the full Championship Grid
remained reachable. The Home Race Strip and Championship action opened the
correct destinations. Tab changes and Back restored the selected Atlas
view and round, and the Standings championship, mode and visible row.
Race Weekend opened the circuit, and Back through both details returned to
the selected Atlas calendar round. The final driver row cleared the Capsule
and opened its profile. Home,
Atlas and Standings reopened with cached staging data after a cold
restart with airplane mode enabled and Wi-Fi disabled. The reference
emulator's network settings were restored and the staging app was left on
expanded Home in dark appearance.

Static analysis reported zero issues. The focused run passed 174 tests,
including Capsule geometry and selection animation, legacy discovery
redirects, branch and detail-route state, final-row reachability, and the
Home, Atlas and Standings regressions. Twenty-eight affected goldens were
rendered with Linux Flutter 3.44.0, inspected, and matched byte-for-byte on
the second pass. Historical widget tests for retired Explore and Primer
navigation layouts remain marked as such.

## Roadmap

Home, Season Atlas, Standings, Adaptive Capsule, Race Weekend, Driver Profile,
Constructor Profile, Circuit Detail and Settings are approved. The integrated
application verification is recorded under
[Integrated verification](#integrated-verification-stage-10). Complete
localization, dedicated accessibility validation and performance profiling
follow the screen integrations.

## Race Weekend integration

The existing Grand Prix route now renders the Lab's Race Command cover, film
and Race Atmosphere painters, Session Pass and Timing Sheet. The cover
condenses into a 58 dp contextual bar above the Session Pass, which condenses
from 134 to 46 dp. The programme is carried by the passes. Timing Sheet
pins the column headings and clips both paint and taps under the cover and
headings. Its GAP / INT control uses the Standings switch in a 48 dp row,
with a 72 dp total pinned block when intervals are available. The heading
is 24 dp when the table needs one display mode. Angular session and holding
panels use the approved transitions. A non-production build identity is
shown inside the cover.

### Production inputs

| Element | Source and behavior |
| --- | --- |
| Event identity and circuit | The persisted Grand Prix and circuit provide the identity, locality and published circuit attributes. The circuit outline comes from the same verified identifier mapping as Atlas. Unmapped layouts leave the artwork unillustrated and retain access to Circuit Detail. The published Sepang association and actual host country are preserved. |
| Programme and time | The existing detail resource supplies the stored sessions and their UTC starts and ends. Detailed race-session start wins over the persisted event summary and cached calendar `raceStartTime`. That summary instant can show a verified race start when the programme is partial. Calendar-only dates use the existing date policy. Device and declared event time follow the existing presentation preference. The local clock switch appears only when those clocks add distinct information. Missing ends and weekend ranges are omitted. |
| Sporting status | A verified future start enables countdowns. Elapsed starts are labelled as elapsed schedules. Confirmed live status comes from a fresh published status. Completed sessions and published classifications use the positive evidence available for that session. An elapsed start or scheduled end cannot confirm completion. Published data, publication pending and unavailable result formats have separate states. |
| Results and competitor identity | Cached race and sprint documents remain separate. The published entry order, ranks, status, points, laps, elapsed times, lap deficits and fastest-lap facts are preserved. Names and season team colours use persisted projections. A local roster can add a verified driver code or race number where driver, constructor, season and round agree. The roster read never triggers a network request. |
| Timing | GAP uses available published timing and lap deficits. INT uses adjacent, comparable same-lap gaps and excludes rows with missing values. Winner time stays elapsed in both modes. Status and numeric columns are suppressed when unsupported by the document. |
| Technical availability | Programme and results retain their independent refresh controllers, cached snapshots and freshness metadata. Stale or failed refreshes keep cached content usable. The existing remote stale notice is consolidated and scoped refresh failures remain visible. |

### Staging observations and limitations

Read-only staging checks covered China (round 2), Las Vegas (round 21), Qatar
(round 22) and Abu Dhabi (round 23). Each supplied five programme sessions with
UTC starts and no event zone. China supplied session end times. The other
three did not. The China and Las Vegas race classifications each contained
22 entries. Both supplied winner elapsed time, laps and fastest-lap
information. China supplied seven lap deficits. Neither contained a structured
same-lap gap, so INT is hidden for these published staging results. The
existing public result resource supplies the race classification in these
samples. A persisted sprint classification can render on its own pass when
available. Practice, sprint qualifying and qualifying classifications, best
times, segment eliminations and live timing are outside the current contract.
Their sessions remain selectable; unsupported tables and selectors are omitted.
Qatar and Abu Dhabi had elapsed schedules and no published race result.

### Entry and return

Home's Dynamic Cover and Atlas's Race Command panel open the existing
`/calendar/:season/:round` route. Home's Full result action still uses
`?section=results` and selects Race. The same results entry supports
`&session=sprint` for a sprint document. Session selection stays manual
through time, theme and cache updates until the user chooses NOW. Timing
Sheet row expansion leads to the existing Driver or Constructor Profile.
The circuit card links to the existing Circuit Detail route. All detail pushes
retain the originating route and its current selection and scroll state.

### Verification

The staging debug APK uses `com.sejuma.gridview.staging`, version
`2.1.0-staging (11)`, and was installed as an update on
`GridView_R3_API36_Play`. The app and Lab were compared on the same
1080 × 2400 viewport, density 420 and font scale 1.0, in both appearances.
The review checked the two cover treatments, Session Pass, the collapsed
bar and fixed classification headings. The Las Vegas programme and
published result were opened through Home. Switching appearance preserved
manual Qualifying selection, and NOW returned to the race. Driver,
Constructor and Circuit navigation returned to the same race and scroll.
Home's Race Strip opened Qatar in Atlas. The Race Command panel opened
Qatar Race Weekend, where the programme was visible with the elapsed
schedule and unpublished classification. Back restored the Qatar round.
A cold offline restart retained the Home view, Las Vegas programme and
classification. Connectivity was restored after the check. The emulator
was left on the published Las Vegas classification in the updated APK.

Static analysis passed. The focused run passed 185 regressions covering the
Race Weekend screen, freshness, navigation and approved destinations.
A follow-up 17-check Race Weekend run included the verified race-date-only
fallback. Six affected image comparisons were regenerated and verified on
the canonical Linux Flutter runner. Additional checks outside that focused
set encountered legacy Calendar and Standings skeleton assertions and a
narrow Home Championship Grid overflow while opening Circuit Detail.
Those screens are unchanged by this integration.

### Final Timing Sheet and regression refinement

A winner's elapsed time appears once in the classification summary when it
is the only timing value. The Timing Sheet keeps its timing column for other
elapsed times, published gaps or lap deficits, and keeps the GAP / INT control
when an interval can be calculated. The driver column absorbs the released
space. Sporting statuses, laps, points and published row order are unchanged.

Atlas and Standings keep the approved Red Horizon loading placeholders. Each
loading frame again announces the localized loading state once, with its
decorative shapes excluded from semantics. The Atlas smoke test uses
deterministic geography and reduced motion so it can assert that the loaded
screen renders. The loading tests still cover unresolved data. At narrow
widths the Home Championship Grid uses its existing stacked row layout to
prevent the points value from overflowing. This addresses the 320 dp case
exposed by the Circuit Detail regression test.

Static analysis found no issues. All 137 focused tests passed, including Atlas and Standings loading
announcements, the reported 320 dp case, and the winner-only and comparable
timing cases. The staging debug APK was rebuilt and installed on
`GridView_R3_API36_Play`. The app was left on the published Las Vegas
classification. Its elapsed time appears once in the summary, with position,
driver, status, laps and points visible in the table.

Dedicated narrow-screen and large-text validation remains deferred. No
narrow-layout failures remained in the focused run. Staging classifications
without comparable intervals still omit INT. Practice and qualifying
classifications remain unavailable under the existing contract.

## Driver Profile integration

The existing driver route renders the approved Baseline layout. The cover
keeps the circuit-line painter, Exo 2 identity, muted constructor colour and
the large race number when a matching participation supplies one. A compact
cover holds the name and available context when there is no race number.

| Element | Production source and display |
| --- | --- |
| Identity and personal information | The persisted driver detail supplies the name, country, nationality, birth information and permanent number when present. The selected span supplies a race number and may supply an abbreviation. The stable abbreviation is the fallback. Values that are absent are omitted. The permanent number stays a separately labelled personal fact. |
| Identity between screens | A sparse season summary no longer clears a verified code, country or permanent number already stored for the same driver. Standings can use an unambiguous code from the matching season affiliation. Race Weekend can read the stable identity code even if the driver lacks a confirmed participation for that result. |
| Constructor and teammates | The race round from Race Weekend takes precedence over the season's published round. The calendar's latest published round is a fallback. Only a span that covers the round is presented as the relevant affiliation. An earlier bounded span is labelled last recorded, with teammates drawn from the same constructor at that historical round. The result row's original constructor remains in the cached record and is never replaced with the profile affiliation. |
| Championship | The existing standing supplies the position, points, wins and provisional status where available. The source does not supply a standings publication round. The link reuses the established season-specific Standings route and returns to an originating Standings table when that route is already beneath the profile. |
| Recent results | A local join reads up to 12 published race and sprint entries in the selected season, newest round first. It retains fractional or zero points, provisional status, and sporting marks such as DNF and LAPPED. Race dates use published calendar data, with a verified race start as fallback. Coverage can be partial because the profile only reads classifications the app already cached. Each row opens the corresponding Race Weekend session. |
| Availability | Existing profile refresh, detail status and freshness continue to govern the screen. Saved identity, season participation, standings and classifications remain readable without a connection. Loading and first-load failure use Red Horizon placeholders and messages. |

Read-only staging checks covered Verstappen, Lawson, Antonelli and Bottas
and 28 driver participation rows. The sampled season roster supplied no race
numbers. Verstappen supplied VER, Dutch nationality and birth information.
Lawson's constructor depends on the round, with a Red Bull stint at rounds
12 to 14 and Racing Bulls from round 15. Tsunoda's Racing Bulls span ended
at round 14, so his profile labels it as his last recorded team. Optional
personal fields are sparse. A sprint link was covered with a persisted-result
test case because the sampled staging results did not supply a sprint
classification. Portraits, biography panels, speculative age, source round
and decorative statistics are absent from this layout.

### Driver Profile verification

The staging debug APK was installed on `GridView_R3_API36_Play`. The Baseline
profile was compared with the Lab in both appearances at 1080 by 2400 pixels,
420 dpi and font scale 1.0. Staging review covered Verstappen's published
standing and biographical fields, Lawson's current and historical team
context, and Tsunoda's closed stint. The checks exercised Race Weekend
entry and return, published result links, constructor and teammate links,
and exact Standings scroll restoration. A cold offline launch retained the
profile, published standing and cached Las Vegas result. Network settings
were restored, and the final APK was left on Verstappen's Driver Details.

Static analysis found no issues. Focused profile, persistence and existing
Race Weekend and Home tests passed. The follow-up navigation run passed
all 24 cases after updating the retired Constructor and Standings link
finders. Three affected goldens were regenerated and verified on the
canonical Linux Flutter runner. Primer-only widget expectations for the
former Driver Detail layout remain outside the focused run.

## Constructor Profile integration

The existing constructor route renders the approved Baseline layout. The
compact Team Details header, cover linework and season colour treatment come
from the Lab. Driver and Constructor Profile share their page chrome,
championship summary and result formatting. Drivers precede Recent results,
with a Team information section when verified facts are available.

| Element | Production source and display |
| --- | --- |
| Identity and colour | The saved season entry supplies season-specific branding and colour when available. The persistent constructor identity supplies the name and verified details when the seasonal entry is sparse. Missing colour uses the Baseline neutral treatment. Published country or nationality, full team name and base appear when supplied. |
| Championship | Saved published constructor standings provide position, points, wins and provisional status where available. The season-specific link opens Constructors Standings and returns to the existing table when it is below the profile. |
| Drivers | Saved season participation spans provide drivers for the originating race round when known. A known season round supplies the default context. Where the round cannot be established, the list is explicitly labelled as saved season entries. Any number of verified drivers can appear, including substitutes. The driver link carries the applicable round context. |
| Recent results | The local database supplies up to 12 of the latest cached published Grand Prix and sprint sessions with entries recorded under this constructor. Each row keeps the classification's driver identity, position, sporting status and individual points. A result link opens the corresponding Race Weekend session. Coverage is labelled as potentially partial. |
| Availability | Existing profile freshness and refresh signals govern loading, first-load errors and stale notices. A failed refresh preserves usable saved profile content. The new history query reads existing cache tables and follows their updates, with the same synchronization and request policies. |

Read-only 2026 staging checks covered Red Bull, McLaren and Cadillac. The
sampled detail responses omitted a lineup. Race participation supplied Red
Bull's round-21 entries for Isack Hadjar and Max Verstappen and Cadillac's
entries for Sergio Pérez and Valtteri Bottas. The earlier Racing Bulls and Red
Bull spans distinguish Liam Lawson's rounds 12–14 substitution. Staging
returned Red Bull P3 with 440 points and four wins, McLaren P4 with 431
points and three wins, and Cadillac P11 with zero points and wins. Cadillac
uses the neutral cover and omits the Team information section on that response.

The current classification contract supplies individual points. The local
history can be incomplete, and the API does not publish an authoritative
constructor event total. Recent results therefore show published driver points
individually. Missing sessions and team facts are omitted. The season car and
logo media slots from the content catalog are no longer requested or shown, as
for driver portraits and circuit media. Constructor Profile does not show
season car or logo media for now; they may be added in a later phase. No
historical classification fetches, contract changes or database migration
were required.

### Constructor Profile verification

The staging debug APK was built and installed on `GridView_R3_API36_Play`.
Red Bull was compared directly with the Lab and the integrated Driver Profile
in both appearances at 1080 by 2400 pixels, 420 dpi and font scale 1.0. The
staging review checked published standings, round-specific drivers, cached
race results, reciprocal Driver Profile navigation and Cadillac's sparse
profile. Back restored the Red Bull result row and Constructors Standings row
at their original scroll positions. Race Weekend opened Team Details in the
context of round 21 and Back restored the expanded Timing Sheet row. A cold
offline restart retained Red Bull's identity, 440 points, round-21 roster and
saved Las Vegas result. Connectivity was restored after the check, and the
staging app was left on Red Bull Team Details for visual approval.

Static analysis found no issues. All 88 focused tests passed, covering profile
states, cached content on refresh failure, result attribution, sprint navigation
and return, persistence, and Home and Race Weekend behavior. Staging samples
did not include a published sprint classification. The sprint link was verified
with the persisted-result regression case. Both Constructor Profile goldens
were regenerated and checked alongside the three existing Driver Profile
comparisons on the canonical Linux Flutter 3.44.0 runner.

## Circuit Detail integration

The existing `/circuits/:circuitId` route renders the approved Layered design.
Production ports the Lab's 285 dp drawing stage, diagonal planes, circuit
shadow, angular title blade and scroll-linked depth, which reduced motion
disables. The 54 dp contextual bar holds Back, Circuit Details, the build
identity and appearance. The compact round-and-season label stays in the
stage. There is no background round numeral and no Map sources control.
The page shows the circuit file, the season calendar, recorded winners and
Locate in Season Atlas. A section without supporting data is omitted.

| Element | Production source and display |
| --- | --- |
| Identity and geography | The saved `circuit:<circuitId>:<season>` profile supplies the name, locality, country and country code. The flag uses the published code, or the country prefix of the mapped outline. Sepang's host country comes from the existing venue mapping, so the Bahrain-branded edition shows Malaysia. When neither publishes a country, a fixed English name for the flag's ISO code is shown, so Las Vegas reads United States. |
| Circuit file (permanent) | Lap length, corners and first Grand Prix are metrics. Race lap record, direction and coordinates are labelled lines. Coordinates appear only when both published values are valid. The record shows its time, a resolved holder and year. A race fastest lap is never used. |
| Season calendar (event) | The saved season calendar lists this circuit's events in round order. The circuit's own related event is the fallback. Published weekend bounds give a date range. Otherwise the verified race start gives the race day in the event's zone, or in UTC when no zone is published. Each row opens the existing Race Weekend route. |
| Recorded winners (event) | Cached final or provisional race classifications for events at this circuit, in any stored season, newest first. A winner requires a unique position 1 and a resolved name. The winner's completed laps are shown as the event lap count. Sprints are excluded. Each row opens Driver Profile for that season and round. |
| Locate in Season Atlas | Shown when the circuit has an event in the season Atlas presents. It writes the shared Atlas selection, which Calendar also reads, and opens the Atlas branch. |
| States | The existing entity controller, freshness rules and circuit event association are unchanged. Loading, first-load failure, not found and unavailable season use the Red Horizon treatments. Stale data and refresh failures show a notice above saved content. "No Grand Prix at this circuit" appears only when the season calendar is saved and confirms the absence. |

The cached race list is added to the existing circuit profile read. It joins
saved events and race results on the device and watches those tables. It
makes no network request and adds no API field or database migration. The
contract has no scheduled lap count or race distance. Laps × lap length would
only approximate the official distance, so race distance is omitted.

### Circuit artwork coverage

Outlines are selected through the verified `atlasLayoutKey` mapping that Atlas
and Race Weekend use. The event name is never used to choose an outline. A
mapped outline is used only when its perimeter is within 2.5 % of the
published lap length, when that length is available. Yas Marina's pre-2021
layout, for example, was 5 % longer than the current circuit. All 21 mapped
2026 venues pass. The six with a published staging length differ by
0.1–0.7 %: Albert Park, Suzuka, Monaco, Silverstone, Spa and Monza. The other
mapped outlines are also within 1 % of their current published lap lengths. That includes Barcelona after the 2023 chicane
removal, Marina Bay after its 2023 change and Yas Marina after its 2021 change.
The returning 2027 venues are bundled too: Bahrain (`bh-2002`), Portimão
(`pt-2008`) and Istanbul Park (`tr-2005`) are within 0.2 %, 0.5 % and 0.7 % of
their lap lengths in the same source. The last two were added to
`circuits.json` from f1-circuits commit `87649744`, with the projection that
reproduces the other 24 exactly: the centre is the mean of the source points,
stored to 4 decimals, and each point is
`((lon - centreLon) * 111320 * cos(centreLat), (lat - centreLat) * 110540)`
from the unrounded centre, rounded to whole metres.
Madring and Sepang have no verified outline. They keep the Lab's own Layered
fallback: the same planes and title blade, with no circuit drawn. The mapping
does not assign Sakhir's outline to the Bahrain-branded event at Sepang.
Outline and map credits ship in `assets/atlas/geo/NOTICE.txt` and the
registered licence entry. The page adds no attribution control.

### Staging observations

Read-only staging requests returned 23 circuits and 23 circuit details
for 2026. Six circuits have published geography and physical facts:
Albert Park, Suzuka, Monaco, Silverstone, Spa-Francorchamps and Monza.
Only Spa has a lap record:
1:46.286, `max-verstappen`, 2020. That time is widely recorded as Valtteri
Bottas's 2018 race lap, so the attribution should be checked upstream. The
other 17 circuits have only their name. Every event summary had null weekend
dates and zones and a UTC race start. Rounds 1–21 report results; Qatar and
Abu Dhabi do not. The sampled Monaco and Bahrain-at-Sepang classifications
show winner laps of 78 and 55.

### Circuit Detail verification

The staging debug APK was built and installed in place on
`GridView_R3_API36_Play` at 1080 × 2400 pixels, 420 dpi and font scale 1.0.
Spa was compared with the Lab's approved Shanghai captures in both
appearances. The comparison covered the bar, stage, planes, track ink and shadow, blade,
circuit file, season calendar, winners and Atlas action. Las Vegas showed
the sparse layout with its outline and no circuit file. Sepang showed the
no-outline fallback with Malaysia, Bahrain Grand Prix and 55 laps.

Entry from the Race Weekend circuit card worked, and Back restored its
scroll and Race selection. The season row returned to the originating Race
Weekend rather than stacking a second one. A winner opened Driver Details,
and Back restored Circuit Detail. Locate in Season Atlas opened Atlas on Las
Vegas, and Calendar showed the same round. A cold offline launch kept the
circuit, outline, season row and winner, with the refresh-failure notice.
Connectivity was then restored.

Focused static analysis found no issues. The Circuit Detail integration,
states and database tests and the focused regression set passed. That set
covered Race Weekend, Atlas, both profiles, Home, Standings, routing,
persistence and offline repositories. The Primer-era
`circuit_detail_primer_test.dart` was replaced by `circuit_detail_states_test.dart`,
which keeps the event association (CR-04), season scoping, refresh scope,
notices, full-page states and narrow large-text layout against the new screen.
The five Primer Circuit expectations in `entity_detail_widget_test.dart` and the
Circuit reading-order entry in `screen_semantics_test.dart` now assert the Red
Horizon behaviour. The three Circuit Detail goldens were regenerated on the
canonical Linux Flutter 3.44.0 image.

Remaining limitations:

- Spa lap record: staging publishes 1:46.286 for Max Verstappen in 2020. An
  established holder of a 1:46.286 Spa race lap is Valtteri Bottas, 2018. The
  app shows the record as published; the attribution should be corrected
  upstream.
- UTC race day: weekend dates and zones are unpublished, so race days are
  shown in UTC. The Las Vegas race starts at 04:00 UTC on 22 November and is
  shown as 22 Nov, while the local race day is 21 November.
- Localization and accessibility validation of the new strings are deferred,
  including the English-only fallback country names.
- Circuit media slots from the content catalog are no longer shown, and
  staging publishes none.

## Settings integration

The existing `/settings` route renders the approved Lab Settings page: a 54 dp
bar on the backdrop with Back, the title and a bottom line, then flat rows with
a 19 dp gutter, a 19 dp icon, a bold 15 dp title and a muted 12 dp value. The
footer is "GridView · Version x". The Lab's light and dark appearances come from
the shared `MeridianPalette` and `PerformanceTypography`, through a theme-only
`SettingsHorizon` wrapper in
`lib/features/settings/presentation/red_horizon/`. Appearance, Language, Time
display and Acknowledgements open as the Lab's radio and credit dialogs, with
the surface colour, sheet radius and a Close action. Each dialog keeps its
existing URL (`/settings/theme`, `/settings/language`, `/settings/time`,
`/settings/about`) through a go_router dialog page, so deep links and system
Back behave as before. Outside production the bar shows the build label and
the global environment strip is suppressed on Settings routes, as on the other
Red Horizon screens.

| Lab row | Production source and behaviour |
| --- | --- |
| Appearance | `AppPreferences.theme` through `appPreferencesProvider` and `themeModeProvider`. Light, Dark and System default. The choice applies with the dialog open and is written to `gv.preference.theme`. Default Dark is unchanged. |
| Language | `AppPreferences.language`, key `gv.preference.language`. System default, English and Spanish, with the existing wire values. |
| Time display | `AppPreferences.timeDisplay`, key `gv.preference.time_display`. Device time, Event time and Both. |
| Acknowledgements | The bundled `content/attribution/data-sources.json` record (Jolpica F1, CC BY-NC-SA 4.0, disclaimer and Terms of use, all linked), the Circuit Detail and Atlas asset credits (Natural Earth, NASA Earth Observatory and GEBCO/BODC; Tomislav Bacinger), any media credits, the unofficial statement and Licences and notices. The licence page lists the registered package, font and Season Atlas notices. |
| Privacy policy | The `PRIVACY_POLICY_URL` link through the existing external launcher. When it is not configured, production omits the row and other builds show the configuration status. |
| What's new (Lab Feedback slot) | The existing bundled release history, unchanged, with the draft entry visible outside production. |
| Component catalogue | Outside production only, as before. |
| Footer | `appInfoProvider` (package name and version). The version is omitted when the platform reports none. |

Every row reads local preferences or bundled assets, so Settings has no
network dependency and works fully offline. The only asynchronous reads are the
package information and the attribution record. The footer waits for the
first; Acknowledgements shows a progress indicator while the record loads and a
plain unavailable message if it cannot be read. A failed preference save shows
the existing "could not save" message and keeps the previous value. Preference
keys, wire values, defaults and stored data are unchanged, and no migration is
needed.

Omitted or replaced Lab content:

- Feedback: the Lab row only reports that feedback is unavailable, and
  production has no feedback channel. What's new takes its slot.
- Lab replay-fixture data credit: replaced by the production Jolpica F1
  attribution, which the licence requires.
- No other Lab control lacks a production backing; nothing was invented.

Entry points: the Home header gear (expanded header only, as approved), deep
links to every Settings URL, and the existing `openSettings` helper, which does
not stack a second Settings page. Explore is retired, so it is no longer an
entry point.

### Driver Profile team link

`test/navigation/router_test.dart` ("driver → team → same driver collapses")
fails because it looks for the Primer label "Open team Oracle Red Bull
Racing". The link was replaced by an approved design, not lost. The Lab
Driver Profile team section is a section title with a Constructor action
(`lib/championship.dart`, lines 582–590), and the Lab DESIGN.md says
"Driver Profile’s Constructor action open[s] the team directly". Production
ports it unchanged (`baseline_driver_profile.dart`, lines 287–296). The test
needs the new finder; its accessible name no longer names the team, which the
deferred accessibility validation should review. Driver Profile was not
changed.

### Settings verification

The staging debug APK was built with the production privacy URL and installed
in place on `GridView_R3_API36_Play` (1080 × 2400, 420 dpi, font scale 1.0),
leaving about 1.0 GB free. Settings, the Appearance dialog and Acknowledgements
were compared with Lab captures in both appearances. Row geometry, type,
dividers, dialog surface and radius match. The only differences are the
production rows (What's new, Component catalogue), the build label and the
staging footer text.

- Appearance switched immediately in the open dialog. Dark, Spanish and Both
  survived a cold start, and the defaults were then restored.
- Home scroll position and Race Strip selection were pixel-identical after
  Settings Back.
- Back walked licence page → Acknowledgements → Settings → Home.
- The licence page opened and scrolled to the Season Atlas geography,
  outline and globe notices.
- With Wi-Fi and mobile data off, a cold start reached Settings,
  Acknowledgements, the licence page and an appearance change. Connectivity
  was then restored.
- Privacy policy opened the external browser.
- Atlas, Standings and Race Weekend rendered in Light, and Race Weekend's
  appearance control switched the app to Dark, which Settings then showed.

Focused static analysis found no issues. The Settings widget and navigation
tests were rewritten for Red Horizon and pass. They cover row order, values,
footer, both palettes, privacy states, every dialog, immediate and persisted
choices, failed saves, system Back, 200% text, Acknowledgements links and
states, licence registration, What's new and Home scroll restoration. The
Primer-only `settings_primer_test.dart`, `settings_information_primer_test.dart`
and the 15 Primer Settings goldens were retired. Seven Red Horizon Settings
goldens were rendered and re-verified on the canonical Linux Flutter 3.44.0
image.

The Settings expectations in the shared suites now describe Red Horizon:
`screen_semantics_test.dart` (reading order of the page and its dialogs, the
radio option flags), `text_scale_matrix_test.dart` (Appearance labels) and
`environment_badge_layout_test.dart` (inline build label, production bar).
The 200% matrix also caught What's new dropping later releases from the
semantics tree, so the page builds its history eagerly again, as the Primer
page did. `flutter analyze` of `lib` and `test` reports no issues, and
`test/settings`, `test/preferences` and `test/navigation` pass except the
driver-to-team test above. The other failures in the focused a11y and app
suites are on Home, Standings, Calendar and the profiles, outside Settings.

Remaining limitations:

- Fixed in the integrated verification: returning Language from a pinned
  language to System default kept the previous language until the next
  restart. The cause predated this work: the `MaterialApp` locale callback in
  `lib/app/app.dart` closed over the preference, and Flutter caches the
  platform-resolved locale until the platform locales or supported locales
  change. The callback now resolves the platform locale only, and
  `test/app/app_locale_reset_test.dart` covers the three transitions.
- The Primer Level 1 accessibility assertions for Settings (selected-state
  semantics and focus return) were retired with the Primer tests and return
  with the deferred accessibility validation.
- Localization review of the new strings (Appearance, Acknowledgements, the
  asset credits and Licences and notices) is deferred.
- The licence page and the development-only component catalogue open
  imperatively above `/settings`, so outside production they show neither
  the global environment strip nor an inline build label.
- The Primer Settings widgets under
  `lib/features/settings/presentation/widgets/` are no longer used by the app.
  Only `environment_badge_layout_test.dart` and
  `round5_motion_and_adaptive_test.dart` still import them. Their removal is
  left for a separate clean-up.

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
| Programme and countdown | Home exposes a featured session; the coordinator can cache the existing Grand Prix detail programme. Staging returned five Las Vegas detail sessions with starts and null ends. | Render supplied sessions and time preferences. Count down only to a confirmed upcoming start. Leave unavailable programme and end times explicit or omitted. |
| Race Strip | Calendar contains the actual season rounds, result flag and GP format. Calendar dates and zones were null in the inspected staging examples. | Use round order and published chronology when available. Keep unknown lifecycle distinct from completed and mark confirmed sprint formats. |
| Race Ticker | Drift result projection enriches cached race rows with names and team colours. Staging confirmed Las Vegas positions, points and winner elapsed time, with gaps missing in the sampled trailing rows. Race numbers are not part of this projection. | Show a classification preview with its status and only available timing. Suppress unsupported gap graphics and numbers. Use the existing event route for the full result. |
| Sprint and qualifying | The deployed result contract is race-only. The programme supports sprint and qualifying session types. A staging GET with a sprint result selector was rejected. | Keep session navigation through the existing Grand Prix detail, show confirmed sprint format on the strip, and omit separate sprint and qualifying classifications. |
| Championship Grid | Normalized drivers and constructors tables carry position, points and season team colours. Staging confirmed 25 driver and 11 constructor rows. | Preserve source order and independent availability. Derive points differences only from confirmed ranks and comparable rows. |
| Application states | Home Riverpod state and per-resource sync metadata. | Show initial loading, partial/stale state, refresh and recoverable failure with existing retry. Preserve cached content and separate publication status from technical errors. |
| Destinations | Existing router and stable season/round/entity keys. | Preserve the production shell, event and settings routes and standings branch. |

## Earlier emulator review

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

## Integrated verification (stage 10)

All nine approved surfaces were verified together on the integration branch.
No backend, API contract or Lab file was changed in this stage, and no dataset
was published or deployed.

### Test suite

The full suite, goldens included, ran on the canonical Linux Flutter 3.44.0
image against the working tree. Before the fixes below it reported 2,567
passing, 205 skipped and 166 failing tests. The same run against a clean copy
of `b01790c6` (the Home commit) reported 19 failures. Seventeen also failed in
the working tree; the two expired-freshness cases were already fixed by the
later screen work. Master at `86603263` was green in CI, so every failure
belongs to the redesign and none predates it.

| Class | Count | Disposition |
| --- | --- | --- |
| Stale test expecting the retired design | 152 | Updated to the approved design, or retired with its Primer screen |
| Stale golden | 10 tests, 14 files | Re-rendered on the canonical image after comparison with the Lab |
| Genuine integration regression, fixed | 1 | English ARB metadata for five Home keys |
| Genuine integration regression, fixed after review | 3 | Season Atlas at 200% text (see Fixes after the stage 10 review) |
| Pre-existing language reset bug | — | Fixed with a regression test |

The removed Primer-only test files are `driver_detail_primer_test.dart`,
`team_detail_primer_test.dart`, `grand_prix_team_link_test_font_test.dart` and
`reduced_motion_screens_test.dart`.

### Golden harness notes

- `pumpApp`'s `surfaceSize` resizes the render surface but not the test view,
  so `MediaQuery.sizeOf` reports 800 dp in every golden. Race Weekend fits its
  place name to `MediaQuery`, so the compact Spanish golden now sets the view
  size too; on a device the two always agree. Setting the view size in the
  shared harness would re-render most goldens and is left as a follow-up.
- `RedHorizon` loads the atmosphere shader once per process. Goldens rendered
  before it resolves use the radial fallback, and later ones the shader, whose
  rendering dims the section below the Home cover in the test renderer. Golden
  files are reproducible in file order but not test by test. Preloading the
  program in the harness is a follow-up.

### Retired accessibility checks

These assertions were removed with the Primer tests and return with the
deferred accessibility validation:

- Reduced motion on the Standings and Explore selectors: the plate lands at
  once, no intermediate animated state, selected-segment semantics.
- Reading order (B1) for Home, Season Atlas and Calendar, Race Weekend, both
  Standings tables, Driver Profile and Constructor Profile.
- The Race Weekend empty-state live region with its heading (B3).
- Driver and Constructor Profile: reading order, link and Back names and roles,
  48 dp targets, keyboard Tab and Enter, focus rings, system insets, a single
  loading announcement, and headings and link roles.
- The Race Weekend team link line measurement with the test font.
- Settings selected-state semantics and focus return (see Settings).

### Fixes after the stage 10 review

The owner approved stage 10 on 2026-12-19 with these fixes.

- **Season Atlas at 200% text.** The empty-state and Atlas headers keep the
  approved 64 dp row at default text and grow with larger text. Once the
  Atlas/Calendar switch would leave the title less than its own width, the
  switch moves to a second row under the title. With the header overflows
  gone, a third overflow under them surfaced: the Race Command panel's
  identity column needed 231 dp of its fixed 200 dp at 200%. It is now scaled
  down into the panel only when enlarged text would overflow it, by about 13%
  at 200%. At default text the widget tree is unchanged, and at 130% the
  column already fits. The three failing tests pass. The 200% matrix no
  longer requires a scrollable on `/calendar`, a fixed canvas that scrolls
  only below its 530 dp minimum height. `season_atlas_text_scale_test.dart`
  covers the Atlas and Calendar views and the empty state at 100%, 130% and
  200% on 320 dp and 411 dp in both appearances. All Atlas and Calendar
  goldens at 100% are unchanged.
- **Back from the main tabs.** System Back at the Atlas or Standings root
  switches to Home instead of closing the app, and Back at Home closes it.
  Screens above the shell pop first. Back from Season Atlas opened through
  Circuit Detail's Locate action therefore returns to Home, with the located
  round kept (`primary_back_test.dart`, `circuit_detail_integration_test.dart`).
  The first emulator run showed that `PopScope` alone is not enough on
  Android: the Atlas branch navigator told the engine that Flutter could not
  handle Back, so the system closed the app without asking. The shell now
  answers for the branch away from Home, and a test checks the value sent to
  the engine.
- **Emulator check.** On 2026-12-19 a staging debug build (Pixel-class
  emulator, 1080×2400, 420 dpi) showed the following. Before the fix, Back on
  Atlas closed the app. At 200% text, the title read "Seaso…" with the
  switch crammed beside it, and the panel showed a 20 px overflow stripe.
  After the fix, at 200% in light and dark, the full title sits on the first
  row, the switch is on its own row in both views, and the panel has no
  overflow. At 100% the single-row header matches the approved layout. The
  Back results were:
  - Atlas → Home, Standings → Home, and Home closes the app.
  - Race Weekend → Atlas, Circuit Detail → Race Weekend, driver profile →
    Standings, and Settings → Home.
  - Circuit Detail → Locate in Season Atlas → Back returns to Home, and
    reopening Atlas shows the located round.
- **Backend change kept separate.** The `raceStartTime` summary field
  (`e65525c3`, deployed to staging on 2026-12-16) is proposed on its own in
  `feat/api-race-start-time`. The app treats the field as optional, so this
  integration does not depend on it.

### Open items

- Season Atlas at 200% text with a data notice: the stale or refresh notice
  wraps to about twice the 52 dp the Atlas reserves for it, so it covers the
  first rows of the Calendar view. Recorded for the accessibility validation.
- Race Weekend at 130% text on a 320 dp phone: the title runs under the Track
  and Yours switch, and the programme lines and the build identity are
  shortened. Recorded for the accessibility validation.
- The Season Atlas globe animates continuously, so a settle never completes in
  tests; navigation tests disable animations for `/calendar`. Recorded for
  performance profiling.
- Constructor Profile does not show the season car or logo media for now.
  They may be added in a later phase.
- Spa lap record, UTC race days and English-only country names: see Circuit
  Detail.
- The Primer Settings widgets are still imported by two tests: see Settings.
- Driver Profile does not show a reserve role. Home's GAP and INT labels and
  the capsule's Tables fallback are hard-coded English; the English ARB keys
  for GAP and INT exist but are unused.
- Primer widgets for the former driver, team and circuit screens appear
  unused and are left for a separate clean-up.

### Device walkthrough

A staging debug APK was built from a clean copy of the planned tree, without
the untracked `web/` scaffold, and installed in place on
`GridView_R3_API36_Play` at 1080 × 2400 pixels, 420 dpi and font scale 1.0,
with 0.9 GB free. `pubspec.lock` and `.metadata` match `b01790c6`, and
`flutter pub get` left the lock unchanged.

- Light and dark: Home, Season Atlas (daylight and night globe), Calendar,
  Standings, the Adaptive Capsule, Race Weekend expanded and compact, Driver
  Profile, Constructor Profile, Circuit Detail and Settings matched the
  approved Lab treatments.
- Entry points: capsule to Atlas and Standings; Standings to Driver Profile;
  the Constructor action to Team Details; a Team Details result to its Race
  Weekend session; Home Weekend to Race Weekend; the Race Weekend circuit card
  to Circuit Detail; Locate in Season Atlas; the Settings gear.
- Back restoration: Circuit Detail to Race Weekend, Race Weekend to Team
  Details, Team Details to Driver Details and Driver Details to Standings each
  restored the originating row.
- Shared selection: round 21 chosen on the Atlas rail stayed selected in
  Calendar, and Locate opened Las Vegas.
- Appearance: Dark and Light applied in the open dialog, and System followed
  the device night mode both ways.
- Language: Spanish applied at once, and System default returned to English
  without a restart.
- Offline cold start: Home, Atlas, Standings and Driver Details served saved
  data with their refresh-failure notices. After reconnecting, Try again
  refreshed Home.

The owner's Light appearance and System default language were restored, and
the app was left on Home.

## Assets and Android identity

Home uses the Lab's original generated Miami artwork only for a matching
circuit. The geometric film covers other venues. The Exo 2 variable faces ship
with their SIL Open Font License and a registered licence entry. The Lab
atmosphere shader and radial fallback ship with the foundation. The Lab media
catalog and replay fixtures stay outside the app. Season Atlas bundles the
approved map and circuit assets listed in its integration section.

The existing production application ID and namespace are
`com.sejuma.gridview`. The branch declares `2.1.0+11` in `pubspec.yaml`.
The historical ignored local Gradle file showed `2.1.0` and code `12` before
the debug build. Neither value establishes the highest registered Play version.
The existing release build still reads `android/key.properties` when present.
The review build uses the existing staging debug flavour and Android debug
signing.
