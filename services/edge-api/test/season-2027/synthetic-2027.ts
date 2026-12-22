/**
 * A synthetic, reviewed-shaped 2027 corpus: 2026's own seasonal content
 * re-keyed to 2027, plus the three circuits and three events 2027 adds
 * (2027 plan step 6). It is larger than a real 2027 season (it keeps every
 * 2026 round and adds three), so capacity measured with it is conservative.
 * Every new fact is test data, never curated content.
 */
import { createHash } from 'node:crypto';

import type { CorpusProfile } from '../../src/identity/catalog/corpus-profiles';
import type { RepositorySource } from '../../src/identity/catalog/model';
import { publishedCorpus } from '../identity/catalog/published-corpus';

export type Sources = Omit<RepositorySource, 'semanticHash'>[];
type Row = Record<string, unknown>;

export const newCircuits = [
  ['bahrain-international', 'bahrain', 'Asia/Bahrain'],
  ['portimao', 'portimao', 'Europe/Lisbon'],
  ['istanbul-park', 'istanbul', 'Europe/Istanbul'],
] as const;
export const newEvents = [
  ['saudi-arabian-grand-prix', 'Saudi Arabian Grand Prix', 'jeddah'],
  ['portuguese-grand-prix', 'Portuguese Grand Prix', 'portimao'],
  ['turkish-grand-prix', 'Turkish Grand Prix', 'istanbul'],
] as const;

const initialDataset = '2027.01.15.1';
export const correctionDataset = '2027.03.01.1';

const count = (sources: Sources, file: string, key: string) =>
  (
    JSON.parse(
      sources.find((s) => s.path === `content/seasons/2027/${file}.json`)!.text,
    ) as Record<string, unknown[]>
  )[key]!.length;

/** The reviewed profiles a real 2027 change would add for these corpora. */
export function profiles2027(c2: CorpusProfile): CorpusProfile[] {
  const sources = corpusWith2027();
  return [initialDataset, correctionDataset].map((datasetVersion) => ({
    ...c2,
    season: 2027,
    datasetVersion,
    circuits: c2.circuits + newCircuits.length,
    events: c2.events + newEvents.length,
    identities: count(sources, 'provider-evidence', 'identities'),
    mappings: count(sources, 'provider-mappings', 'mappings'),
    acknowledged: count(sources, 'provider-evidence', 'acknowledgedUnmapped'),
  }));
}

function source(path: string, document: Row): Sources[number] {
  const text = JSON.stringify(document, null, 2) + '\n';
  const commit = '0'.repeat(40);
  return {
    path,
    text,
    fileHash: `sha256:${createHash('sha256').update(text, 'utf8').digest('hex')}`,
    documentVersion: (document.schemaVersion ??
      document.datasetVersion ??
      null) as RepositorySource['documentVersion'],
    sourceStatus: document.status as string,
    exactCommit: commit,
    baseCommit: commit,
  };
}

const evidenceText = (what: string) =>
  `Capture record ${what} - Jolpica F1 (CC BY-NC-SA 4.0) https://api.jolpi.ca/ergast/f1/2027/races/?limit=100, HTTP 200, SHA-256 ${'0'.repeat(64)}.`;

const circuitKey = (value: string) => ({
  source: 'jolpica',
  entity: 'circuit',
  providerField: 'circuitId',
  providerValue: value,
  evidence: evidenceText(`circuit ${value}`),
});
const eventKey = (raceName: string, circuitId: string, i: number) => ({
  source: 'jolpica',
  entity: 'event',
  providerField: 'eventLocator',
  providerValue: { round: 24 + i, raceName, circuitId },
  evidence: evidenceText(`round ${24 + i}`),
});

/** Registry files with the 2027 rows appended; other files are untouched. */
function withNewIdentities(path: string, document: Row): Row {
  if (path === 'content/registries/circuits.json')
    return {
      ...document,
      circuits: [
        ...(document.circuits as Row[]),
        ...newCircuits.map(([id, , timezone]) => ({
          id,
          name: `Test ${id}`,
          timezone,
          locality: 'Test locality',
          country: 'Test country',
          countryCode: 'PT',
          latitude: 10.5,
          longitude: 20.5,
          lengthMeters: 5000,
          firstGrandPrixYear: 2004,
        })),
      ],
    };
  if (path === 'content/registries/events.json')
    return {
      ...document,
      events: [
        ...(document.events as Row[]),
        ...newEvents.map(([id, name]) => ({ id, name })),
      ],
    };
  return document;
}

