import published from './source-spec.json';
import legacy from './legacy-source-spec.json';
import { hashIdentityProjection } from '../discovery/keys';
import type { Document } from './model';

/** Repository path of each sealed source -> its document kind. */
export type SourceSpec = Readonly<Record<string, string>>;
type SourceDocument = { readonly path: string; readonly document: Document };

/**
 * The catalog's source set (ADR 0033 D1): the published identity files, which
 * carry no `.mock` or `.development` suffix. The bundled context seals exactly
 * these, and every new seed or base import must name exactly these paths.
 * The fixture overrides are not part of it.
 */
export const publishedSourceSpec: SourceSpec = Object.freeze({ ...published });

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

/** The one layout whose paths are exactly `paths`, each once; otherwise null. */
export function sourceLayoutFor(paths: readonly string[]): SourceSpec | null {
  if (new Set(paths).size !== paths.length) return null;
  for (const layout of [publishedSourceSpec, legacySourceSpec]) {
    const keys = Object.keys(layout);
    if (
      keys.length === paths.length &&
      keys.every((path) => paths.includes(path))
    )
      return layout;
  }
  return null;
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
 * The base digest a revision sealed in the legacy layout must carry for the
 * deployed published content to support it at run time.
 *
 * It is today's published documents under their legacy paths, plus the
 * revision's own fixture overrides, which must be exactly the pinned legacy
 * document. So the runtime accepts a legacy revision exactly when it would
 * have before the split: while every published document is unchanged. Any
 * change to a published document makes it unsupported, as before.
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
  const byKind = new Map(
    publishedDocuments.map((d) => [publishedSourceSpec[d.path], d.document]),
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
