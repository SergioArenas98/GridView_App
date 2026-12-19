/**
 * Test support for the R0 parity suites after ADR 0033 D4 and D6.
 *
 * The bundled set now carries venue zones and season display names; a
 * catalog revision sealed before them (R0, P0) publishes its own sealed
 * presentation instead: every zone and date null, and round 16 under the
 * registry label. These helpers state that difference exactly, so the rest of
 * a parity comparison can stay exact.
 */

/**
 * An output with the D4/D6 presentation neutralized: event zones and dates,
 * the season's date span, the round 16 display name, the projection's
 * presentation keys, and the values derived from them. The parity harnesses
 * publish their baseline in bundled mode, so a run whose presentation differs
 * records a calendar change: `sourceUpdatedAt` and the publication and
 * calendar digests move with it.
 */
export function withoutPresentation<T>(output: T): T {
  return JSON.parse(JSON.stringify(output), (key, value: unknown) => {
    if (
      key === 'sourceUpdatedAt' ||
      key === 'digest' ||
      key === 'observedRevision' ||
      key === 'venueTimezones' ||
      key === 'eventDisplayNames'
    )
      return undefined;
    if (value === 'Bahrain Grand Prix in Malaysia') return 'Bahrain Grand Prix';
    if (value && typeof value === 'object' && !Array.isArray(value)) {
      const record = value as Record<string, unknown>;
      if ('timezone' in record || 'roundCount' in record)
        return {
          ...record,
          ...('timezone' in record ? { timezone: null } : {}),
          startDate: null,
          endDate: null,
        };
    }
    return value;
  }) as T;
}

interface CalendarEvent {
  readonly eventSlug: string;
  readonly name: string;
  readonly timezone: string | null;
}

/** The season calendar of a parity output's published documents. */
export function calendarOf(output: {
  readonly documents: readonly unknown[];
}): readonly CalendarEvent[] {
  const document = output.documents.find((d) =>
    Array.isArray((d as { data?: { calendar?: unknown } }).data?.calendar),
  ) as { data: { calendar: CalendarEvent[] } } | undefined;
  if (document === undefined) throw new Error('no calendar document');
  return document.data.calendar;
}

/**
 * Asserts the one intended difference: the R0 run publishes no zone and the
 * registry label for round 16, and the bundled run publishes both.
 */
export function presentationOf(output: {
  readonly documents: readonly unknown[];
}): { zoned: number; round16: string | undefined; events: number } {
  const calendar = calendarOf(output);
  return {
    zoned: calendar.filter((e) => e.timezone !== null).length,
    round16: calendar.find((e) => e.eventSlug === 'bahrain-grand-prix')?.name,
    events: calendar.length,
  };
}
