# GridView UI component specification v1

> **Superseded for production media** ([ADR 0032](../adr/0032-season-media-catalog.md), 2026-11-29). Production imagery comes from the season media catalog: real, rights-cleared driver portraits, season cars, constructor logos and circuit layouts. Faceted illustrations are not used in production and are never a fallback. The layout, placement and slot-geometry guidance in this document remains the reference.

**Status** · The Flutter Standings direction is approved for this stage. The [Focal Glow comparison](../../design-exploration/ui-north-star/flutter-pilots/standings-polish/README.md) records the review before the final selector and fallback refinements. [Home V2](../../design-exploration/ui-north-star/concepts/home-v2/home-v2-390x844-dark.png) remains the starting reference for Home at 390 × 844dp on Android.

## Shared identity

**Approved direction and existing contracts.** Keep the GridView mark and wordmark, Archivo, the 12° livery cut, and the four labeled destinations. Use Faceted Minimalism for driver busts and the selected Faceted Realism direction for cars. Keep team color local to the relevant card or row. Derive it from the standing’s season and team association, with a neutral treatment when the association or color is missing.

**Pilot styling.** Use navy for the page, raised graphite for the header and navigation, and steel-blue selection with a lighter edge. In Standings, use Focal Glow behind the illustration with a subtle 12° diagonal cue and a restrained 1dp border. Keep the copy area calmer than the illustration area. Preserve text contrast of at least 4.5:1 and focus contrast of at least 3:1. Selected states and statuses use labels and semantics alongside color.

Start with 16dp screen gutters, 12dp between standings cards, 14–16dp internal padding and the existing 14dp medium radius. Use condensed Archivo for names and headings, tabular numerals for points, ranks and times, and normal width for labels. At default scale, start around 28–38sp for card titles, 22sp for section headings and 13–15sp for metadata. Give the Home feature title room to reach 40–48sp. Allow cards to grow, and use measured wrap or stacked layouts before reducing text or crowding an image. Interactive areas remain at least 48 × 48dp, with visible focus and complete localized labels. [Primer V2 design system](../technical/GridView_Design_System.md)

## Components and ownership

| Component | Flutter approach |
| --- | --- |
| Application header | Reuse the localized title, season and Settings action (no refresh action; pull-to-refresh only) from `HomeHeader` and `StandingsHeader`. A shared visual row is enough if both need it. Home scrolls its header. Standings keeps `PrimerPinnedHeaderLayout` and its short-viewport fallback. Keep stale, failure and fixture notices (no last-check time) where their existing states supply them. |
| Four-tab navigation | Use a shaded steel-blue fill and a 1dp steel-blue outline on the selected 60 × 32dp icon well, keeping the 12° livery cut. The bar uses Primer graphite in Dark and a light neutral in Light. The selected icon stays Chalk in both themes, with a Chalk label in Dark and a Graphite label in Light. Preserve branch restoration and reselection, adaptive labels, focus, selected semantics and Android insets. |
| Championship selector | Use the scoped `GvPrimerSegmentedControl` styling in the Standings header. A recessed track and inset shaded steel-blue fill with a subtle 12° cut mark the active option. The fill and label carry the visual selection. Drivers and Constructors retain accessible selected state and independent scroll positions. |
| Illustrated standings frame | Share the clipped Focal Glow surface, hairline and focusable details link in both card sizes. A small tinted chevron with a subtle rim and shadow marks the action, and the whole card is its interaction target. |
| Featured standings cards | Feature only the first delivered entry in each table, regardless of its official rank. Keep the driver composition near 220dp with a protected leading column and a trailing bust. Keep the constructor composition near 188dp with rank and name at the top, points on the leading side and the car across the lower part. |
| Compact illustrated standings cards | Use the same compact layout for every subsequent entry, including tied or unranked entries. Start at 92dp and allow growth for wrapping and larger text. Keep rank, name, team where applicable, points and status clear of the dedicated trailing illustration slot. Both tiers use `StandingsRowView` formatting and the existing details destination. |
| Featured constructor card | Home composition. Put the title above the large car with rank, points and a Constructors standings action in the footer. Keep the module conditional on the resolved subject and the current Home state. |
| Grand Prix card and compact sessions | Home compositions based on `HomeHero` and `HomeSessionBlock`. Give event name, actionable date or time, round and weekend status priority. Use a smaller trailing circuit slot. Align date, session name and localized time and zone in the rows, preserving the focused row’s state and action. |
| Championship and results summaries | Keep `HomeLeaderCard` and `HomeLatestResultCard` as Home compositions. Use compact aligned leader rows and an event/winner pairing that can stack. Share existing section heading, action, status, and focus primitives. |

