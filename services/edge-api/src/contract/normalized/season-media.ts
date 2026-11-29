/**
 * The season media catalog (`GET /v1/seasons/{season}/media`, ADR 0032 D1/D3).
 *
 * Two layers, kept apart on purpose:
 *
 * - **Structure** (`seasonMediaCatalogCheck`): the closed shape, through the
 *   same `objectOf`/`arrayOf` discipline as every normalized entity, with
 *   `MediaAsset` reused unchanged from `./media`.
 * - **Semantics** (`seasonMediaCatalogProblems` in
 *   `../media-catalog/catalog.mjs`): what a shape cannot say - the requested
 *   season, unique ids and natural keys, references, entity and category
 *   agreement, catalog eligibility of each asset, and the null-version rule.
 *   Run only when the structure is sound, because the rules index into it.
 *
 * The derived `catalogVersion` is checked separately and asynchronously
 * (`catalogVersionIsCurrent`), because computing it hashes.
 *
 * Curated approval (rights records, identity registries, file placement) is
 * not a contract concern: it belongs to `npm run validate:content`.
 */

import {
  CATALOG_VERSION_PATTERN,
  catalogVersionIsCurrent,
  seasonMediaCatalogProblems,
  type CatalogProblem,
} from '../media-catalog/catalog.mjs';
import type { SeasonMediaCatalog } from '../types';
import { collect, type ContractIssue } from './issues';
import { mediaAsset } from './media';
import { objectOf, type Field } from './object';
import {
  arrayOf,
  gridViewId,
  intAtLeast,
  nullable,
  patterned,
  seasonYear,
  slug,
  type Check,
} from './values';

const driverPortraitFields: readonly Field[] = [
  { key: 'driverId', check: slug },
  { key: 'constructorId', check: slug },
  { key: 'mediaId', check: gridViewId },
];

const constructorLinkFields: readonly Field[] = [
  { key: 'constructorId', check: slug },
  { key: 'mediaId', check: gridViewId },
];

const grandPrixLayoutFields: readonly Field[] = [
  { key: 'round', check: intAtLeast(1) },
  { key: 'circuitId', check: slug },
  { key: 'mediaId', check: gridViewId },
];

const seasonMediaCatalogFields: readonly Field[] = [
  { key: 'season', check: seasonYear },
  {
    key: 'catalogVersion',
    check: nullable(patterned(CATALOG_VERSION_PATTERN)),
  },
  { key: 'assets', check: arrayOf(mediaAsset) },
  { key: 'driverPortraits', check: arrayOf(objectOf(driverPortraitFields)) },
  { key: 'constructorCars', check: arrayOf(objectOf(constructorLinkFields)) },
  { key: 'constructorLogos', check: arrayOf(objectOf(constructorLinkFields)) },
  { key: 'grandPrixLayouts', check: arrayOf(objectOf(grandPrixLayoutFields)) },
];

/** The closed structural check for one `SeasonMediaCatalog`. */
export const seasonMediaCatalogCheck: Check = objectOf(
  seasonMediaCatalogFields,
);

/** The result of validating one catalog payload. */
export interface SeasonMediaCatalogValidation {
  /** Structural contract issues; when any exist, semantics were not run. */
  readonly issues: readonly ContractIssue[];
  /** Semantic problems, relative to `path`. */
  readonly problems: readonly CatalogProblem[];
}

/**
 * Validates a catalog payload requested for `season`: structure first, then
 * semantics. Valid only when both lists are empty.
 */
export function validateSeasonMediaCatalog(
  value: unknown,
  {
    season,
    path = 'data',
  }: { readonly season: number; readonly path?: string },
): SeasonMediaCatalogValidation {
  const issues = collect(path, (collector) =>
    seasonMediaCatalogCheck(value, path, collector),
  );
  if (issues.length > 0) return { issues, problems: [] };
  const problems = seasonMediaCatalogProblems(value as SeasonMediaCatalog, {
    season,
  }).map((problem) => ({ path: `${path}${problem.path}`, code: problem.code }));
  return { issues, problems };
}

/**
 * Whether a structurally and semantically valid catalog carries its derived
 * `catalogVersion` (ADR 0032 D4). A `null` version is current only for the
 * empty catalog of a season with no curated catalog.
 */
export function seasonMediaCatalogVersionIsCurrent(
  catalog: SeasonMediaCatalog,
): Promise<boolean> {
  return catalogVersionIsCurrent(catalog);
}
