/**
 * `scripts/identity/jolpica-content.mjs` over several seasons: 2027 content
 * with new circuits is checked against its own capture, and 2026 stays checked
 * against the 2026 one. The 2027 capture is test data (`as2027`), and its
 * content is what `season-content.mjs` really builds from it.
 */
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';

import {
  derivedFiles,
  loadPublished,
  pinnedSeasons,
  registryFiles,
  seasonFiles,
  zoneOf,
} from '../../scripts/identity/jolpica-content-files.mjs';
import {
  deriveJolpicaContent,
  type PinnedJolpica,
  type Published,
} from '../../scripts/identity/jolpica-content-rules.mjs';
import {
  as2027,
  build,
  pinned,
  type Documents,
  type Values,
} from './season-content-support';

type Row = Record<string, unknown> & { id: string };

const live = loadPublished();
const newCircuits = ['bahrain-international', 'portimao', 'istanbul-park'];

function capture2027(change: (values: Values) => void = () => {}) {
  const values = structuredClone(pinned);
  as2027(values);
  change(values);
  return values;
}

/** 2026 as published plus the generated 2027, checked against `values`. */
function published(values: Values = capture2027()): Published {
  const documents = build(as2027).documents as Documents;
  return {
    registries: {
      ...live.registries,
      'circuit-registry': documents['circuit-registry']!,
    },
    seasons: [
      ...live.seasons,
      {
        season: 2027,
        documents: {
          'event-display-names': documents['event-display-names']!,
          'provider-mappings': documents['provider-mappings']!,
          'provider-evidence': documents['provider-evidence']!,
        },
        jolpica: values as unknown as PinnedJolpica,
      },
    ],
  };
}

const circuitsOf = (content: Pick<Published, 'registries'>) =>
  content.registries['circuit-registry'].circuits as Row[];
const derive = (input: Published) => deriveJolpicaContent(input, zoneOf);

describe('2026 and 2027 content together', () => {
  it('accepts the generated 2027 content, new circuits included, unchanged', () => {
    const input = published();
    const { registries, seasons } = derive(input);
    expect(registries).toEqual(input.registries);
    expect(seasons).toEqual(
      input.seasons.map(({ season, documents }) => ({ season, documents })),
    );
    expect(circuitsOf(input).map((c) => c.id)).toEqual(
      expect.arrayContaining(newCircuits),
    );
  });

  it.each([
    ['bahrain', 'bahrain-international'],
    ['portimao', 'portimao'],
    ['istanbul', 'istanbul-park'],
  ])('takes the new circuit %s from the 2027 capture', (circuitId, id) => {
    const values = capture2027((v) => {
      v.circuits.find((c) => c.circuitId === circuitId)!.locality = 'Changed';
    });
    const rows = circuitsOf(derive(published(values)));
    expect(rows.find((r) => r.id === id)!.locality).toBe('Changed');
    expect(rows.filter((r) => r.locality === 'Changed')).toHaveLength(1);
  });

  it('corrects a hand-edited field of a new circuit and keeps manual ones', () => {
    const input = published();
    const edited = structuredClone(input.registries['circuit-registry']);
    Object.assign(
      (edited.circuits as Row[]).find((r) => r.id === 'portimao')!,
      { latitude: 1, lengthMeters: 1234 },
    );
    const rows = circuitsOf(
      derive({
        ...input,
        registries: { ...input.registries, 'circuit-registry': edited },
      }),
    );
    expect(rows.find((r) => r.id === 'portimao')).toMatchObject({
      latitude: 37.227,
      lengthMeters: 1234,
    });
  });

  it('keeps a row 2026 already uses on its 2026 values', () => {
    const values = capture2027((v) => {
      v.circuits.find((c) => c.circuitId === 'spa')!.locality = 'Stavelot';
      v.constructors.find((c) => c.constructorId === 'audi')!.name = 'Other';
    });
    expect(derive(published(values)).registries).toEqual(
      published().registries,
    );
  });

  it('refuses a circuit no pinned season maps', () => {
    const { registries } = published();
    expect(() => derive({ registries, seasons: live.seasons })).toThrow(
      /No pinned season maps the circuit bahrain-international/,
    );
  });

  it('refuses 2027 content that its own capture does not support', () => {
    const drop = (circuitId: string) => (v: Values) => {
      v.circuits = v.circuits.filter((c) => c.circuitId !== circuitId);
    };
    // Also for a circuit 2026 maps too: each season is checked on its own.
    for (const id of ['istanbul', 'spa'])
      expect(() => derive(published(capture2027(drop(id))))).toThrow(
        new RegExp(`2027 circuit ${id}: 0 rows`),
      );
    expect(() =>
      derive(
        published(
          capture2027((v) => {
            v.races.at(-1)!.raceName = 'Renamed Grand Prix';
          }),
        ),
      ),
    ).toThrow(/locator/);
    expect(() =>
      derive(published(capture2027((v) => void v.races.pop()))),
    ).toThrow(/2027: 25 named events for 24 captured races/);
  });

  it('refuses a season listed twice', () => {
    const input = published();
    expect(() =>
      derive({ ...input, seasons: [...input.seasons, input.seasons[1]!] }),
    ).toThrow(/twice/);
  });
});

describe('the files of two pinned seasons', () => {
  let root: string;
  const values2027 = 'values-2027.json';
  const both = [...pinnedSeasons, { season: 2027, values: values2027 }];
  const write = (path: string, document: unknown) => {
    mkdirSync(dirname(join(root, path)), { recursive: true });
    writeFileSync(join(root, path), JSON.stringify(document));
  };
  beforeAll(() => {
    root = mkdtempSync(join(tmpdir(), 'gridview-jolpica-seasons-'));
    const { registries, seasons } = published();
    for (const [kind, path] of Object.entries(registryFiles))
      write(path, registries[kind as keyof typeof registries]);
    for (const { season, documents } of seasons)
      for (const [kind, path] of Object.entries(seasonFiles(season)))
        write(path, documents[kind as keyof typeof documents]);
    write(pinnedSeasons[0]!.values, pinned);
    write(values2027, capture2027());
  });
  afterAll(() => rmSync(root, { recursive: true, force: true }));

  it('derives both seasons and leaves every 2026 seasonal file as published', () => {
    const text = (files: ReturnType<typeof derivedFiles>, path: string) =>
      files.find((f) => f.path === path)!.text;
    const two = derivedFiles(loadPublished(root, both));
    expect(two).toHaveLength(9);
    for (const path of Object.values(seasonFiles(2026)))
      expect(text(two, path)).toBe(text(derivedFiles(live), path));
  });

  it('refuses values pinned for another season', () => {
    const wrong = [{ season: 2027, values: pinnedSeasons[0]!.values }];
    expect(() => loadPublished(root, wrong)).toThrow(
      /capture of 2026, not 2027/,
    );
  });
});
