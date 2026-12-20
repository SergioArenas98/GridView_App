/**
 * ADR 0033 step 5: the curated published files, checked value by value
 * against the committed review record (docs/operations/curated-content-2026-12),
 * which lays the recorded evidence beside each value: the Jolpica F1 capture
 * of 2026-11-23, the FIA 2026 entry lists and formula1.com.
 *
 * The curator wrote the files by hand (D3); this test only proves that every
 * value agrees with its recorded source and carries its provenance.
 */
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { describe, expect, it } from 'vitest';

const repoRoot = join(__dirname, '..', '..', '..', '..', '..');
const read = <T>(...segments: string[]): T =>
  JSON.parse(readFileSync(join(repoRoot, ...segments), 'utf8')) as T;

type Row = Record<string, unknown> & {
  id: string;
  provenance?: Record<string, string>;
};
interface Registry<K extends string> {
  status: string;
  note: string;
  fieldProvenance: Record<string, string>;
  rows: Row[];
  kind: K;
}
const registry = <K extends string>(name: string, field: string) => {
  const document = read<Record<string, unknown>>('content', 'registries', name);
  return { ...document, rows: document[field] as Row[] } as Registry<K>;
};
const drivers = registry('drivers.json', 'drivers');
const constructors = registry('constructors.json', 'constructors');
const circuits = registry('circuits.json', 'circuits');
const constructorEntries = read<{
  status: string;
  fieldProvenance: Record<string, string>;
  entries: Row[];
}>('content', 'seasons', '2026', 'constructor-entries.json');
const displayNames = read<{
  status: string;
  events: { eventSlug: string; name: string }[];
}>('content', 'seasons', '2026', 'event-display-names.json');
const mappings = read<{
  mappings: {
    source: string;
    entity: string;
    providerValue: unknown;
    gridviewId: string;
  }[];
}>('content', 'seasons', '2026', 'provider-mappings.json').mappings;

interface ReviewRecord {
  datasetVersion: string;
  drivers: Record<
    string,
    {
      jolpica: {
        givenName: string;
        familyName: string;
        code: string | null;
        permanentNumber: string | null;
        nationality: string;
        dateOfBirth: string;
      } | null;
      formula1: {
        dateOfBirth: string | null;
        placeOfBirth: string | null;
      } | null;
      fia: { number: number } | null;
    }
  >;
  constructors: Record<
    string,
    {
      jolpica: { nationality: string } | null;
      formula1: {
        fullName: string;
        base: string;
        chassis: string;
        powerUnit: string;
        colour: string;
      };
    }
  >;
  circuits: Record<
    string,
    {
      formula1: {
        meetingName: string;
        meetingOfficialName: string | null;
        meetingLocation: string;
        circuitCountry: string;
        meetingTimezone: string;
        circuitLength: string;
        firstGrandPrix: string;
        fastestLap: { time: string; driver: string; season: string };
      };
    }
  >;
  timetable: {
    rounds: number;
    rows: { circuitId: string; zone: string; officialZone: string }[];
    sessionMismatches: { round: number; circuitId: string }[];
  };
}
const record = read<ReviewRecord>(
  'docs',
  'operations',
  'curated-content-2026-12',
  'review-record.json',
);

/** The effective source of one field of one row (row override first). */
const provenanceOf =
  (file: { fieldProvenance: Record<string, string> }) =>
  (row: Row, field: string) =>
    row.provenance?.[field] ?? file.fieldProvenance[field];
const fold = (text: string) =>
  text
    .normalize('NFD')
    .replace(/\p{Diacritic}/gu, '')
    .toLowerCase();
const decodeHtml = (text: string) =>
  text.replace(/&#x([0-9a-f]+);/gi, (_, hex: string) =>
    String.fromCodePoint(parseInt(hex, 16)),
  );
/** IANA links the official timetable may name instead of the canonical zone. */
const zoneLinks: Readonly<Record<string, string>> = {
  'US/Central': 'America/Chicago',
};
const countryCodeOf: Readonly<Record<string, string>> = {
  American: 'US',
  Argentine: 'AR',
  Australian: 'AU',
  Austrian: 'AT',
  Brazilian: 'BR',
  British: 'GB',
  Canadian: 'CA',
  Danish: 'DK',
  Dutch: 'NL',
  Estonian: 'EE',
  Finnish: 'FI',
  French: 'FR',
  German: 'DE',
  Italian: 'IT',
  Japanese: 'JP',
  Mexican: 'MX',
  Monegasque: 'MC',
  'New Zealander': 'NZ',
  Spanish: 'ES',
  Swedish: 'SE',
  Thai: 'TH',
};

