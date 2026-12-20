import { compareUtf8 } from '../../publication/canonical/ordering';
import {
  isIanaTimezone,
  type EventDisplayNameRow,
} from '../../contract/event-presentation';
import { requireCatalog, type Document } from './model';
import { records } from './sources';

/**
 * Season presentation content read from a revision's sealed source documents
 * (ADR 0033 D4, D6): venue zones from the circuit registry, and a season's
 * event display names from its `event-display-names` document.
 *
 * Both live in the sealed documents, not in the snapshot's circuit and event
 * profiles, so the profiles keep their sealed shape and every revision sealed
 * before these fields existed (R0, P0, R2) still verifies unchanged. Those
 * revisions carry no zone and no display-name document: both readers then
 * return nothing, and the season projection omits both keys, so its hash is
 * unchanged too.
 */

export interface VenueTimezoneRow {
  readonly circuitId: string;
  readonly timezone: string;
}

/** Every curated venue zone, ordered by circuit id. Fails closed on an invalid zone. */
export function venueTimezoneRows(
  documents: readonly Document[],
): VenueTimezoneRow[] {
  const rows: VenueTimezoneRow[] = [];
  for (const document of documents.filter((d) => d.kind === 'circuit-registry'))
    for (const row of records(document.circuits)) {
      if (row.timezone === undefined || row.timezone === null) continue;
      requireCatalog(
        typeof row.id === 'string' && isIanaTimezone(row.timezone),
        'venue-timezone',
      );
      rows.push({ circuitId: row.id, timezone: row.timezone });
    }
  return rows.sort((a, b) => compareUtf8(a.circuitId, b.circuitId));
}

/**
 * One season's display names ordered by event slug, or `null` when the
 * documents hold no display-name document for that season.
 */
export function eventDisplayNameRows(
  documents: readonly Document[],
  season: number,
): EventDisplayNameRow[] | null {
  const scoped = documents.filter(
    (d) => d.kind === 'event-display-names' && d.season === season,
  );
  if (scoped.length === 0) return null;
  requireCatalog(scoped.length === 1, 'event-display-names-season');
  const rows = records(scoped[0]!.events).map((row) => {
    requireCatalog(
      typeof row.eventSlug === 'string' && typeof row.name === 'string',
      'event-display-name',
    );
    return { eventSlug: row.eventSlug, name: row.name };
  });
  requireCatalog(
    new Set(rows.map((r) => r.eventSlug)).size === rows.length,
    'event-display-name-duplicate',
  );
  return rows.sort((a, b) => compareUtf8(a.eventSlug, b.eventSlug));
}
