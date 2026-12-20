/**
 * ADR 0033 amendment A1 (owner rule of 2026-12-20): every published field
 * Jolpica F1 provides is copied by software from the pinned capture in
 * docs/operations/curated-content-2026-12/jolpica-2026-12-20/, never typed by
 * hand. This test re-derives the published files from that capture and
 * requires them byte for byte, so a hand edit of a Jolpica field fails here.
 */
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { describe, expect, it } from 'vitest';
import {
  deriveJolpicaContent,
  internalJolpicaNotice,
  jolpicaLicenceNotice,
  zoneDataNotice,
  type PinnedJolpica,
  type PublishedKind,
} from '../../../scripts/identity/jolpica-content-rules.mjs';
import {
  formatPublished,
  loadPinnedJolpica,
  publishedFiles,
  repoRoot,
  zoneOf,
} from '../../../scripts/identity/jolpica-content-files.mjs';

type Row = Record<string, unknown> & {
  id: string;
  provenance?: Record<string, string>;
};
type Document = Record<string, unknown> & {
  note: string;
  fieldProvenance?: Record<string, string>;
};
const kinds = Object.keys(publishedFiles) as PublishedKind[];
const text = (kind: PublishedKind) =>
  readFileSync(join(repoRoot, publishedFiles[kind]), 'utf8');
const published = Object.fromEntries(
  kinds.map((k) => [k, JSON.parse(text(k)) as Document]),
) as Record<PublishedKind, Document>;
const jolpica = loadPinnedJolpica();
const derive = (input: PinnedJolpica = jolpica) =>
  deriveJolpicaContent(published, input, zoneOf);

