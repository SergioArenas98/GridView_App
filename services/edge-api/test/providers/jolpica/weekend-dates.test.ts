/**
 * ADR 0033 D4 and D5: the venue zone and the weekend dates derived from the
 * session instants in that zone, or all three `null` without a curated zone.
 */
import { describe, expect, it } from 'vitest';
import { decodeSeasonCalendar } from '../../../src/providers/jolpica/calendar-payload';
import { normalizeSeasonCalendar } from '../../../src/providers/jolpica/calendar-normalizer';
import { curatedEventNames } from '../../../src/providers/jolpica/curated-events';
import {
  curatedVenueTimezones,
  isIanaTimezone,
  venueTimezonesFrom,
} from '../../../src/providers/jolpica/venue-timezones';
import {
  localCalendarDate,
  weekendDates,
} from '../../../src/contract/event-presentation';
import { providerMappingRegistry } from '../../../src/providers/mappings';
import type { GrandPrix } from '../../../src/contract/types';
import {
  envelope,
  LIMIT,
  race,
  sprintWeekend,
  standardWeekend,
  type RaceFixture,
} from './support';

/**
 * Round 21 at Las Vegas: every session starts in the evening, Pacific time,
 * so every UTC date is one day later than the local date. Instants as in the
 * 2026 calendar: Thursday practice to the Saturday-night race.
 */
const lasVegasWeekend: RaceFixture = {
  round: '21',
  raceName: 'Las Vegas Grand Prix',
  circuitId: 'vegas',
  date: '2026-11-22',
  time: '04:00:00Z',
  blocks: {
    FirstPractice: { date: '2026-11-20', time: '00:30:00Z' },
    SecondPractice: { date: '2026-11-20', time: '04:00:00Z' },
    ThirdPractice: { date: '2026-11-21', time: '00:30:00Z' },
    Qualifying: { date: '2026-11-21', time: '04:00:00Z' },
  },
};

/**
 * Melbourne the other way round: a first practice at 10:30 local on Friday
 * is still Thursday in UTC.
 */
const earlyMelbourneWeekend: RaceFixture = {
  ...standardWeekend,
  blocks: {
    ...standardWeekend.blocks,
    FirstPractice: { date: '2026-03-05', time: '23:30:00Z' },
  },
};

function normalized(
  fixtures: readonly RaceFixture[],
  zones: ReadonlyMap<string, string> = curatedVenueTimezones(),
): GrandPrix[] {
  const decoded = decodeSeasonCalendar(
    envelope(fixtures.map(race)),
    2026,
    LIMIT,
  );
  if (!decoded.ok) throw new Error('fixture did not decode');
  const result = normalizeSeasonCalendar(
    decoded.races,
    2026,
    providerMappingRegistry(),
    curatedEventNames(),
    zones,
  );
  if (!result.ok) throw new Error('fixture did not normalize');
  return [...result.events];
}

