/**
 * Every season whose published content the Worker bundles (ADR 0033 D1).
 *
 * The single list the catalog, the provider mappings, the event display names
 * and the publication metadata read their seasonal files from. Adding a
 * season is one reviewed repository change: its files under
 * `content/seasons/<season>/` and one entry here. Nothing else names a
 * season's files.
 *
 * The list is immutable bundled content, sorted ascending, each season once.
 */

import mappings2026 from '../../../../content/seasons/2026/provider-mappings.json';
import evidence2026 from '../../../../content/seasons/2026/provider-evidence.json';
import metadata2026 from '../../../../content/seasons/2026/season-metadata.json';
import driverEntries2026 from '../../../../content/seasons/2026/driver-entries.json';
import constructorEntries2026 from '../../../../content/seasons/2026/constructor-entries.json';
import eventDisplayNames2026 from '../../../../content/seasons/2026/event-display-names.json';

/** One season's published identity files, by document kind. */
export interface BundledSeasonFiles {
  readonly season: number;
  readonly 'provider-mappings': typeof mappings2026;
  readonly 'provider-evidence': unknown;
  readonly 'season-metadata': unknown;
  readonly 'driver-season-entries': unknown;
  readonly 'constructor-season-entries': unknown;
  readonly 'event-display-names': typeof eventDisplayNames2026;
}

/** A seasonal document kind -> its file name under `content/seasons/<season>/`. */
export const seasonalFileNames = Object.freeze({
  'provider-mappings': 'provider-mappings.json',
  'provider-evidence': 'provider-evidence.json',
  'season-metadata': 'season-metadata.json',
  'driver-season-entries': 'driver-entries.json',
  'constructor-season-entries': 'constructor-entries.json',
  'event-display-names': 'event-display-names.json',
} as const);

export type SeasonalKind = keyof typeof seasonalFileNames;

/** The repository path of one season's published document. */
export function seasonalPath(season: number, kind: SeasonalKind): string {
  return `content/seasons/${season}/${seasonalFileNames[kind]}`;
}

const files: readonly BundledSeasonFiles[] = Object.freeze([
  Object.freeze({
    season: 2026,
    'provider-mappings': mappings2026,
    'provider-evidence': evidence2026,
    'season-metadata': metadata2026,
    'driver-season-entries': driverEntries2026,
    'constructor-season-entries': constructorEntries2026,
    'event-display-names': eventDisplayNames2026,
  }),
]);

/** Every bundled season's files, ascending by season. */
export function bundledSeasonFiles(): readonly BundledSeasonFiles[] {
  return files;
}

/** The bundled seasons, ascending. */
export function bundledSeasons(): number[] {
  return files.map((f) => f.season);
}

/** One bundled season's files, or `undefined` when it is not bundled. */
export function bundledSeasonFilesFor(
  season: number,
): BundledSeasonFiles | undefined {
  return files.find((f) => f.season === season);
}

/**
 * The season a run or admin read uses when storage names no current season
 * yet (a fresh environment before its first publication): the latest bundled
 * season that has started by `now`'s UTC year, else the earliest bundled one.
 * Never a season without bundled content, so it cannot name a season the
 * Worker could not publish.
 */
export function bootstrapSeason(
  now: Date,
  seasons: readonly number[] = bundledSeasons(),
): number {
  if (seasons.length === 0) throw new Error('No bundled season');
  const year = now.getUTCFullYear();
  const started = seasons.filter((s) => s <= year);
  return started.length > 0 ? Math.max(...started) : Math.min(...seasons);
}
