/**
 * 2027 plan step 7: content/seasons/2027/ exists as an empty, unreviewed
 * scaffold, and stays inert: it is not bundled, so no catalog, mapping,
 * display name, publication metadata or bootstrap season reads it.
 */
import { readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';

import { describe, expect, it } from 'vitest';

import {
  bootstrapSeason,
  bundledSeasons,
  seasonalFileNames,
} from '../../src/content/bundled-seasons';
import { publishedSourceSpec } from '../../src/identity/catalog/source-layouts';
import { curatedSeasons } from '../../src/sync/coordinated/outcome/metadata';

const dir = join(__dirname, '../../../../content/seasons/2027');
const read = (name: string) =>
  JSON.parse(readFileSync(join(dir, name), 'utf8')) as Record<string, unknown>;

const registry = (name: string) =>
  JSON.parse(
    readFileSync(
      join(__dirname, '../../../../content/registries', name),
      'utf8',
    ),
  ) as {
    status: string;
    circuits?: Record<string, unknown>[];
    events?: Record<string, unknown>[];
  };

describe('the staged 2027 registry identities', () => {
  const circuits = registry('circuits.development.json');
  const events = registry('events.development.json');

  it('closes the Bahrain and Saudi gaps and adds the returning venues', () => {
    expect(circuits.circuits!.map((row) => row.id)).toEqual([
      'bahrain-international',
      'portimao',
      'istanbul-park',
    ]);
    expect(events.events!.map((row) => row.id)).toEqual([
      'saudi-arabian-grand-prix',
      'portuguese-grand-prix',
      'turkish-grand-prix',
    ]);
  });

  it('carries only manual fields: nothing Jolpica provides is filled in', () => {
    for (const row of circuits.circuits!) {
      expect(Object.keys(row).sort()).toEqual([
        'countryCode',
        'id',
        'name',
        'provenance',
      ]);
      expect(row.provenance).toEqual({ name: 'manual', countryCode: 'manual' });
    }
  });

  it('is unpublished and never repeats a published id', () => {
    for (const [staged, published, key] of [
      [circuits, registry('circuits.json'), 'circuits'],
      [events, registry('events.json'), 'events'],
    ] as const) {
      expect(staged.status).toBe('development');
      const ids = new Set(published[key]!.map((row) => row.id));
      for (const row of staged[key]!) expect(ids.has(row.id)).toBe(false);
    }
    expect(Object.keys(publishedSourceSpec).join()).not.toContain(
      '.development.',
    );
  });
});

describe('the templates for the manual 2027 fields', () => {
  type Row = Record<string, unknown>;
  const repoFile = (path: string) =>
    JSON.parse(
      readFileSync(join(__dirname, '../../../..', path), 'utf8'),
    ) as Record<'entries' | 'circuits' | 'constructors', Row[]>;
  const folder = 'docs/operations/season-2027-content';

  it('cover every published team and staged circuit, all still empty', () => {
    const teams = repoFile('content/registries/constructors.json').constructors;
    expect(
      repoFile(`${folder}/constructor-entries.template.json`).entries,
    ).toEqual(
      teams.map(({ id }) => ({
        id: `2027-${String(id)}`,
        season: 2027,
        constructorId: id,
        fullName: null,
        shortName: null,
        colorPrimary: null,
        powerUnit: null,
        base: null,
        chassis: null,
      })),
    );
    expect(repoFile(`${folder}/circuits.template.json`).circuits).toEqual(
      registry('circuits.development.json').circuits!.map(({ id }) => ({
        id,
        lengthMeters: null,
        lapRecord: { driverId: null, timeMillis: null, year: null },
        source: null,
      })),
    );
  });
});

describe('the 2027 scaffold', () => {
  it('holds metadata and empty mappings, evidence and entries', () => {
    expect(readdirSync(dir).sort()).toEqual(
      [
        'constructor-entries.json',
        'driver-entries.json',
        'provider-evidence.json',
        'provider-mappings.json',
        'season-metadata.json',
      ].sort(),
    );
    for (const name of readdirSync(dir)) {
      const doc = read(name);
      expect(doc.season, name).toBe(2027);
      expect(doc.status, name).toBe('development');
    }
    expect(read('provider-mappings.json').mappings).toEqual([]);
    expect(read('provider-evidence.json').identities).toEqual([]);
    expect(read('provider-evidence.json').acknowledgedUnmapped).toEqual([]);
    expect(read('driver-entries.json').entries).toEqual([]);
    expect(read('constructor-entries.json').entries).toEqual([]);
  });

  it('uses the bundled file names, ready for review', () => {
    const names = new Set(readdirSync(dir));
    for (const [kind, name] of Object.entries(seasonalFileNames)) {
      if (kind === 'event-display-names') continue; // needs a calendar first
      expect(names.has(name), name).toBe(true);
    }
  });

  it('is not bundled, so it stays inert', () => {
    expect(bundledSeasons()).toEqual([2026]);
    expect(curatedSeasons()).toEqual([2026]);
    expect(bootstrapSeason(new Date('2027-06-01T00:00:00Z'))).toBe(2026);
  });
});
