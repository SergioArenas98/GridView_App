# GridView - Design System

This is the reference for the Flutter UI as implemented after Visual
Evolution V1. It builds on the Primer V2 theme roles in Dark and Light.
The [component specification](../art-direction/GridView_UI_Component_Spec_v1.md)
covers the current screen layouts, and the
[motion specification](../art-direction/GridView_Motion_Spec_v1.md) covers
feedback and transitions.

Start future design work from the app and these implementation references.
Product scope, semantics, data fidelity, localization, performance and
licensing continue to apply when changing the visual treatment.

## 1. Primer V2 principles

- The 12° livery cut appears in selection plates, round blocks and team
  markers. GvLiveryCut is the shared geometry.
- Archivo supplies condensed names, expanded tabular figures and normal-width
  labels. Dark and Light share component structure and use semantic roles.
- Status uses text and shape as well as colour. Known status outlines are
  solid, unknown status outlines are dashed, and Final and Live are filled.
- Missing sporting values are omitted or explicitly marked unknown.
  Interactive UI preserves complete labels, visible focus and 48dp targets.
  See [accessibility](GridView_Accessibility.md).

## 2. Where things live

```text
lib/core/theme/
├── tokens/
│   ├── gv_primer_palette.dart     the 15 Primer primitives (never read by widgets)
│   ├── gv_primer_typography.dart  Archivo style builder
│   ├── gv_primer_layout.dart      gutter 16, radii 8/14/20, 48dp target, rem helpers
│   ├── gv_primer_metrics.dart     outline, ring, backing and focus offsets
│   └── gv_colors*.dart, gv_spacing.dart, ...   legacy tokens (Material layer, catalogue)
├── gv_primer_roles.dart           GvPrimerRoles ThemeExtension (+ context.gvPrimer)
├── gv_primer_role_groups.dart     surface / text / fill / line / state / focus groups
├── gv_primer_components.dart      component roles (nav, selector, chip, notice, ...)
├── gv_primer_effects.dart         brand gradients, Dark band lighting
├── gv_primer_surface.dart         GvPrimerSurface: page, inverse, graphite band, brand
├── gv_primer_system_overlay.dart  status and navigation bar style (XS-35)
├── gv_font_licenses.dart          Archivo OFL registration
├── gridview_theme.dart            buildGridViewDarkTheme() / buildGridViewLightTheme()
└── gv_semantic_colors.dart, gv_text_styles.dart   legacy extensions
lib/core/widgets/gv_primer_*.dart  shared Primer components (§6)
lib/core/widgets/gv_*.dart         legacy components: catalogue only, plus GvRemoteImage
lib/features/shared/presentation/widgets/primer_*.dart   detail-page and pinned-header parts
lib/features/dev/catalogue/        development-only component catalogue
```

## 3. Themes: Dark and Light

- `buildGridViewDarkTheme()` and `buildGridViewLightTheme()` (one builder in
  `gridview_theme.dart`) install the `GvPrimerRoles` extension with the
  Dark and Light roles. Widgets read them through `context.gvPrimer`.
- The theme is a persisted user preference (System, Light, Dark), resolved by
  `MaterialApp.router` as before; see
  [GridView_Preferences_And_Settings.md](GridView_Preferences_And_Settings.md) §3.
- `GvPrimerSystemOverlay` wraps the app in `GridViewApp.builder` and sets the
  system bars from Primer roles: transparent status bar with theme-matched
  icons, navigation bar in the colour of the Primer bottom navigation
  (XS-35).
- **The legacy Material layer still exists** (`ColorScheme`, `TextTheme` and
  component themes built from `GvSemanticColors` / `GvTextStyles`). No
  production screen draws with it any more, but `MaterialApp`, `Scaffold`,
  tooltip and snackbar defaults, the ambient text style (XS-33) and the
  development catalogue still depend on it. Retiring it would change approved
  rendering, so it stays until a dedicated step (SF-19 remainder). New code
  must not read `context.gvColors` or legacy tokens for Primer surfaces.

## 4. Typography: Archivo

- Archivo 2.001, one variable file (`assets/fonts/archivo/Archivo-Variable.ttf`,
  `wght` 100–900, `wdth` 62–125), bundled under the SIL Open Font License 1.1.
  Provenance and checksums: `assets/fonts/archivo/README.md`; the licence is
  registered with `LicenseRegistry` at startup (`gv_font_licenses.dart`).
- Styles come from `GvPrimerTypography.archivo(size, weight, width, ...)`.
  Styles carry the nearest standard `FontWeight` and add an explicit `wght`
  variation only for intermediate weights (650, 750, 820, 830, 850); for those,
  the platform bold-text setting cannot raise the weight.
- Width is part of the hierarchy: expanded tabular figures (round, points,
  times), condensed names, normal-width labels. Long titles and labels use
  measured fits (`GvPrimerFit`: regular, then condensed, then stacked) rather
  than truncation.
- Tests that measure real layout load Archivo (`test/support/primer_fonts.dart`);
  golden tests deliberately keep the Ahem test font (§10).

