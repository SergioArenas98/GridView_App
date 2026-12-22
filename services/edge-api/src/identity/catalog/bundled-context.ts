import drivers from '../../../../../content/registries/drivers.json';
import constructors from '../../../../../content/registries/constructors.json';
import circuits from '../../../../../content/registries/circuits.json';
import events from '../../../../../content/registries/events.json';
import {
  bundledSeasonFiles,
  seasonalFileNames,
  seasonalPath,
  type SeasonalKind,
} from '../../content/bundled-seasons';
import { curatedParticipants } from '../../providers/jolpica/curated-participants';
import { curatedCircuits } from '../../providers/jolpica/curated-circuits';
import { decodeProviderMappingKey } from '../../providers/mappings/mapping-key';
import { providerMappingRegistry } from '../../providers/mappings';
import { requireCatalog } from './model';
import { freeze, boundedJson, object } from './sources';
import { publishedSourceSpec, registrySourceSpec } from './source-layouts';
import type { Document } from './model';

/**
 * Explicit reviewed repository authority. No retained export or active-head
 * cache. It seals exactly the published identity files of every bundled
 * season (ADR 0033 D1); the fixture overrides are not among them.
 */
export function bundledIdentityContent() {
  const registryFiles: Record<string, unknown> = {
    'driver-registry': drivers,
    'constructor-registry': constructors,
    'circuit-registry': circuits,
    'event-registry': events,
  };
  const byPath = new Map<string, Document>();
  const seal = (path: string, input: unknown) => {
    const value = boundedJson(input);
    object(value);
    delete value.$schema;
    requireCatalog(publishedSourceSpec[path] === value.kind, 'bundled-path');
    byPath.set(path, value);
  };
  for (const [path, kind] of Object.entries(registrySourceSpec))
    seal(path, registryFiles[kind]);
  for (const files of bundledSeasonFiles())
    for (const kind of Object.keys(seasonalFileNames) as SeasonalKind[])
      seal(seasonalPath(files.season, kind), files[kind]);
  requireCatalog(
    byPath.size === Object.keys(publishedSourceSpec).length,
    'bundled-path',
  );
  const participants = curatedParticipants(),
    circuitLookup = curatedCircuits();
  const bindings = bundledSeasonFiles().flatMap((files) => {
    const mappings = files['provider-mappings'];
    requireCatalog(mappings.season === files.season, 'bundled-season');
    return mappings.mappings.map((row) => {
      const decoded = decodeProviderMappingKey({
        season: mappings.season,
        source: row.source,
        entity: row.entity,
        providerField: row.providerField,
        providerValue: row.providerValue,
      });
      requireCatalog(decoded.ok, 'bundled-key');
      return { key: decoded.key, targetId: row.gridviewId };
    });
  });
  const sourceDocuments = [...byPath.keys()]
    .sort((a, b) => (a < b ? -1 : 1))
    .map((path) => ({ path, document: byPath.get(path)! }));
  const projectionInput = {
    drivers: drivers.drivers.map((d) => ({
      profile: participants.driverById(d.id)!,
    })),
    constructors: constructors.constructors.map((c) =>
      participants.constructorById(c.id)!,
    ),
    circuits: circuits.circuits.map((c) => circuitLookup.get(c.id)!),
    events: events.events,
    bindings,
    sourceDocuments,
  };
  return freeze({
    registry: providerMappingRegistry(),
    participants,
    circuits: circuitLookup,
    events: events.events,
    projectionInput,
    sourceDocuments,
  });
}
