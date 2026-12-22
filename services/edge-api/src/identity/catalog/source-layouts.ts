import legacy from './legacy-source-spec.json';
import {
  bundledSeasons,
  seasonalFileNames,
  seasonalPath,
  type SeasonalKind,
} from '../../content/bundled-seasons';
import { hashIdentityProjection } from '../discovery/keys';
import type { Document } from './model';

/** Repository path of each sealed source -> its document kind. */
export type SourceSpec = Readonly<Record<string, string>>;
type SourceDocument = { readonly path: string; readonly document: Document };

/** The season-independent published sources: the four canonical registries. */
export const registrySourceSpec: SourceSpec = Object.freeze({
  'content/registries/drivers.json': 'driver-registry',
  'content/registries/constructors.json': 'constructor-registry',
  'content/registries/circuits.json': 'circuit-registry',
  'content/registries/events.json': 'event-registry',
});

/**
 * The published layout for `seasons`: the registries plus each season's six
 * files. For the bundled seasons it is exactly `source-spec.json`, which the
 * identity corpus scripts read (a test keeps the two equal).
 */
export function publishedSourceSpecFor(seasons: readonly number[]): SourceSpec {
  const spec: Record<string, string> = { ...registrySourceSpec };
  for (const season of seasons)
    for (const kind of Object.keys(seasonalFileNames) as SeasonalKind[])
      spec[seasonalPath(season, kind)] = kind;
  return Object.freeze(spec);
}

/**
 * The catalog's source set (ADR 0033 D1): the published identity files of
 * every bundled season, which carry no `.mock` or `.development` suffix. The
 * bundled context seals exactly these, and every new seed or base import must
 * name exactly these paths. The fixture overrides are not part of it.
 */
export const publishedSourceSpec: SourceSpec =
  publishedSourceSpecFor(bundledSeasons());

/**
 * The season a published seasonal path belongs to, or `null` for a registry
 * (or any path outside `content/seasons/<season>/`).
 */
export function seasonOfPath(path: string): number | null {
  const match = /^content\/seasons\/(\d{4})\//.exec(path);
  return match ? Number(match[1]) : null;
}

/**
 * The layout every catalog revision sealed before ADR 0033 D1 carries: R0,
 * P0 and the staging and production revisions built on them. It names the
 * mock and development files of that time and includes the fixture overrides.
 *
 * A sealed path is an identifier, never re-read from the working tree, so
 * historical seeds and base-import decisions stay valid history and their
 * lineage still rebuilds. Only the identity corpus tools read these paths, and
 * they read them from Git at pinned commits.
 */
export const legacySourceSpec: SourceSpec = Object.freeze({ ...legacy });

/**
 * The semantic hash of the only fixture overrides document a legacy revision
 * may carry: `content/seasons/2026/overrides.mock.json` without its `$schema`
 * hint, exactly as R0 and P0 sealed it. Pinned so that accepting a legacy base
 * never widens what the runtime admitted before the split.
 */
export const legacyOverridesSemanticHash =
  'sha256:7a0cf6280af5fd1992dd59cd56973ddd2c025e651c2c07df18feae1dfc89a3dd';

const byPath = (a: string, b: string) => (a < b ? -1 : 1);

/**
 * The one layout whose paths are exactly `paths`, each once; otherwise null.
 * The published layout may name any non-empty set of seasons, each complete;
 * the legacy layout is the sealed 2026 set only.
 */
export function sourceLayoutFor(paths: readonly string[]): SourceSpec | null {
  if (new Set(paths).size !== paths.length) return null;
  const seasons = [
    ...new Set(paths.map(seasonOfPath).filter((s): s is number => s !== null)),
  ].sort((a, b) => a - b);
  const bundled = bundledSeasons();
  const published =
    seasons.length === 0
      ? null
      : seasons.join() === bundled.join()
        ? publishedSourceSpec
        : publishedSourceSpecFor(seasons);
  for (const layout of [published, legacySourceSpec]) {
    if (layout === null) continue;
    const keys = Object.keys(layout);
    if (
      keys.length === paths.length &&
      keys.every((path) => paths.includes(path))
    )
      return layout;
  }
  return null;
}

/** Whether `layout` is a published layout (any season set), not the legacy one. */
export function isPublishedLayout(layout: SourceSpec | null): boolean {
  return layout !== null && layout !== legacySourceSpec;
}

/** Every document kind either layout names, legacy order first. */
export function sourceKinds(): string[] {
  return [
    ...new Set([
      ...Object.values(legacySourceSpec),
      ...Object.values(publishedSourceSpec),
    ]),
  ];
}

