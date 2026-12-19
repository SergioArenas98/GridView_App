import { publishedSourceSpec, sourceLayoutFor } from './source-layouts';

/**
 * ADR 0033 D2: mock development data never reaches a published environment
 * (staging or production). This module holds the pure rules; the identity
 * admin service and the publication paths apply them.
 */

/** The only source status a published environment accepts. */
export const curatedStatus = 'curated';

/**
 * Whether new catalog artifacts must be curated (ADR 0033 D2, point 2).
 *
 * `curated-only` is the default: absent means published. An installation that
 * may use mock content (local development and tests) must say so with
 * `mock-allowed`. Any other value is a configuration error, never a
 * permissive default.
 */
export type IdentityContentPolicy = 'curated-only' | 'mock-allowed';
export function resolveIdentityContentPolicy(
  value: string | undefined,
): IdentityContentPolicy {
  if (value === undefined || value === 'curated-only') return 'curated-only';
  if (value === 'mock-allowed') return value;
  throw new Error(
    'IDENTITY_CONTENT_POLICY must be curated-only or mock-allowed.',
  );
}

export interface ArtifactSourceStatus {
  readonly path: string;
  readonly sourceStatus: string;
}

/**
 * Why a new seed or base-import artifact is not acceptable for a published
 * environment: it is not exactly the published source layout, or a source's
 * status is not `curated`. Each problem names a source path and its status,
 * never content. Empty when the artifact is acceptable.
 *
 * Revisions sealed before this rule (R0, P0, R2 and later) stay valid
 * history; only a new seed or base-import operation is checked.
 */
export function uncuratedArtifactSources(
  sources: readonly ArtifactSourceStatus[],
): string[] {
  const problems: string[] = [];
  if (sourceLayoutFor(sources.map((s) => s.path)) !== publishedSourceSpec)
    problems.push('source set is not the published layout');
  for (const s of sources)
    if (s.sourceStatus !== curatedStatus)
      problems.push(`${s.path}: ${String(s.sourceStatus)}`);
  return problems;
}

/**
 * Reads the path and status of every source of an untrusted artifact, or
 * null when its shape is not a source list.
 */
export function artifactSourceStatuses(
  artifact: unknown,
): ArtifactSourceStatus[] | null {
  const sources = (artifact as { sources?: unknown } | null)?.sources;
  if (!Array.isArray(sources) || sources.length === 0) return null;
  const out: ArtifactSourceStatus[] = [];
  for (const s of sources as unknown[]) {
    const v = s as { path?: unknown; sourceStatus?: unknown } | null;
    if (typeof v?.path !== 'string' || typeof v.sourceStatus !== 'string')
      return null;
    out.push({ path: v.path, sourceStatus: v.sourceStatus });
  }
  return out;
}
