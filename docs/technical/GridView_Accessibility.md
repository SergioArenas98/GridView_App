# GridView - Accessibility

## Document information

- Product: GridView
- Document type: Accessibility evidence and status (implementation)
- Status: **Phase 8C-3 automated hardening implemented; one populated TalkBack
  review executed; further manual screen-reader polish deferred by product
  decision.** No accessibility certification is claimed.
- **Primer V2 (2026-11-22):** every production screen was re-implemented in
  Primer V2 with its own accessibility contracts, recorded in §2a. Those
  contracts are proven at Level 1 (Flutter semantics, `flutter_tester`) only;
  no TalkBack, Switch Access or physical-device pass has been made on the
  Primer V2 screens. The §3 review and the §4 findings were made on the
  pre-Primer interface; §4 notes which components the migration replaced.
- Related documents:
  - `GridView_TRD.md` §28 (accessibility requirements)
  - `GridView_Design_System.md` (component-level semantics)
  - `GridView_Implementation_Plan.md` §13.7 (Phase 8 accessibility tasks)
  - `../testing/README.md` (the automated suites themselves)
- Document date: 2026-08-17

---

## 1. Status and scope

Phase 8C-3 accessibility hardening is **implemented**, and the automated
baseline it produced is **retained** as part of the ordinary quality suite. It
is not a one-off audit: every assertion below runs on every change.

One **populated** Android TalkBack review was performed, on the dedicated
`gv_phase8c2_verify` emulator against public staging data, with a person
listening to real spoken output. It found several screen-reader polish issues,
which are recorded in §4 and are **not fixed**.

After that review, further manual accessibility polish is **deferred**. This is
a change in project prioritisation, not a claim that the findings were resolved
or that they never existed. Manual TalkBack validation is **no longer a Phase 8
engineering exit criterion** (§5).

**No accessibility certification is claimed**, and none has been sought.

### 1.1 The three evidence levels

These are kept apart everywhere in this document, because conflating them is how
an accessibility claim becomes untrue:

| Level | What it is | What it can prove |
|---|---|---|
| **1 — Flutter semantics** | `flutter_test` assertions over the rendered semantics tree | What the framework exposes, and how widgets respond to input. **Never** what a screen reader says. |
| **2 — Android platform** | The accessibility node tree and events observed through the platform bridge on a device | What a screen reader is *given*. **Never** what it spoke. |
| **3 — Human-heard** | A person listening to TalkBack and reporting what they heard | What was actually spoken. Nothing else establishes this. |

A clean Level 1 or Level 2 result is not evidence of Level 3, and no statement
in this repository may be upgraded across these boundaries.

---

## 2. Implemented automated baseline (retained)

The suites are described in `../testing/README.md`; this is what they cover, not
a restatement of each test.

**State and announcement semantics**

- Loading: one live region and one localized announcement per loading frame,
  however many skeleton shapes it wraps; the shapes themselves contribute no
  semantics and the wrapper changes no size.
- Error and empty states: one text-carrying live region and a heading title
  each.
- Offline/stale notice: the message carried on exactly **one** semantics node
  per notice instance, asserted by an occurrence counter that counts repeats
  *within* a merged label as well as across nodes.
- Home module states: the `resolving`, `unavailable` and `available-empty`
  distinctions are asserted separately, so a neutral in-flight state is never
  announced as an assertion about stored data.

**Interaction**

- Touch targets: primary destinations at least 48 dp, re-asserted under 200%
  text.
- Keyboard-capable bottom navigation and segmented controls: traversal, Enter,
  Space and the standard `ActivateIntent` / `ButtonActivateIntent`; pointer
  behaviour preserved; a focus ring present only while focus is.
- Reduced motion: the segmented control completing its selection change in the
  first frame under `MediaQuery.disableAnimationsOf`, with a non-vacuity guard
  proving it still animates without the flag; and reduced motion delivered to
  the live screens that own a segmented control.

**Naming and structure**

- Settings rows: label and current value composed into one focus stop.
- Loading buttons: a localized state name at every reachable loading call site.
- Screen-level semantics and reading order for **19 screen families**, read
  through `debugListChildrenInOrder(traversalOrder)` rather than a naive tree
  walk, as ordered landmarks rather than a whole-tree snapshot.
