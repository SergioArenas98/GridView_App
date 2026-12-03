import {
  manifestFragment,
  objectInventory,
  type MediaAssetFragment,
} from './manifest.ts';
import {
  descriptorObject,
  descriptorPrefix,
  subjectChange,
  type DescriptorObject,
} from './descriptor.ts';
import { processMaster, sha256, type ProcessedAsset } from './process.ts';
import type { MediaRightsRegister, SourceMasterProbe } from './rights.ts';

export type PublicationTarget = 'staging' | 'production';

/// The object store publication writes to.
///
/// An interface rather than an R2 client, so the whole pipeline is exercised in
/// CI against a fake with no credentials, no network and no bucket.
export interface MediaObjectStore {
  /// The content hash of the object already at [objectKey], or `null` when the
  /// key is free. This is what makes immutability enforceable rather than
  /// aspirational.
  head(objectKey: string): Promise<{ contentHash: string } | null>;

  put(objectKey: string, bytes: Buffer, contentType: string): Promise<void>;

  /// The bytes at [objectKey], or `null` when the key is free. Used to read
  /// earlier descriptors of the same asset id (ADR 0032 D2).
  get(objectKey: string): Promise<Buffer | null>;

  /// Every object key starting with [prefix]. Used to find each published
  /// version of an asset id, whatever its number.
  list(prefix: string): Promise<string[]>;
}

/// Reads a source master. Injected so a test needs no fixture on disk and a
/// dry-run needs no credentials.
export interface SourceMasterReader {
  (sourceFile: string): Promise<Buffer>;
}

export interface PublicationRequest {
  readonly register: MediaRightsRegister;
  readonly target: PublicationTarget;
  readonly publicBaseUrl: string;
  readonly readMaster: SourceMasterReader;
  readonly probeMaster: SourceMasterProbe;
  /// `false` performs no write of any kind. The default, because the safe mode
  /// is the one you get by forgetting to think about it.
  readonly upload?: boolean;
  readonly store?: MediaObjectStore;
  /// Explicit operator authorisation for a production write. Production is
  /// refused without it even when `upload` is true.
  readonly productionAuthorised?: boolean;
  /// Every record must carry `sourceSha256`. Set when masters come from an
  /// external `--masters` root (ADR 0032 D10). A record that carries the hash is
  /// verified either way.
  readonly requireSourceSha256?: boolean;
}

export type PublicationOutcome = 'dry-run' | 'uploaded' | 'refused' | 'blocked';

export interface MediaInputRefusal {
  readonly assetId: string;
  readonly code:
    | 'duplicate-asset-id'
    | 'source-master-missing'
    | 'source-master-invalid'
    | 'source-sha256-missing'
    | 'source-sha256-mismatch';
  readonly detail: string;
}

/// One object key that more than one planned variant would write.
export interface ObjectKeyCollision {
  readonly objectKey: string;
  /// Every asset claiming the key, sorted.
  readonly assetIds: readonly string[];
}

export interface PublicationReport {
  readonly outcome: PublicationOutcome;
  readonly target: PublicationTarget;
  readonly uploaded: boolean;
  readonly assets: readonly MediaAssetFragment[];
  readonly objects: ReturnType<typeof objectInventory>;
  readonly refusals: readonly MediaInputRefusal[];
  /// Planned keys claimed more than once; non-empty only for that refusal.
  readonly keyCollisions: readonly ObjectKeyCollision[];
  /// One immutable descriptor object per `id@version` (ADR 0032 D2, D9).
  readonly descriptors: readonly DescriptorRecord[];
  readonly reason: string | null;
}

export interface DescriptorRecord {
  readonly objectKey: string;
  readonly contentHash: string;
}

const CONTENT_TYPE: Record<string, string> = {
  webp: 'image/webp',
  png: 'image/png',
};