## 5. Colour and surface roles

The cross-theme tokens are implemented in five layers.

| Layer | Flutter |
|---|---|
| Raw values (15 primitives) | `GvPrimerPalette`, private to the role builders |
| Semantic roles | `GvPrimerRoles.surface` / `.text` / `.fill` |
| Contextual alpha, boundary, focus | `.line`, `.state`, `.focus`, `.teamEdgeFor()` |
| Component roles | `.nav`, `.selector`, `.statusChip`, `.notice`, `.action`, `.skeleton` |
| Decorative effects | `GvPrimerEffects` (brand gradients, Dark band lighting) |

- **Surfaces.** `surface.page`, `band`, `raised`, `nav`, the inverse plane
  and (Light only) `card`. A subtree that sits on a different plane declares
  it with `GvPrimerSurface(kind: page | inverse | graphiteBand | brand)`;
  components read foreground, outline and focus colours from
  `GvPrimerSurface.of(context)` so they adapt to the plane they are on.
- Contextual roles combine primitives and alpha. The roles test checks
  their values and contrast.
- Team accents use teamEdgeFor and GvTeamAccent. Feature layouts can blend
  local backdrops through GvExpression, using season context and a neutral fallback.
- The legacy blue `accentSecondary`, `success`, `warning`, `info`, `stale`
  and `tertiary` roles have no Primer counterpart; Primer carries status by
  outline and word.

## 6. Component architecture

Shared components are **data-agnostic**: they take formatted strings, kinds,
slots and callbacks. They never import DTOs, domain entities, repositories,
Riverpod or Drift; feature code maps its own state onto their inputs (for
example a domain status onto a `GvPrimerChipKind`).

| Family | Components (`lib/core/widgets/`) |
|---|---|
| Geometry and fit | `GvLiveryCut`, `GvPrimerFit`, `GvPrimerOutlinePainter` (solid and dashed) |
| Focus | `GvPrimerFocusTarget`, `GvPrimerFocusRing`, `GvPrimerFocusGeometry` |
| Status | `GvPrimerStatusChip` (`GvPrimerChipKind`, two sizes), `GvPrimerRowStatuses`, `GvPrimerNotice` |
| Navigation and selection | `GvPrimerAppBar`, `GvPrimerBottomNav` (`GvPrimerNavItem`), `GvPrimerSegmentedControl` |
| Editorial rows | `GvPrimerRaceRow`, `GvPrimerResultRow`, `GvPrimerStandingsRow`, row parts (chevron, divider, status label) |
| Facts and figures | `GvPrimerFact`, `GvPrimerFactGrid`, `GvPrimerStat`, `GvPrimerStatStrip` |
| Headings and actions | `GvPrimerSectionTitle`, `GvPrimerButton`, `GvPrimerLinkRow`, `GvPrimerArrowDisc` |
| States | `GvPrimerEmptyState`, `GvPrimerSkeleton`, `GvPrimerLoading` |
| Identity | `GvPrimerTeamMark`, `GvPrimerIcon` / `GvPrimerGlyph` |
| Media | `GvRemoteImage` with `GvImagePlaceholder` (§13) |

Feature-level shared parts (`lib/features/shared/presentation/widgets/`):
`PrimerDetailAppBar` and `PrimerDetailBackButton` (the pinned detail header),
`PrimerDetailNotices`, `PrimerDetailMessage` / `PrimerDetailSkeleton` (full-page
states), `PrimerDetailAbout` and `PrimerPinnedHeaderLayout` (§7).

See the [component specification](../art-direction/GridView_UI_Component_Spec_v1.md)
for current surface compositions and adaptive behavior.

### When a new shared component is justified

Add one only when a visual pattern is reused across features and benefits from
a single accessible implementation. Prefer composing the existing components;
a one-off layout stays in its feature.

## 7. Navigation, layout and responsive behaviour

