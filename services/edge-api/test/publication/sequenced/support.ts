/**
 * Scaffolding for the Integration slice's tests (Phase 9B-6b): a real
 * `MemorySnapshotStorage`, an in-process `LocalSeasonPublicationSequencer` over
 * a `MemorySequencerHost`, and a `SequencedPublicationService` wired to both.
 *
 * The sequencer is seeded and activated from an initial legacy publication -
 * the same shape ADR 0025 D12's migration would produce - so the two-phase
 * protocol runs against a realistic committed baseline. Nothing here touches a
 * Durable Object binding, a provider, Workers KV or the network.
 */

import { MemoryCachePurgeAdapter } from '../../../src/cache/purge';
import { CapturingLogger } from '../../../src/logging/logger';
import { genesisFingerprint } from '../../../src/publication/cutover/genesis';
import { SnapshotPublisher } from '../../../src/publication/publisher';
import {
  revisionInputForDocument,
  snapshotRevision,
} from '../../../src/publication/snapshot-revision';
import {
  DurableObjectSeasonPublicationSequencer,
  durableObjectSequencerHost,
  LocalSeasonPublicationSequencer,
  MemorySequencerHost,
  SeasonPublicationCoordinator,
  SeasonPublicationSequencer,
  type CutoverSeed,
  type PerKeyState,
  type SeasonPublicationSequencerPort,
  type SequencerDurableHost,
  type SequencerNamespace,
  type SequencerOptions,
} from '../../../src/publication/sequencer';
import type { FreshnessPolicy } from '../../../src/publication/sequenced/freshness-horizon';
import { SequencedPublicationService } from '../../../src/publication/sequenced/service';
import { MockFormulaOneProvider } from '../../../src/providers/mock/mock-provider';
import { FixedClock, type Clock } from '../../../src/runtime/clock';
import {
  generateSnapshotSet,
  type GeneratedSnapshotSet,
} from '../../../src/snapshots/generator';
import { readStoredInventory } from '../../../src/publication/version-inventory';
import { MemorySnapshotStorage } from '../../../src/storage/local';
import type {
  SnapshotStorage,
  StoredSnapshot,
} from '../../../src/storage/types';
import { runtimeSnapshotValidator } from '../../../src/validation/snapshot-validator';

export const SEASON = 2026;
export const CUTOVER_FINGERPRINT = 'integration-cutover-2026';
/** The genesis identity a `cutover: 'genesis'` context commits. */
export const GENESIS_IDENTITY = 'gridview-integration-2026-genesis';
export const SEED_VERSION = 'v-seed-legacy';
/** Sits behind every generated set's `sourceUpdatedAt`, so a later publish is admitted. */
export const SEED_ORDERING_INPUT = '2026-07-10T00:00:00.000Z';
export const SEED_HIGH_WATER_MARK = '2026-07-10T00:00:00.000Z';

const ALL_JOBS = [
  'season-calendar',
  'event-schedule',
  'profiles',
  'standings',
  'results',
  'home-rebuild',
] as const;

export async function generatedSet(
  clock: FixedClock,
  version: string,
  overrides: { sourceUpdatedAt?: string; contentVersion?: string } = {},
): Promise<GeneratedSnapshotSet> {
  const source = await new MockFormulaOneProvider({
    clock,
    sourceUpdatedAt: overrides.sourceUpdatedAt,
    contentVersion: overrides.contentVersion,
  }).fetchSeasonSource(SEASON, [...ALL_JOBS]);
  return generateSnapshotSet(source, clock.now().toISOString(), version);
}

export interface HexCounter {
  (): string;
}

export function hexCounter(): HexCounter {
  let next = 0;
  return () => {
    next += 1;
    return next.toString(16).padStart(8, '0');
  };
}

export interface SequencedContext {
  readonly storage: MemorySnapshotStorage;
  readonly logger: CapturingLogger;
  readonly purger: MemoryCachePurgeAdapter;
  readonly coordinator: SeasonPublicationCoordinator;
  readonly port: SeasonPublicationSequencerPort;
  /**
   * Present only for the `durable-object` transport: the namespace the port
   * reaches the object through, whose `intercept` hook can lose an answer.
   */
  readonly transport: DurableTransport | null;
  readonly service: SequencedPublicationService;
  readonly legacy: SnapshotPublisher;
  readonly clock: FixedClock;
  readonly seedSet: GeneratedSnapshotSet;
}