/// Validates, processes and — only when explicitly asked — uploads.
///
/// Validate the selected inventory and masters, process variants, then check
/// object keys across the batch and against the store before uploading.
///
/// Nothing here prints a credential, and nothing here is reachable from ordinary
/// pull-request CI: the dry-run path is what CI runs, and it needs no secret, no
/// bucket and no network.
export async function publishMedia(
  request: PublicationRequest,
): Promise<PublicationReport> {
  const {
    register,
    target,
    publicBaseUrl,
    readMaster,
    probeMaster,
    upload = false,
    store,
    productionAuthorised = false,
    requireSourceSha256 = false,
  } = request;

  const empty = {
    target,
    uploaded: false,
    assets: [] as MediaAssetFragment[],
    objects: [] as ReturnType<typeof objectInventory>,
    keyCollisions: [] as ObjectKeyCollision[],
    descriptors: [] as DescriptorRecord[],
  };

  if (!isHttpsUrl(publicBaseUrl)) {
    return {
      ...empty,
      outcome: 'blocked',
      refusals: [],
      reason:
        'The public media base URL must be an absolute https URL with a host.',
    };
  }
  if (upload && target === 'production' && !productionAuthorised) {
    // Production is refused by default. Reaching it has to be a deliberate,
    // separately stated act.
    return {
      ...empty,
      outcome: 'blocked',
      refusals: [],
      reason:
        'Production publication is refused by default; explicit authorisation is required.',
    };
  }
  if (upload && !store) {
    return {
      ...empty,
      outcome: 'blocked',
      refusals: [],
      reason: 'An upload was requested but no object store was supplied.',
    };
  }

  // Validate inputs for the whole batch before processing or writing variants.
  const refusals: MediaInputRefusal[] = [];
  const assetIds = new Set<string>();
  for (const record of register.assets) {
    const assetId = record.assetId;
    if (assetIds.has(assetId)) {
      refusals.push({
        assetId,
        code: 'duplicate-asset-id',
        detail:
          'The source inventory contains more than one entry for this asset.',
      });
      continue;
    }
    assetIds.add(assetId);
    if (requireSourceSha256 && record.sourceSha256 === undefined) {
      refusals.push({
        assetId,
        code: 'source-sha256-missing',
        detail:
          'Masters come from an external masters root, so the record must pin the master with sourceSha256.',
      });
    }
    const master = await probeMaster(record.sourceFile);
    if (!master.exists || !master.valid) {
      refusals.push({
        assetId,
        code: master.exists ? 'source-master-invalid' : 'source-master-missing',
        detail: master.exists
          ? 'The source master does not pass the image input policy.'
          : 'The source master does not exist.',
      });
    }
  }
  if (refusals.length > 0) {
    return {
      ...empty,
      outcome: 'refused',
      refusals,
      reason: `${refusals.length} source input refusal(s); the batch was not processed.`,
    };
  }

  // 2. Read every selected master and check its pinned hash before anything is
  // processed, then process. A changed master refuses the whole run.
  const masters: Buffer[] = [];
  for (const record of register.assets) {
    const bytes = await readMaster(record.sourceFile);
    const actual = sha256(bytes);
    if (record.sourceSha256 !== undefined && record.sourceSha256 !== actual) {
      refusals.push({
        assetId: record.assetId,
        code: 'source-sha256-mismatch',
        detail: `The master's SHA-256 is ${actual}, expected ${record.sourceSha256}.`,
      });
    }
    masters.push(bytes);
  }
  if (refusals.length > 0) {
    return {
      ...empty,
      outcome: 'refused',
      refusals,
      reason: `${refusals.length} master hash refusal(s); the publication is blocked in full.`,
    };
  }
  const processed: ProcessedAsset[] = [];
  for (const [index, record] of register.assets.entries()) {
    processed.push(await processMaster(masters[index]!, record));
  }

  // 3. Every planned key exactly once. Checked for dry-run and upload alike and
  // before the store is consulted, so a plan that two variants would write to
  // one key never yields a manifest. Identical bytes are no exception: two
  // assets claiming one key is a planning error, not something to deduplicate.
  // Across separate runs, an existing key with identical content stays a no-op
  // (step 5).
  const keyCollisions = plannedKeyCollisions(processed);
  if (keyCollisions.length > 0) {
    return {
      ...empty,
      outcome: 'blocked',
      refusals: [],
      keyCollisions,
      reason: `${keyCollisions.length} planned object key(s) are claimed by more than one variant; the publication is blocked in full.`,
    };
  }

  const assets = processed.map((asset) =>
    manifestFragment(asset, publicBaseUrl),
  );
  const objects = objectInventory(processed);
  const descriptors = processed.map((asset, index) =>
    descriptorObject(asset, assets[index]!),
  );
  const planned = {
    target,
    assets,
    objects,
    refusals: [] as MediaInputRefusal[],
    keyCollisions: [] as ObjectKeyCollision[],
    descriptors: descriptors.map(({ objectKey, contentHash }) => ({
      objectKey,
      contentHash,
    })),
  };

  if (!upload) {
    return { ...planned, outcome: 'dry-run', uploaded: false, reason: null };
  }

  // 4. Immutability and subject identity, checked across the whole set before
  // the first write, so a conflict cannot leave half a version uploaded.
  const objectStore = store!;
  const blocked = await firstConflict(objectStore, processed, descriptors);
  if (blocked !== null) {
    return { ...planned, outcome: 'blocked', uploaded: false, reason: blocked };
  }

  // 5. Write each asset's variants, then its descriptor last, verifying every
  // put by content hash. Identical content at an existing key is a no-op, which
  // keeps a re-run idempotent. A descriptor exists only once all of its objects
  // are verified.
  for (const [index, asset] of processed.entries()) {
    for (const variant of asset.variants) {
      await putVerified(
        objectStore,
        variant.objectKey,
        variant.bytes,
        variant.contentHash,
        CONTENT_TYPE[variant.format] ?? 'application/octet-stream',
      );
    }
    const descriptor = descriptors[index]!;
    await putVerified(
      objectStore,
      descriptor.objectKey,
      descriptor.bytes,
      descriptor.contentHash,
      'application/json',
    );
  }

  return { ...planned, outcome: 'uploaded', uploaded: true, reason: null };
}