/**
 * A published document as a legacy revision could have sealed it: the circuit
 * registry without its venue zones (ADR 0033 D4). The season display-name
 * document has no legacy path at all (D6). Nothing else is removed, and the
 * input is never mutated.
 */
function legacyView(kind: string, document: Document): Document {
  if (kind !== 'circuit-registry' || !Array.isArray(document.circuits))
    return document;
  return {
    ...document,
    circuits: document.circuits.map((row) => {
      if (row === null || typeof row !== 'object' || Array.isArray(row))
        return row;
      return Object.fromEntries(
        Object.entries(row).filter(([key]) => key !== 'timezone'),
      );
    }),
  };
}

/**
 * The base digest a revision sealed in the legacy layout must carry for the
 * deployed published content to support it at run time.
 *
 * It is today's published documents under their legacy paths, plus the
 * revision's own fixture overrides, which must be exactly the pinned legacy
 * document. So the runtime accepts a legacy revision exactly when it would
 * have before the split: while every published document is unchanged, apart
 * from the presentation content a legacy revision cannot carry (venue zones
 * and season display names, ADR 0033 D4 and D6). Any other change to a
 * published document makes it unsupported, as before.
 *
 * A legacy revision admitted this way still publishes its own sealed content:
 * no zone, and the registry's labels as names. The new presentation reaches
 * a published environment only through a revision that seals it.
 *
 * Returns null when the revision is not in the legacy layout or carries any
 * other overrides document.
 */
export async function legacyBaseDigest(
  revisionDocuments: readonly SourceDocument[],
  publishedDocuments: readonly SourceDocument[],
): Promise<string | null> {
  if (
    sourceLayoutFor(revisionDocuments.map((d) => d.path)) !== legacySourceSpec
  )
    return null;
  const overrides = revisionDocuments.find(
    (d) => legacySourceSpec[d.path] === 'overrides',
  );
  if (
    !overrides ||
    (await hashIdentityProjection(overrides.document)) !==
      legacyOverridesSemanticHash
  )
    return null;
  // The legacy layout is the 2026 set: only the registries and 2026 files of
  // the published content can stand in for it.
  const byKind = new Map(
    publishedDocuments
      .filter((d) => [null, 2026].includes(seasonOfPath(d.path)))
      .map((d) => {
        const kind = publishedSourceSpec[d.path]!;
        return [kind, legacyView(kind, d.document)];
      }),
  );
  const documents = Object.keys(legacySourceSpec)
    .sort(byPath)
    .map((path) => {
      const kind = legacySourceSpec[path]!;
      return {
        path,
        document: kind === 'overrides' ? overrides.document : byKind.get(kind),
      };
    });
  if (documents.some((d) => d.document === undefined)) return null;
  return hashIdentityProjection(documents);
}

/**
 * The one base the deployed published content supported immediately before
 * the first curated dataset (ADR 0033 step 5): the legacy base that P0 sealed
 * and that the staging revision R2 and the production revision P0 still carry
 * (dataset 2026.11.22.1).
 *
 * Curating the published documents ends `legacyBaseDigest` support for it, so
 * without this a deploy would stop every scheduled run in staging and
 * production until a curated revision is active, which ADR 0033 D2 forbids.
 * It admits exactly what the runtime admitted before that change, and nothing
 * new: a revision in the legacy layout, with the pinned overrides, whose own
 * sealed documents hash to this digest. Such a revision publishes its own
 * sealed content, as before.
 *
 * Transitional: removed by the change after the curated revision is active in
 * both environments.
 */
export const predecessorBaseDigest =
  'sha256:923719d216136f8d9dac22e40433a5110ff926f1eec5eb79661fb56711a7709a';

/** Whether a revision's sealed base is exactly the predecessor base. */
export async function isPredecessorBase(
  revisionDocuments: readonly SourceDocument[],
  baseContentDigest: string,
): Promise<boolean> {
  if (baseContentDigest !== predecessorBaseDigest) return false;
  if (
    sourceLayoutFor(revisionDocuments.map((d) => d.path)) !== legacySourceSpec
  )
    return false;
  const overrides = revisionDocuments.find(
    (d) => legacySourceSpec[d.path] === 'overrides',
  );
  if (
    !overrides ||
    (await hashIdentityProjection(overrides.document)) !==
      legacyOverridesSemanticHash
  )
    return false;
  const documents = [...revisionDocuments]
    .sort((a, b) => byPath(a.path, b.path))
    .map(({ path, document }) => ({ path, document }));
  return (await hashIdentityProjection(documents)) === predecessorBaseDigest;
}