describe('curated published content (ADR 0033 step 5)', () => {
  it('is curated, versioned 2026.12.20.1 and carries the licence and ShareAlike notice', () => {
    for (const file of [drivers, constructors, circuits])
      expect(file.status, file.kind).toBe('curated');
    expect(constructorEntries.status).toBe('curated');
    expect(displayNames.status).toBe('curated');
    expect(
      read<{ datasetVersion: string; status: string }>(
        'content',
        'seasons',
        '2026',
        'season-metadata.json',
      ),
    ).toMatchObject({
      datasetVersion: record.datasetVersion,
      status: 'curated',
    });
    // Every file with jolpica provenance names the licence and ShareAlike.
    for (const file of [drivers, constructors]) {
      expect(Object.values(file.fieldProvenance)).toContain('jolpica');
      expect(file.note).toContain('CC BY-NC-SA 4.0');
      expect(file.note).toContain('ShareAlike');
      expect(file.note).toContain('Jolpica F1');
    }
    expect(Object.values(circuits.fieldProvenance)).not.toContain('jolpica');
  });

  it('records exactly one source for every published value', () => {
    for (const [file, sources] of [
      [drivers, ['jolpica', 'manual']],
      [constructors, ['jolpica', 'manual']],
      [circuits, ['manual']],
    ] as const) {
      const source = provenanceOf(file);
      for (const row of file.rows)
        for (const [field, value] of Object.entries(row)) {
          if (field === 'id' || field === 'provenance' || value === null)
            continue;
          expect(sources, `${row.id}.${field}`).toContain(source(row, field));
        }
    }
    const source = provenanceOf(constructorEntries);
    for (const row of constructorEntries.entries)
      for (const field of [
        'fullName',
        'shortName',
        'colorPrimary',
        'powerUnit',
        'base',
        'chassis',
      ])
        expect(source(row, field), `${row.id}.${field}`).toBe('manual');
  });

  it('publishes no biography anywhere', () => {
    for (const file of [drivers, constructors])
      for (const row of file.rows)
        expect(row.biography ?? null, row.id).toBeNull();
    const sauber = constructors.rows.find((r) => r.id === 'sauber')!;
    expect(sauber).not.toHaveProperty('biography');
  });

  it('agrees with the Jolpica evidence, the FIA entry lists and formula1.com for every driver', () => {
    const source = provenanceOf(drivers);
    expect(drivers.rows).toHaveLength(34);
    for (const row of drivers.rows) {
      const evidence = record.drivers[row.id]!;
      expect(evidence, row.id).toBeDefined();
      if (row.id === 'jack-doohan') {
        // No 2026 entry, no capture row, no mapping: identity only.
        expect(evidence).toEqual({ jolpica: null, formula1: null, fia: null });
        expect(Object.keys(row)).toEqual(['id', 'fullName']);
        continue;
      }
      const j = evidence.jolpica!;
      expect(j, row.id).not.toBeNull();
      const fromJolpica: Record<string, unknown> = {
        givenName: j.givenName,
        familyName: j.familyName,
        shortCode: j.code,
        nationality: j.nationality,
        dateOfBirth: j.dateOfBirth,
        permanentNumber:
          j.permanentNumber === null ? null : Number(j.permanentNumber),
      };
      for (const [field, value] of Object.entries(fromJolpica)) {
        if (source(row, field) === 'jolpica')
          expect(row[field], `${row.id}.${field}`).toEqual(value);
        else if (row[field] !== undefined && value !== null)
          // A manual value differs from the evidence only by its accents.
          expect(fold(String(row[field])), `${row.id}.${field}`).toBe(
            fold(String(value)),
          );
      }
      // Every number is the FIA 2026 entry-list car number.
      expect(evidence.fia, row.id).not.toBeNull();
      expect(row.permanentNumber, row.id).toBe(evidence.fia!.number);
      if (source(row, 'permanentNumber') === 'manual')
        expect(j.permanentNumber, row.id).toBeNull();
      expect(row.fullName).toBe(
        `${String(row.givenName)} ${String(row.familyName)}`,
      );
      expect(row.countryCode, row.id).toBe(
        countryCodeOf[String(row.nationality)],
      );
      // formula1.com corroborates the date and gives the place of birth.
      const official = evidence.formula1;
      if (official?.dateOfBirth)
        expect(row.dateOfBirth, row.id).toBe(official.dateOfBirth);
      if (official?.placeOfBirth)
        expect(row.placeOfBirth, row.id).toBe(
          decodeHtml(official.placeOfBirth.split(', ')[0]!),
        );
      else expect(row, row.id).not.toHaveProperty('placeOfBirth');
    }
  });

  it('agrees with the Jolpica nationality and formula1.com for every constructor', () => {
    expect(constructors.rows).toHaveLength(11);
    for (const row of constructors.rows) {
      const evidence = record.constructors[row.id]!;
      expect(row.nationality, row.id).toBe(evidence.jolpica!.nationality);
      expect(row.countryCode, row.id).toBe(
        countryCodeOf[String(row.nationality)],
      );
      expect(row.colorPrimary, row.id).toBe(evidence.formula1.colour);
      expect(row.shortName, row.id).toBe(row.name);
      const entry = constructorEntries.entries.find(
        (e) => e.constructorId === row.id,
      )!;
      expect(entry, row.id).toMatchObject({
        id: `2026-${row.id}`,
        fullName: evidence.formula1.fullName,
        shortName: row.name,
        colorPrimary: row.colorPrimary,
        powerUnit: evidence.formula1.powerUnit,
        base: evidence.formula1.base,
        chassis: evidence.formula1.chassis,
      });
    }
    expect(constructorEntries.entries).toHaveLength(11);
  });

  it('keeps Audi German, in its 2026 colours', () => {
    expect(constructors.rows.find((r) => r.id === 'sauber')).toEqual({
      id: 'sauber',
      name: 'Audi',
      shortName: 'Audi',
      nationality: 'German',
      countryCode: 'DE',
      colorPrimary: '#ff2d00',
    });
  });

  it('agrees with formula1.com for every circuit fact and lap record', () => {
    expect(circuits.rows).toHaveLength(24);
    const holders = drivers.rows.map((d) => ({
      id: d.id,
      name: fold(String(d.fullName)),
    }));
    for (const row of circuits.rows) {
      const official = record.circuits[row.id]!.formula1;
      expect(row.locality, row.id).toBe(official.meetingLocation);
      expect(row.country, row.id).toBe(official.circuitCountry);
      expect(row.lengthMeters, row.id).toBe(
        Math.round(parseFloat(official.circuitLength) * 1000),
      );
      expect(row.firstGrandPrixYear, row.id).toBe(
        Number(official.firstGrandPrix),
      );
      const [minutes, seconds] = official.fastestLap.time.split(':');
      const holder = fold(official.fastestLap.driver);
      expect(row.lapRecord, row.id).toEqual({
        driverId:
          holders.find(
            (d) => d.name === holder || d.name.endsWith(' ' + holder),
          )?.id ?? null,
        timeMillis: Math.round((Number(minutes) * 60 + Number(seconds)) * 1000),
        year: Number(official.fastestLap.season),
      });
      for (const absent of [
        'latitude',
        'longitude',
        'cornerCount',
        'direction',
      ])
        expect(row, row.id).not.toHaveProperty(absent);
    }
    expect(
      circuits.rows.find((r) => r.id === 'spa-francorchamps')!.lapRecord,
    ).toEqual({ driverId: 'sergio-perez', timeMillis: 104701, year: 2024 });
    // Holders with no GridView identity stay unnamed.
    for (const id of ['shanghai', 'sepang', 'yas-marina'])
      expect(
        (
          circuits.rows.find((r) => r.id === id)!.lapRecord as {
            driverId: unknown;
          }
        ).driverId,
        id,
      ).toBeNull();
  });

  it('names every venue zone the official timetable uses', () => {
    for (const row of circuits.rows) {
      const official = record.circuits[row.id]!.formula1.meetingTimezone;
      expect(row.timezone, row.id).toBe(zoneLinks[official] ?? official);
    }
    expect(record.timetable.rounds).toBe(23);
    for (const r of record.timetable.rows)
      expect(r.zone, r.circuitId).toBe(
        zoneLinks[r.officialZone] ?? r.officialZone,
      );
    // The one session the provider times differently is a provider instant,
    // not a zone (owner decision recorded in the curation README).
    expect(record.timetable.sessionMismatches).toEqual([
      expect.objectContaining({ round: 4, circuitId: 'miami' }),
    ]);
  });

  it('names every 2026 event as the official calendar does', () => {
    const circuitOf = new Map(
      mappings
        .filter((m) => m.source === 'jolpica' && m.entity === 'circuit')
        .map((m) => [m.providerValue as string, m.gridviewId]),
    );
    const events = mappings.filter(
      (m) => m.source === 'jolpica' && m.entity === 'event',
    );
    expect(displayNames.events).toHaveLength(23);
    // Where the short meeting name differs, the display name follows the
    // official meeting name without its sponsor (in English for Barcelona).
    const officialPart: Readonly<Record<string, [string, string]>> = {
      'barcelona-grand-prix': [
        'Barcelona-Catalunya Grand Prix',
        'GRAN PREMIO DE BARCELONA-CATALUNYA',
      ],
      'bahrain-grand-prix': [
        'Bahrain Grand Prix in Malaysia',
        'BAHRAIN GRAND PRIX IN MALAYSIA',
      ],
    };
    for (const { eventSlug, name } of displayNames.events) {
      const locator = events.find((m) => m.gridviewId === eventSlug)!
        .providerValue as { circuitId: string };
      const official =
        record.circuits[circuitOf.get(locator.circuitId)!]!.formula1;
      const part = officialPart[eventSlug];
      if (part) {
        expect(name).toBe(part[0]);
        expect(official.meetingOfficialName).toContain(part[1]);
      } else expect(name, eventSlug).toBe(official.meetingName);
    }
  });
});
