/** A parsed published or Jolpica JSON document. */
type Json = Record<string, unknown>;
/** The pinned Jolpica values (`values.json`), exactly as Jolpica writes them. */
export interface PinnedJolpica {
  readonly drivers: readonly Json[];
  readonly constructors: readonly Json[];
  readonly circuits: readonly Json[];
  /** `{round, raceName, circuitId}` per race of the season. */
  readonly races: readonly Json[];
  /** Jolpica circuitId to the season of its earliest race. */
  readonly circuitFirstSeason: Readonly<Record<string, string>>;
}
export type RegistryKind =
  'driver-registry' | 'constructor-registry' | 'circuit-registry';
export type SeasonKind =
  'event-display-names' | 'provider-mappings' | 'provider-evidence';
export type PublishedKind = RegistryKind | SeasonKind;
export interface PublishedSeason {
  readonly season: number;
  readonly documents: Readonly<Record<SeasonKind, Json>>;
}
export interface Published {
  readonly registries: Readonly<Record<RegistryKind, Json>>;
  readonly seasons: readonly (PublishedSeason & {
    readonly jolpica: PinnedJolpica;
  })[];
}
export const jolpicaLicenceNotice: string;
export const zoneDataNotice: string;
export const internalJolpicaNotice: string;
export const notes: Readonly<Record<string, string>>;
export function laterCircuitsNote(season: number): string;
export function deriveJolpicaContent(
  published: Published,
  zoneOf: (latitude: number, longitude: number) => string,
): {
  registries: Record<RegistryKind, Json>;
  seasons: PublishedSeason[];
};
export function checkedZone(zone: unknown, where: string): string;