/// Why the upload must not start, or `null`: an existing variant or descriptor
/// with different content, or any other published version of the same id
/// (lower or higher) that names a different entity type, entity id or
/// category.
async function firstConflict(
  store: MediaObjectStore,
  processed: readonly ProcessedAsset[],
  descriptors: readonly DescriptorObject[],
): Promise<string | null> {
  for (const [index, asset] of processed.entries()) {
    const descriptor = descriptors[index]!;
    const keys = [
      ...asset.variants.map((v) => [v.objectKey, v.contentHash] as const),
      [descriptor.objectKey, descriptor.contentHash] as const,
    ];
    for (const [objectKey, contentHash] of keys) {
      const existing = await store.head(objectKey);
      if (existing && existing.contentHash !== contentHash) {
        return `Object "${objectKey}" already exists with different content. Immutable objects are never overwritten; bump the asset version instead.`;
      }
    }
    for (const otherKey of await store.list(descriptorPrefix(asset.assetId))) {
      if (otherKey === descriptor.objectKey) continue;
      const other = await store.get(otherKey);
      if (other === null) continue;
      const change = subjectChange(other, asset.record);
      if (change !== null) {
        return `Asset "${asset.assetId}" ${asset.record.version} changes its ${change} from the published descriptor "${otherKey}". A different subject needs a new asset id.`;
      }
    }
  }
  return null;
}

/// Puts [bytes] at [objectKey] unless identical content is already there, then
/// confirms the stored content hash. A mismatch after a put is a hard error: the
/// store did not keep what was sent.
async function putVerified(
  store: MediaObjectStore,
  objectKey: string,
  bytes: Buffer,
  contentHash: string,
  contentType: string,
): Promise<void> {
  const existing = await store.head(objectKey);
  if (existing?.contentHash === contentHash) return;
  if (existing) {
    throw new Error(
      `Object "${objectKey}" changed during the upload; refusing to overwrite it.`,
    );
  }
  await store.put(objectKey, bytes, contentType);
  const stored = await store.head(objectKey);
  if (stored?.contentHash !== contentHash) {
    throw new Error(
      `Object "${objectKey}" failed verification after upload: expected ${contentHash}, found ${stored?.contentHash ?? 'nothing'}.`,
    );
  }
}

/// Every object key that more than one planned variant would write, sorted by
/// key, each with its claiming assets sorted, so the refusal reads the same on
/// every run whatever order the register lists its records in.
export function plannedKeyCollisions(
  processed: readonly ProcessedAsset[],
): ObjectKeyCollision[] {
  const claims = new Map<string, string[]>();
  for (const asset of processed) {
    for (const variant of asset.variants) {
      const claimants = claims.get(variant.objectKey) ?? [];
      claimants.push(asset.assetId);
      claims.set(variant.objectKey, claimants);
    }
  }
  return [...claims]
    .filter(([, claimants]) => claimants.length > 1)
    .map(([objectKey, claimants]) => ({
      objectKey,
      assetIds: [...claimants].sort(compareCodeUnits),
    }))
    .sort((a, b) => compareCodeUnits(a.objectKey, b.objectKey));
}

/// Locale-independent ordering, so a report is identical on every machine.
function compareCodeUnits(a: string, b: string): number {
  return a < b ? -1 : a > b ? 1 : 0;
}

/// The same HTTPS rule the client applies to a media URL, so a manifest can never
/// be generated with a URL the app would reject on sight.
export function isHttpsUrl(value: string): boolean {
  let url: URL;
  try {
    url = new URL(value);
  } catch {
    return false;
  }
  if (url.protocol !== 'https:') return false;
  if (url.hostname === '') return false;
  if (url.username !== '' || url.password !== '') return false;
  return true;
}