- Semantic flags: button, selected, checked-in-a-mutually-exclusive-group,
  heading, live region, informative image and decorative image.
- Identifier suppression: sentinel identifiers and URLs injected into Home,
  Calendar, Standings, Settings and the three detail screens, asserted to reach
  neither rendered text nor an accessibility label.

**Localization, scale and theme**

- English and Spanish throughout.
- 200% text across the complete `{320, 390} × {EN, ES} × {dark, light}` product
  for Home, Standings, Settings and driver detail, plus a documented pairwise
  set covering every width, locale and theme for the other fifteen families.
  Per cell: no overflow, important labels still present, primary destinations
  still at least 48 dp, content still scrollable.
- Contrast: an explicitly enumerated, curated set of semantic pairings is
  asserted in **both** themes — primary, secondary and muted text against each
  surface they are drawn on; the status accents used as text; the reserved and
  decorative accents against their non-text floors; disabled text, dividers and
  surface-role separation; and the contrast-safe foreground against every team
  colour. The set mixes pairings the current interface uses with reserved roles
  that have no call site yet, and it is **not** an exhaustive cross-product of
  all 21 semantic colours.

### 2.1 Retained counts

| Suite | Passing |
|---|---|
| `test/a11y` | **111** |
| Full suite | **1977** |
| Golden suites (five) | **71**, zero drift |

These prove the Flutter semantics and interaction layer. **They do not prove
spoken behaviour**, and no count above should be cited as evidence that a screen
reader behaves correctly.

The table records the Phase 8C-3 baseline. At the end of the Primer V2
migration (2026-11-22) the full Flutter suite was 3,445 passed and 1 skipped on
the canonical Linux platform, with 90 goldens in six suites and zero drift; the
`test/a11y` suite is retained and runs in it. The same limit applies to those
numbers.

## 2a. Primer V2 accessibility contracts

The Primer V2 screens add the contracts below on top of the §2 baseline. Each
is asserted by the screen's Primer test file (`test/screens/*_primer_test.dart`,
`test/app/*_primer_test.dart`, `test/design_system/primer_*_test.dart`); the
per-screen detail is in
[GridView_Primer_V2_Theme_Foundation.md](GridView_Primer_V2_Theme_Foundation.md).
**Evidence level: 1 only.** Every statement here was verified with
`flutter_tester` semantics, geometry and key events, plus Chrome measurements of
the approved prototypes. None was verified with TalkBack, Switch Access, a
hardware keyboard on a device, or Android font scaling on a phone (backlog
XS-02, XS-05, XS-16).

- **Targets.** Every interactive element has a hit area of at least 48 × 48dp
  (`GvPrimerLayout.minTarget`), including the Back button, navigation tabs,
  segmented options, rows, link rows and team links. Two actions in one row
  are separate targets, never nested.
- **Headings.** The pinned screen title and every section title expose
  heading semantics. Full-page states (loading, not found, error) have one
  heading.
- **Live regions.** Each page state has exactly one live region: the loading
  announcement, the empty or error title, or the status notice
  (`GvPrimerNotice`). The message under a title is its own node and is neither
  a heading nor a live region (GPD-13, NF-6). Failed preference writes
  announce through the Primer snackbar in a live region.
- **Keyboard focus.** `GvPrimerFocusTarget` draws a 2px ring above the element,
  never clipped by an ancestor, with no layout change and no animation. Ring
  colour depends on the surface: Ember on the Dark page, Graphite on the Light
  page, Chalk on oxide; in Light a 5px band of the host surface backs the ring
  where it crosses an edge. Enter and Space activate. Traversal follows
  reading order; pinned headers and lists are separate traversal groups, and
  a focused block taller than its viewport is scrolled so its top and ring
  are visible (XS-34). Navigation tab rings sit 2px inside the tab, so they
  are 100% visible in every measured case. In Settings, keyboard and system
  Back restore focus to the originating row; touch does not move focus.
- **Text scaling.** Text scales with the platform text scaler, including
  Android's non-linear curve. Display figures are capped where the
  specification caps them. Every screen is tested in Dark and Light × English
  and Spanish × 390dp @100% and 320dp @200%, for no overflow, no clipped or
  mid-word-broken text and 48dp targets. Long titles use a measured fit
  (condensed, then stacked) instead of truncation. Blocks taller than the
  visible area are reachable line by line.
