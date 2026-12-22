import {
  parseCutoverControl,
  type CutoverControl,
} from '../publication/cutover/control';

const validEnvironments = ['development', 'staging', 'production'] as const;
const validProviderModes = ['mock', 'none', 'coordinated'] as const;

/**
 * Which authority decides `activeVersion`/`previousVersion` for a season
 * (ADR 0025 D6, D12).
 *
 * `legacy` - the existing Workers KV `active:{season}`/`previous:{season}`
 * pointers, written by `SnapshotPublisher` and read by the public router. This
 * is the default and the only value any deployed environment uses.
 *
 * `sequencer` - the two-phase `SeasonPublicationSequencer` protocol
 * (ADR 0025). Selecting it only makes the integrated path *constructible*; the
 * sequencer itself still refuses every mutator until a season's cutover has
 * reached `cutoverState: 'active'` (or a season was born `genesis`). Which
 * environment has done so is recorded in `docs/technical/GridView_Environments.md`.
 */
export type EnvironmentName = (typeof validEnvironments)[number];
export type ProviderMode = (typeof validProviderModes)[number];
export type PublicationAuthorityMode = 'legacy' | 'sequencer';
export type IdentityCatalogMode = 'bundled' | 'compare' | 'runtime';
export function resolveIdentityCatalogMode(
  value?: string,
): IdentityCatalogMode {
  if (value === undefined) return 'bundled';
  if (value === 'bundled' || value === 'compare' || value === 'runtime')
    return value;
  throw new ConfigurationError(
    'IDENTITY_CATALOG_MODE must be bundled, compare or runtime.',
  );
}

/**
 * U9: the closed inventory-policy vocabulary (design §11.1). Parsed strictly:
 * absent is `strict`, and anything outside the two values is a configuration
 * error, never a permissive default.
 */
export type IdentityInventoryMode = 'strict' | 'optional-drivers';
export function resolveIdentityInventoryMode(
  value?: string,
): IdentityInventoryMode {
  if (value === undefined || value === 'strict') return 'strict';
  if (value === 'optional-drivers') return value;
  throw new ConfigurationError(
    'IDENTITY_INVENTORY_MODE must be strict or optional-drivers.',
  );
}

/**
 * The inventory mode an **operational** run may select (U10, design §11.1).
 *
 * `strict` is the default under every catalog mode. `optional-drivers` is
 * accepted only together with `IDENTITY_CATALOG_MODE=runtime`: bundled and
 * compare authority cannot enable it, and nothing falls back to strict when it
 * is refused - the configuration is simply invalid. Runtime binding and
 * installation checks follow in `identityConfiguration`. Selecting it is an
 * explicit, owner-approved configuration change; no committed environment
 * selects it.
 */
export function resolveOperationalInventoryMode(
  value: string | undefined,
  catalogMode: IdentityCatalogMode,
): IdentityInventoryMode {
  const mode = resolveIdentityInventoryMode(value);
  if (mode === 'strict' || catalogMode === 'runtime') return mode;
  throw new ConfigurationError(
    'IDENTITY_INVENTORY_MODE=optional-drivers requires IDENTITY_CATALOG_MODE=runtime.',
  );
}

