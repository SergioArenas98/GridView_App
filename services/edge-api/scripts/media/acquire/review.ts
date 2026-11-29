import { readFile } from 'node:fs/promises';

import { MediaProcessingError } from '../errors.ts';
import { inspectMasterInput } from '../input-policy.ts';
import { MEDIA_VARIANT_MAX_WIDTH } from '../object-keys.ts';
import type { MediaRightsRecord } from '../rights.ts';
import type { Provenance } from './download.ts';
import type { Candidate, CandidateKind } from './formula1.ts';
import type { MappingEntry } from './mapping.ts';

// Candidate review (ADR 0032 D10 stages 6 and 8 preparation).
//
// Every downloaded original goes through M2b's `inspectMasterInput` (format,
// signature, animation, byte and pixel limits), and is compared with the
// source's generic fallback images by hash and by dimensions. The result is a
// list of findings for a human; nothing here approves anything.

export type ReviewStatus =
  | 'ready'
  | 'unresolved'
  | 'rejected'
  | 'not-downloaded'
  | 'missing-at-source'
  | 'invalid'
  | 'fallback'
  | 'suspect-fallback'
  | 'too-small';

export interface ReviewEntry {
  readonly sourceKey: string;
  readonly kind: CandidateKind;
  readonly status: ReviewStatus;
  readonly detail: string | null;
  readonly assetId: string | null;
  readonly width: number | null;
  readonly height: number | null;
  readonly sha256: string | null;
}

export interface FallbackPrint {
  readonly sha256: string;
  readonly width: number;
  readonly height: number;
}

/// Reviews one mapped candidate whose bytes are [bytes] (or `null`).
export async function reviewOne(
  entry: MappingEntry,
  provenance: Provenance,
  bytes: Buffer | null,
  fallbacks: readonly FallbackPrint[],
): Promise<ReviewEntry> {
  const record = provenance[entry.sourceKey];
  const base = {
    sourceKey: entry.sourceKey,
    kind: entry.kind,
    assetId: entry.proposal?.assetId ?? null,
    width: null,
    height: null,
    sha256: record?.sha256 ?? null,
  };
  if (entry.decision === 'reject')
    return { ...base, status: 'rejected', detail: 'Rejected by the operator.' };
  if (entry.status === 'unresolved')
    return { ...base, status: 'unresolved', detail: entry.reason };
  if (record?.lastStatus === 404)
    return { ...base, status: 'missing-at-source', detail: record.sourceUrl };
  if (bytes === null || !record?.sha256)
    return { ...base, status: 'not-downloaded', detail: null };

  let input;
  try {
    input = await inspectMasterInput(bytes, record.file);
  } catch (error: unknown) {
    const code =
      error instanceof MediaProcessingError ? error.code : 'input-invalid';
    return {
      ...base,
      status: 'invalid',
      detail: `${code}: ${(error as Error).message}`,
    };
  }
  const found = { ...base, width: input.width, height: input.height };
  if (fallbacks.some((f) => f.sha256 === record.sha256)) {
    return {
      ...found,
      status: 'fallback',
      detail: "Identical to the source's generic fallback image.",
    };
  }
  if (
    fallbacks.some((f) => f.width === input.width && f.height === input.height)
  ) {
    return {
      ...found,
      status: 'suspect-fallback',
      detail: 'Same dimensions as a generic fallback image; confirm visually.',
    };
  }
  if (input.width < MEDIA_VARIANT_MAX_WIDTH.thumbnail) {
    return {
      ...found,
      status: 'too-small',
      detail: `${input.width}px wide; no variant can be produced without upscaling.`,
    };
  }
  return { ...found, status: 'ready', detail: null };
}

export async function readIfPresent(path: string): Promise<Buffer | null> {
  try {
    return await readFile(path);
  } catch {
    return null;
  }
}

/// A pending rights record for one ready, accepted candidate. Every rights
/// field that needs a human judgement is left unresolved and refused by the
/// gate: approval status `pending`, no commercial use, no derivatives.
export function draftRightsRecord(
  entry: MappingEntry,
  candidate: Candidate,
  review: ReviewEntry,
  provenance: Provenance,
): MediaRightsRecord {
  const p = entry.proposal!;
  const record = provenance[entry.sourceKey]!;
  return {
    assetId: p.assetId,
    entityType: p.entityType,
    entityId: p.entityId,
    category: p.category,
    version: p.version,
    sourceFile: record.file,
    sourceSha256: review.sha256!,
    sourceReference: `${record.sourceUrl} (referenced from ${candidate.referencePage})`,
    rightsHolder: 'UNRESOLVED: operator to record the rights holder',
    licenceBasis: 'UNRESOLVED: no permission recorded',
    attribution: null,
    attributionPlacement: 'none',
    territories: ['WORLDWIDE'],
    expiresAt: null,
    approvedForCommercialUse: false,
    derivativesAllowed: false,
    approvalStatus: 'pending',
    provenanceNote: `Downloaded ${record.lastCheckedAt} by the operator importer (ETag ${record.etag ?? 'none'}, ${review.width}x${review.height}). Identity proposed by mapping and accepted by the operator. Rights NOT evaluated.`,
  };
}

/// Season catalog associations for accepted, ready proposals. The generator
/// derives `catalogVersion`; `npm run validate:content` reports it.
export function draftCatalogAssociations(
  season: number,
  entries: readonly MappingEntry[],
) {
  const proposals = entries.flatMap((e) => (e.proposal ? [e.proposal] : []));
  return {
    kind: 'media-catalog',
    status: 'development',
    season,
    driverPortraits: proposals
      .filter((p) => p.category === 'portrait')
      .map((p) => ({
        driverId: p.entityId,
        constructorId: p.constructorId!,
        mediaId: p.assetId,
      })),
    constructorCars: proposals
      .filter((p) => p.category === 'car')
      .map((p) => ({ constructorId: p.constructorId!, mediaId: p.assetId })),
    constructorLogos: proposals
      .filter((p) => p.category === 'logo')
      .map((p) => ({ constructorId: p.constructorId!, mediaId: p.assetId })),
    grandPrixLayouts: proposals
      .filter((p) => p.category === 'circuit_layout')
      .map((p) => ({
        round: p.round!,
        circuitId: p.circuitId!,
        mediaId: p.assetId,
      })),
  };
}
