import type { MediaAssetFragment } from './manifest.ts';
import { assertKeySegment } from './object-keys.ts';
import { sha256, type ProcessedAsset } from './process.ts';
import type { MediaRightsRecord } from './rights.ts';

// Immutable descriptor objects (ADR 0032 D2, D9).
//
// One object per `id@version`, written after that version's variants are
// verified. The object store is the durable history Git does not provide: an
// existing descriptor with different bytes refuses the upload, and so does a
// version whose entity type, entity id or category differs from any other
// published version of the same id, lower or higher.
//
// The key is scoped by asset id alone, not by owner, so every version is found
// by listing one prefix, even when a version tries to move the asset to
// another entity.

export const DESCRIPTOR_FORMAT = 'gv-media-descriptor/1';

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

/// The listing prefix holding every published version's descriptor of
/// [assetId]. The trailing slash keeps `a-car` from matching `a-car-2`.
export function descriptorPrefix(assetId: string): string {
  assertKeySegment(assetId, 'assetId');
  return `media/descriptors/${assetId}/`;
}

/// Which subject field [record] changes relative to the published descriptor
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
    return 'descriptor (the published descriptor is unreadable)';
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