interface TestOnlyBindings {
  __LOCAL_STORAGE?: import('../storage/types').SnapshotStorage;
  __PROVIDER_RATE_LIMITER?: import('../providers/http/provider-rate-limiter').ProviderRateLimiterClient;
  __CLOCK?: import('../runtime/clock').Clock;
  __LOGGER?: import('../logging/logger').Logger;
  __PROVIDER?: import('../providers/formula-one-provider').FormulaOneProvider;
  __CACHE_PURGER?: import('../cache/purge').CachePurgeAdapter;
  __SNAPSHOT_VALIDATOR?: import('../validation/snapshot-validator').SnapshotValidator;
  /**
   * An in-process season publication sequencer port (ADR 0025). Test-only: the
   * Integration path is disabled by default and tests never reach a real
   * Durable Object namespace, so this is how a test drives the two-phase
   * protocol.
   */
  __SEASON_PUBLICATION_SEQUENCER?: import('../publication/sequencer/port').SeasonPublicationSequencerPort;
  /**
   * The bounded retry budget the cutover preparation service reads a
   * checkpoint-named release with. Test-only, so a test drives the exhaustion
   * path deterministically instead of waiting on the real backoff.
   */
  __CUTOVER_RETRY?: import('../publication/cutover/migration').CutoverRetryPolicy;
  /**
   * The outbound transport the coordinated runtime would hand its hardened
   * HTTP client. Test-only: it lets a test count provider requests without
   * replacing the global `fetch`. The runtime reads it only after every
   * coordinated dependency gate has passed.
   */
  __PROVIDER_TRANSPORT?: import('../providers/http/provider-http-client').ProviderTransport;
  /**
   * How a composed coordinated runtime's reservation pacer waits. Test-only:
   * a test advances its own clock instead of sleeping on a timer. Read only
   * after every coordinated dependency gate has passed.
   */
  __PACER_SLEEP?: import('../providers/http/reservation-pacer').PacerSleep;
  /**
   * Cancels a coordinated run, linked into its run budget's signal. Test-only:
   * a deployed Worker's only cancellation source is the run budget.
   */
  __COORDINATED_RUN_SIGNAL?: AbortSignal;
  /**
   * How a coordinated run budget times its coordination deadline. Test-only:
   * a test fires it from its own clock instead of waiting on a timer. Read
   * only after every coordinated dependency gate has passed, and armed only
   * once a run holds its lease.
   */
  __RUN_BUDGET_TIMER?: import('../sync/coordinated/run-budget').RunBudgetTimer;
}

