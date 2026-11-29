/**
 * How the sequenced publication service treats the season `media` document
 * (ADR 0032 D5, D6, D12). One module, so ordinary publication, rollback,
 * curated republication and the drift report apply the same rules.
 *
 * ## The rules
 *
 * - **Continuity (D5).** Once the active release carries `media`, every later
 *   release carries one. A candidate without it is refused as
 *   `media-document-required`.
 * - **Rollback (D6).** The target's sporting documents with the **active**
 *   release's `media` document, verbatim, or none when the active release has
 *   none. A withdrawn catalog is never resurrected from history.
 * - **The echo.** `mediaVersion` in `bootstrap` and `content:manifest` always
 *   equals the carried document's `catalogVersion`, or `null` without one.
 * - **Stale-bundle safeguard (D6 "Regression boundaries", decided in M4).**
 *   Each curated catalog file lists every `catalogVersion` it superseded
 *   (`previousCatalogVersions`, append-only). A bundle may replace the active
 *   catalog only if it *knows* the active version: it is the bundle's current
 *   version or one of its superseded ones. A Worker built from an older bundle
 *   does not know a version published after it, so it cannot replace it. The
 *   rule fails closed: a curator who forgets to record the superseded version
 *   gets a held catalog, never a regression.
 * - **Rights at the publication boundary.** Every asset the bundle would
 *   publish must hold a current permission at the publication instant
 *   (`media/rights.ts`), so an expired permission is never newly published.
 *
 * ## Holding instead of refusing
 *
 * An ordinary publication exists to move sporting data, and media must never
 * block it (ADR 0032 "Consequences"). So when the bundle's catalog is not
 * publishable - stale, a lapsed permission, or a version that is not its
 * digest - an ordinary publication **holds** media: it carries the active
 * release's `media` document forward exactly as rollback does (or publishes
 * none when the active release has none) and logs why. Curated republication,
 * an operator action that exists only to change media, refuses instead.
 */

import {
  canonicalJsonText,
  catalogVersionIsCurrent,
} from '../../contract/media-catalog/catalog.mjs';
import type {
  BootstrapData,
  ContentManifest,
  SeasonMediaCatalog,
} from '../../contract/types';
import { publicationRightsProblems } from '../../media/rights';
import type { MediaRightsRegister } from '../../media/rights';
import type { SnapshotStorage, StoredSnapshot } from '../../storage/types';
import { readStoredInventory } from '../version-inventory';

/** The `media` document of one release, as far as a decision may rely on it. */
export type ReleaseMedia =
  /** No release, a release with no `media` document, or no inventory. */
  | { readonly kind: 'none' }
  | {
      readonly kind: 'document';
      readonly document: StoredSnapshot<SeasonMediaCatalog>;
    }
  /** The inventory or the named document could not be read. */
  | { readonly kind: 'unavailable' };

const noMedia: ReleaseMedia = { kind: 'none' };

/**
 * Reads one release's `media` document through its exact inventory.
 *
 * A version whose inventory is `absent` predates exact inventories, and so
 * predates media too: it has none. A malformed or unreadable inventory, or an
 * inventory naming a document that does not read, is `unavailable`, never
 * `none`: deciding continuity on a guess could drop a published catalog.
 */
export async function readReleaseMedia(
  storage: SnapshotStorage,
  season: number,
  version: string | null,
): Promise<ReleaseMedia> {
  if (version === null) return noMedia;
  const inventory = await readStoredInventory(storage, season, version);
  if (inventory.kind === 'absent') return noMedia;
  if (inventory.kind !== 'documents') return { kind: 'unavailable' };
  if (!inventory.documents.includes('media')) return noMedia;
  try {
    const document = await storage.readVersionedDocument(
      season,
      version,
      'media',
    );
    if (document === null) return { kind: 'unavailable' };
    return {
      kind: 'document',
      document: document as StoredSnapshot<SeasonMediaCatalog>,
    };
  } catch {
    return { kind: 'unavailable' };
  }
}

