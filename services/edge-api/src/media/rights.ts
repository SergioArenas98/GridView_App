/**
 * The rights check at the publication boundary (ADR 0032 D4, D5).
 *
 * `validate:content` proves, at review time, that every descriptor has
 * exactly one approved record that agrees with it. A permission can still
 * lapse after review, so publication re-checks every asset a `media`
 * document would carry against the bundled register **at the publication
 * instant**. Same rules as the processing gate (`scripts/media/rights.ts`),
 * minus the source-master probe, which needs a filesystem and is the
 * processing step's concern:
 *
 * - exactly one record in an `authoritative` register, `approved`;
 * - bound to the same entity type, entity id, category and version;
 * - commercial use and derivatives approved (GridView ships on a store and
 *   always resizes);
 * - attribution placement supported (no `adjacent`) and present when needed;
 * - a `WORLDWIDE` territory grant;
 * - not expired: `expiresAt` absent, or parseable and strictly later than
 *   the instant. An unparseable expiry cannot be shown to be current.
 *
 * Pure. Returns bounded `{ assetId, code }` findings, never record content.
 */

import type { SeasonMediaCatalog } from '../contract/types';

export interface MediaRightsRecord {
  readonly assetId: string;
  readonly entityType: string;
  readonly entityId: string;
  readonly category: string;
  readonly version: string;
  readonly attribution: string | null;
  readonly attributionPlacement: string;
  readonly territories: readonly string[];
  readonly expiresAt: string | null;
  readonly approvedForCommercialUse: boolean;
  readonly derivativesAllowed: boolean;
  readonly approvalStatus: string;
}

export interface MediaRightsRegister {
  readonly kind: 'media-rights';
  readonly status: 'authoritative' | 'mock' | 'development';
  readonly assets: readonly MediaRightsRecord[];
}

export type PublicationRightsCode =
  | 'no-authoritative-register'
  | 'no-rights-record'
  | 'duplicate-rights-record'
  | 'not-approved'
  | 'binding-mismatch'
  | 'commercial-use-not-approved'
  | 'derivatives-not-permitted'
  | 'attribution-placement-unsupported'
  | 'attribution-missing'
  | 'territory-not-permitted'
  | 'permission-expired';

export interface PublicationRightsProblem {
  readonly assetId: string;
  readonly code: PublicationRightsCode;
}

/** Every rights problem of the catalog's assets at `at`, in asset order. */
export function publicationRightsProblems(
  catalog: SeasonMediaCatalog,
  register: MediaRightsRegister,
  at: Date,
): PublicationRightsProblem[] {
  const problems: PublicationRightsProblem[] = [];
  for (const asset of catalog.assets) {
    const add = (code: PublicationRightsCode) =>
      problems.push({ assetId: asset.id, code });
    if (register.status !== 'authoritative') {
      add('no-authoritative-register');
      continue;
    }
    const records = register.assets.filter(
      (record) => record.assetId === asset.id,
    );
    if (records.length === 0) {
      add('no-rights-record');
      continue;
    }
    if (records.length > 1) {
      add('duplicate-rights-record');
      continue;
    }
    const record = records[0]!;
    if (record.approvalStatus !== 'approved') add('not-approved');
    if (
      record.entityType !== asset.entityType ||
      record.entityId !== asset.entityId ||
      record.category !== asset.category ||
      record.version !== asset.version
    ) {
      add('binding-mismatch');
    }
    if (!record.approvedForCommercialUse) add('commercial-use-not-approved');
    if (!record.derivativesAllowed) add('derivatives-not-permitted');
    if (record.attributionPlacement === 'adjacent') {
      add('attribution-placement-unsupported');
    }
    if (
      record.attributionPlacement !== 'none' &&
      (record.attribution === null || record.attribution.trim() === '')
    ) {
      add('attribution-missing');
    }
    if (!record.territories.includes('WORLDWIDE')) {
      add('territory-not-permitted');
    }
    if (record.expiresAt !== null) {
      const expiry = Date.parse(record.expiresAt);
      if (Number.isNaN(expiry) || expiry <= at.getTime()) {
        add('permission-expired');
      }
    }
  }
  return problems;
}