describe('Jolpica-first published content (ADR 0033 amendment A1)', () => {
  it('equals the rule applied to the pinned values, byte for byte', () => {
    const next = derive();
    for (const kind of kinds)
      expect(formatPublished(kind, next[kind]), publishedFiles[kind]).toBe(
        text(kind),
      );
  });

  it('refuses a capture that disagrees with a confirmed event locator', () => {
    const races = structuredClone(jolpica.races) as { raceName: string }[];
    races[0]!.raceName = 'Renamed Grand Prix';
    expect(() => derive({ ...jolpica, races })).toThrow(/locator/);
  });

  it('follows a changed Jolpica value instead of keeping a typed one', () => {
    const circuits = structuredClone(jolpica.circuits) as {
      circuitId: string;
      locality: string;
    }[];
    circuits.find((c) => c.circuitId === 'spa')!.locality = 'Stavelot';
    const rows = derive({ ...jolpica, circuits })['circuit-registry']
      .circuits as Row[];
    expect(rows.find((r) => r.id === 'spa-francorchamps')!.locality).toBe(
      'Stavelot',
    );
  });

  it('keeps a manual value only where Jolpica has no such field', () => {
    const drivers = published['driver-registry'].drivers as Row[];
    const overrides = drivers
      .filter((r) => r.provenance)
      .map((r) => [r.id, r.provenance]);
    expect(overrides).toEqual([
      ['jack-doohan', { fullName: 'manual' }],
      ['paul-aron', { permanentNumber: 'manual' }],
      ['colton-herta', { permanentNumber: 'manual' }],
    ]);
    const rows = jolpica.drivers as Record<string, string>[];
    for (const [id, key] of [
      ['paul-aron', 'paul_aron'],
      ['colton-herta', 'colton_herta'],
    ] as const)
      expect(
        rows.find((r) => r.driverId === key),
        id,
      ).not.toHaveProperty('permanentNumber');
    expect(published['driver-registry'].fieldProvenance).toEqual({
      fullName: 'derived',
      givenName: 'jolpica',
      familyName: 'jolpica',
      shortCode: 'jolpica',
      permanentNumber: 'jolpica',
      nationality: 'jolpica',
      countryCode: 'manual',
      dateOfBirth: 'jolpica',
      placeOfBirth: 'manual',
    });
    expect(published['constructor-registry'].fieldProvenance).toEqual({
      name: 'jolpica',
      shortName: 'manual',
      nationality: 'jolpica',
      countryCode: 'manual',
      colorPrimary: 'manual',
    });
    expect(published['circuit-registry'].fieldProvenance).toEqual({
      name: 'jolpica',
      timezone: 'derived',
      locality: 'jolpica',
      country: 'jolpica',
      countryCode: 'manual',
      latitude: 'jolpica',
      longitude: 'jolpica',
      lengthMeters: 'manual',
      firstGrandPrixYear: 'jolpica',
      lapRecord: 'manual',
    });
  });

  it('takes the owner-approved Jolpica spellings as written', () => {
    const find = (kind: PublishedKind, field: string, id: string) =>
      (published[kind][field] as Row[]).find(
        (r) => r.id === id || r.eventSlug === id,
      )!;
    expect(find('driver-registry', 'drivers', 'rafael-camara')).toMatchObject({
      fullName: 'Rafael Camara',
      familyName: 'Camara',
    });
    expect(
      find('constructor-registry', 'constructors', 'racing-bulls'),
    ).toMatchObject({ name: 'RB F1 Team', shortName: 'Racing Bulls' });
    expect(
      find('circuit-registry', 'circuits', 'spa-francorchamps'),
    ).toMatchObject({
      locality: 'Spa',
      country: 'Belgium',
      timezone: 'Europe/Brussels',
      firstGrandPrixYear: 1950,
    });
    expect(find('circuit-registry', 'circuits', 'yas-marina')).toMatchObject({
      locality: 'Abu Dhabi',
      country: 'UAE',
    });
    const names = published['event-display-names'].events as {
      eventSlug: string;
      name: string;
    }[];
    expect(names.find((e) => e.eventSlug === 'bahrain-grand-prix')!.name).toBe(
      'Bahrain Grand Prix in Malaysia',
    );
    expect(
      names.find((e) => e.eventSlug === 'sao-paulo-grand-prix')!.name,
    ).toBe('Brazilian Grand Prix');
  });

  it('derives every venue zone from the Jolpica coordinates', () => {
    for (const row of published['circuit-registry'].circuits as Row[])
      expect(row.timezone, row.id).toBe(
        zoneOf(row.latitude as number, row.longitude as number),
      );
  });

  it('carries the CC BY-NC-SA 4.0 and ShareAlike notice in every file holding Jolpica data', () => {
    for (const kind of [
      'driver-registry',
      'constructor-registry',
      'circuit-registry',
      'event-display-names',
    ] as const)
      expect(published[kind].note, kind).toContain(jolpicaLicenceNotice);
    for (const kind of ['provider-mappings', 'provider-evidence'] as const)
      expect(published[kind].note, kind).toContain(internalJolpicaNotice);
    expect(published['circuit-registry'].note).toContain(zoneDataNotice);
    const sourceNotice = readFileSync(
      join(
        repoRoot,
        'docs/operations/curated-content-2026-12/jolpica-2026-12-20/README.md',
      ),
      'utf8',
    );
    expect(sourceNotice).toContain('CC BY-NC-SA 4.0');
    expect(sourceNotice).toContain('ShareAlike');
    const values = jolpica as unknown as { note: string };
    expect(values.note).toContain('CC BY-NC-SA 4.0');
    expect(values.note).toContain('ShareAlike');
  });

  it('pins values only, never a captured response body', () => {
    const raw = readFileSync(
      join(
        repoRoot,
        'docs/operations/curated-content-2026-12/jolpica-2026-12-20/values.json',
      ),
      'utf8',
    );
    expect(raw).not.toMatch(/"MRData"\s*:/);
    const source = (
      jolpica as unknown as {
        source: { responses: { url: string; sha256: string }[] };
      }
    ).source;
    expect(source.responses).toHaveLength(28);
    for (const r of source.responses) {
      expect(r.url).toMatch(/^https:\/\/api\.jolpi\.ca\/ergast\/f1\//);
      expect(r.sha256).toMatch(/^[0-9a-f]{64}$/);
    }
  });
});