/** The `media` document among a release's documents, when there is one. */
export function mediaDocumentOf(
  documents: readonly StoredSnapshot[],
): StoredSnapshot<SeasonMediaCatalog> | null {
  const found = documents.find((document) => document.documentName === 'media');
  return (found as StoredSnapshot<SeasonMediaCatalog> | undefined) ?? null;
}

/** Whether two catalogs carry the same canonical content. */
export function sameCatalogContent(
  left: SeasonMediaCatalog,
  right: SeasonMediaCatalog,
): boolean {
  return canonicalJsonText(left) === canonicalJsonText(right);
}

/**
 * Returns the documents with `media` replaced by `media` (or removed when it
 * is `null`) and the `mediaVersion` echo set to match. Nothing else changes,
 * and the inputs are not mutated.
 */
export function withMediaDocument(
  documents: readonly StoredSnapshot[],
  media: StoredSnapshot<SeasonMediaCatalog> | null,
): StoredSnapshot[] {
  const echo = media === null ? null : media.data.catalogVersion;
  const result = documents
    .filter((document) => document.documentName !== 'media')
    .map((document) => withMediaVersionEcho(document, echo));
  return media === null ? result : [...result, media];
}

function withMediaVersionEcho(
  document: StoredSnapshot,
  mediaVersion: string | null,
): StoredSnapshot {
  if (
    document.documentName !== 'bootstrap' &&
    document.documentName !== 'content:manifest'
  ) {
    return document;
  }
  const data = document.data as BootstrapData | ContentManifest;
  if (data.mediaVersion === mediaVersion) return document;
  return { ...document, data: { ...data, mediaVersion } };
}

/** Why a bundle's catalog may not replace the active one. */
export type MediaHoldCause =
  /** The active catalog is newer than anything this bundle knows. */
  | 'bundle-behind'
  /** An asset lacks a current permission at the publication instant. */
  | 'rights-not-current'
  /** The catalog's `catalogVersion` is not its derived digest. */
  | 'catalog-version-stale';

export type MediaAdmission =
  | { readonly kind: 'publish' }
  | { readonly kind: 'hold'; readonly cause: MediaHoldCause };

export interface MediaAdmissionInput {
  /** The catalog the bundle would publish. */
  readonly candidate: SeasonMediaCatalog;
  /** The active release's catalog, or `null` when it carries none. */
  readonly active: SeasonMediaCatalog | null;
  /** Every catalog version the bundle knows for the season. */
  readonly known: ReadonlySet<string>;
  readonly register: MediaRightsRegister;
  /** The publication instant the permissions must cover. */
  readonly at: Date;
}

/**
 * Whether the bundle's catalog may be published over the active one.
 *
 * Checked in order: the digest, the permissions, then the stale-bundle rule.
 * An active catalog with `catalogVersion: null` (nothing ever curated) can be
 * superseded by any bundle; so can an active catalog equal to the candidate.
 */
export async function mediaAdmission(
  input: MediaAdmissionInput,
): Promise<MediaAdmission> {
  if (!(await catalogVersionIsCurrent(input.candidate))) {
    return { kind: 'hold', cause: 'catalog-version-stale' };
  }
  if (
    publicationRightsProblems(input.candidate, input.register, input.at)
      .length > 0
  ) {
    return { kind: 'hold', cause: 'rights-not-current' };
  }
  const active = input.active;
  if (
    active !== null &&
    active.catalogVersion !== null &&
    active.catalogVersion !== input.candidate.catalogVersion &&
    !input.known.has(active.catalogVersion)
  ) {
    return { kind: 'hold', cause: 'bundle-behind' };
  }
  return { kind: 'publish' };
}

/**
 * The media held in place of a candidate's: the active release's document
 * with the candidate document's envelope (so the release's stamping applies
 * to it like any other document), or no document when the active release has
 * none.
 */
export function heldMediaDocument(
  candidate: StoredSnapshot<SeasonMediaCatalog>,
  active: ReleaseMedia & { kind: 'none' | 'document' },
): StoredSnapshot<SeasonMediaCatalog> | null {
  if (active.kind === 'none') return null;
  return { ...candidate, data: active.document.data };
}