describe('weekend dates from sessions (ADR 0033 D5)', () => {
  it('spans a standard weekend from first practice to the race, in venue time', () => {
    const [event] = normalized([standardWeekend]);
    expect(event?.format).toBe('standard');
    expect(event?.timezone).toBe('Australia/Melbourne');
    // FP1 2026-03-06T01:30Z is 12:30 AEDT; the race 04:00Z is 15:00 AEDT.
    expect([event?.startDate, event?.endDate]).toEqual([
      '2026-03-06',
      '2026-03-08',
    ]);
  });

  it('spans a sprint weekend from first practice to the race, in venue time', () => {
    const [event] = normalized([sprintWeekend]);
    expect(event?.format).toBe('sprint');
    expect(event?.timezone).toBe('Asia/Shanghai');
    expect([event?.startDate, event?.endDate]).toEqual([
      '2026-03-13',
      '2026-03-15',
    ]);
  });

  it('uses the local date when the venue is behind UTC and sessions cross midnight UTC', () => {
    const [event] = normalized([lasVegasWeekend]);
    expect(event?.timezone).toBe('America/Los_Angeles');
    // In UTC this weekend runs 2026-11-20 to 2026-11-22; locally it is
    // Thursday 16:30 PST to Saturday 20:00 PST.
    expect([event?.startDate, event?.endDate]).toEqual([
      '2026-11-19',
      '2026-11-21',
    ]);
    expect(event?.sessions.at(-1)?.startTime).toBe('2026-11-22T04:00:00Z');
  });

  it('uses the local date when the venue is ahead of UTC and sessions cross midnight UTC', () => {
    const [event] = normalized([earlyMelbourneWeekend]);
    // FP1 2026-03-05T23:30Z is Friday 10:30 AEDT, not Thursday.
    expect(event?.startDate).toBe('2026-03-06');
    expect(event?.endDate).toBe('2026-03-08');
  });

  it('publishes no zone and no dates for a venue without a curated zone', () => {
    const [event] = normalized(
      [standardWeekend, sprintWeekend],
      new Map([['shanghai', 'Asia/Shanghai']]),
    );
    expect(event?.circuitId).toBe('albert-park');
    expect([event?.timezone, event?.startDate, event?.endDate]).toEqual([
      null,
      null,
      null,
    ]);
  });

  it('takes the earliest and latest instants whatever the session order, and never reads session end times', () => {
    expect(
      weekendDates(
        [
          { startTime: '2026-11-22T04:00:00Z' },
          { startTime: null },
          { startTime: '2026-11-20T00:30:00Z' },
          { startTime: '2026-11-21T04:00:00Z' },
        ],
        'America/Los_Angeles',
      ),
    ).toEqual({ startDate: '2026-11-19', endDate: '2026-11-21' });
    expect(weekendDates([], 'Asia/Tokyo')).toEqual({
      startDate: null,
      endDate: null,
    });
    expect(weekendDates([{ startTime: null }], 'Asia/Tokyo')).toEqual({
      startDate: null,
      endDate: null,
    });
    expect(weekendDates([{ startTime: '2026-03-08T04:00:00Z' }], null)).toEqual(
      { startDate: null, endDate: null },
    );
  });

  it('follows the IANA rules across a daylight-saving change', () => {
    // Europe moved to summer time at 01:00Z on 2026-03-29: 23:30Z on the 28th
    // is 23:30 GMT, and 23:30Z on the 29th is 00:30 BST on the 30th.
    expect(localCalendarDate('2026-03-28T23:30:00Z', 'Europe/London')).toBe(
      '2026-03-28',
    );
    expect(localCalendarDate('2026-03-29T23:30:00Z', 'Europe/London')).toBe(
      '2026-03-30',
    );
    expect(() => localCalendarDate('not-an-instant', 'Europe/London')).toThrow(
      RangeError,
    );
  });
});

describe('curated venue zones (ADR 0033 D4)', () => {
  it('admits only known Area/Location IANA names', () => {
    for (const zone of [
      'Asia/Kuala_Lumpur',
      'America/Los_Angeles',
      'America/Argentina/Buenos_Aires',
      'Europe/Monaco',
    ])
      expect(isIanaTimezone(zone), zone).toBe(true);
    for (const zone of [
      'UTC',
      'GMT',
      'Etc/GMT+8',
      '+08:00',
      'MYT',
      'asia/kuala_lumpur',
      'Asia/Atlantis',
      'Mars/Olympus_Mons',
      '',
      null,
      8,
    ])
      expect(isIanaTimezone(zone), String(zone)).toBe(false);
  });

  it('fails closed on a present zone that is not a known IANA name', () => {
    expect(
      venueTimezonesFrom([
        { id: 'a', timezone: 'Asia/Tokyo' },
        { id: 'b' },
        { id: 'c', timezone: null },
      ]),
    ).toEqual(new Map([['a', 'Asia/Tokyo']]));
    expect(() =>
      venueTimezonesFrom([{ id: 'a', timezone: 'Asia/Atlantis' }]),
    ).toThrow(RangeError);
  });
});