/** Bindings and variables available to the Worker. */
export interface Env extends TestOnlyBindings {
  /**
   * Public media bucket served at `/media/*` (ADR 0032 D9, M9). Declared by
   * staging only (`gridview-media-staging`, M10); wherever it is absent, every
   * media path answers 404.
   */
  MEDIA_BUCKET?: R2Bucket;
  /** U6 explicit selection; absence keeps reviewed bundled authority. */
  IDENTITY_CATALOG_MODE?: string;
  /** U9 whole-run inventory policy; absence is strict. Optional is refused before U10. */
  IDENTITY_INVENTORY_MODE?: string;
  /** U7 local-only opt-in must exactly name this installation; unset in all environments. */
  IDENTITY_BATCH_V1_COMPATIBILITY_INSTALLATION_ID?: string;
  /** U2 shadow capture only; absence is off. No catalog authority switch. */
  IDENTITY_DISCOVERY_MODE?: string;
  IDENTITY_ADMIN_MODE?: string;
  /**
   * ADR 0033 D2: whether a new catalog seed or base import may carry mock
   * content. Absent is `curated-only`; only local development and tests set
   * `mock-allowed`. Staging and production never set it.
   */
  IDENTITY_CONTENT_POLICY?: string;
  /**
   * ADR 0033 D2: the runtime publication guard, `off` or `enforce`. Absent
   * is `off`. Staging and production set `off` explicitly until each has
   * activated its first curated catalog revision.
   */
  PUBLISHED_CONTENT_GUARD?: string;
  /** Individually issued identity-only credentials. Secret binding, never a var. */
  IDENTITY_REVIEWER_CREDENTIALS?: string;
  IDENTITY_INSTALLATION_ID?: string;
  IDENTITY_CATALOG?: import('../identity/client').IdentityNamespace;
  ENVIRONMENT?: string;
  PROVIDER_MODE?: string;
  /** Optional egress only; unset selects the original direct transport. */
  JOLPICA_TRANSPORT?: string;
  /** HTTPS origin of the temporary proxy, without a path or query. */
  JOLPICA_PROXY_ORIGIN?: string;
  /** Proxy-only bearer credential. Supply as a Worker secret, never a var. */
  JOLPICA_PROXY_TOKEN?: string;
  /**
   * Selects the season publication authority (ADR 0025). Only the exact string
   * `sequencer` selects the two-phase protocol; anything else - including an
   * absent, empty or misspelled value - resolves to `legacy`, and the resolver
   * never throws on it. No `wrangler.toml` variable sets this in any
   * environment; it exists for the Integration path's own tests.
   */
  SEASON_PUBLICATION_AUTHORITY?: string;
  /**
   * The one cutover control (ADR 0025 D12 step 1). **Unset in development and
   * production.** Whether this repository's `env.staging` declares it, and
   * which value deployed staging carries, can differ; both are recorded in
   * `docs/technical/GridView_Environments.md`, not here.
   * `SEASON_PUBLICATION_AUTHORITY` staying unset still means no cutover
   * operation can be attempted.
   *
   * `seed:<season>` and `activate:<season>` each close that one season's legacy
   * mutation admission and permit exactly one of the two cutover operations. A
   * malformed non-empty value is a bounded `ConfigurationError`, never a silent
   * disable - see `publication/cutover/control.ts`.
   */
  SEASON_PUBLICATION_CUTOVER_CONTROL?: string;
  /**
   * Durable Object namespace backing the per-season publication sequencer
   * (ADR 0025 D1). Optional in the type because availability is
   * environment-specific: `wrangler.toml` declares the binding for
   * `env.staging` and `env.production`, not for development. Which environment has it
   * provisioned is recorded in `docs/technical/GridView_Environments.md` and
   * the staging runbook, not here. A bound namespace enables nothing by itself:
   * the resolver only looks it up when `SEASON_PUBLICATION_AUTHORITY` is
   * explicitly `sequencer`. Its absence is only reached in that mode, and the
   * resolver then fails closed to `sequencer-unavailable` rather than falling
   * back to the legacy authority.
   */
  SEASON_PUBLICATION_SEQUENCER?: DurableObjectNamespace;
  PUBLIC_BASE_URL?: string;
  ADMIN_TOKEN?: string;
  /**
   * U11 G5 recovery: "enabled" lets the operator recovery route schedule a
   * point-in-time restore and restart an object. Absent everywhere committed;
   * reading a bookmark never needs it.
   */
  RECOVERY_RESTORE?: string;
  /**
   * The season, or comma-separated distinct seasons (`2026,2027`), the
   * guarded ingest of a reviewed season batch accepts
   * (`POST /internal/admin/season/ingest`). Unset, the route is
   * disabled: it refuses before reading a body. Even when set, it admits
   * nothing outside `staging` and `production` (production only under its
   * genesis control), under `PROVIDER_MODE=coordinated`, without a reachable
   * sequencer, or while the bundled attribution record calls the batch's
   * source anything but `active` or `automatic`; in production every listed
   * season needs its own `genesis:` control. A value that is not a list of
   * four-digit seasons each with curated metadata is refused as
   * `ingest-misconfigured`, never read as a different season.
   */
  SEASON_BATCH_INGEST?: string;
  MOCK_PROVIDER_FAILURE?: string;
  MOCK_PROVIDER_INVALID_DATA?: string;
  MOCK_PROVIDER_SOURCE_UPDATED_AT?: string;
  MOCK_PROVIDER_CONTENT_VERSION?: string;
  GRIDVIEW_DATA?: KVNamespace;
  /**
   * Durable Object namespace backing the per-source provider reservation
   * coordinator (ADR 0021). Optional in the type because availability is
   * environment-specific (see `docs/technical/GridView_Environments.md`). A
   * bound namespace does not make provider requests possible - that is
   * governed by `PROVIDER_MODE` and whether a live adapter exists - and the
   * resolver fails closed when it is absent.
   */
  PROVIDER_RATE_LIMITER?: DurableObjectNamespace;
  /**
   * Durable Object namespace backing the global reconciliation ledger (G9;
   * runtime activation decision O-6). Optional in the type because
   * availability is environment-specific: only the demonstration Worker
   * (`env.e2e`) and, since release gate AU-4, staging declare it, with their
   * own `exports` entry and no migration; development and production do not
   * (see `docs/technical/GridView_Environments.md`).
   * The resolver fails closed: absent, or not a namespace, it answers `null`
   * and every coordinated run stops at `ledger-unbound`. A bound namespace
   * enables nothing by itself - the coordinated paths are reached only with
   * `PROVIDER_MODE=coordinated` and every other gated dependency.
   */
  RECONCILIATION_LEDGER?: DurableObjectNamespace;
  /**
   * `kv` makes a coordinated **staging** Worker's Jolpica transport answer
   * from controlled documents in its own `GRIDVIEW_DATA` namespace instead of
   * the network: the automatic-updates staging demonstration (ADR 0028 D10).
   * **Only the demonstration Worker (`env.e2e`) sets it**; staging's
   * coordinated runtime reads the network. Any other value, and `kv` outside a
   * coordinated staging Worker, is a configuration error, so production can
   * never select it (`src/providers/controlled/source.ts`).
   */
  CONTROLLED_PROVIDER_SOURCE?: string;
}

