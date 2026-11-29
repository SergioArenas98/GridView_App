/**
 * The curated media content the Worker bundles (ADR 0032 D4).
 *
 * Three inputs, all reviewed repository content and all imported at build
 * time, exactly like the season metadata in
 * `sync/coordinated/outcome/metadata.ts`. There is no store, binding or
 * second pointer: changing media needs a reviewed Worker deploy.
 *
 * - `content/media/media-assets.json`: the one descriptor source;
 * - `content/media/media-rights.json`: the rights register, read at the
 *   publication boundary (`./rights.ts`);
 * - `content/media/catalogs/<season>.json`: association-only season catalogs.
 *   None exists yet. A new file must also be added to `bundledCatalogFiles`;
 *   a test refuses a catalog file the bundle does not import.
 *
 * `validate:content` has already proven each file's shape, references and
 * derived `catalogVersion`, so nothing here hashes. A test pins every bundled
 * catalog to its digest as well.
 */

import descriptorSource from '../../../../content/media/media-assets.json';
import rightsRegister from '../../../../content/media/media-rights.json';
import catalog2026 from '../../../../content/media/catalogs/2026.json';
import {
  assembleSeasonMediaCatalog,
  emptySeasonMediaCatalog,
  type SeasonMediaCatalogFile,
} from '../contract/media-catalog/catalog.mjs';
import type { MediaAsset, SeasonMediaCatalog } from '../contract/types';
import type { MediaRightsRegister } from './rights';

/** One curated catalog file, as `media-catalog.schema.json` defines it. */
export interface CuratedCatalogFile extends SeasonMediaCatalogFile {
  readonly catalogVersion: string;
  /**
   * Every `catalogVersion` this season's catalog had before the current one,
   * append-only. It is what lets publication tell a newer bundle from a stale
   * one (`../publication/sequenced/media-policy.ts`).
   */
  readonly previousCatalogVersions?: readonly string[];
}

/** The curated media inputs one publication decision reads. */
export interface MediaBundle {
  readonly descriptors: ReadonlyMap<string, MediaAsset>;
  readonly catalogs: ReadonlyMap<number, CuratedCatalogFile>;
  readonly register: MediaRightsRegister;
}

/** Every curated season catalog the Worker bundles. Empty: none exists yet. */
const bundledCatalogFiles: readonly CuratedCatalogFile[] = [
  catalog2026 as unknown as CuratedCatalogFile,
];

/** Builds a bundle from already-validated curated content. */
export function mediaBundleFrom(input: {
  readonly descriptors: readonly MediaAsset[];
  readonly catalogs: readonly CuratedCatalogFile[];
  readonly register: MediaRightsRegister;
}): MediaBundle {
  return {
    descriptors: new Map(input.descriptors.map((asset) => [asset.id, asset])),
    catalogs: new Map(input.catalogs.map((file) => [file.season, file])),
    register: input.register,
  };
}

/** The bundle this Worker build carries. */
export const bundledMedia: MediaBundle = mediaBundleFrom({
  descriptors: (descriptorSource as { assets: MediaAsset[] }).assets,
  catalogs: bundledCatalogFiles,
  register: rightsRegister as unknown as MediaRightsRegister,
});

/**
 * The season's published catalog content (ADR 0032 D5): the curated catalog
 * resolved against the descriptor source, or the explicit empty catalog with
 * `catalogVersion: null` for a season with no catalog file (state 2).
 */
export function seasonMediaCatalogFor(
  season: number,
  bundle: MediaBundle = bundledMedia,
): SeasonMediaCatalog {
  const file = bundle.catalogs.get(season);
  if (file === undefined) return emptySeasonMediaCatalog(season);
  return assembleSeasonMediaCatalog(
    file,
    bundle.descriptors,
    file.catalogVersion,
  );
}

/**
 * Every catalog version this bundle knows for the season: its current one
 * and every version it superseded. `null` (no curated catalog) is never a
 * member; a season with no catalog file knows nothing.
 */
export function knownCatalogVersions(
  season: number,
  bundle: MediaBundle = bundledMedia,
): ReadonlySet<string> {
  const file = bundle.catalogs.get(season);
  if (file === undefined) return new Set();
  return new Set([
    file.catalogVersion,
    ...(file.previousCatalogVersions ?? []),
  ]);
}

/** The seasons with a curated catalog file, ascending. */
export function bundledCatalogSeasons(
  bundle: MediaBundle = bundledMedia,
): number[] {
  return [...bundle.catalogs.keys()].sort((a, b) => a - b);
}