/**
 * A storage view over a real `MemorySnapshotStorage` with the failure knobs the
 * Integration tests need and `MemorySnapshotStorage` alone cannot produce: a
 * sidecar or inventory read that throws (ADR 0025 D8 *unreadable*, D6 degraded),
 * and a document that reads back `null` at one version (D6 propagation lag).
 */
export class SidecarReadFailingStorage implements SnapshotStorage {
  failReadFor: string | null = null;
  readonly unreadableInventories = new Set<string>();
  readonly hiddenDocuments = new Set<string>();
  readonly inventoryReads: string[] = [];

  constructor(private readonly inner: MemorySnapshotStorage) {}

  async readPublicationMetadata(
    season: number,
    version: string,
  ): Promise<unknown> {
    if (this.failReadFor === version) {
      throw new Error('simulated sidecar read failure');
    }
    return this.inner.readPublicationMetadata(season, version);
  }

  async readVersionInventory(season: number, version: string) {
    this.inventoryReads.push(version);
    if (this.unreadableInventories.has(version)) {
      throw new Error('simulated inventory read failure');
    }
    return this.inner.readVersionInventory(season, version);
  }

  async readVersionedDocument(
    season: number,
    version: string,
    documentName: import('../../../src/storage/types').SnapshotDocumentName,
  ) {
    if (this.hiddenDocuments.has(`${version}|${documentName}`)) return null;
    return this.inner.readVersionedDocument(season, version, documentName);
  }

  // Everything else delegates verbatim.
  writeVersionedDocument: SnapshotStorage['writeVersionedDocument'] = (...a) =>
    this.inner.writeVersionedDocument(...a);
  writeVersionInventory: SnapshotStorage['writeVersionInventory'] = (...a) =>
    this.inner.writeVersionInventory(...a);
  writePublicationMetadata: SnapshotStorage['writePublicationMetadata'] = (
    ...a
  ) => this.inner.writePublicationMetadata(...a);
  deletePublicationMetadata: SnapshotStorage['deletePublicationMetadata'] = (
    ...a
  ) => this.inner.deletePublicationMetadata(...a);
  getActiveVersion: SnapshotStorage['getActiveVersion'] = (...a) =>
    this.inner.getActiveVersion(...a);
  setActiveVersion: SnapshotStorage['setActiveVersion'] = (...a) =>
    this.inner.setActiveVersion(...a);
  getPreviousVersion: SnapshotStorage['getPreviousVersion'] = (...a) =>
    this.inner.getPreviousVersion(...a);
  setPreviousVersion: SnapshotStorage['setPreviousVersion'] = (...a) =>
    this.inner.setPreviousVersion(...a);
  getCurrentSeason: SnapshotStorage['getCurrentSeason'] = (...a) =>
    this.inner.getCurrentSeason(...a);
  setCurrentSeason: SnapshotStorage['setCurrentSeason'] = (...a) =>
    this.inner.setCurrentSeason(...a);
  getSyncState: SnapshotStorage['getSyncState'] = (...a) =>
    this.inner.getSyncState(...a);
  setSyncState: SnapshotStorage['setSyncState'] = (...a) =>
    this.inner.setSyncState(...a);
  getQuotaState: SnapshotStorage['getQuotaState'] = (...a) =>
    this.inner.getQuotaState(...a);
  setQuotaState: SnapshotStorage['setQuotaState'] = (...a) =>
    this.inner.setQuotaState(...a);
  getContentMetadata: SnapshotStorage['getContentMetadata'] = (...a) =>
    this.inner.getContentMetadata(...a);
  setContentMetadata: SnapshotStorage['setContentMetadata'] = (...a) =>
    this.inner.setContentMetadata(...a);
  listVersions: SnapshotStorage['listVersions'] = (...a) =>
    this.inner.listVersions(...a);
  deleteUnpublishedVersion: SnapshotStorage['deleteUnpublishedVersion'] = (
    ...a
  ) => this.inner.deleteUnpublishedVersion(...a);
}

export async function perKeyStateFor(
  documents: readonly StoredSnapshot[],
  observedAt: string,
): Promise<PerKeyState[]> {
  const states: PerKeyState[] = [];
  for (const document of documents) {
    states.push({
      documentName: document.documentName,
      revision: await snapshotRevision(revisionInputForDocument(document)),
      observedAt,
    });
  }
  return states;
}

/** How a test's service reaches the sequencer. */
export type SequencerTransport = 'local' | 'durable-object';