- **Navigation labels.** The four destinations always show their full label
  under the icon, with `selected` semantics on the current tab. At large text
  the bar becomes a 2 × 2 grid (155dp at 320dp @200%, owner-approved) instead
  of capping or truncating the labels.
- **Meaning without colour.** Status is a word plus an outline pattern (solid
  known, dashed unknown, filled Final and Live); the selected state also
  changes label weight and exposes `selected` or `checked`.
- **Contrast** (computed WCAG ratios, alpha composited in sRGB, in
  `test/design_system/primer_roles_test.dart`): text ≥ 4.5:1, labels on fills
  ≥ 4.5:1, focus rings and solid status outlines ≥ 3:1; navigation focus ring
  against its surroundings at least 7.70:1 (Dark) and 17.05:1 (Light).
  **Recorded exception:** the Dark segmented-control slab is 2.47:1 against
  its container. It is accepted as a limit, not a compliance claim: the bold
  label and `selected` semantics carry the state.
- **System bars.** `GvPrimerSystemOverlay` requests theme-matched status-bar
  icons and a navigation-bar colour equal to the Primer navigation in every
  environment (XS-35). Widget tests verify the request only; actual rendering
  on Android 14 and on 15+ edge-to-edge is unverified.

Known Primer V2 limitations: the ambient 0.25px letter spacing (XS-33); the
2 × 2 navigation takes 155dp at 320dp @200%, so lists keep less vertical space
(content stays reachable); the device checks listed above. Open items are
tracked in
[`DESIGN-BACKLOG.md`](../../design-exploration/prototypes/primer-v2/DESIGN-BACKLOG.md).

---

## 3. Device and TalkBack evidence

One populated review, 2026-08-17.

| Aspect | Detail |
|---|---|
| Device | Dedicated `gv_phase8c2_verify` emulator, Android 16 / API 36, x86_64 |
| Isolation | Zero accounts, zero third-party packages before and after |
| Application | Staging **debug** build, application ID `com.sejuma.gridview.staging` |
| Data | Public staging API over ordinary `GET` synchronization; no administrative route, no Worker write |
| Screen reader | Real TalkBack, bound with spoken feedback |
| Coverage | Home, Calendar, Grand Prix detail, both Standings tables, all three Explore collections, the driver/team/circuit details, Settings and its seven sub-screens, bottom navigation and segmented controls |
| Locales | English and Spanish |
| Scale | Font scale 1.0 / 1.3 / 2.0; native display density and one larger display size |
| Motion | All three Android animation scales at zero |
| Human evidence | A person listened to TalkBack and reported what was spoken |
| Restoration | Every changed setting restored; settings snapshot compared identical; staging package uninstalled; AVD powered off without saving a snapshot |

The physical reference handset was **not** used for any accessibility check, and
no accessibility setting was changed on it.

Raw device identifiers, dumps, screenshots, logs and temporary scripts were kept
outside the repository and are **not** retained here. This document keeps the
conclusions, not the evidence files.

### 3.1 What the populated review established positively

Confirmed at Level 3 unless noted:

- Heading navigation works: TalkBack's heading jump reaches section headers,
  confirming the Level 1 `header: true` evidence carries through to the platform.
- Numbers read naturally in both locales, including the decimal comma in Spanish
  (`210.5 points` / `210,5 puntos`).
- The stale notice is **not** re-announced on scroll, and the loading state does
  **not** chatter.
- Roles and states are correct at Level 2: preference options are radio buttons
  with the checked state set; navigating rows are buttons; the current bottom-nav
  destination and the current segment both expose `selected`.
- Reading order matches visual order on every screen inspected.
- No identifier, slug or URL leaked into any label.
- At 1.3× and 2.0× text, and at a larger display size, every expected node
  survived with no zero-size and no off-screen geometry; content that no longer
  fits stays reachable by scrolling.
- Reduced motion does not prevent navigation or leave an intermediate state.
- State transitions behave correctly at Level 2: a first-load error offers a
  labelled recoverable retry, retry reaches populated content leaving no stale
  error node, and an offline relaunch renders cached content with exactly one
  notice on Home.

---

## 4. Known non-blocking accessibility limitations

**None of the following is fixed.** They are recorded as known product debt
under the priority decision in §5. No document may describe them as fixed,
passed or not reproduced.

