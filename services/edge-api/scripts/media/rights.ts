// Source master inventory and optional provenance. The file format retains its
// historical name so existing operator workspaces can continue to use it.

export type MediaOwnerType =
  'driver' | 'constructor' | 'circuit' | 'grand_prix';

export type MediaRightsCategory =
  'portrait' | 'logo' | 'car' | 'circuit_layout' | 'hero' | 'thumbnail';

export type AttributionPlacement = 'none' | 'central' | 'adjacent';

export type ApprovalStatus = 'approved' | 'pending' | 'rejected' | 'expired';

export interface MediaRightsRecord {
  readonly assetId: string;
  readonly entityType: MediaOwnerType;
  readonly entityId: string;
  readonly category: MediaRightsCategory;
  readonly version: string;
  readonly sourceFile: string;
  /// SHA-256 (lower-case hex) of the exact master bytes used to produce variants.
  /// Required when masters are read from an external `--masters` root (ADR 0032
  /// D10), so a master outside Git is pinned by content.
  readonly sourceSha256?: string;
  readonly sourceReference?: string;
  readonly rightsHolder?: string;
  readonly licenceBasis?: string | null;
  readonly attribution?: string | null;
  readonly attributionPlacement?: AttributionPlacement;
  readonly territories?: readonly string[];
  readonly expiresAt?: string | null;
  readonly approvedForCommercialUse?: boolean;
  readonly derivativesAllowed?: boolean;
  readonly approvalStatus?: ApprovalStatus;
  readonly provenanceNote?: string;
}

export interface MediaRightsRegister {
  readonly kind: 'media-rights';
  readonly status: 'authoritative' | 'mock' | 'development';
  readonly note?: string;
  readonly assets: readonly MediaRightsRecord[];
}

/// Whether a source master exists and passes the input policy.
export interface SourceMasterProbe {
  (sourceFile: string): Promise<{ exists: boolean; valid: boolean }>;
}