## Illustration placement and fallbacks

| Asset | Placement at reference width |
| --- | --- |
| Driver bust | Trail and bottom-align in a stable region. In compact cards, crop the lower torso to keep the head and shoulders visible. Preserve pose and aspect ratio. Name, rank and points stay in their own region. |
| Formula 1 car | Contain the full car in a landscape slot, around 300dp wide in the featured Constructors card and smaller in the compact trailing slot. Preserve wings, wheels and clear spaces between components. Keep the details affordance clear of the subject. The Home feature can use up to 340dp. |
| Circuit layout | Contain the complete lap in a smaller trailing slot near 150–170dp wide. Use the provisional Faceted Track Map style only with verified, versioned geometry when depicting a real venue. Keep event text and action usable on their own. Use the existing localized circuit image label for an informative diagram. |

Keep 5–10% safe margin in masters and preserve true alpha, including internal gaps. Paint the surface and livery in Flutter, place the image above those layers, and keep content and focus above the media clip. Driver and car art beside matching names is decorative for accessibility. Use source proportions and load a suitable `thumbnail`, `card`, `detail` or `hero` variant for measured slot width and device pixel ratio through the existing cache and image pipeline. Name masters by stable entity and context, for example `driver_<id>_<era>_<pose>_v01.png`, `car_<constructor-id>_<season>_<view>_v01.png` and `circuit_<id>_<layout-version>_<view>_v01.png`. Keep trial assets in exploration, and keep approved masters and attribution in the existing publication workflow with immutable output keys. [Asset guide](GridView_Visual_Asset_Art_Direction.md) · [Media architecture](../technical/GridView_Media.md)

**Fallback contract.** Keep rank, delivered order, card tier, card dimensions and action stable through absent, pending, offline and failed artwork. Use the same team-color or neutral Focal Glow surface with lower intensity until an illustration renders. The reserved slot contains decoration only. Match verified owner and era before rendering an asset. Missing team identification uses the existing localized text fallback. Missing geometry uses the no-diagram treatment.

## Information and action contracts

- Preserve Home, Calendar, Standings and Explore under `AppShell`. Keep `/standings` season-agnostic and preserve the explicit same-season routes, selection, scroll restoration and Back behavior. Driver and constructor cards open `RoutePaths.driver` or `RoutePaths.constructor` with the standings season as context. Preserve delivered row order, ties, unranked states, fractional points and provisional indicators through the existing formatters. [Navigation](../technical/GridView_Navigation.md)
- Home keeps its event phase, responsive status copy, freshness, cached data, existing session window and time-zone preferences. The event, focused session and latest result open the corresponding Grand Prix by season and round. Championship summaries retain their existing standings and resolved entity actions. Keep the conditional Upcoming section and Explore shortcuts. The full schedule remains on Grand Prix detail.
- **Home spotlight gap.** `HomeReady.teamLeader` can supply a resolved single constructor leader and points. In the pilot, promote that summary into the featured card and keep the Grand Prix prominent. Keep current tied or unavailable handling. Home V2’s “Leclerc · P3 at Monza” spotlight needs a separate editorial rule and a presentation model that joins a verified classification with the appropriate constructor standing. Defer that behavior pending approval.
- **Media gap.** Standings read models carry no media. Existing entity media is known by stable owner and is opportunistically available from cached detail resources. The new standings and spotlight slots need explicit slot policy and a small local media read before rollout. The existing contract has no season-specific media. Use artwork with verified applicability, and retain the fallback when that association cannot be established. [Media architecture](../technical/GridView_Media.md)

**Unresolved** · Verified circuit layouts, common review fixtures, Light role values and publication clearance. The [implementation plan](GridView_Visual_Implementation_Plan_v1.md) gives each a practical review point.