export const sequencerTransports: readonly SequencerTransport[] = [
  'local',
  'durable-object',
];

/**
 * Decides what one Durable Object call returns. `run` executes the command on
 * the object and yields its real response; an interceptor may return it, drop
 * it by throwing (a lost answer after the object acted), or throw without
 * calling `run` (a call that never arrived).
 */
export type TransportInterceptor = (
  command: string,
  run: () => Promise<Response>,
) => Promise<Response>;

export interface DurableTransport {
  readonly namespace: SequencerNamespace;
  /** Every command the client sent, in order. */
  readonly commands: string[];
  intercept: TransportInterceptor | null;
}

/**
 * SQLite-backed storage's shape over an in-memory map: `transactionSync`
 * applies its callback's writes atomically and discards them if it throws.
 */
function memoryDurableState(): SequencerDurableHost {
  let committed = new Map<string, unknown>();
  let working: Map<string, unknown> | null = null;
  const current = () => working ?? committed;
  return {
    storage: {
      transactionSync<T>(closure: () => T): T {
        working = new Map(committed);
        try {
          const result = closure();
          committed = working;
          return result;
        } finally {
          working = null;
        }
      },
      kv: {
        get: <T>(key: string) => current().get(key) as T | undefined,
        put: <T>(key: string, value: T) => {
          current().set(key, structuredClone(value));
        },
        delete: (key: string) => current().delete(key),
        list: <T>({ prefix = '' }: { prefix?: string } = {}) =>
          [...current().entries()].filter(([key]) =>
            key.startsWith(prefix),
          ) as [string, T][],
      },
    },
  };
}

function durableTransport(
  object: SeasonPublicationSequencer,
): DurableTransport {
  const transport: DurableTransport = {
    commands: [],
    intercept: null,
    namespace: {
      idFromName: (name: string) => name,
      get: () => ({
        fetch: async (url: string, init: RequestInit) => {
          const command = String(
            (JSON.parse(String(init.body)) as { command?: unknown }).command,
          );
          transport.commands.push(command);
          const run = () => object.fetch(new Request(url, init));
          return transport.intercept === null
            ? run()
            : transport.intercept(command, run);
        },
      }),
    },
  };
  return transport;
}

