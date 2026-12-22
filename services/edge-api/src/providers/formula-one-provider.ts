import type {
  Circuit,
  Constructor,
  ConstructorSeasonEntry,
  ConstructorStanding,
  Driver,
  DriverSeasonEntry,
  DriverStanding,
  GrandPrix,
  RaceResult,
} from '../contract/types';
import type { SyncJobCategory } from '../storage/types';
import type { ProviderRequestMetrics } from './provider-metrics';
import type { ProviderQuotaPolicy, ProviderSourceId } from './provider-source';

export interface ProviderStatus {
  /** Canonical internal source this status describes. Never published. */
  sourceId: ProviderSourceId;
  status: 'ok' | 'degraded' | 'rate_limited' | 'unavailable';
}

export interface ProviderSeasonSource {
  season: number;
  contentVersion: string;
  mediaVersion: string | null;
  attributionVersion: string | null;
  sourceUpdatedAt: string;
  seasonLabel: string | null;
  calendar: GrandPrix[];
  results: RaceResult[];
  /**
   * Sprint classifications, one per sprint round that has one. Optional and
   * additive: a source without sprints, and every pre-sprint source, omits it,
   * and it then publishes exactly what it did before.
   */
  sprintResults?: RaceResult[];
  drivers: Driver[];
  constructors: Constructor[];
  circuits: Circuit[];
  driverEntries: DriverSeasonEntry[];
  constructorEntries: ConstructorSeasonEntry[];
  driverStandings: DriverStanding[];
  constructorStandings: ConstructorStanding[];
}

export interface FormulaOneProvider {
  /** Human-readable implementation name. Never an identity input. */
  readonly name: string;
  /**
   * Canonical internal source identity (gap G6). Identity comes from this
   * typed value, never from `name` or any other free-form string, and never
   * reaches a public v1 DTO.
   */
  readonly sourceId: ProviderSourceId;
  /**
   * The published rate-limit windows GridView models locally for this source.
   * Nothing is read from a provider response: neither adopted source returns
   * quota headers (GridView_Provider_Evaluation.md §8.6).
   */
  readonly quotaPolicy: ProviderQuotaPolicy;
  /**
   * Typed request accounting. Required, so an implementation that forgets
   * telemetry fails to compile instead of silently reporting zero.
   */
  requestMetrics(): ProviderRequestMetrics;
  fetchSeasonSource(
    season: number,
    jobs: SyncJobCategory[],
  ): Promise<ProviderSeasonSource>;
  getProviderStatus(): Promise<ProviderStatus>;
}

export class ProviderError extends Error {
  constructor(
    readonly category: string,
    message = 'Provider operation failed.',
  ) {
    super(message);
    this.name = 'ProviderError';
  }
}

/**
 * Bounded reasons GridView may decline to send. Deliberately a closed union:
 * this value reaches structured logs and the internal admin response, so an
 * adapter must not be able to place a provider-controlled string here.
 */
export type ProviderNotAttemptedCategory =
  | 'provider-rate-limit-deferred'
  | 'provider-limiter-unavailable'
  | 'provider-request-invalid';

/**
 * Raised when GridView decided **not to send** a request, so nothing left the
 * Worker: a local rate-limit deferral, or a limiter that could not answer and
 * therefore failed closed.
 *
 * Deliberately **not** a `ProviderError`. A `ProviderError` means the provider
 * was contacted and something went wrong, and the synchronization service
 * records one attempted provider request for it. This means the opposite, and
 * recording an attempt for it would inflate quota usage and provider failure
 * timestamps for a request that was never made.
 *
 * `ProviderRateLimitedError` is its mirror image and must not be reused here:
 * that one means the upstream answered 429 *after* an attempt.
 */
export class ProviderRequestNotAttemptedError extends Error {
  constructor(
    readonly category: ProviderNotAttemptedCategory,
    /** Local pacing hint for a future scheduler. G5 remains open. */
    readonly retryAt?: string,
    message = 'No provider request was attempted.',
  ) {
    super(message);
    this.name = 'ProviderRequestNotAttemptedError';
  }
}

export class ProviderRateLimitedError extends ProviderError {
  constructor(readonly retryAfter: string) {
    super('provider-rate-limited', 'Provider rate limit reached.');
    this.name = 'ProviderRateLimitedError';
  }
}
