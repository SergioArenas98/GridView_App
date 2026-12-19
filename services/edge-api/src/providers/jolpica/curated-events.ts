/**
 * Curated event display names (ADR 0033 D6).
 *
 * The mapping registry resolves an **identity**; it deliberately indexes no
 * display text. The public `GrandPrix.name` still needs a value, and the only
 * admissible source is curated content - never the provider's `raceName`,
 * which is a sponsor-mutable locator component and never public content
 * (ADR 0022 D5, amendment A1).
 *
 * - **Season display names.** A season with an `event-display-names`
 *   document publishes each event under the name that document gives it. The
 *   permanent `eventSlug` is unchanged: round 16 of 2026 is
 *   `bahrain-grand-prix` at Sepang, named "Bahrain Grand Prix in Malaysia".
 * - **The reviewer label.** The event registry's `name` is a reviewer label.
 *   It is used only for a season without a display-name document, which is
 *   what a catalog revision sealed before ADR 0033 D6 carries. The published
 *   2026 set always has one, and the content checks require it to name every
 *   mapped event, so no published name falls back to the label.
 *
 * Cached at module scope on the same terms as the mapping registry: the
 * content is immutable, derived from a reviewed repository change, holds no
 * request state and exposes no mutator.
 */

import eventsRegistry from '../../../../../content/registries/events.json';
import displayNames2026 from '../../../../../content/seasons/2026/event-display-names.json';
import { seasonEventNamesFrom } from '../../contract/event-presentation';

export {
  seasonEventNamesFrom,
  type EventDisplayNameRow,
} from '../../contract/event-presentation';

export type CuratedEventNames = ReadonlyMap<string, string>;

let cached: CuratedEventNames | undefined;

/**
 * The published 2026 `eventSlug` to display-name lookup, from the committed
 * files. The bundled repository default for direct wiring; a run takes its
 * names from its admitted catalog context instead.
 */
export function curatedEventNames(): CuratedEventNames {
  cached ??= seasonEventNamesFrom(
    eventsRegistry.events,
    displayNames2026.events,
  );
  return cached;
}