/** The synthetic 2027 capture's facts for one Jolpica driver. */
type ObservedDrivers = ReadonlyMap<string, Row>;

/** Only Jolpica may continue a driver into a new season. */
const continuable = (row: Row) =>
  row.entity !== 'driver' || row.source === 'jolpica';

function as2027(
  path: string,
  document: Row,
  correction: boolean,
  observed: ObservedDrivers,
): Row {
  const d = JSON.parse(
    JSON.stringify(document)
      .replaceAll('"season":2026', '"season":2027')
      .replaceAll('"2026-', '"2027-'),
  ) as Row;
  if (path.endsWith('/season-metadata.json'))
    return {
      ...d,
      datasetVersion: correction ? correctionDataset : initialDataset,
      seasonLabel: '2027 FIA Formula One World Championship',
    };
  // A correction rewrites every seasonal file that a new capture touches.
  if (correction) d.note = 'Corrected from a second capture.';
  if (path.endsWith('/provider-mappings.json'))
    d.mappings = [
      ...(d.mappings as Row[]).filter(continuable),
      ...newCircuits.map(([id, key]) => ({
        ...circuitKey(key),
        gridviewId: id,
      })),
      ...newEvents.map(([id, name, circuit], i) => ({
        ...eventKey(name, circuit, i),
        gridviewId: id,
      })),
    ];
  if (path.endsWith('/provider-evidence.json'))
    d.identities = [
      ...(d.identities as Row[]).filter(continuable).map((row) => {
        const observedDriver =
          row.entity === 'driver' && observed.get(row.providerValue as string);
        return observedDriver ? { ...row, observedDriver } : row;
      }),
      ...newCircuits.map(([, key]) => circuitKey(key)),
      ...newEvents.map(([, name, circuit], i) => eventKey(name, circuit, i)),
    ];
  if (d.acknowledgedUnmapped)
    d.acknowledgedUnmapped = (d.acknowledgedUnmapped as Row[]).filter(
      continuable,
    );
  if (path.endsWith('/event-display-names.json'))
    d.events = [
      ...(d.events as Row[]).map((row) =>
        correction && row.eventSlug === 'bahrain-grand-prix'
          ? { ...row, name: 'Bahrain Grand Prix' }
          : row,
      ),
      ...newEvents.map(([eventSlug, name]) => ({ eventSlug, name })),
    ];
  return d;
}

/**
 * Today's published 2026 corpus with 2027 beside it. Only two shared files
 * differ from the published ones, each only by appended rows. A `correction`
 * rewrites every 2027 file and, as the worst case, the bytes of all four
 * shared registries, which re-issues every import decision.
 *
 * Every driver 2026 maps returns in 2027, with the person's facts beside the
 * evidence row as a 2027 capture would state them.
 */
export function corpusWith2027({ correction = false } = {}): Sources {
  const published = publishedCorpus();
  const parsed = published.map((s) => ({
    s,
    document: JSON.parse(s.text) as Row,
  }));
  const rows = (path: string, key: string) =>
    parsed.find(({ s }) => s.path === path)!.document[key] as Row[];
  const people = new Map(
    rows('content/registries/drivers.json', 'drivers').map((d) => [d.id, d]),
  );
  const observed: ObservedDrivers = new Map(
    rows('content/seasons/2026/provider-mappings.json', 'mappings')
      .filter((m) => m.entity === 'driver' && m.source === 'jolpica')
      .map((m) => {
        const { givenName, familyName, dateOfBirth } = people.get(
          m.gridviewId,
        )!;
        return [
          m.providerValue as string,
          { givenName, familyName, dateOfBirth },
        ];
      }),
  );
  return [
    ...parsed.map(({ s, document }) => {
      const next = withNewIdentities(s.path, document);
      if (correction && s.path.startsWith('content/registries/'))
        return source(s.path, { ...next, note: 'Corrected note.' });
      if (next !== document) return source(s.path, next);
      return s;
    }),
    ...parsed
      .filter(({ s }) => s.path.startsWith('content/seasons/2026/'))
      .map(({ s, document }) => {
        const path = s.path.replace('/2026/', '/2027/');
        return source(path, as2027(path, document, correction, observed));
      }),
  ].sort((a, b) => (a.path < b.path ? -1 : 1));
}