- **Bottom navigation and selectors.** The navigation bar reserves layout
  space above the system inset. A single steel plate indicates the selected
  destination. The four destinations stay on one row, using regular or
  condensed labels while they fit, then icons with a full selected caption.
  Segmented controls use equal widths when possible and a horizontally
  scrolling row when needed. See [navigation](GridView_Navigation.md#1-shell-and-branches)
  and [motion](../art-direction/GridView_Motion_Spec_v1.md).
- **Pinned headers.** Detail screens (Grand Prix, Driver, Team, Circuit) and
  NotFound pin a `PrimerDetailAppBar`; the Settings screens pin a
  `SettingsAppBar` built on the same `PrimerDetailBackButton`.
  Standings and Explore pin title, season and selector through
  `PrimerPinnedHeaderLayout`: the header stays pinned while it leaves the list
  at least 96dp (two targets); on a shorter viewport the whole page scrolls so
  content stays reachable (GI-10). Status captions and notices scroll with the
  content instead of being pinned (SF-1). Calendar pins its title and season
  and places the list once per branch session.
- **Gutters and widths.** 16dp screen gutter (`GvPrimerLayout.gutter`).
  Shared text-relative geometry uses the platform scaler. Lists switch to
  narrow layouts based on their measured container width.
- **Large text.** Widget tests cover 390dp at 100% and 320dp at 200%
  across Dark and Light and English and Spanish. Where a block is taller than the space
  between the pinned header and the navigation, it is reachable line by line
  (`test/support/reachability.dart`), and keyboard focus reveals its top
  (XS-34).

## 8. Accessibility and focus contracts

Summary; the evidence and limitations are in
[GridView_Accessibility.md](GridView_Accessibility.md) §2a and §4.

- Every interactive element has a hit area of at least 48 × 48dp
  (`GvPrimerLayout.minTarget`), even when the visible control is smaller.
- Focus is shown by a 2px ring painted above the element, never clipped, in
  the colour defined per surface (Ember on Dark page, Graphite on Light page,
  Chalk on oxide; a 5px backing band in Light where the ring crosses a
  surface edge). Geometry per component is in `GvPrimerFocusGeometry`.
- Enter and Space activate every focus target; traversal follows reading
  order, with the pinned header and the list as separate traversal groups.
- Screen and section titles are headings; one live region per page state
  (loading, error, notice), never merged with the message below it.
- Status words are always present; outlines and colour never carry meaning
  alone. Computed contrast: text ≥ 4.5:1, labels on fills ≥ 4.5:1, focus rings
  and solid status outlines ≥ 3:1. Recorded exception: the Dark segmented
  slab against its container is 2.47:1, accepted as a limit with the bold
  label and selected semantics carrying the state.
- These are Flutter-semantics (Level 1) results from `flutter_tester`.
  TalkBack, Switch Access and physical-device validation of Primer V2 have not
  been performed.

## 9. Implementing or changing a screen

1. Use the existing implementation and the [product flows](../product/GridView_App_Flow.md)
   to identify the screen's data, state and navigation contracts.
2. Compose shared components and semantic roles where they fit. Keep feature
   mapping outside theme and widget primitives and keep one-off layouts local.
3. Preserve formatted sporting values, explicit unknowns, English and Spanish
   copy, and touch and keyboard accessibility. Verify narrow widths, short
   viewports and large text using Archivo where measurement matters.
4. Use the canonical Linux procedure for golden changes. Update the descriptions
   and tests for any behavior that changes.

## 10. Visual verification

See the [testing guide](../testing/README.md#canonical-goldens-primer-v2) for
the six suites, 85 Linux goldens and the zero-drift freshness gate. Goldens use
Ahem. Layout tests load Archivo where real text measurements matter.

## 11. Known limitations

Device validation of Android font scaling, screen readers, Switch Access,
keyboard and D-pad focus and system bars is tracked in
[accessibility](GridView_Accessibility.md). The ambient Material layer still
provides inherited defaults, including 0.25px letter spacing. Invalid Grand
Prix recovery can leave a stale router URI (NF-04, [navigation](GridView_Navigation.md)).
The provider's non-commercial licensing terms remain applicable.
[ADR 0019](../adr/0019-formula-one-provider-legal-gate.md)

## 12. Legacy components and the development catalogue

The pre-Primer components (`GvAppBar`, buttons, cards, `GvSectionHeader`,
`GvSegmentedControl`, rows, skeleton blocks, states, `GvStatusChip`,
`GvAdContainer`) are no longer used by any production screen. They remain for
the development catalogue and are covered by five design-system goldens.
`GvBottomNav`, the screen and entity-detail scaffolds, the old Calendar and
Grand Prix widgets and the Settings rows were removed. The Phase 7 refinements
to the legacy rows are recorded in this document's Git history.

`ComponentCatalogueScreen` is a development-only gallery of every component
and its states (legacy and Primer, Dark and Light, long text, large text,
narrow width). It is **unreachable in production**: `open()` refuses to
navigate in production, and only non-production builds show its entry
(Settings → Developer → Component catalogue).

`GvAdContainer` is catalogue-only. Advertising is not retained for v1
([ADR 0018](../adr/0018-advertising-not-retained-for-v1.md)): no advertising
or consent SDK is packaged and no production route constructs it.

## 13. Media policy

Feature selectors resolve a matching catalog association before requesting a
variant. GvRemoteImage receives rendering inputs and preserves the reserved
geometry during loading or failure. A surface can instead select a compact
composition when its association has no usable image. Driver and car imagery
beside matching names is decorative. Circuit diagrams carry their localized
label. Credits for locally persisted media appear in App information.

See [component layouts](../art-direction/GridView_UI_Component_Spec_v1.md#media-and-adaptive-layout)
and [selection, caching and publication](GridView_Media.md) for the full contracts.

## 14. Rules

- Use named theme and layout tokens for shared colours, spacing and radii.
- No API, DTO, repository or controller imports in `lib/core/theme` or
  `lib/core/widgets`.
- No ad, Firebase, Worker, Drift or provider dependency in design-system code.
- Never mix legacy and Primer roles inside one component.
- The production `applicationId` (`com.sejuma.gridview`) and Android signing
  are never changed by design-system work.
