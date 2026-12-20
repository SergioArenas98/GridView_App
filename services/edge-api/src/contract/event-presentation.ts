/**
 * Provider-neutral rules for how a Grand Prix is presented (ADR 0033 D4-D6):
 * the venue zone check, the weekend dates derived from session instants in
 * that zone, and which name a season publishes for an event.
 *
 * Shared by the Jolpica calendar normalizer, the identity catalog and the
 * ingest check, so the three can never disagree. Pure: no provider, content
 * file or clock is read here.
 */

/**
 * The Area/Location shape of a canonical IANA name, in canonical case. It
 * excludes `UTC`, offsets, abbreviations and `Etc/` zones, which describe an
 * offset rather than a venue. The same pattern is the content schema's
 * `ianaTimezone`.
 */
const zoneShape =
  /^(Africa|America|Antarctica|Asia|Atlantic|Australia|Europe|Indian|Pacific)\/[A-Z][A-Za-z_-]*(\/[A-Z][A-Za-z_-]*)?$/;

/**
 * Whether a value is an IANA zone name of the venue shape that this runtime's
 * time-zone database knows.
 */
export function isIanaTimezone(value: unknown): value is string {
  if (typeof value !== 'string' || value.length > 64 || !zoneShape.test(value))
    return false;
  try {
    new Intl.DateTimeFormat('en-US', { timeZone: value });
    return true;
  } catch {
    return false;
  }
}

/** One season's display-name row, as the published document holds it. */
export interface EventDisplayNameRow {
  readonly eventSlug: string;
  readonly name: string;
}

/**
 * The names one season publishes (ADR 0033 D6): its display names when it has
 * a display-name document (`displayNames` not null), otherwise the event
 * registry's reviewer labels. Only a catalog revision sealed before D6 has no
 * such document; the published content checks require it to name every
 * mapped event, so no published name falls back to a reviewer label.
 */
export function seasonEventNamesFrom(
  registryEvents: readonly { readonly id: string; readonly name: string }[],
  displayNames: readonly EventDisplayNameRow[] | null,
): Map<string, string> {
  if (displayNames === null)
    return new Map(registryEvents.map((event) => [event.id, event.name]));
  return new Map(displayNames.map((row) => [row.eventSlug, row.name]));
}

/**
 * Weekend dates from session instants and a curated venue zone (ADR 0033
 * D5, refining ADR 0022 A8).
 *
 * - `startDate` is the venue-local calendar date of the earliest session
 *   start, and `endDate` that of the latest session start.
 * - Without a zone both stay `null`: a date is never guessed from UTC.
 * - Nothing is manufactured. Both inputs are already published evidence: the
 *   provider's session instants and the curated zone. Session `endTime` stays
 *   `null`, so the last session's start, not its end, bounds the weekend.
 *
 * Instants are the fixed-width `YYYY-MM-DDTHH:MM:SSZ` UTC form the calendar
 * normalizer emits, for which byte order and time order coincide, so the
 * earliest and latest are found without parsing. Only the date conversion
 * reads the IANA database, through `Intl`.
 */
export interface WeekendDates {
  readonly startDate: string | null;
  readonly endDate: string | null;
}

const noDates: WeekendDates = Object.freeze({ startDate: null, endDate: null });

const formatters = new Map<string, Intl.DateTimeFormat>();

function formatterFor(timeZone: string): Intl.DateTimeFormat {
  let formatter = formatters.get(timeZone);
  if (formatter === undefined) {
    // Throws RangeError for a zone the runtime does not know. Callers admit
    // only validated zones, so a throw here is a defect, never data.
    formatter = new Intl.DateTimeFormat('en-US', {
      timeZone,
      calendar: 'gregory',
      numberingSystem: 'latn',
      year: 'numeric',
      month: '2-digit',
      day: '2-digit',
    });
    formatters.set(timeZone, formatter);
  }
  return formatter;
}

/** The `YYYY-MM-DD` calendar date of a UTC instant in an IANA zone. */
export function localCalendarDate(instant: string, timeZone: string): string {
  const millis = Date.parse(instant);
  if (Number.isNaN(millis)) throw new RangeError('invalid-instant');
  const parts = formatterFor(timeZone).formatToParts(millis);
  const part = (type: Intl.DateTimeFormatPartTypes) =>
    parts.find((p) => p.type === type)?.value ?? '';
  const date = `${part('year').padStart(4, '0')}-${part('month')}-${part('day')}`;
  if (!/^\d{4}-\d{2}-\d{2}$/.test(date)) throw new RangeError('invalid-date');
  return date;
}

/**
 * The weekend's dates from its sessions' start instants, or both `null` when
 * there is no zone or no timed session.
 */
export function weekendDates(
  sessions: readonly { readonly startTime: string | null }[],
  timeZone: string | null,
): WeekendDates {
  if (timeZone === null) return noDates;
  const starts = sessions
    .map((session) => session.startTime)
    .filter((start): start is string => start !== null);
  if (starts.length === 0) return noDates;
  let earliest = starts[0]!;
  let latest = starts[0]!;
  for (const start of starts) {
    if (start < earliest) earliest = start;
    if (start > latest) latest = start;
  }
  return {
    startDate: localCalendarDate(earliest, timeZone),
    endDate: localCalendarDate(latest, timeZone),
  };
}