Common rationale for "not a Phase 8 blocker", **for §4.1 to §4.10**: each
affects only how a screen reader narrates an already-correct screen. None
changes what is displayed, none affects the ordinary touchscreen flow, and none
touches application stability, data integrity, security or release
configuration.

**§4.11 is different in kind** and is listed apart from the human-heard
findings: it is a visible contrast shortfall established by source inspection
and deterministic token calculation, not by a screen-reader pass. It does change
what is displayed, so it carries its own rationale rather than the common one
above.

**Primer V2 note (2026-11-22).** These findings were made on the pre-Primer
interface, and the human-heard ones have **not** been re-tested since. The
migration replaced some of the components involved; that is recorded here
without changing any item's status:

- §4.1: the Primer Settings choice screens drop the `", Selected"` suffix and
  carry the state in the `checked` flag only (SF-6); asserted at Level 1 in
  `test/screens/settings_primer_test.dart`. That test was retired with the
  Red Horizon Settings integration (2026-12-18); the choices now render as
  Material radio dialogs, and both assertions return with the deferred
  accessibility validation.
- §4.5: the Settings screens now restore keyboard focus to the originating
  row after keyboard or system Back; asserted at Level 1 only, and only for
  Settings.
- §4.11: no production screen uses the legacy `GvSegmentedControl` any more;
  Standings and Explore use `GvPrimerSegmentedControl`, whose selected label
  on the oxide slab is covered by the ≥ 4.5:1 label-on-fill assertion. The
  legacy control and its 3.55:1 pairing remain in the development catalogue
  only.

### 4.1 Selected Settings options can announce the selected state twice

- **Observed.** A selected preference option carries the state in the semantics
  flags (`checked` and `selected`) **and** as a `", Selected"` suffix composed
  into its label, so the platform's own announcement and the suffix can both be
  spoken. Affects Language, Theme and Time display, in English and Spanish
  (`", Seleccionado"`).
- **Evidence level.** Level 2 (both the flags and the suffix present on the same
  node) and **Level 3** (heard twice).
- **Why not a blocker.** The option, its name and its state are all conveyed;
  the state is simply conveyed twice.
- **Suggested correction.** The state flags already satisfy the original
  requirement that selection is never conveyed by the radio glyph alone, so the
  composed suffix is redundant. Removing it touches one shared widget, one call
  site, and the assertion in `test/settings/settings_widget_test.dart` that
  currently requires the label to contain the state word — which must be changed
  first, as a failing test.

### 4.2 Grand Prix detail can announce the same stale sentence twice

- **Observed.** The screen renders two freshness notices — one for the Grand
  Prix detail resource, one for the race-results resource. Each is structurally
  correct and carries its message on exactly one node, and the two scopes are
  deliberate because the resources synchronize independently. But when **both**
  are stale at once they render the **same** sentence, so the identical text is
  announced twice with nothing distinguishing which resource it refers to. When
  the resources *fail* rather than go stale, the copy already differs and reads
  correctly.
- **Evidence level.** Level 2 (two nodes, identical text, reproduced
  deterministically) and **Level 3** (heard twice).
- **Why not a blocker.** Both notices are true; the wording is ambiguous rather
  than wrong, and the state itself is correctly surfaced.
- **Suggested correction.** Scope the copy, so the results-section notice names
  what is stale. This is copy and localization, not structure; the two-scope
  design should be preserved. A test asserting that no two live-region notices
  on one screen carry the same string would pin it.

### 4.3 Home championship-leader cards repeat the section title

- **Observed.** The section header and the card's own composed label both emit
  the championship title, and they merge into a single node whose label states it
  twice in succession, before the driver or team name and points.
- **Evidence level.** Level 2 (doubled inside one node) and **Level 3** (heard
  twice in one announcement).
- **Why not a blocker.** All the information is present and correctly ordered.
- **Suggested correction.** Let the section header own the title and drop it from
  the card's label composition. The existing Home widget-test assertion that one
  label contains the title *and* the name *and* the points must be re-expressed
  first, as a failing test.

### 4.4 Privacy and legal announces the screen title twice consecutively

- **Observed.** The screen title and the leading text of its first content group
  are the same string, and they are announced one after the other during ordinary
  traversal.
- **Evidence level.** Level 2 (same string on two nodes) and **Level 3** (heard
  twice, consecutively).
