/** A parsed published or Jolpica JSON document. */
type Json = Record<string, unknown>;
/** The pinned Jolpica values (`values.json`), exactly as Jolpica writes them. */
export interface PinnedJolpica {
  readonly drivers: readonly Json[];
  readonly constructors: readonly Json[];
  readonly circuits: readonly Json[];
  /** `{round, raceName, circuitId}` per 2026 race. */
  readonly races: readonly Json[];
  /** Jolpica circuitId to the season of its earliest race. */
  readonly circuitFirstSeason: Readonly<Record<string, string>>;
}
export type PublishedKind =
  | 'driver-registry'
  | 'constructor-registry'
  | 'circuit-registry'
  | 'event-display-names'
  | 'provider-mappings'
  | 'provider-evidence';
export const jolpicaLicenceNotice: string;
export const zoneDataNotice: string;
export const internalJolpicaNotice: string;
export const notes: Readonly<Record<string, string>>;
export function deriveJolpicaContent(
  documents: Readonly<Record<PublishedKind, Json>>,
  jolpica: PinnedJolpica,
  zoneOf: (latitude: number, longitude: number) => string,
): Record<PublishedKind, Json>;
export function checkedZone(zone: unknown, where: string): string;
