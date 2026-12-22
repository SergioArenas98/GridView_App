import { describe, expect, it } from 'vitest';

import config from '../../wrangler.toml?raw';
import worker, { type Env } from '../../src/index';
import { resolveRuntimeConfig } from '../../src/config/environment';
import { CutoverPreparationService } from '../../src/publication/cutover/service';
import { runtimeSnapshotValidator } from '../../src/validation/snapshot-validator';
import { adminRequest, createHarness } from '../support/edge-harness';
import {
  demonstrationSection,
  withoutDemonstration,
} from './demonstration-environment';
import {
  SEASON,
  checkpointFor,
  cutoverContext,
  immediateRetry,
  inProcessPort,
  type CutoverContext,
} from '../publication/cutover/support';

describe('wrangler staging configuration', () => {
  it('keeps the existing TOML configuration format authoritative', () => {
    const jsoncConfig = import.meta.glob('../../wrangler.jsonc', {
      eager: true,
    });
    expect(config).toContain('compatibility_date = "2026-07-01"');
    expect(Object.keys(jsoncConfig)).toHaveLength(0);
  });

  it('declares the staging Worker, workers.dev endpoint, KV binding and its explicitly empty schedule', () => {
    expect(config).toMatch(
      /\[env\.staging\][\s\S]*name = "gridview-api-staging"/,
    );
    expect(config).toMatch(/\[env\.staging\][\s\S]*workers_dev = true/);
    expect(config).toMatch(
      /\[env\.staging\.vars\][\s\S]*ENVIRONMENT = "staging"[\s\S]*\nPROVIDER_MODE = "coordinated"\n[\s\S]*PUBLIC_BASE_URL = "https:\/\/gridview-api-staging\.sejuma18\.workers\.dev"/,
    );
    expect(config).toMatch(
      /\[\[env\.staging\.kv_namespaces\]\][\s\S]*binding = "GRIDVIEW_DATA"[\s\S]*id = "1d0fb55486a745a1ad12e03d9f04942b"/,
    );
    expect(config).toMatch(/\[env\.staging\.triggers\]\ncrons = \[\]\n/);
  });

  it('requires the staging secrets without committing their values', () => {
    expect(config).toMatch(
      /\[env\.staging\.secrets\]\nrequired = \["ADMIN_TOKEN", "JOLPICA_PROXY_TOKEN", "IDENTITY_REVIEWER_CREDENTIALS"\]/,
    );
    expect(config).not.toContain('Bearer ');
    expect(config).not.toContain('replace-with-disposable-local-token');
    expect(config).not.toMatch(/^\s*JOLPICA_PROXY_TOKEN\s*=/m);
    // Only staging and production choose a transport and retain the proxy origin.
    expect(config.match(/^JOLPICA_TRANSPORT\s*=/gm)).toHaveLength(2);
    expect(config.match(/^JOLPICA_PROXY_ORIGIN\s*=/gm)).toHaveLength(2);
    expect(new Set(config.match(/^JOLPICA_PROXY_ORIGIN\s*=.*$/gm))).toEqual(
      new Set([
        'JOLPICA_PROXY_ORIGIN = "https://gridviewjol.vps.webdock.cloud"',
      ]),
    );
  });

  it('adds no account ID and binds production only to its own KV namespace', () => {
    expect(config).not.toMatch(/^account_id\s*=/m);
    expect(config).toMatch(
      /\[\[env\.production\.kv_namespaces\]\]\nbinding = "GRIDVIEW_DATA"\nid = "d76328b37da343db92d927142c072593"/,
    );
    expect(config).toMatch(
      /\[env\.production\.vars\][\s\S]*ENVIRONMENT = "production"[\s\S]*PROVIDER_MODE = "coordinated"/,
    );
  });
});

