/**
 * Curated venue time zones (ADR 0033 D4).
 *
 * - **A venue property.** Each circuit in the published registry may carry a
 *   manually curated IANA zone. It is never inferred from a country,
 *   coordinates or an offset (Domain Model §5.3).
 * - **Published through the event.** Season assembly copies a circuit's zone
 *   into `GrandPrix.timezone`. The public `Circuit` does not expose it, so
 *   the curated circuit profile deliberately leaves it out.
 * - **Absent means absent.** A circuit without a zone has no entry here, and
 *   its events publish `timezone`, `startDate` and `endDate` as `null`.
 *
 * At run time the lookup comes from the pinned catalog revision's sealed
 * circuit registry; `curatedVenueTimezones` is the bundled repository
 * default for direct test wiring, as `curatedEventNames` is.
 */

import circuitsRegistry from '../../../../../content/registries/circuits.json';
import { isIanaTimezone } from '../../contract/event-presentation';

export { isIanaTimezone } from '../../contract/event-presentation';

/** Canonical circuit id to its curated IANA zone. */
export type CuratedVenueTimezones = ReadonlyMap<string, string>;

/**
 * The zones of the curated rows that carry one. A row's zone that is present
 * but not a known IANA name fails closed: it is a content defect the
 * validators exist to stop, never a value to skip.
 */
export function venueTimezonesFrom(
  rows: readonly { readonly id: string; readonly timezone?: unknown }[],
): Map<string, string> {
  const zones = new Map<string, string>();
  for (const row of rows) {
    if (row.timezone === undefined || row.timezone === null) continue;
    if (!isIanaTimezone(row.timezone))
      throw new RangeError('invalid-venue-timezone');
    zones.set(row.id, row.timezone);
  }
  return zones;
}

let cached: CuratedVenueTimezones | undefined;

/** The curated venue zones, from the committed published registry. */
export function curatedVenueTimezones(): CuratedVenueTimezones {
  cached ??= venueTimezonesFrom(
    (circuitsRegistry as { circuits: { id: string; timezone?: unknown }[] })
      .circuits,
  );
  return cached;
}
