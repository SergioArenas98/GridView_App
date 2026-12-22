import type {
  ContentManifest,
  SeasonSnapshotMeta,
  SnapshotMeta,
} from '../contract/types';
import type {
  ProviderSourceId,
  QuotaWindowClass,
  QuotaWindowKind,
} from '../providers/provider-source';

export type StoredMeta =
  Omit<SeasonSnapshotMeta, 'requestId'> | Omit<SnapshotMeta, 'requestId'>;

export type SnapshotDocumentName =
  | 'bootstrap'
  | 'home'
  | 'season'
  | 'calendar'
  | `grand-prix:${number}`
  | `grand-prix:${number}:results`
  /** A sprint round's sprint classification. Absent on other rounds. */
  | `grand-prix:${number}:sprint-results`
  | 'drivers'
  | 'constructors'
  | 'circuits'
  | 'standings:drivers'
  | 'standings:constructors'
  | `driver:${string}`
  | `constructor:${string}`
  | `circuit:${string}`
  | 'content:manifest'
  /** The season media catalog (ADR 0032). Absent from pre-M4 versions. */
  | 'media';

export interface StoredSnapshot<TData = unknown> {
  data: TData;
  meta: StoredMeta;
  documentName: SnapshotDocumentName;
  resourceIdentity: string;
}

export type SyncJobCategory =
  | 'season-calendar'
  | 'event-schedule'
  | 'profiles'
  | 'standings'
  | 'results'
  | 'home-rebuild';

export type QuotaWarningLevel =
  'normal' | 'warning' | 'high' | 'critical' | 'unknown';

/**
 * One locally modelled rate-limit window for one source.
 *
 * The collection is extensible rather than a fixed set of fields, so a source
 * publishing per-second and per-hour limits and one publishing per-second and
 * per-minute limits are both representable without adding
 * `perSecondRemaining` / `perHourRemaining` columns.
 *
 * Every figure is a GridView-local counter derived from a published limit.
 * Neither adopted source returns quota headers
 * (GridView_Provider_Evaluation.md §8.6), so none of this is read from a
 * response.
 */
export interface QuotaWindowState {
  window: QuotaWindowKind;
  windowClass: QuotaWindowClass;
  /** The published limit for this window, or the test-only fixture for `mock`. */
  limit: number;
  durationSeconds: number;
  used: number;
  remaining: number;
  windowStartedAt: string;
  resetsAt: string;
  /**
   * Consecutive times this window has reached zero without an intervening
   * window that stayed clean. Bounded, and what separates a single normal
   * burst saturation from repeated saturation.
   */
  saturationStreak: number;
}

export interface QuotaState {
  /** Canonical internal source this state belongs to. Never published. */
  sourceId: ProviderSourceId;
  /** `true` when `limit` values are GridView test fixtures, not published policy. */
  testOnly: boolean;
  windows: QuotaWindowState[];
  lastProviderSuccessAt: string | null;
  lastProviderFailureAt: string | null;
  retryAfter: string | null;
  usageByJobCategory: Partial<Record<SyncJobCategory, number>>;
  warningLevel: QuotaWarningLevel;
}

export interface SyncState {
  season: number;
  lastStartedAt: string | null;
  lastCompletedAt: string | null;
  lastFailedAt: string | null;
  lastFailureCategory: string | null;
  lastSuccessByJob: Partial<Record<SyncJobCategory, string>>;
  lastFailureByJob: Partial<Record<SyncJobCategory, string>>;
  lastSkippedJobs: SyncJobCategory[];
  lastPublicationVersion: string | null;
  lastPublicationStatus: string | null;
}

/**
 * The internal per-version publication-metadata sidecar record (ADR 0025 D3).
 *
 * Season and version are carried by the immutable storage key itself and are
 * deliberately not duplicated here. Adding a field is a `schemaVersion`
 * decision, never a silent shape change.
 *
 * It carries no provider payload, no secret and no personal data: one schema
 * version and one release-wide ordering timestamp.
 */
export interface PublicationMetadataRecord {
  readonly schemaVersion: 1;
  readonly sourceOrderingInput: string;
}

export interface ContentMetadata {
  schemaVersion: number;
  contentVersion: string;
  mediaVersion: string | null;
  supportedSeasons: number[];
  attributionVersion: string | null;
  minimumApiSchemaVersion: number;
  lastPublishedAt: string;
}

