# GridView UI component specification

Visual Evolution V1 is the Flutter UI merged in
[PR #122](https://github.com/SergioArenas98/GridView_App/pull/122). This
specification describes the implemented layouts and fallbacks. See the
[design system](../technical/GridView_Design_System.md) for shared roles and
components and the [motion specification](GridView_Motion_Spec_v1.md) for
timings and reduced motion.

## Shared surfaces

The current UI uses Archivo, neutral surfaces, a 12° livery cut and local
team colour. Shared components use three treatments, implemented in
GvExpression and its associated helpers.

| Surface | Presentation |
| --- | --- |
| Functional | Classification tables, results, sessions and facts use neutral surfaces, hairline separators and aligned tabular figures. Team colour is concentrated in the team tick and portrait tint. |
| Discovery | Explore and Home leader summaries use media with moderated team backdrops. Single-column collections use horizontal tiles that adapt to measured space. |
| Editorial | Detail heroes and the first standings row use larger identity typography and a local glow around media. Missing media collapses the composition to its text and identity treatment. |

GvAppSurfaces defines page, header, panel and link colours. Ember and Red Oxide
are used for attention states such as live events, errors and the fixture banner.
Steel accents mark selected states and actions. GvPrimerAppBar serves the four
root sections. When measured space is tight it can hide the mark and move the
season label below the title. Detail and Settings bars share the header surface.
Grand Prix detail shows the event name in the bar after the hero title scrolls
out of view.

## Driver presentation

- Standings feature the first delivered row, then show the classification in
  delivered order with rank, short team name where available, points, status
  and a season-matched portrait tile. Ties, unranked entries and fractional
  points use the existing formatters.
- Explore Drivers uses a tall trailing portrait where space allows. Race number
  or initials give a compact identity when a portrait is absent.
- Driver detail gives the surname the display role, with the race number as a
  background element. With limited room, the layout reduces the image share,
  can split identity from the image and facts, and can stack.
- Home leaders keep explicit points units and separate entity-detail and
  standings actions. The event, session and latest result actions open their
  corresponding Grand Prix by season and round.

## Constructor presentation

- The first standings entry uses a wide car band below the name, rank and
  aligned points. The classification uses canonical short constructor names
  where available and a landscape car slot sized from the table's content.
  It moves below the name when space is constrained. The whole table drops
  that slot when none of its rows has a car.
- Explore Teams shows official season names with stable identity after a
  rebrand, when relevant, and the available power unit and line-up. The car
  spans the card width. An available logo can appear beside the identity.
- Constructor detail places the car on a localized glow below the identity.
  Without a car it uses a compact identity block. A soft light pool supports
  dark cars in dark mode. Line-up rows use surnames and season- and team-matched
  portraits, with initials when a portrait is absent.

## Calendar, circuits and results

- The calendar places its completed and upcoming rows in a neutral list.
  Only the relevant round uses the separate event card with its verified
  layout when available. Home also uses the layout for the featured event.
- Explore Circuits places the layout beside the facts and can stack it below
  the text at large scale. Circuit detail separates permanent circuit identity
  from the season layout. Grand Prix detail places its edition layout above
  the circuit link and keeps the schedule and results in functional rows.
- The results winner treatment uses an inverted neutral plate with a Winner
  label. Rows preserve the available sporting values and status. Decorative
  portrait tiles give way before the name or figures lose room.

## Media and adaptive layout

Portrait slots are tall, car slots are landscape and circuit diagrams preserve
their proportions and annotations. Subject identity, season, team and round
must match the catalog association for the slot. Informative circuit diagrams
have localized labels. Portraits and cars alongside matching text are
decorative. Slot geometry is stable during loading and failure. Surfaces may
choose a compact layout when no relevant asset is available. See the
[media architecture](../technical/GridView_Media.md) for selection, caching,
licensing and publication gates.

Measured layout accounts for available width and platform text scaling. Longer
display surnames can use condensed Archivo down to its width-axis floor. Driver
classification moves points below the name at tight widths, then drops the
decorative portrait and narrows the rank column. Result rows use a similar
fallback. Keep sporting information, complete accessible labels, visible focus
and 48dp touch targets. See the [accessibility contracts](../technical/GridView_Accessibility.md#2a-primer-v2-accessibility-contracts).

[Preferences and Settings](../technical/GridView_Preferences_And_Settings.md#5-settings)
documents the root, radio choices, release history, credits and privacy link.
[Synchronization](../technical/GridView_Synchronization.md#32-what-each-freshness-timestamp-and-notice-means-2026-10-19)
documents freshness notices and pull-to-refresh behavior.