## Visual evolution decisions (accepted 2026-12-01)

**2026-12-03 scope decision.** External imagery is deferred indefinitely. The
upcoming redesign must be complete with an empty media catalog. References to
photography below describe optional behavior if eligible media is introduced
later. The existing conditional slots and fallbacks remain in place. [Media decision](../adr/0032-season-media-catalog.md#amendment-of-2026-12-03)

> Owner-accepted decisions for the redesign on `design/visual-evolution-v1`. Where they differ from the older pilot guidance above, they take precedence. For example, the functional classification replaces the illustrated compact standings cards. Every rule traces to an owner statement, quoted in the comment beside it. A *why* marked *inferred* is a proposed reason that the owner has not yet confirmed. Shared helpers live in `lib/features/shared/presentation/visual_expression.dart` (`GvExpression`, `GvExpressionType`, `EditorialName`).

**Accepted directions (closed).** These are not reopened and get no broad new alternatives: Driver Standings, Driver Detail, Explore Drivers, the Home championship leaders, Constructor Standings, Explore Teams and Constructor Detail. Further work refines them in place.
<!-- 2026-12-01: "The selected visual direction is accepted ... Do not reopen the overall design direction or generate another broad round of alternatives." -->
<!-- 2026-12-01 (later): "The current visual direction is accepted for: Driver Standings, Driver Detail, Explore Drivers, Home championship leaders, Constructor Standings, Explore Teams, Constructor Detail." -->

### Three expression levels

The levels are one system, not three themes. They share the navy and neutral surfaces, Archivo, the 12° cut and team colour, and differ only in how much of the surface colour and photography may take (`GvExpression.teamMix`).

| Level | Character (owner's words) | Where | Rules |
| --- | --- | --- | --- |
| **Functional** | Precise, neutral, information-dense | Standings classifications, results, sessions, statistics | Neutral panel and hairline rows. Fixed rank and points columns with tabular figures. Team colour appears only as the 12° tick and a small portrait tint. |
| **Discovery** | Photography-led, expressive but controlled | Explore collections, Home leader cards | Authentic photography on a moderated team backdrop (`GvExpression.discovery`) with controlled gradients. Never a full-strength team panel. |
| **Editorial** | Distinctive motorsport compositions with authentic media, strong typography and localised Focal Glow | Entity heroes, standings leaders | Livery palette (`GvExpression.editorial`), a display surname or team name, and a localized Focal Glow behind the subject, never a uniform fill. |
<!-- 2026-12-01: "The three expression levels are accepted: Functional: precise, neutral, information-dense. Discovery: photography-led, expressive but controlled. Editorial: distinctive motorsport compositions with authentic media, strong typography and localised Focal Glow." -->

### Rules

- **Each surface uses its level's colour strength. Full-strength team-colour surfaces are never repeated across a screen.** Collections use the discovery mix.
  Why: *inferred, to confirm.* Eleven saturated panels in a row compete with the photography and with each other.
  <!-- 2026-12-01: "Avoid full-strength team-colour surfaces repeated across the entire screen." -->
- **Compositions follow the asset's real proportions. A car never replaces a portrait in a portrait slot.** Season cars are trimmed side profiles about 4.5 times wider than tall, so they get full-width bands, landscape table slots or a trailing band beside the copy. Portraits get tall trailing slots.
  Why (owner): "Cars have a very different aspect ratio and require an appropriate composition."
  <!-- 2026-12-01: "Do not mechanically substitute a car for the driver portrait." -->
- **A hero is as tall as its subject needs.** The constructor hero is wide and short around the car and is never padded to Driver Detail's height.
  Why: *inferred, to confirm.* Empty glow above a short car reads as missing content.
  <!-- 2026-12-01: "Do not create a tall hero merely to match Driver Detail." -->
- **Missing media gets a compact, deliberate composition, never an empty image area.**
  - Leaders and heroes collapse to their text row.
  - Explore driver tiles show the race number (or the initials) as a large, light numeral in the team tone.
  - A classification drops the car slot when no row has a car, and keeps it on every row when any row has one.
  
  Why: *inferred, to confirm.* Production may run without approved media.
  <!-- 2026-12-01: "Make the no-media leader composition more compact"; "Improve the missing-portrait treatment"; "Compact and deliberate missing-media states." -->
- **The composition adapts before an image is dropped.** At narrow widths and larger text, the steps are:
  1. a smaller image fraction;
  2. a split layout, with the identity on top and the image beside the facts;
  3. a stacked layout.
  
  A portrait is hidden only when the measured copy cannot keep a readable column. Home's image takes the width left after measuring the copy.
  Why: *inferred, to confirm.* The portrait carries the driver's recognisable identity, and the leader portrait disappearing at 320dp at normal text scale was a reported defect.
  <!-- 2026-12-01: "Review why the leader portrait disappears at 320dp under normal text scaling"; "Improve narrow-screen compositions to reduce unnecessary empty space." -->
- **Single-column collections use compact horizontal tiles, not enlarged grid tiles.** The copy is on the leading side and the portrait on the trailing side. The backdrop rises toward the portrait, so the tile shows no panel edge.
  <!-- 2026-12-01: "Avoid excessively tall single-column cards on narrow devices. Explore a compact horizontal adaptive layout when appropriate instead of simply enlarging the grid tiles." -->
- **Accessibility text scaling is never capped to save space.** Fix the layout instead.
  <!-- 2026-12-01: "Fix local layout problems introduced by this task without artificially capping accessibility text scaling." -->
- **Home leaders keep explicit points units and separate entity-detail and standings actions.**
  <!-- 2026-12-01: "Preserve explicit points units and independently accessible entity-detail and standings actions." -->
- **Established elements are preserved.** These are the standings column alignment, portraits, separators and team accents, and Driver Detail's surname hierarchy, background race number and compact no-media layout.
  <!-- 2026-12-01: refinement brief, Driver Standings and Driver Detail sections. -->
- **Image fades dissolve into the card's own tone.** In Light the fade is short and tinted, so it does not veil the subject.
  <!-- 2026-12-01: "Refine the lower portrait fade, particularly in light mode, where it currently looks slightly washed out." -->
- **GridView's design decisions are the primary authority over generic skills.** Impeccable, UI/UX Pro Max, Emil and Unslop support the work. Web-only implementation requirements do not apply to Flutter.
  <!-- 2026-12-01: "Use the project's design decisions as the primary authority. Do not apply web-specific implementation requirements." -->
- **Dense tables use canonical short constructor names.** Standings prefer the season entry's stored short name (`ConstructorStandingEntry.shortDisplayName`). Official season names stay in discovery and detail contexts.
  <!-- 2026-12-01: "Prefer existing canonical short constructor names in standings where available. Preserve official names in appropriate discovery and detail contexts." -->
- **Dark subjects on dark surfaces get a restrained light pool behind them (`CarLightPool`).** Outlines and altered source images are never used.
  <!-- 2026-12-01: "Improve the visibility of dark cars against dark surfaces using restrained background treatment, not artificial outlines or altered source images." -->
- **Neutral descriptive metadata never uses the accent colour.** The accent is reserved for states that need attention; participation spans such as "From season start" use the secondary ink.
  <!-- 2026-12-01: "Neutral descriptive metadata should not look like a warning." -->
- **Line-ups use one consistent driver-name form.** Surnames are used for every member rather than a mix of three-letter codes and full names.
  <!-- 2026-12-01: "Review the inconsistent mixture of three-letter driver codes and full names in the line-up. Prefer consistent, recognisable short driver names where the existing data supports them." -->
- **Circuit layouts keep their own proportions and annotations.** They are never cropped, distorted, recoloured or replaced by generated art, and they keep their season and round association. Where a small slot would make the layout illegible, it is used selectively rather than forced in.
  <!-- 2026-12-01: "Preserve original media proportions. Avoid cropping meaningful track geometry or annotations ... If the same image cannot work effectively in both a small card and a detail screen, use it selectively." -->
- **Not every list entry becomes an illustrated card.** In functional lists only the relevant item (the next or current Grand Prix) carries media.
  <!-- 2026-12-01: "Use circuit media selectively where it improves recognition. Do not force every calendar entry to become a large illustrated card." -->

### Constructor surfaces

| Surface | Level | Composition |
| --- | --- | --- |
| Constructor Standings leader (`ConstructorStandingsCard`) | Editorial | The table's first row, enlarged. Rank, tick and team name lead, and the points sit in the table's points column. The season car spans the full width below on a localized glow. Without a car, the header row stands alone on a quieter glow. |
| Constructor classification (`ConstructorClassificationRow`) | Functional | Neutral panel with Pos / Team / Pts headings. The car takes a landscape slot between the name and the points, sized from the widest name and figure in the table (up to 148dp wide). On narrow rows or at large text it moves under the name. The slot follows the table-level missing-car rule. |
| Explore Teams (`ExploreTeamTile`) | Discovery | Horizontal card. The top carries the name, the official season name, the stable identity after a rebrand and the power unit. The car crosses the full width, followed by the line-up as surnames beside the team tick. An existing logo appears small at the trailing top. Without a car, the card keeps only its copy. |
| Constructor Detail line-up (`TeamLineupRow`) | Functional | A head-and-shoulders portrait tile (season- and team-matched; initials otherwise) joins the existing number, seam, span and role. |
| Constructor Detail hero (`TeamBanner`) | Editorial | The season line, display team name, official name, and pinstripe with stable name and nationality. The car spans the full width on a localized glow, seated on a soft contact shadow, with restrained 12° livery bands behind it. Without a car, the hero is the compact identity block. |

### Calendar, circuit and event surfaces

The circuit and event surfaces share a steel-blue livery tone (`circuitTone`), because circuits have no team colour, and registration marks at the layout bounds.

| Surface | Level | Composition |
| --- | --- | --- |
| Calendar rows (`CalendarEventRow`) | Functional | One neutral panel with hairline separators. A tabular round column, then the name, the dates with the status beside them, and the venue. Completed rounds are never dimmed (XT-2). |
| Calendar relevant round | Functional, emphasised | Its own card that breaks the panel. Round tag and kicker, the name in display type and the venue at full width. The dates and statuses sit beside the round's verified layout. |
| Explore Circuits (`ExploreCircuitTile`) | Discovery | Name, place and lap length beside the season layout in corner marks. At large text the layout moves under the copy at full width. Without a layout, a compact card with the length on the trailing edge. The Grand Prix stays in the spoken label only. |
| Circuit Detail hero (`CircuitSheet`) | Editorial | The permanent identity (name, place) above the season layout at its own 16:9 proportions, captioned with its season as context. Without a layout, the identity block alone. |
| Grand Prix hero (`GrandPrixBand`) | Editorial | Round and season, display name, statuses, dates and location, then the edition layout directly above the circuit link it illustrates. Schedule and results stay functional. |
| Home Next Grand Prix (`HomeHero`) | Editorial | The same surface. The layout takes about 56% of the card beside the dates and action. Without a layout, nothing is reserved. |

### Shared system (round 4, implemented, awaiting owner review)

> "Move forward with shared UI refinement rather than reopening the approved screen designs." The approved compositions are unchanged. The constructor driver participation rows stay at about 84dp ("Do not reduce metadata typography simply to recover the previous height.").

**Surfaces and accent.** `GvAppSurfaces` (`lib/core/theme/gv_app_surfaces.dart`) owns the page, header, panel and link colours, and every screen takes its page colour from it. The Ember / Red Oxide accent is reserved for live state, errors and the mock-data banner. Links, chevron badges, selection and glyphs use the steel link colour. *Why (inferred): the owner asked for a "coherent, premium native Android application, not a generic minimalist interface" and for semantic colours to stay reserved.*

**App bars.** One `GvPrimerAppBar` for the four root screens: the brand mark in the back-button slot, the title, the season, and the settings action on the header surface (refresh is pull-to-refresh only). At large text and narrow widths the mark hides, the title shrinks to fit and the season moves under the row. Detail and Settings bars use the same surface. The Grand Prix detail bar shows "Grand Prix" until the hero's name has scrolled out, then the event name, so the name is never repeated.

**Navigation and selectors: the matte motorsport plate (final, round 5).** The owner chose treatment A: "Select treatment A: Matte plate. Adopt it for both bottom navigation and segmented selectors." The baseline and treatment B are removed from the runtime (`GvNavTreatmentScope` and the review treatments no longer exist; the comparison sheets are archived under the ignored `build/`). The rules below are the explicit decision plus the behaviour the brief required; nothing else is assumed.

- One flat steel plate with the 12° livery cut on restrained surfaces (the shared header surface for the bar, a recessed rail for selectors). The plate **slides** to the chosen destination or option (200 ms, strong ease-out, interruptible; see `GridView_Motion_Spec_v1.md`).
- Bottom navigation: one row only. Labels while they fit (regular, then condensed); otherwise one row of icons with the selected destination named beneath it in full (condensing, then two lines). The inactive destinations are icon-only in that form, so each keeps its accessible name, selected flag, long-press name and a 48dp target. Text is never capped.
- Segmented selectors: equal-width options while the labels fit, otherwise **one horizontally scrolling line**. The selected option is kept centred in view, and a soft fade on an edge that still has options behind it makes the overflow understandable.
- Standard form controls follow convention before motorsport geometry: Settings choices are circular radio buttons (see below). The 12° cut stays on navigation, selection plates and decorative markers.
- *Owner-approved (2026-12-01):* the dark plate is a notch lighter than first reviewed so it keeps a 3:1 contrast against its bar (it measured 1.9:1); icons and labels on it keep at least 4.5:1.

**Shared components.** One chevron badge (`HomeChevron`) for Home and Calendar. `PortraitTile` serves classification rows, line-ups and results. The event and result status mappers live in `primer_status_kinds.dart`. The legacy `gv_*` family is used only by the developer catalogue and tests.

**Session results (Functional).** A winner is a neutral inverted plate with the "Winner" kicker, not orange. Each row carries the team tick, a season-matched portrait tile (initials when none), and aligned timing, gap, points and status. Short names (`shortDisplayName`) apply in compact tables.

**Settings and secondary screens (Functional).** Exclusive choices (language, theme, time display) are circular radio buttons ("Replace the rectangular, angled radio-style marks with recognisable circular radio buttons"): a ring, with a steel dot when selected, keeping the steel accent, the typography, the spacing and the radio semantics the rows already carried. A change of choice gives one light haptic tick. The root keeps the small steel value mark. Data, acknowledgements, about and privacy keep their content, attribution and routes.

**Event consistency.** The Calendar's relevant round uses the same editorial surface as Home and the Grand Prix hero, and its round numerals are slightly stronger (22, weight 580) at the same row height. Postponed events keep their sessions eligible and "Next session" requires a start time (documented policy). The capture showing a postponed event with a highlighted "Next session" came from an inconsistent fixture (event postponed, sessions scheduled), not from the app's logic.

### Large text compositions (round 5)

At 320dp and 200% text the composition adapts rather than the text scale being reduced or capped ("Improve the adaptive composition rather than reducing or capping text scaling"). The rule is the room per unit of text scale (width divided by scale), so every row of a table agrees.

- **Display names** keep their size ladder; once at the floor, the surname is condensed on the width axis (down to `wdth` 62) before it would ever break mid-word. A surname such as "Verstappen" stays whole.
- **Standings driver rows:** full (points beside the name, portrait) above about 270dp of room per unit of scale; points under the name down to about 190; below that the decorative portrait tile goes and the rank column narrows to two figures, so the name and team keep the room.
- **Session Results rows:** below about 200dp of room per unit of scale the portrait tile goes, the rank cell narrows and its numeral shrinks (the winner plate, team mark, name, constructor, timing, gap, points and statuses stay). The accepted winner treatment, team marks and season-correct portraits are unchanged at normal sizes.
- Decorative elements are removed or moved before readability is sacrificed; sporting information and accessible interaction are never removed.

### Global adaptive UI (implemented in round 4, see above)

The original proposal (collapse the header at large text, keep the selector on one line, keep the navigation to one row, measure before stacking) is now implemented through `GvPrimerAppBar`, `GvTreatedSegmented`, `GvTreatedBottomNav` and the `gvPrimerChooseFit` ladder. The pinned-header layout is unchanged.