export async function sequencedContext(
  options: {
    storage?: MemorySnapshotStorage;
    transport?: SequencerTransport;
    /** The sequencer's own clock, when a test must move it. */
    sequencerClock?: Clock;
    /** Reshapes the seeded release before it is published and seeded. */
    seedTransform?: (set: GeneratedSnapshotSet) => GeneratedSnapshotSet;
    /** A case-owned precursor fixture prepared by a different harness. */
    seedSet?: GeneratedSnapshotSet;
    /**
     * How far the sequencer's cutover goes: `active` (the default) seeds and
     * activates it; `seeded` stops after the seed; `none` leaves the season
     * `uninitialized`. The legacy publication of the seed happens for all
     * three. `genesis` instead commits production genesis (ADR 0025 D12,
     * "Amendment (2026-10-20)") and publishes nothing: no legacy pointer,
     * no release, as in a new production namespace.
     */
    cutover?: 'active' | 'seeded' | 'none' | 'genesis';
    /**
     * The seed's release-wide ordering input and high-water mark. Defaults to
     * `SEED_ORDERING_INPUT`; a test whose candidates are ordered earlier in
     * the year seeds behind them instead.
     */
    seedOrderingInput?: string;
    /** The service's `staleAfter` policy; `interval` when omitted. */
    freshnessPolicy?: FreshnessPolicy;
    /**
     * When the seed release is generated and published. Defaults to
     * 2026-07-20T12:00Z; a test whose clock runs earlier in the year seeds
     * before it, so its publication instants are not bounded by a future
     * predecessor.
     */
    seedAt?: string;
  } = {},
): Promise<SequencedContext> {
  const seedOrderingInput = options.seedOrderingInput ?? SEED_ORDERING_INPUT;
  const clock = new FixedClock(
    new Date(options.seedAt ?? '2026-07-20T12:00:00.000Z'),
  );
  const storage = options.storage ?? new MemorySnapshotStorage();
  const logger = new CapturingLogger();
  const purger = new MemoryCachePurgeAdapter();
  const legacy = new SnapshotPublisher(
    storage,
    runtimeSnapshotValidator,
    purger,
    logger,
  );

  // 1. An initial legacy publication supplies real documents and an inventory.
  const generatedSeed =
    options.seedSet ??
    (await generatedSet(clock, SEED_VERSION, {
      sourceUpdatedAt: seedOrderingInput,
      contentVersion: '2026.07.10.1',
    }));
  const seedSet = options.seedTransform
    ? options.seedTransform(generatedSeed)
    : generatedSeed;
  const cutover = options.cutover ?? 'active';
  const seededPublication =
    cutover === 'genesis'
      ? ({ status: 'applied' } as const)
      : await legacy.publish(seedSet);
  if (seededPublication.status !== 'applied') {
    throw new Error(
      `seed publish failed: ${JSON.stringify(seededPublication)}`,
    );
  }

  // 2. Seed + activate the sequencer from it, the way D12 migration would.
  const sequencerOptions: SequencerOptions = {
    clock: options.sequencerClock ?? clock,
    token: (() => {
      let n = 0;
      return () => `op-token-${(n += 1)}`;
    })(),
    opaqueVersionComponent: hexCounter(),
  };
  let coordinator: SeasonPublicationCoordinator;
  let port: SeasonPublicationSequencerPort;
  let transport: DurableTransport | null = null;
  if (options.transport === 'durable-object') {
    // The object and a second coordinator over the same durable state: the
    // coordinator seeds it and lets a test inspect it, while the service only
    // ever reaches the object through the client and a serialized request.
    const state = memoryDurableState();
    const object = new SeasonPublicationSequencer(state, sequencerOptions);
    coordinator = new SeasonPublicationCoordinator(
      durableObjectSequencerHost(state),
      { clock: sequencerOptions.clock },
    );
    transport = durableTransport(object);
    port = new DurableObjectSeasonPublicationSequencer(transport.namespace);
  } else {
    coordinator = new SeasonPublicationCoordinator(
      new MemorySequencerHost(),
      sequencerOptions,
    );
    port = new LocalSeasonPublicationSequencer(coordinator);
  }
  if (cutover === 'genesis') {
    const created = await port.commitGenesis({
      season: SEASON,
      genesisFingerprint: await genesisFingerprint(SEASON, GENESIS_IDENTITY),
    });
    if (created.outcome !== 'created') {
      throw new Error(`commitGenesis: ${JSON.stringify(created)}`);
    }
  }
  const inventory =
    cutover === 'genesis'
      ? ({ kind: 'documents', documents: [] } as const)
      : await readStoredInventory(storage, SEASON, SEED_VERSION);
  if (inventory.kind !== 'documents') {
    throw new Error('seed inventory not readable');
  }
  const seedDocuments: StoredSnapshot[] = [];
  for (const name of inventory.documents) {
    const document = await storage.readVersionedDocument(
      SEASON,
      SEED_VERSION,
      name,
    );
    if (document) seedDocuments.push(document);
  }
  const seed: CutoverSeed = {
    season: SEASON,
    cutoverFingerprint: CUTOVER_FINGERPRINT,
    activeVersion: SEED_VERSION,
    previousVersion: null,
    committedSourceOrderingInput: seedOrderingInput,
    perKeyState: await perKeyStateFor(
      seedDocuments,
      options.seedOrderingInput ?? SEED_HIGH_WATER_MARK,
    ),
    seasonSnapshotObservedAtHighWaterMark:
      options.seedOrderingInput ?? SEED_HIGH_WATER_MARK,
  };
  if (cutover !== 'none' && cutover !== 'genesis') {
    const seeded = coordinator.seedCutover(seed);
    if (seeded.outcome !== 'seeded') {
      throw new Error(`seedCutover: ${JSON.stringify(seeded)}`);
    }
  }
  if (cutover === 'active') {
    const activated = coordinator.activateCutover({
      season: SEASON,
      cutoverFingerprint: CUTOVER_FINGERPRINT,
    });
    if (activated.outcome !== 'activated') {
      throw new Error(`activateCutover: ${JSON.stringify(activated)}`);
    }
  }

  const service = new SequencedPublicationService({
    port,
    fallback: legacy,
    storage,
    validator: runtimeSnapshotValidator,
    purger,
    logger,
    clock,
    purgeOrigin: 'https://api.gridview.local',
    freshnessPolicy: options.freshnessPolicy,
  });

  return {
    storage,
    logger,
    purger,
    coordinator,
    port,
    transport,
    service,
    legacy,
    clock,
    seedSet,
  };
}

