import type { MediaAssetFragment } from './manifest.ts';
import { assertKeySegment } from './object-keys.ts';
import { sha256, type ProcessedAsset } from './process.ts';
import type { MediaRightsRecord } from './rights.ts';

// Immutable descriptor objects (ADR 0032 D2, D9).
//
// One object per `id@version`, written after that version's variants are
// verified. The object store is the durable history Git does not provide: an
// existing descriptor with different bytes refuses the upload, and so does a
// new version whose entity type, entity id or category differs from an earlier
// version of the same id.
//
// The key is scoped by asset id alone, not by owner, so an earlier version is
// found even when a later version tries to move the asset to another entity.

export const DESCRIPTOR_FORMAT = 'gv-media-descriptor/1';

/// The highest version an upload accepts, so the prior-version check stays a
/// bounded number of reads.
export const MAX_VERSION = 999;

export interface DescriptorObject {
  readonly objectKey: string;
  readonly bytes: Buffer;
  readonly contentHash: string;
}

/// `media/descriptors/<asset-id>/<version>.json`.
export function descriptorKey(assetId: string, version: string): string {
  assertKeySegment(assetId, 'assetId');
  assertKeySegment(version, 'version');
  return `media/descriptors/${assetId}/${version}.json`;
}

/// The descriptor object for one processed asset: its public contract fragment
/// plus every variant's object key and content hash, as canonical JSON.
export function descriptorObject(
  asset: ProcessedAsset,
  fragment: MediaAssetFragment,
): DescriptorObject {
  const body = {
    format: DESCRIPTOR_FORMAT,
    asset: fragment,
    objects: asset.variants.map((variant) => ({
      objectKey: variant.objectKey,
      contentHash: variant.contentHash,
    })),
  };
  const bytes = Buffer.from(`${canonicalJson(body)}\n`, 'utf8');
  return {
    objectKey: descriptorKey(asset.assetId, asset.record.version),
    bytes,
    contentHash: sha256(bytes),
  };
}

/// The descriptor keys of every lower version of [record]'s asset id, newest
/// first. Versions may skip numbers, so each lower number is checked.
export function priorDescriptorKeys(
  record: Pick<MediaRightsRecord, 'assetId' | 'version'>,
): string[] {
  const current = Number(record.version.slice(1));
  if (!Number.isInteger(current) || current < 1 || current > MAX_VERSION) {
    throw new Error(
      `Asset "${record.assetId}" version ${record.version} is outside v1..v${MAX_VERSION}; every earlier descriptor must be checkable.`,
    );
  }
  const keys: string[] = [];
  for (let n = current - 1; n >= 1; n--) {
    keys.push(descriptorKey(record.assetId, `v${n}`));
  }
  return keys;
}

/// Which subject field [record] changes relative to the earlier descriptor
/// [prior], or `null` when entity type, entity id and category all match.
export function subjectChange(
  prior: Buffer,
  record: Pick<MediaRightsRecord, 'entityType' | 'entityId' | 'category'>,
): string | null {
  let asset: Partial<MediaAssetFragment> | undefined;
  try {
    asset = (
      JSON.parse(prior.toString('utf8')) as { asset?: MediaAssetFragment }
    ).asset;
  } catch {
    return 'descriptor (the earlier descriptor is unreadable)';
  }
  if (asset?.entityType !== record.entityType) return 'entity type';
  if (asset.entityId !== record.entityId) return 'entity id';
  if (asset.category !== record.category) return 'category';
  return null;
}

/// JSON with object keys sorted at every level, so equal content always yields
/// equal bytes and an equal hash.
export function canonicalJson(value: unknown): string {
  if (Array.isArray(value)) return `[${value.map(canonicalJson).join(',')}]`;
  if (value !== null && typeof value === 'object') {
    const entries = Object.entries(value as Record<string, unknown>)
      .filter(([, v]) => v !== undefined)
      .sort(([a], [b]) => (a < b ? -1 : a > b ? 1 : 0));
    return `{${entries.map(([k, v]) => `${JSON.stringify(k)}:${canonicalJson(v)}`).join(',')}}`;
  }
  return JSON.stringify(value);
}