/**
 * Resolves the configured environment name.
 *
 * Unknown or missing values fall back to `development` so a misconfigured
 * deployment can never report itself as production.
 */
export function resolveEnvironment(value: string | undefined): EnvironmentName {
  if ((validEnvironments as readonly string[]).includes(value ?? '')) {
    return value as EnvironmentName;
  }
  console.warn(
    `Unknown ENVIRONMENT value "${value ?? ''}"; falling back to "development"`,
  );
  return 'development';
}

export interface RuntimeConfig {
  environment: EnvironmentName;
  providerMode: ProviderMode;
  publicationAuthorityMode: PublicationAuthorityMode;
  /**
   * Which season, if any, is closed to new legacy mutation admission while it
   * is being cut over, and which single cutover operation is permitted
   * (ADR 0025 D12). `disabled` in development and production; `env.staging`
   * has resolved to `{ kind: 'seed', season: 2026 }` since the 2026-09-12
   * deployment that uploaded it.
   */
  publicationCutoverControl: CutoverControl;
  publicBaseUrl: string | null;
}

export class ConfigurationError extends Error {
  constructor(message: string) {
    super(message);
    this.name = 'ConfigurationError';
  }
}

export type JolpicaTransportConfig =
  | { readonly mode: 'direct' }
  | { readonly mode: 'proxy'; readonly origin: string; readonly token: string };

/**
 * Resolve only at the provider transport seam, never into logged runtime
 * configuration. Direct mode ignores leftover proxy settings for reversibility.
 * Errors deliberately contain no supplied values (including URLs or secrets).
 */
export function resolveJolpicaTransport(env: Env): JolpicaTransportConfig {
  const mode = env.JOLPICA_TRANSPORT;
  if (mode === undefined || mode === 'direct') return { mode: 'direct' };
  if (mode !== 'proxy') {
    throw new ConfigurationError('JOLPICA_TRANSPORT must be direct or proxy.');
  }
  if (env.CONTROLLED_PROVIDER_SOURCE === 'kv') {
    throw new ConfigurationError(
      'Proxy transport cannot be combined with the controlled provider source.',
    );
  }
  let origin: URL;
  try {
    origin = new URL(env.JOLPICA_PROXY_ORIGIN ?? '');
  } catch {
    throw new ConfigurationError(
      'JOLPICA_PROXY_ORIGIN must be an HTTPS origin.',
    );
  }
  // Require a canonical origin spelling (optionally one trailing slash).
  // This also rejects credentials, paths, queries, fragments, backslashes,
  // whitespace and URL parser normalization tricks, including empty ? or #.
  if (
    origin.protocol !== 'https:' ||
    origin.port !== '' ||
    ![origin.origin, `${origin.origin}/`].includes(
      env.JOLPICA_PROXY_ORIGIN ?? '',
    ) ||
    /(^|\.)jolpi\.ca\.?$/.test(origin.hostname)
  ) {
    throw new ConfigurationError(
      'JOLPICA_PROXY_ORIGIN must be a separate canonical HTTPS origin on port 443.',
    );
  }
  const token = env.JOLPICA_PROXY_TOKEN;
  // RFC 6750 bearer syntax; reject whitespace/header injection and bound size.
  if (!token || token.length > 4096 || !/^[A-Za-z0-9._~+/-]+=*$/.test(token)) {
    throw new ConfigurationError('JOLPICA_PROXY_TOKEN must be a bearer token.');
  }
  return { mode: 'proxy', origin: origin.origin, token };
}

/**
 * Resolves `PROVIDER_MODE` (runtime activation decision O-1).
 *
 * - `mock`: the whole-season mock provider through `SynchronizationService`.
 *   Refused in production.
 * - `none`: no provider, so nothing is synchronized.
 * - `coordinated`: the coordinated runtime (`src/sync/coordinated/`), admitted
 *   in staging and production only. **Admitting the value activates nothing.**
 *   The demonstration Worker (`env.e2e`) and, since release gate AU-4, staging
 *   select it; production does not. Wherever it is selected, every
 *   coordinated run is refused before any provider request while no
 *   `RECONCILIATION_LEDGER` namespace is bound (`ledger-unbound`).
 *
 * Any other value, and `coordinated` in development, is a `ConfigurationError`.
 */
