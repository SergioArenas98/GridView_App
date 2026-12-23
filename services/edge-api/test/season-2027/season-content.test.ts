/**
 * The new-season content builder (`scripts/identity/season-content.mjs`), run
 * on the pinned 2026 Jolpica values as if they were a new season, and on a
 * changed copy of them shaped like a 2027 calendar. The command and the real
 * base import are in `season-content-import.test.ts`.
 */
import { describe, expect, it } from 'vitest';

import { approvalList } from '../../scripts/identity/season-content-rules.mjs';
import {
  as2027,
  build,
  driver,
  evidenceOf,
  mappings2026,
  pinned,
  registries,
  type Documents,
  type Values,
} from './season-content-support';

describe('the 2026 capture as if it were a new season', () => {
  it('links every mapped driver with the facts Jolpica states', () => {
    const result = build();
    const { drivers, questions } = result.plan;
    expect(questions).toEqual([]);
    expect(drivers.changed).toEqual([]);
    expect(drivers.absent).toEqual([]);
    const known = mappings2026.filter(
      (m) => m.source === 'jolpica' && m.entity === 'driver',
    );
    expect(
      drivers.returning.map((d) => [d.driverId, d.gridviewId]).sort(),
    ).toEqual(known.map((m) => [m.providerValue, m.gridviewId]).sort());
    const { identities } = evidenceOf(result);
    for (const d of drivers.returning) {
      const { givenName, familyName, dateOfBirth } = driver(pinned, d.driverId);
      expect(
        identities.find((r) => r.providerValue === d.driverId)!.observedDriver,
      ).toEqual({ givenName, familyName, dateOfBirth });
    }
  });

  it('keeps new drivers unlinked, acknowledged and listed apart', () => {
    const result = build();
    const rookies = [
      'freddie_slater',
      'gabriele_mini',
      'nikola_tsolov',
      'vandoorne',
    ];
    expect(result.plan.drivers.rookies.map((d) => d.driverId).sort()).toEqual(
      rookies,
    );
    const { identities, acknowledgedUnmapped } = evidenceOf(result);
    expect(acknowledgedUnmapped.map((r) => r.providerValue).sort()).toEqual(
      rookies,
    );
    for (const id of rookies)
      expect(identities.find((r) => r.providerValue === id)).not.toHaveProperty(
        'observedDriver',
      );
  });

  it('gives every team, circuit and round the 2026 target', () => {
    const targets = (rows: Record<string, unknown>[]) =>
      rows
        .filter((m) => m.source === 'jolpica')
        .map((m) => JSON.stringify([m.entity, m.providerValue, m.gridviewId]))
        .sort();
    const documents = build().documents as Documents;
    expect(
      targets(
        documents['provider-mappings']!.mappings as Record<string, unknown>[],
      ),
    ).toEqual(targets(mappings2026));
    expect(documents).not.toHaveProperty('circuit-registry');
    expect(documents).not.toHaveProperty('event-registry');
  });
});

