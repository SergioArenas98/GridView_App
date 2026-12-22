import { describe, expect, it } from 'vitest';

import { canonicalJson } from '../../src/ingest/canonical-json';
import {
  MockFormulaOneProvider,
  mockSeasons,
  shiftedToSeason,
} from '../../src/providers/mock/mock-provider';
import { FixedClock } from '../../src/runtime/clock';
import { generateSnapshotSet } from '../../src/snapshots/generator';
import { runtimeSnapshotValidator } from '../../src/validation/snapshot-validator';

const clock = new FixedClock(new Date('2027-07-20T12:00:00.000Z'));
const jobs = ['season-calendar'] as const;

describe('mock provider season 2027', () => {
  it('answers 2026 and 2027 only', async () => {
    const provider = new MockFormulaOneProvider({ clock });
    expect(mockSeasons).toEqual([2026, 2027]);
    await expect(
      provider.fetchSeasonSource(2028, [...jobs]),
    ).rejects.toMatchObject({
      category: 'season-not-supported',
    });
  });

  it('moves every season-scoped value to 2027 and nothing else', async () => {
    const provider = new MockFormulaOneProvider({ clock });
    const source = await provider.fetchSeasonSource(2027, [...jobs]);
    expect(source.season).toBe(2027);
    expect(source.seasonLabel).toBe(
      '2027 FIA Formula One World Championship (mock)',
    );
    const seasonal = JSON.stringify([
      source.calendar,
      source.results,
      source.sprintResults,
      source.driverEntries,
      source.constructorEntries,
      source.driverStandings,
      source.constructorStandings,
    ]);
    expect(seasonal).not.toContain('2026-');
    expect(seasonal).not.toContain('"season":2026');
    expect(source.calendar.every((event) => event.season === 2027)).toBe(true);
    expect(source.calendar.every((event) => event.id.startsWith('2027-'))).toBe(
      true,
    );
  });

  it('generates a 2027 snapshot set that validates', async () => {
    const provider = new MockFormulaOneProvider({ clock });
    const source = await provider.fetchSeasonSource(2027, [...jobs]);
    const set = generateSnapshotSet(source, clock.now().toISOString(), 'v');
    expect(set.documents.length).toBeGreaterThan(20);
    for (const document of set.documents) {
      expect(runtimeSnapshotValidator.validate(document)).toEqual([]);
    }
  });

  it('leaves the 2026 source as it was', async () => {
    const provider = new MockFormulaOneProvider({ clock });
    const source = await provider.fetchSeasonSource(2026, [...jobs]);
    expect(shiftedToSeason(source, 2026)).toBe(source);
    expect(source.seasonLabel).toBe(
      '2026 FIA Formula One World Championship (mock)',
    );
    expect(canonicalJson(source as never)).not.toContain('2027-');
  });
});