- **Why not a blocker.** Redundant narration of a correct screen.
- **Suggested correction.** Semantics and copy only: either drop the inner
  section title, since the screen title already names the screen, or give the
  section a distinct name describing what it actually lists.

### 4.5 Focus is not restored to the originating row after back

- **Observed.** Opening a Settings sub-screen from its row and returning with
  Android back places accessibility focus at the **top of Settings** rather than
  back on the row that was opened. The screen itself restores correctly — the
  platform node list after returning is identical to before.
- **Evidence level.** Level 2 for the screen restoration; **Level 3** for the
  focus placement.
- **Why not a blocker.** Navigation and state are correct; this costs a
  screen-reader user extra traversal, and touchscreen users are unaffected.
- **Suggested correction.** Restore accessibility focus to the originating row on
  pop, for the navigation patterns where the design expects restoration.

### 4.6 Enter did not activate the focused control in one human test

- **Observed.** With a keyboard, **Space** activated the focused control and
  **Enter** did not, in a single human test. This **conflicts with the automated
  widget evidence**, which asserts that both Enter and Space activate the bottom
  navigation and the segmented control.
- **Evidence level.** **Level 3, once, not repeated.** Level 2 could not
  corroborate it: accessibility focus location is not observable through the
  tooling used, so it is not certain which control was focused at the time.
- **Why not a blocker.** Pointer activation — the ordinary interaction — works,
  and the automated coverage for both keys remains green.
- **Suggested correction.** Repeat the check once with the focused control
  visually confirmed, before treating it as settled. If it reproduces, it is a
  real platform-level divergence from the widget tests and worth investigating;
  if it does not, this entry should be closed as a mis-scoped observation.

### 4.7 Explore rows expose terse numerical copy

- **Observed.** An Explore row announces position and points as bare numbers
  joined by a separator, for example `1 · 210.5`, while the equivalent Standings
  row spells them out as `Position 1, …, 210.5 points`.
- **Evidence level.** Level 2. Not heard.
- **Why not a blocker.** The entity name and team are announced correctly; only
  the trailing statistics are terse.
- **Suggested correction.** Compose the Explore row's semantic label from the
  same spelled-out position and points helpers Standings already uses, so the two
  surfaces narrate consistently.

### 4.8 Empty-state spoken behaviour rests on automated evidence

- **Observed.** No naturally populated empty-state transition was reachable:
  staging exposes no empty collection, and manufacturing one would have required
  altering Worker data or adding a fixture, neither of which was permitted or
  appropriate.
- **Evidence level.** Level 1 only.
- **Why not a blocker.** The empty state's semantics are asserted automatically
  (one live region, one heading title), and an empty collection is a rare state.
- **Suggested correction.** Re-check when a naturally empty response exists, or
  during a dedicated accessibility-hardening pass.

### 4.9 Heading metadata is not observable at the platform level

- **Observed.** `uiautomator`'s dump format carries **no** heading attribute at
  all, so heading exposure can never be evidenced from it. This is a tooling
  limit, not a finding — an early reading that suggested headings were missing
  was a tool artifact and is corrected here.
- **Evidence level.** Heading behaviour rests on **source** (`header: true` on
  the section header, the error and empty states, the three detail screens and
  Home), **Level 1** (`test/a11y/screen_semantics_test.dart`) and the **Level 3**
  heading-navigation observation in §3.1.
- **Why not a blocker.** Headings are set and were confirmed reachable by ear.
- **Suggested correction.** None required. Any future platform-level heading
  evidence needs an accessibility service or an equivalent tool, not
  `uiautomator`.

### 4.10 Development-only catalogue semantics are inconsistent

- **Observed.** The build-environment badge announces its label and its visible
  text as a duplicate pair and is not localized, and the Developer section header
  is folded into its row's label instead of being its own node.
- **Evidence level.** Level 2.
- **Why not a blocker.** Both surfaces are development-only and are **not
  reachable in a production build**.
- **Suggested correction.** Fold into any future development-catalogue tidy-up.
  Not worth a dedicated change.

### 4.11 The selected segmented-control label misses AA in the dark theme

The only finding in this section that is **visual rather than spoken**, and the
only one established without a device.

- **Component.** The selected option of `GvSegmentedControl`
  (`lib/core/widgets/gv_segmented_control.dart`) — the championship switch on
  Standings and the collection switch on Explore.