export function resolveProviderMode(
  value: string | undefined,
  environment: EnvironmentName,
): ProviderMode {
  if (value === undefined) {
    if (environment === 'production') return 'none';
    if (environment === 'development') return 'mock';
    throw new ConfigurationError(
      'PROVIDER_MODE must be set explicitly for staging.',
    );
  }
  const mode = value;
  if (!(validProviderModes as readonly string[]).includes(mode)) {
    throw new ConfigurationError(`Unknown PROVIDER_MODE "${mode}".`);
  }
  if (environment === 'production' && mode === 'mock') {
    throw new ConfigurationError(
      'The mock provider cannot be selected in production.',
    );
  }
  if (environment === 'development' && mode === 'coordinated') {
    // Local runs stay on the mock; tests inject the coordinated dependencies
    // directly instead of selecting the mode.
    throw new ConfigurationError(
      'The coordinated provider mode can be selected only in staging or production.',
    );
  }
  return mode as ProviderMode;
}

export function resolveIdentityDiscoveryMode(
  value: string | undefined,
): 'off' | 'shadow' {
  if (value === undefined || value === 'off') return 'off';
  if (value === 'shadow') return 'shadow';
  throw new ConfigurationError(
    'IDENTITY_DISCOVERY_MODE must be off or shadow.',
  );
}

/**
 * Resolves the publication authority mode.
 *
 * Fails safe rather than closed: only the exact string `sequencer` opts in, and
 * every other value - absent, empty, misspelled, wrong case - resolves to
 * `legacy` with no exception. A misconfiguration therefore keeps the existing
 * behaviour rather than breaking the Worker, which is the right direction for a
 * mode no deployed environment is meant to set.
 */
export function resolvePublicationAuthorityMode(
  value: string | undefined,
): PublicationAuthorityMode {
  return value === 'sequencer' ? 'sequencer' : 'legacy';
}

/**
 * Resolves the cutover control, failing closed on a malformed non-empty value.
 *
 * An operator who mistyped the control believes a season is paused. Resolving
 * that to `disabled` would leave the season openly mutable underneath them, so
 * it is a configuration failure instead - the same bounded one an unknown
 * `PROVIDER_MODE` produces, which the Worker maps to a 500 carrying no raw
 * value in either the response or the log line. The supplied value is
 * deliberately not echoed.
 */
export function resolvePublicationCutoverControl(
  value: string | undefined,
): CutoverControl {
  const control = parseCutoverControl(value);
  if (control === null) {
    throw new ConfigurationError(
      'SEASON_PUBLICATION_CUTOVER_CONTROL must be "seed:<supported season>", "activate:<supported season>" or "genesis:<supported season>", or a comma-separated list of those naming distinct seasons.',
    );
  }
  return control;
}

export function resolveRuntimeConfig(env: Env): RuntimeConfig {
  const environment = resolveEnvironment(env.ENVIRONMENT);
  return {
    environment,
    providerMode: resolveProviderMode(env.PROVIDER_MODE, environment),
    publicationAuthorityMode: resolvePublicationAuthorityMode(
      env.SEASON_PUBLICATION_AUTHORITY,
    ),
    publicationCutoverControl: resolvePublicationCutoverControl(
      env.SEASON_PUBLICATION_CUTOVER_CONTROL,
    ),
    publicBaseUrl: resolvePublicBaseUrl(env.PUBLIC_BASE_URL, environment),
  };
}

function resolvePublicBaseUrl(
  value: string | undefined,
  environment: EnvironmentName,
): string | null {
  if (!value) return null;
  try {
    const parsed = new URL(value);
    if (parsed.protocol !== 'https:') {
      throw new ConfigurationError('PUBLIC_BASE_URL must use https.');
    }
    parsed.pathname = '';
    parsed.search = '';
    parsed.hash = '';
    return parsed.toString().replace(/\/$/, '');
  } catch (error) {
    if (error instanceof ConfigurationError) throw error;
    throw new ConfigurationError(`Invalid PUBLIC_BASE_URL for ${environment}.`);
  }
}
