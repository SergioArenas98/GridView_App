/**
 * The operator surface for season media (ADR 0032 D12): curated
 * republication and the read-only drift report. Only the sequenced
 * publication service implements it; a Worker without the sequencer
 * authority exposes neither operation.
 */

import type { PublicationResult } from '../publisher';

/** Where a season's publication authority stands, for the drift report. */
export type MediaDriftAuthority =
  | 'active'
  | 'genesis'
  | 'not-sequenced'
  | 'unavailable'
  /** Active, but the release's inventory or `media` document did not read. */
  | 'unreadable';

/**
 * One season's line. The `null` fields are unknown because the active
 * release could not be compared (no active sequencer release, or a failed
 * read). Values are versions and flags only, never catalog content.
 */
export interface MediaDriftEntry {
  readonly season: number;
  readonly authority: MediaDriftAuthority;
  readonly activeVersion: string | null;
  readonly activeHasMedia: boolean | null;
  readonly activeCatalogVersion: string | null;
  readonly bundledCatalogVersion: string | null;
  /** Every bundled asset holds a current permission now. */
  readonly bundleRightsCurrent: boolean;
  /**
   * Every asset the active `media` document serves holds a current
   * permission now. `false` means a lapsed asset is still being served and
   * must be withdrawn through curated content; publication never removes it
   * on its own (ADR 0032 D6).
   */
  readonly activeRightsCurrent: boolean | null;
  /** The active `media` document's canonical content equals the bundle's. */
  readonly contentEqual: boolean | null;
  /** The active catalog is newer than anything this bundle knows. */
  readonly bundleBehind: boolean | null;
  /** A curated republication would change the season's `media` document. */
  readonly needsRepublication: boolean | null;
}

export interface MediaDriftReport {
  readonly entries: readonly MediaDriftEntry[];
}

export interface CuratedMediaCommands {
  republishCuratedMedia(season: number): Promise<PublicationResult>;
  /** Without `seasons`, every season the Worker bundles content for. */
  mediaDrift(seasons?: readonly number[]): Promise<MediaDriftReport>;
}

/**
 * Closes curated republication for the one season a cutover control names,
 * exactly as `CutoverPausedPublicationCommands` closes ordinary publication
 * and rollback for it (ADR 0025 D12 step 1). The drift report is read-only
 * and always delegated.
 */
export class CutoverPausedCuratedMediaCommands implements CuratedMediaCommands {
  constructor(
    private readonly inner: CuratedMediaCommands,
    private readonly pausedSeason: number,
  ) {}

  async republishCuratedMedia(season: number): Promise<PublicationResult> {
    if (season !== this.pausedSeason) {
      return this.inner.republishCuratedMedia(season);
    }
    return {
      status: 'rejected',
      season,
      version: '',
      previousVersion: null,
      reason: 'season-paused-for-cutover',
      cachePurgeOk: true,
      cachePurge: 'not-required',
      pointerMaintenance: 'not-required',
      purgedUrls: [],
    };
  }

  mediaDrift(seasons?: readonly number[]): Promise<MediaDriftReport> {
    return this.inner.mediaDrift(seasons);
  }
}