/**
 * A sequencer port that records every call and, by default, reports every
 * season `uninitialized` - so a test can prove the router and the sequenced
 * service both fall back to legacy behaviour without touching the two-phase
 * protocol, and prove nothing calls the port when it should not.
 */
export interface CountingPort extends SeasonPublicationSequencerPort {
  readonly calls: string[];
}

export function countingPort(
  inner?: SeasonPublicationSequencerPort,
): CountingPort {
  const calls: string[] = [];
  const record =
    <A extends unknown[], R>(name: string, fn: (...a: A) => Promise<R>) =>
    (...args: A): Promise<R> => {
      calls.push(name);
      return fn(...args);
    };
  const uninitialized = async () =>
    ({ cutoverState: 'uninitialized', authoritative: false }) as const;
  return {
    calls,
    readAuthority: record(
      'readAuthority',
      inner ? (s: number) => inner.readAuthority(s) : uninitialized,
    ),
    prepare: record('prepare', (r) =>
      inner
        ? inner.prepare(r)
        : Promise.resolve({
            outcome: 'rejected' as const,
            reason: 'authority-not-active' as const,
          }),
    ),
    finalize: record('finalize', (r) =>
      inner
        ? inner.finalize(r)
        : Promise.resolve({
            outcome: 'rejected' as const,
            reason: 'authority-not-active' as const,
          }),
    ),
    cancel: record('cancel', (r) =>
      inner
        ? inner.cancel(r)
        : Promise.resolve({
            outcome: 'rejected' as const,
            reason: 'authority-not-active' as const,
          }),
    ),
    authorizeCleanup: record('authorizeCleanup', (r) =>
      inner
        ? inner.authorizeCleanup(r)
        : Promise.resolve({
            outcome: 'refused' as const,
            reason: 'no-current-operation' as const,
          }),
    ),
    acknowledgeCleanup: record('acknowledgeCleanup', (r) =>
      inner
        ? inner.acknowledgeCleanup(r)
        : Promise.resolve({
            outcome: 'rejected' as const,
            reason: 'identity-not-current' as const,
          }),
    ),
    seedCutover: record('seedCutover', (r) =>
      inner
        ? inner.seedCutover(r)
        : Promise.resolve({
            outcome: 'rejected' as const,
            reason: 'state-corrupt' as const,
          }),
    ),
    recoverCutoverSeed: record('recoverCutoverSeed', (r) =>
      inner
        ? inner.recoverCutoverSeed(r)
        : Promise.resolve({ outcome: 'uninitialized' as const }),
    ),
    activateCutover: record('activateCutover', (r) =>
      inner
        ? inner.activateCutover(r)
        : Promise.resolve({
            outcome: 'rejected' as const,
            reason: 'state-corrupt' as const,
          }),
    ),
    commitGenesis: record('commitGenesis', (r) =>
      inner
        ? inner.commitGenesis(r)
        : Promise.resolve({
            outcome: 'rejected' as const,
            reason: 'state-corrupt' as const,
          }),
    ),
  };
}

/** `base`, with only the named methods replaced. */
export function portWith(
  base: SeasonPublicationSequencerPort,
  overrides: Partial<SeasonPublicationSequencerPort>,
): SeasonPublicationSequencerPort {
  return {
    readAuthority: (r) => base.readAuthority(r),
    prepare: (r) => base.prepare(r),
    finalize: (r) => base.finalize(r),
    cancel: (r) => base.cancel(r),
    authorizeCleanup: (r) => base.authorizeCleanup(r),
    acknowledgeCleanup: (r) => base.acknowledgeCleanup(r),
    seedCutover: (r) => base.seedCutover(r),
    recoverCutoverSeed: (r) => base.recoverCutoverSeed(r),
    activateCutover: (r) => base.activateCutover(r),
    commitGenesis: (r) => base.commitGenesis(r),
    ...overrides,
  };
}

/** A port that records every method called on it, in order. */
export function recording(base: SeasonPublicationSequencerPort): {
  port: SeasonPublicationSequencerPort;
  calls: string[];
} {
  const calls: string[] = [];
  const port = portWith(base, {});
  const recorded = Object.fromEntries(
    Object.entries(port).map(([name, method]) => [
      name,
      (request: never) => {
        calls.push(name);
        return (method as (r: never) => Promise<unknown>)(request);
      },
    ]),
  ) as unknown as SeasonPublicationSequencerPort;
  return { port: recorded, calls };
}