export interface SnapshotStorage {
  writeVersionedDocument(
    season: number,
    version: string,
    document: StoredSnapshot,
  ): Promise<void>;
  readVersionedDocument(
    season: number,
    version: string,
    documentName: SnapshotDocumentName,
  ): Promise<StoredSnapshot | null>;
  /**
   * The exact set of document names one version generated, or `null` when the
   * version carries no inventory.
   *
   * `null` is a distinct answer from `[]`: the first means "this version never
   * recorded what it holds", which no completeness or cache decision may be
   * derived from, and the second means "this version recorded that it holds
   * nothing". Callers must not collapse them.
   */
  readVersionInventory(
    season: number,
    version: string,
  ): Promise<SnapshotDocumentName[] | null>;
  /**
   * Records the exact inventory of one inactive version. Written before the
   * version is verified complete, and removed with the version by
   * `deleteUnpublishedVersion`.
   */
  writeVersionInventory(
    season: number,
    version: string,
    documentNames: readonly SnapshotDocumentName[],
  ): Promise<void>;
  /**
   * The raw stored publication-metadata sidecar for one version, or `null`
   * when the key holds nothing (ADR 0025 D3).
   *
   * Deliberately typed `unknown` rather than `PublicationMetadataRecord`: the
   * value comes back as whatever JSON the key holds, and a truncated write or
   * a hand-edited entry deserializes to something that is not a record while
   * still being valid JSON. Every reader goes through
   * `readStoredPublicationMetadata`, which classifies it. Declaring the
   * validated type here would be a claim about a read that no implementation
   * can make.
   *
   * An implementation must let a read failure **throw** rather than report it
   * as `null`: *absent* and *unreadable* are different facts about a version,
   * and ADR 0025 D8's fail-closed classification depends on the distinction
   * being real rather than collapsed by one adapter.
   */
  readPublicationMetadata(season: number, version: string): Promise<unknown>;
  /**
   * Writes one version's publication-metadata sidecar.
   *
   * The record is immutable once written. This operation is the raw store; the
   * conflicting-rewrite guard lives above it in
   * `writePublicationMetadataOnce`, so both adapters share one rule.
   */
  writePublicationMetadata(
    season: number,
    version: string,
    record: PublicationMetadataRecord,
  ): Promise<void>;
  /**
   * Removes one version's publication-metadata sidecar.
   *
   * `deleteUnpublishedVersion` already removes it with the rest of the version
   * through the shared snapshot prefix; this exists so a cleanup path that
   * addresses the sidecar explicitly does not have to reconstruct its key.
   */
  deletePublicationMetadata(season: number, version: string): Promise<void>;
  getActiveVersion(season: number): Promise<string | null>;
  setActiveVersion(season: number, version: string): Promise<void>;
  getPreviousVersion(season: number): Promise<string | null>;
  setPreviousVersion(season: number, version: string | null): Promise<void>;
  getCurrentSeason(): Promise<number | null>;
  setCurrentSeason(season: number): Promise<void>;
  getSyncState(season: number): Promise<SyncState | null>;
  setSyncState(season: number, state: SyncState): Promise<void>;
  /**
   * Reads the modelled quota state for one source. Source selection is
   * required at compile time, so one source can never be served another
   * source's record.
   */
  getQuotaState(sourceId: ProviderSourceId): Promise<QuotaState | null>;
  /** Writes under the source-specific key only. */
  setQuotaState(sourceId: ProviderSourceId, state: QuotaState): Promise<void>;
  getContentMetadata(): Promise<ContentMetadata | null>;
  setContentMetadata(metadata: ContentMetadata): Promise<void>;
  listVersions(season: number): Promise<string[]>;
  deleteUnpublishedVersion(season: number, version: string): Promise<void>;
}

export function contentMetadataFromManifest(
  manifest: ContentManifest,
  lastPublishedAt: string,
): ContentMetadata {
  return {
    schemaVersion: 1,
    contentVersion: manifest.contentVersion,
    mediaVersion: manifest.mediaVersion,
    supportedSeasons: manifest.supportedSeasons,
    attributionVersion: manifest.attributionVersion,
    minimumApiSchemaVersion: manifest.minimumApiSchemaVersion,
    lastPublishedAt,
  };
}
