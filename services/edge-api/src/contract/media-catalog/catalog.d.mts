import type {
  MediaAsset,
  SeasonMediaCatalog,
  SeasonMediaConstructorLink,
  SeasonMediaDriverPortrait,
  SeasonMediaGrandPrixLayout,
} from '../types';

/**
 * The association content of a curated `content/media/catalogs/<season>.json`
 * file (ADR 0032 D4): what `resolveSeasonMediaCatalog` reads. The curated
 * file's own bookkeeping fields (`kind`, `status`, `catalogVersion`) are
 * ignored here.
 */
export interface SeasonMediaCatalogFile {
  readonly season: number;
  readonly driverPortraits: readonly SeasonMediaDriverPortrait[];
  readonly constructorCars: readonly SeasonMediaConstructorLink[];
  readonly constructorLogos: readonly SeasonMediaConstructorLink[];
  readonly grandPrixLayouts: readonly SeasonMediaGrandPrixLayout[];
}

export type CatalogAssociationList =
  | 'driverPortraits'
  | 'constructorCars'
  | 'constructorLogos'
  | 'grandPrixLayouts';

export interface CatalogAssociationRule {
  readonly entityType: 'driver' | 'constructor' | 'circuit';
  readonly category: 'portrait' | 'car' | 'logo' | 'circuit_layout';
  readonly subject: 'driverId' | 'constructorId' | 'circuitId';
  readonly fields: readonly string[];
}

/** A semantic finding: where (relative path) and what kind. Never a value. */
export interface CatalogProblem {
  readonly path: string;
  readonly code: string;
}

export const MEDIA_CATALOG_DIGEST_FORMAT: 'gv-media-catalog/1';
export const CATALOG_VERSION_PATTERN: RegExp;
export const MEDIA_VERSION_PATTERN: RegExp;
export const MEDIA_VARIANT_SLOTS: readonly [
  'thumbnail',
  'card',
  'detail',
  'hero',
];
export const CATALOG_MEDIA_FORMATS: readonly ['webp', 'png'];
export const CATALOG_ASSOCIATIONS: Readonly<
  Record<CatalogAssociationList, CatalogAssociationRule>
>;
export const CATALOG_ASSOCIATION_LISTS: readonly CatalogAssociationList[];

export function associationKey(
  list: CatalogAssociationList,
  link: Readonly<Record<string, unknown>>,
): string;
export function canonicalJsonText(value: unknown): string;
export function normalizeMediaAsset(asset: MediaAsset): MediaAsset;
export function canonicalMediaCatalogInput(
  catalog: Omit<SeasonMediaCatalog, 'catalogVersion'>,
): Omit<SeasonMediaCatalog, 'catalogVersion'>;
export function mediaCatalogDigestText(
  catalog: Omit<SeasonMediaCatalog, 'catalogVersion'>,
): string;
export function deriveCatalogVersion(
  catalog: Omit<SeasonMediaCatalog, 'catalogVersion'>,
): Promise<string>;
export function mediaAssetEligibilityProblems(
  asset: MediaAsset,
): CatalogProblem[];
export function seasonMediaCatalogProblems(
  catalog: SeasonMediaCatalog,
  options: { readonly season: number },
): CatalogProblem[];
export function catalogVersionIsCurrent(
  catalog: SeasonMediaCatalog,
): Promise<boolean>;
export function resolveSeasonMediaCatalog(
  catalogFile: SeasonMediaCatalogFile,
  descriptors: ReadonlyMap<string, MediaAsset>,
): Promise<SeasonMediaCatalog>;
export function assembleSeasonMediaCatalog(
  catalogFile: SeasonMediaCatalogFile,
  descriptors: ReadonlyMap<string, MediaAsset>,
  catalogVersion: string,
): SeasonMediaCatalog;
export function emptySeasonMediaCatalog(season: number): SeasonMediaCatalog;
