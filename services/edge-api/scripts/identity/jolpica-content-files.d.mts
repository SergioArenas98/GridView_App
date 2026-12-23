import type {
  PinnedJolpica,
  Published,
  PublishedKind,
  RegistryKind,
  SeasonKind,
} from './jolpica-content-rules.mjs';
export interface PinnedSeason {
  readonly season: number;
  /** Repository path of the season's values.json. */
  readonly values: string;
}
export const repoRoot: string;
export const pinnedSeasons: readonly PinnedSeason[];
export const registryFiles: Readonly<Record<RegistryKind, string>>;
export function seasonFiles(season: number): Record<SeasonKind, string>;
export const valuesFile: string;
/** The values document extracted from a complete custody capture root. */
export function extractPinnedValues(
  captureRoot: string,
): Record<string, unknown>;
export function loadPinnedJolpica(file?: string): PinnedJolpica;
export function loadPublished(
  root?: string,
  pinned?: readonly PinnedSeason[],
): Published;
export function derivedFiles(
  published: Published,
): { path: string; text: string }[];
export function formatPublished(
  kind: PublishedKind,
  document: Record<string, unknown>,
): string;
export const zoneOf: (latitude: number, longitude: number) => string;