/** The top-level (development) `[vars]` table's own body, up to the next `[` header. */
function developmentVarsBlock(toml: string): string {
  const match = /^\[vars\]\n([\s\S]*?)\n\[/m.exec(toml);
  if (match?.[1] === undefined) throw new Error('[vars] not found');
  return match[1];
}

/** The `[env.staging.vars]` table's own body, up to the next `[` header. */
function stagingVarsBlock(toml: string): string {
  const match = /\[env\.staging\.vars\]\n([\s\S]*?)\n\[/.exec(toml);
  if (match?.[1] === undefined) throw new Error('[env.staging.vars] not found');
  return match[1];
}

/** The `[env.production.vars]` table's own body, up to the next `[` header. */
function productionVarsBlock(toml: string): string {
  const match = /\[env\.production\.vars\]\n([\s\S]*?)\n\[/.exec(toml);
  if (match?.[1] === undefined) {
    throw new Error('[env.production.vars] not found');
  }
  return match[1];
}

/** A table body's configured lines, with comments and blank lines dropped. */
function assignments(block: string): string[] {
  return block
    .split('\n')
    .map((line) => line.trim())
    .filter((line) => line !== '' && !line.startsWith('#'));
}

/** The string variables a vars table body assigns, by name. */
function variables(block: string): Map<string, string> {
  return new Map(
    assignments(block).map((line): [string, string] => {
      const match = /^([A-Z_]+) = "([^"]*)"$/.exec(line);
      if (match?.[1] === undefined || match[2] === undefined) {
        throw new Error(`unexpected vars line: ${line}`);
      }
      return [match[1], match[2]];
    }),
  );
}

/** The runtime configuration a vars table body resolves to. */
function resolvedVars(block: string): ReturnType<typeof resolveRuntimeConfig> {
  const vars = variables(block);
  return resolveRuntimeConfig({
    ENVIRONMENT: vars.get('ENVIRONMENT'),
    PROVIDER_MODE: vars.get('PROVIDER_MODE'),
    PUBLIC_BASE_URL: vars.get('PUBLIC_BASE_URL'),
    SEASON_PUBLICATION_AUTHORITY: vars.get('SEASON_PUBLICATION_AUTHORITY'),
    SEASON_PUBLICATION_CUTOVER_CONTROL: vars.get(
      'SEASON_PUBLICATION_CUTOVER_CONTROL',
    ),
  });
}

describe('season 2026 activation-phase configuration (ADR 0025 D12)', () => {
  // The season-2026 seed was committed on 2026-09-15 under `seed:2026` and the
  // `sequencer` authority. This file moves staging to the activation phase and
  // keeps the authority. The phase change alone activates nothing (below). Any
  // other staging control or authority must change these assertions
  // deliberately.

  it('selects exactly activate:2026 and sequencer after the three base staging variables', () => {
    // `PROVIDER_MODE` moved from `mock` to `none`, and `SEASON_BATCH_INGEST`
    // was added, by the staging season-batch ingest configuration
    // (`staging-season-batch-ingest.test.ts`); gate AU-4 moved the mode to
    // `coordinated`. The cutover values did not move.
    expect(assignments(stagingVarsBlock(config))).toEqual([
      'ENVIRONMENT = "staging"',
      'PROVIDER_MODE = "coordinated"',
      'PUBLIC_BASE_URL = "https://gridview-api-staging.sejuma18.workers.dev"',
      'JOLPICA_TRANSPORT = "direct"',
      'JOLPICA_PROXY_ORIGIN = "https://gridviewjol.vps.webdock.cloud"',
      'SEASON_PUBLICATION_CUTOVER_CONTROL = "activate:2026"',
      'SEASON_PUBLICATION_AUTHORITY = "sequencer"',
      'SEASON_BATCH_INGEST = "2026"',
      // Identity U11: the staging installation, runtime authority, and the
      // optional-driver inventory policy (P3; staging only).
      'IDENTITY_INSTALLATION_ID = "c45d60b8-a723-4b6e-8530-750592af2b94"',
      'IDENTITY_CATALOG_MODE = "runtime"',
      'IDENTITY_DISCOVERY_MODE = "off"',
      'IDENTITY_ADMIN_MODE = "read-only"',
      'IDENTITY_INVENTORY_MODE = "optional-drivers"',
      // ADR 0033 D2: enforced since its first curated revision is active.
      'PUBLISHED_CONTENT_GUARD = "enforce"',
    ]);
    // The seed phase is no longer configured anywhere.
    expect(config).not.toMatch(/^[^#\n]*"seed:/m);
    // Outside the demonstration Worker, each is assigned exactly twice: here
    // and in production's genesis configuration (W1,
    // `production-worker-config.test.ts`). The top-level development table
    // sets neither; the names still appear in the comments that explain the
    // values. The demonstration Worker assigns each once, for its own genesis
    // (`demonstration-worker-config.test.ts`).
    const elsewhere = withoutDemonstration(config);
    const demonstration = demonstrationSection(config);
    for (const name of [
      'SEASON_PUBLICATION_CUTOVER_CONTROL',
      'SEASON_PUBLICATION_AUTHORITY',
    ]) {
      const assigned = new RegExp(`^\\s*"?${name}"?\\s*=`, 'gm');
      expect(elsewhere.match(assigned), name).toHaveLength(2);
      expect(demonstration.match(assigned), name).toHaveLength(1);
    }
  });

  it('pins the production variables to the genesis configuration with the automatic path (AU-7)', () => {
    expect(assignments(productionVarsBlock(config))).toEqual([
      'ENVIRONMENT = "production"',
      'PROVIDER_MODE = "coordinated"',
      'PUBLIC_BASE_URL = "https://gridview-api-production.sejuma18.workers.dev"',
      'JOLPICA_TRANSPORT = "direct"',
      'JOLPICA_PROXY_ORIGIN = "https://gridviewjol.vps.webdock.cloud"',
      'SEASON_PUBLICATION_CUTOVER_CONTROL = "genesis:2026"',
      'SEASON_PUBLICATION_AUTHORITY = "sequencer"',
      'SEASON_BATCH_INGEST = "2026"',
      // U11 P4: production's own identity installation.
      'IDENTITY_INSTALLATION_ID = "98f14de8-d974-423a-bb78-dafe6251164a"',
      'IDENTITY_CATALOG_MODE = "runtime"',
      'IDENTITY_DISCOVERY_MODE = "off"',
      'IDENTITY_ADMIN_MODE = "read-only"',
      'IDENTITY_INVENTORY_MODE = "optional-drivers"',
      // ADR 0033 D2: enforced since its first curated revision is active.
      'PUBLISHED_CONTENT_GUARD = "enforce"',
    ]);
  });

  it('leaves the development variables exactly as they were', () => {
    expect(assignments(developmentVarsBlock(config))).toEqual([
      'ENVIRONMENT = "development"',
    ]);
  });

  it('resolves the staging variables to the season 2026 activation phase under the sequencer authority', () => {
    const resolved = resolvedVars(stagingVarsBlock(config));
    expect(resolved.environment).toBe('staging');
    expect(resolved.providerMode).toBe('coordinated');
    expect(resolved.publicationAuthorityMode).toBe('sequencer');
    expect(resolved.publicationCutoverControl).toEqual({
      kind: 'activate',
      season: 2026,
    });
  });

  it('resolves development to the legacy authority with no cutover control', () => {
    const development = resolvedVars(developmentVarsBlock(config));
    expect(development.environment).toBe('development');
    expect(development.publicationAuthorityMode).toBe('legacy');
    expect(development.publicationCutoverControl).toEqual({ kind: 'disabled' });
  });

  it('resolves production to the sequencer authority in the season 2026 genesis phase', () => {
    const production = resolvedVars(productionVarsBlock(config));
    expect(production.environment).toBe('production');
    expect(production.publicationAuthorityMode).toBe('sequencer');
    expect(production.publicationCutoverControl).toEqual({
      kind: 'genesis',
      season: 2026,
    });
  });

  it('keeps both existing staging bindings, the secret and observability, adds only the ledger, and keeps the schedule explicitly empty', () => {
    expect(config).toMatch(
      /\[\[env\.staging\.durable_objects\.bindings\]\]\nname = "PROVIDER_RATE_LIMITER"\nclass_name = "ProviderRateLimiter"/,
    );
    expect(config).toMatch(
      /\[\[env\.staging\.durable_objects\.bindings\]\]\nname = "SEASON_PUBLICATION_SEQUENCER"\nclass_name = "SeasonPublicationSequencer"/,
    );
    // Gate AU-4: the ledger class and its binding (`ledger-binding.test.ts`).
    expect(config).toMatch(
      /\[env\.staging\.exports\.ReconciliationLedger\]\ntype = "durable-object"\nstorage = "sqlite"/,
    );
    expect(config).toMatch(
      /\[\[env\.staging\.durable_objects\.bindings\]\]\nname = "RECONCILIATION_LEDGER"\nclass_name = "ReconciliationLedger"/,
    );
    expect(config).toMatch(
      /\[\[env\.staging\.kv_namespaces\]\]\nbinding = "GRIDVIEW_DATA"\nid = "1d0fb55486a745a1ad12e03d9f04942b"/,
    );
    expect(config).toMatch(
      /\[env\.staging\.secrets\]\nrequired = \["ADMIN_TOKEN", "JOLPICA_PROXY_TOKEN", "IDENTITY_REVIEWER_CREDENTIALS"\]/,
    );
    expect(config).toMatch(/\[env\.staging\.triggers\]\ncrons = \[\]\n/);
    expect(config).toMatch(
      /\[env\.staging\.observability\]\nenabled = true\nhead_sampling_rate = 1\n\n\[env\.staging\.observability\.logs\]\nenabled = true\npersist = true\ninvocation_logs = false/,
    );
  });

  it('uses separate staging and production media buckets', () => {
    expect(config).toMatch(
      /\[\[env\.staging\.r2_buckets\]\]\nbinding = "MEDIA_BUCKET"\nbucket_name = "gridview-media-staging"\n/,
    );
    expect(config).toMatch(
      /\[\[env\.production\.r2_buckets\]\]\nbinding = "MEDIA_BUCKET"\nbucket_name = "gridview-media-production"\n/,
    );
    expect(config.match(/^\[\[[^\]]*r2_buckets\]\]$/gm)).toHaveLength(2);
  });
});

/** A preparation service composed from one committed vars table. */
function committedService(
  block: string,
  context: CutoverContext,
): CutoverPreparationService {
  return new CutoverPreparationService({
    config: resolvedVars(block),
    authority: { mode: 'sequencer', port: context.port },
    storage: context.storage,
    validator: runtimeSnapshotValidator,
    logger: context.logger,
    clock: context.clock,
    retry: immediateRetry,
  });
}

describe('the committed activation phase activates nothing by itself (ADR 0025 D12)', () => {
  // `cutoverContext()` also composes a seed-phase service over the same
  // in-process sequencer. It stands in for the season-2026 seed that is
  // already committed. Every other service here is composed from a committed
  // vars table.

  it('neither seeds nor activates a season that holds no seed', async () => {
    const context = await cutoverContext();
    const staging = committedService(stagingVarsBlock(config), context);

    expect(await staging.status(SEASON)).toEqual({
      state: 'uninitialized',
      season: SEASON,
      phase: 'activate',
      admissionClosed: true,
    });
    expect(await staging.seed(checkpointFor())).toEqual({
      kind: 'refused',
      refusal: 'phase-not-permitted',
    });
    expect(await staging.activate(checkpointFor(), true)).toEqual({
      kind: 'failed',
      failure: 'cutover-not-seeded',
    });
    expect(await context.port.readAuthority(SEASON)).toEqual({
      cutoverState: 'uninitialized',
      authoritative: false,
    });
  });

  it('keeps a seeded season non-authoritative until the confirmed, fingerprint-bound activation', async () => {
    const context = await cutoverContext();
    expect((await context.service.seed(checkpointFor())).kind).toBe('seeded');
    const staging = committedService(stagingVarsBlock(config), context);

    expect(await staging.status(SEASON)).toMatchObject({
      state: 'seeded',
      phase: 'activate',
      admissionClosed: true,
      authoritative: false,
    });
    expect(await staging.seed(checkpointFor())).toEqual({
      kind: 'refused',
      refusal: 'phase-not-permitted',
    });
    expect(await staging.activate(checkpointFor(), false)).toEqual({
      kind: 'failed',
      failure: 'activation-not-confirmed',
    });
    expect(
      await staging.activate(
        checkpointFor({ migrationIdentity: 'a-different-attempt' }),
        true,
      ),
    ).toEqual({ kind: 'failed', failure: 'cutover-fingerprint-mismatch' });
    expect(await context.port.readAuthority(SEASON)).toMatchObject({
      cutoverState: 'seeded',
      authoritative: false,
    });

    expect((await staging.activate(checkpointFor(), true)).kind).toBe(
      'activated',
    );
    expect(await context.port.readAuthority(SEASON)).toMatchObject({
      cutoverState: 'active',
      authoritative: true,
    });
  });

  it('refuses both operations under the committed development and production variables', async () => {
    const context = await cutoverContext();
    await context.service.seed(checkpointFor());
    // Development has no control at all; production's `genesis:2026` phase
    // permits genesis only, never the staging seed or activation.
    for (const [block, refusal] of [
      [developmentVarsBlock(config), 'disabled'],
      [productionVarsBlock(config), 'phase-not-permitted'],
    ] as const) {
      const service = committedService(block, context);
      expect(await service.seed(checkpointFor())).toEqual({
        kind: 'refused',
        refusal,
      });
      expect(await service.activate(checkpointFor(), true)).toEqual({
        kind: 'refused',
        refusal,
      });
    }
    expect(await context.port.readAuthority(SEASON)).toMatchObject({
      cutoverState: 'seeded',
      authoritative: false,
    });
  });
});

/** The Worker env the committed staging vars produce, over an in-process port. */
function committedStagingEnv(): Env {
  const vars = variables(stagingVarsBlock(config));
  const value = (name: string): string => {
    const found = vars.get(name);
    if (found === undefined) throw new Error(`${name} is not committed`);
    return found;
  };
  return {
    ...createHarness().env,
    ENVIRONMENT: value('ENVIRONMENT'),
    PROVIDER_MODE: value('PROVIDER_MODE'),
    PUBLIC_BASE_URL: value('PUBLIC_BASE_URL'),
    SEASON_PUBLICATION_AUTHORITY: value('SEASON_PUBLICATION_AUTHORITY'),
    SEASON_PUBLICATION_CUTOVER_CONTROL: value(
      'SEASON_PUBLICATION_CUTOVER_CONTROL',
    ),
    __SEASON_PUBLICATION_SEQUENCER: inProcessPort(),
    __CUTOVER_RETRY: immediateRetry,
  };
}

async function body(response: Response): Promise<Record<string, unknown>> {
  return (await response.json()) as Record<string, unknown>;
}

describe('the committed staging variables at the Worker boundary', () => {
  const SEED = '/internal/admin/publication/cutover/seed';
  const ACTIVATE = '/internal/admin/publication/cutover/activate';

  it('refuses the seed route in the activation phase', async () => {
    const response = await worker.fetch(
      adminRequest(SEED, 'local-test-token', { checkpoint: checkpointFor() }),
      committedStagingEnv(),
    );
    expect(response.status).toBe(409);
    expect(response.headers.get('Cache-Control')).toBe('no-store');
    expect(await body(response)).toMatchObject({
      data: { kind: 'refused', refusal: 'phase-not-permitted' },
    });
  });

  it('admits the activation route only with the literal confirmActivation true', async () => {
    const env = committedStagingEnv();
    for (const confirmActivation of [undefined, false, 'true', 1, {}]) {
      const response = await worker.fetch(
        adminRequest(ACTIVATE, 'local-test-token', {
          checkpoint: checkpointFor(),
          confirmActivation,
        }),
        env,
      );
      expect(response.status).toBe(409);
      expect(await body(response)).toMatchObject({
        data: { kind: 'failed', failure: 'activation-not-confirmed' },
      });
    }
    // The literal `true` passes the phase gate and the confirmation, and then
    // reaches the sequencer, which holds no seed in this in-process port.
    const confirmed = await worker.fetch(
      adminRequest(ACTIVATE, 'local-test-token', {
        checkpoint: checkpointFor(),
        confirmActivation: true,
      }),
      env,
    );
    expect(confirmed.headers.get('Cache-Control')).toBe('no-store');
    expect(await body(confirmed)).toMatchObject({
      data: { kind: 'failed', failure: 'cutover-not-seeded' },
    });
  });
});
