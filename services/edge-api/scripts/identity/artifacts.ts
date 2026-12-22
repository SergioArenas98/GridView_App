import { prepareSeed } from '../../src/identity/catalog/seed';
import { exportSeed } from '../../src/identity/catalog/export';
import { catalogIndexes } from '../../src/identity/catalog/indexes';
import { canonicalJson } from '../../src/ingest/canonical-json';
import { providerMappingRegistry } from '../../src/providers/mappings';
import {
  curatedParticipants,
  curatedParticipantsFrom,
  type CuratedConstructorRow,
  type CuratedDriverRow,
} from '../../src/providers/jolpica/curated-participants';
import {
  curatedCircuits,
  curatedCircuitsFrom,
  type CuratedCircuitRow,
} from '../../src/providers/jolpica/curated-circuits';
import seasonMetadata from '../../../../content/seasons/2026/season-metadata.json';
import { seasonEventNamesFrom } from '../../src/providers/jolpica/curated-events';
import eventsRegistry from '../../../../content/registries/events.json';
import {
  requireCatalog,
  type RepositorySource,
} from '../../src/identity/catalog/model';
import { corpusProfiles } from '../../src/identity/catalog/corpus-profiles';
import { sourceLayoutFor } from '../../src/identity/catalog/source-layouts';

/**
 * The participant and circuit content a corpus is compared with.
 *
 * The current published corpus is compared with the bundled content itself.
 * A historical corpus (R0, P0) predates the curated bundle (ADR 0033 step 5):
 * when it was reviewed the bundle held exactly its own sealed registry rows,
 * so it is compared with those rows through the same bundled normalizers.
 * Its committed parity report stays reproducible byte for byte.
 */
function referenceContent(
  corpus: Omit<RepositorySource, 'semanticHash'>[],
  dataset: string,
) {
  if (dataset === seasonMetadata.datasetVersion)
    return { participants: curatedParticipants(), circuits: curatedCircuits() };
  const layout = sourceLayoutFor(corpus.map((s) => s.path));
  requireCatalog(layout, 'source-layout');
  const rows = (kind: string, field: string) => {
    const source = corpus.find((s) => layout[s.path] === kind);
    requireCatalog(source, 'source-layout');
    return (JSON.parse(source.text) as Record<string, unknown>)[field];
  };
  return {
    participants: curatedParticipantsFrom(
      rows('driver-registry', 'drivers') as CuratedDriverRow[],
      rows('constructor-registry', 'constructors') as CuratedConstructorRow[],
    ),
    circuits: curatedCircuitsFrom(
      rows('circuit-registry', 'circuits') as CuratedCircuitRow[],
    ),
  };
}
export async function artifacts(
  corpus: Omit<RepositorySource, 'semanticHash'>[],
) {
  const seed = await prepareSeed(corpus),
    indexes = await catalogIndexes(seed),
    legacy = providerMappingRegistry();
  const same = (a: unknown, b: unknown) =>
    canonicalJson(a) === canonicalJson(b);
  // R0 parity is against the R0-era bundled content. The only later bundled
  // change is P0's reviewed addition, whose key R0 keeps unresolved; for that
  // key alone R0 compares with its R0-era (unresolved) resolution.
  const dataset = seed.snapshot.seasonContent[0]!.datasetVersion;
  const reference = referenceContent(corpus, dataset);
  const laterAddition =
    dataset === corpusProfiles[0]!.datasetVersion
      ? corpusProfiles[1]!.reviewedAddition!.providerValue
      : null;
  const legacyEqual = (key: (typeof seed.snapshot.bindings)[number]['key']) =>
    laterAddition !== null &&
    key.source === 'jolpica' &&
    key.providerValue === laterAddition
      ? indexes.registry.resolve(key).outcome === 'unresolved'
      : same(indexes.registry.resolve(key), legacy.resolve(key));
  const bindings = seed.snapshot.bindings.map((b) => ({
    key: b.key,
    targetId: b.targetId,
    equal: legacyEqual(b.key),
  }));
  const drivers = seed.snapshot.drivers.map((d) => ({
    id: d.anchor.driverId,
    equal: same(
      indexes.participants.driverById(d.anchor.driverId),
      reference.participants.driverById(d.anchor.driverId),
    ),
  }));
  const constructors = seed.snapshot.constructors.map((c) => ({
    id: c.id,
    equal: same(
      indexes.participants.constructorById(c.id),
      reference.participants.constructorById(c.id),
    ),
  }));
  const circuits = seed.snapshot.circuits.map((c) => ({
    id: c.id,
    equal: same(indexes.circuits.get(c.id), reference.circuits.get(c.id)),
  }));
  const events = seed.snapshot.events.map((e) => ({
    id: e.id,
    // Identity parity compares the registry's reviewer labels; the season
    // display names (ADR 0033 D6) are presentation, not identity.
    equal:
      e.name === seasonEventNamesFrom(eventsRegistry.events, null).get(e.id),
  }));
  const unresolved = seed.snapshot.unresolved.map((u) => ({
    key: u.key,
    equal: legacyEqual(u.key),
    unresolved: indexes.registry.resolve(u.key).outcome === 'unresolved',
  }));
  requireCatalog(
    [
      ...bindings,
      ...drivers,
      ...constructors,
      ...circuits,
      ...events,
      ...unresolved,
    ].every((r) => r.equal) && unresolved.every((r) => r.unresolved),
    'bundled-parity',
  );
  return {
    'seed.json': await exportSeed(seed),
    'manifest.json': canonicalJson({
      format: 'gridview-identity-seed-manifest/1',
      state: seed.state,
      contentHash: seed.contentHash,
      snapshotByteLength: seed.snapshotByteLength,
      sources: seed.sources.map(({ text, ...s }) => {
        void text;
        return s;
      }),
      counts: {
        drivers: drivers.length,
        constructors: constructors.length,
        circuits: circuits.length,
        events: events.length,
        bindings: bindings.length,
        evidence: seed.snapshot.evidence.length,
        unresolved: unresolved.length,
      },
      datasetVersion: dataset,
    }),
    'parity.json': canonicalJson({
      format: 'gridview-identity-seed-parity/1',
      contentHash: seed.contentHash,
      valid: true,
      bindings,
      drivers,
      constructors,
      circuits,
      events,
      unresolved,
    }),
  };
}
