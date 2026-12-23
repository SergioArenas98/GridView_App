import { readFileSync } from 'node:fs';
import { join } from 'node:path';

import {
  repoRoot,
  valuesFile,
  zoneOf,
} from '../../scripts/identity/jolpica-content-files.mjs';
import {
  buildSeasonContent,
  type SeasonContent,
} from '../../scripts/identity/season-content-rules.mjs';

type Row = Record<string, string>;
/** The pinned Jolpica values (`values.json`), as far as these tests use them. */
export type Values = {
  source: { captureObservedAt: string; responses: { url: string }[] };
  drivers: Row[];
  constructors: Row[];
  circuits: Row[];
  races: Row[];
  circuitFirstSeason: Row;
};
export type Documents = Record<string, Record<string, unknown>>;

export const readJson = (path: string) =>
  JSON.parse(readFileSync(path, 'utf8')) as Record<string, unknown>;
export const content = (path: string) =>
  readJson(join(repoRoot, 'content', path));

export const pinned = readJson(valuesFile) as unknown as Values;
export const registries = {
  drivers: content('registries/drivers.json'),
  constructors: content('registries/constructors.json'),
  circuits: content('registries/circuits.json'),
  events: content('registries/events.json'),
};
export const mappings2026 = content('seasons/2026/provider-mappings.json')
  .mappings as Record<string, unknown>[];
/** Fixed here: the staged files are deleted once 2027 uses their rows. */
const staged = {
  circuits: [
    {
      id: 'bahrain-international',
      name: 'Bahrain International Circuit',
      countryCode: 'BH',
    },
    {
      id: 'portimao',
      name: 'Algarve International Circuit',
      countryCode: 'PT',
    },
    { id: 'istanbul-park', name: 'Istanbul Park', countryCode: 'TR' },
  ],
  events: [
    { id: 'portuguese-grand-prix', name: 'Portuguese Grand Prix' },
    { id: 'turkish-grand-prix', name: 'Turkish Grand Prix' },
  ],
};

/** 2027 content from a copy of the 2026 values, changed by `change`. */
export function build(
  change: (values: Values) => void = () => {},
  extra: Partial<Parameters<typeof buildSeasonContent>[0]> = {},
): SeasonContent {
  const values = structuredClone(pinned);
  change(values);
  return buildSeasonContent({
    season: 2027,
    datasetVersion: '2027.01.15.1',
    values: values as unknown as Record<string, unknown>,
    earlier: [{ season: 2026, mappings: mappings2026 }],
    registries,
    staged,
    zoneOf,
    ...extra,
  });
}

export const driver = (values: Values, id: string) =>
  values.drivers.find((d) => d.driverId === id)!;

export const evidenceOf = (result: SeasonContent) =>
  (result.documents as Documents)['provider-evidence'] as unknown as {
    identities: (Record<string, unknown> & { observedDriver?: Row })[];
    acknowledgedUnmapped: Record<string, unknown>[];
  };

/** Every response of the values renamed to 2027. */
export function relabel2027(values: Values): void {
  for (const r of values.source.responses)
    r.url = r.url.replace('/2026/', '/2027/');
}

/** The 2026 values changed into a plausible 2027 season (test data). */
export function as2027(values: Values): void {
  relabel2027(values);
  values.circuits.push(
    {
      circuitId: 'bahrain',
      circuitName: 'Bahrain International Circuit',
      lat: '26.0325',
      long: '50.5106',
      locality: 'Sakhir',
      country: 'Bahrain',
    },
    {
      circuitId: 'portimao',
      circuitName: 'Algarve International Circuit',
      lat: '37.227',
      long: '-8.6267',
      locality: 'Portimão',
      country: 'Portugal',
    },
    {
      circuitId: 'istanbul',
      circuitName: 'Istanbul Park',
      lat: '40.9517',
      long: '29.405',
      locality: 'Istanbul',
      country: 'Turkey',
    },
  );
  values.circuitFirstSeason.bahrain = '2004';
  values.circuitFirstSeason.portimao = '2020';
  values.circuitFirstSeason.istanbul = '2005';
  Object.assign(values.races[15]!, {
    raceName: 'Bahrain Grand Prix',
    circuitId: 'bahrain',
  });
  values.races.push(
    {
      round: '24',
      raceName: 'Portuguese Grand Prix',
      circuitId: 'portimao',
    },
    {
      round: '25',
      raceName: 'Turkish Grand Prix',
      circuitId: 'istanbul',
    },
  );
  values.drivers = values.drivers.filter((d) => d.driverId !== 'bottas');
}