describe('a season that differs from the last one', () => {
  it('adds the staged circuits and events it uses, with Jolpica facts', () => {
    const result = build(as2027);
    expect(result.plan.questions).toEqual([]);
    expect(result.plan.drivers.absent).toEqual([
      { driverId: 'bottas', gridviewId: 'valtteri-bottas' },
    ]);
    expect(result.plan.addedEvents!.map((e) => e.id)).toEqual([
      'portuguese-grand-prix',
      'turkish-grand-prix',
    ]);
    expect(result.plan.addedCircuits).toEqual([
      expect.objectContaining({
        id: 'bahrain-international',
        name: 'Bahrain International Circuit',
        timezone: 'Asia/Bahrain',
        locality: 'Sakhir',
        countryCode: 'BH',
        latitude: 26.0325,
        firstGrandPrixYear: 2004,
      }),
      expect.objectContaining({ id: 'portimao', timezone: 'Europe/Lisbon' }),
      expect.objectContaining({
        id: 'istanbul-park',
        timezone: 'Europe/Istanbul',
      }),
    ]);
    // Bahrain moved venue: the same event, now at its own circuit.
    expect(result.plan.events[15]).toMatchObject({
      gridviewId: 'bahrain-grand-prix',
      circuitId: 'bahrain',
    });
    const circuits = (result.documents as Documents)['circuit-registry']!
      .circuits as unknown[];
    expect(circuits.slice(0, -3)).toEqual(registries.circuits.circuits);
  });

  it.each([
    ['givenName', 'Maximilian'],
    ['familyName', 'VERSTAPPEN'],
    ['dateOfBirth', '1997-09-29'],
    ['dateOfBirth', undefined],
  ])('does not link a driver whose %s became %s', (field, value) => {
    const result = build((v) => {
      driver(v, 'max_verstappen')[field] = value as string;
    });
    expect(result.plan.drivers.changed).toEqual([
      {
        driverId: 'max_verstappen',
        gridviewId: 'max-verstappen',
        differences: [
          expect.objectContaining({ field, jolpica: value ?? null }),
        ],
      },
    ]);
    expect(evidenceOf(result).acknowledgedUnmapped).toContainEqual(
      expect.objectContaining({
        providerValue: 'max_verstappen',
        reason: 'identity-pending-curation-review',
      }),
    );
  });

  it('warns when a new driver may be a person already reviewed', () => {
    const result = build((v) => {
      driver(v, 'perez').driverId = 'sergio_perez';
    });
    expect(
      result.plan.drivers.rookies.find((d) => d.driverId === 'sergio_perez')!
        .possiblePeople,
    ).toEqual(['sergio-perez']);
  });

  it('asks about an unknown team, circuit or race name, and builds nothing', () => {
    const change = (v: Values) => {
      v.constructors[0]!.constructorId = 'new_team';
      v.circuits.push({
        circuitId: 'kyalami',
        circuitName: 'Kyalami',
        lat: '-25.99',
        long: '28.07',
        locality: 'Midrand',
        country: 'South Africa',
      });
      v.races[2]!.raceName = 'Grand Prix of Japan';
    };
    const result = build(change);
    expect(result.documents).toBeNull();
    expect(result.plan.questions.map((q) => [q.entity, q.key])).toEqual([
      ['constructor', 'new_team'],
      ['circuit', 'kyalami'],
      ['event', '3'],
    ]);
    const list = approvalList(result, {
      source: pinned.source,
      digest: null,
      rehearsal: false,
    });
    expect(list).toContain('Decide first (3)');
    expect(list).not.toContain('Approving this list');
    // An answer settles its question, and only with a reviewed id.
    const answered = build(change, {
      decisions: { events: { '3': 'japanese-grand-prix' } },
    });
    expect(answered.plan.questions).toHaveLength(2);
    expect(answered.plan.events[2]!.basis).toBe('your decision');
    expect(() =>
      build(change, { decisions: { events: { '3': 'invented' } } }),
    ).toThrow(/not a reviewed id/);
    expect(() =>
      build(change, { decisions: { events: { '99': 'japanese-grand-prix' } } }),
    ).toThrow(/unknown round/);
  });

  it('refuses inconsistent input', () => {
    expect(() =>
      build((v) => {
        v.races[1]!.raceName = v.races[0]!.raceName!;
      }),
    ).toThrow(/both target/);
    expect(() =>
      build((v) => {
        v.drivers.push({ ...v.drivers[0]! });
      }),
    ).toThrow(/not unique/);
    expect(() => build(undefined, { earlier: [] })).toThrow(/earlier/);
    const conflicting = {
      source: 'jolpica',
      entity: 'driver',
      providerValue: 'norris',
      gridviewId: 'oscar-piastri',
    };
    expect(() =>
      build(undefined, {
        earlier: [
          { season: 2026, mappings: mappings2026 },
          { season: 2025, mappings: [conflicting] },
        ],
      }),
    ).toThrow(/two earlier targets/);
  });
});