- **Observed.** The selected option fills with `accentPrimary` and draws its
  label in `onAccentPrimary` at **14 px, weight 700**. Under WCAG 2.1 that is
  small text (large text starts at 18.66 px bold), so the applicable threshold
  is **4.5:1**.

  | Palette | Foreground on fill | Ratio | 4.5:1 |
  |---|---|---:|---|
  | Dark | `#FFFFFF` on `#FF3B30` | **3.55:1** | **not met** |
  | Light | `#FFFFFF` on `#C62719` | 5.67:1 | met |

- **Evidence.** Source inspection of the widget and the palette tokens, plus a
  deterministic WCAG relative-luminance calculation over those token values.
  **Not** a screen-reader observation and **not** a device finding, so it sits
  outside the Level 1/2/3 ladder in §1.1.
- **Why the suite is green.** `test/design_system/theme_contrast_test.dart`
  asserts `onAccentPrimary` on `accentPrimary` at the **3:1 non-text floor**,
  which is the correct threshold for the decorative use that test was written
  for (bars, icons, selection indicators). No assertion covers the same pair as
  small text, so the shortfall passes. The test is not wrong; the coverage is
  incomplete.
- **Provenance.** **Pre-existing.** The fill token, label token, font size and
  weight are identical on `master`; Phase 8C-3 reflowed this widget for keyboard
  focus and reduced motion without touching them. This limitation is recorded,
  not introduced, here.
- **Why not a blocker.** Accepted as non-blocking accessibility debt under the
  product-priority decision in §5.1: the control remains fully operable, its
  label is legible and its selected state is conveyed by fill, weight and the
  `selected` semantics flag rather than by contrast alone. It is a real WCAG AA
  shortfall for one component in one palette, and **no WCAG compliance is
  claimed for it**.
- **Suggested correction — deferred, not authorized in this pass.** Fill the
  selected option with an AA-compliant role instead of the decorative red;
  `accentPrimaryStrong` is the smallest likely candidate, since the filled
  primary button already uses it for small text and it measures 4.83:1 with
  white in the dark palette (in the light palette it already *is*
  `accentPrimary`, so nothing changes there). That change must arrive with a
  component-specific 4.5:1 assertion for this pairing, and with the affected
  canonical goldens regenerated and reviewed through the Linux-owned process.

---

## 5. Deferred manual work

The following are **no longer required for Phase 8 engineering closure**. They
are retained as optional later work, not deleted:

- Repeating the entire TalkBack screen inventory after every semantics
  adjustment.
- Manual Switch Access certification.
- Exhaustive keyboard testing across every screen.
- A second human-heard validation pass for the known duplicate announcements in
  §4.
- Formal accessibility certification.

### 5.1 The product-priority decision, recorded

GridView retains a strong **automated** accessibility baseline for v1. The
semantic labels, touch-target checks, contrast checks, text-scale matrices,
reduced-motion behaviour and screen-level semantics tests all remain part of the
quality suite and must not be removed, weakened or disabled.

The populated TalkBack review did its job: it found several genuine
screen-reader polish issues that no automated test could have found. Those
issues do not affect ordinary touchscreen flows, application stability, data
integrity, security or release configuration.

Further manual screen-reader refinement is **deferred because it is not a current
product priority**, and development continues elsewhere. The findings remain
visible in §4 and may be addressed before a later major release, in a dedicated
accessibility-hardening pass, or in response to user feedback.

### 5.2 When manual accessibility testing should be reopened

- A user reports an accessibility problem.
- Navigation or semantic architecture changes materially.
- A major release is being prepared.
- Google Play's pre-launch report identifies a severe issue (§6).

---

## 6. Release interpretation

Google Play's pre-launch report may still surface accessibility warnings. They
**should be reviewed during release preparation**.

They are **not** treated as automatic engineering blockers. A pre-launch
accessibility warning is escalated when it:

- prevents a core flow from completing;
- hides content the user needs;
- creates an unusable touchscreen interaction; or
- reveals a broader functional regression.

The known findings in §4 do **not** meet that threshold: each affects narration
of a screen that is otherwise complete, correctly ordered and fully operable by
touch.

Nothing here should be read as Google Play having reviewed or approved
GridView's accessibility state, and **no accessibility certification is
claimed**.
