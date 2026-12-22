/**
 * Verified-revision checkpoints (ADR 0031, amendment 2026-12-22).
 *
 * A checkpoint records that this object rebuilt one activated revision from
 * its complete lineage and found it equal to the stored one. It holds a hash
 * of the whole stored revision, so it stops applying if one byte changes. It
 * is a derived, disposable cache: without a usable one, the reader rebuilds
 * the lineage as before. Exports never contain it.
 */
import { hashIdentityProjection } from '../discovery/keys';
import type { IdentityHash } from '../discovery/model';
import type { IdentityStorage } from '../schema';
import type { CatalogRevision } from './revision';

/**
 * Raise this when lineage validation gets stricter: every older checkpoint
 * then stops applying, and the next read rebuilds the lineage.
 */
const checkpointFormat = 'gridview-identity-checkpoint/1';

export const checkpointHash = (r: CatalogRevision): Promise<IdentityHash> =>
  hashIdentityProjection({ format: checkpointFormat, revision: r });

export function hasCheckpoint(
  storage: IdentityStorage,
  revisionId: string,
  hash: IdentityHash,
): boolean {
  const exists = storage.sql
    .exec(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='identity_revision_checkpoints'",
    )
    .toArray().length;
  return (
    exists > 0 &&
    storage.sql
      .exec(
        'SELECT hash FROM identity_revision_checkpoints WHERE revision=?',
        revisionId,
      )
      .toArray()[0]?.hash === hash
  );
}

/** Call inside the transaction that relies on the completed full read. */
export function saveCheckpoint(
  storage: IdentityStorage,
  revisionId: string,
  hash: IdentityHash,
): void {
  if (hasCheckpoint(storage, revisionId, hash)) return;
  storage.sql
    .exec(
      'CREATE TABLE IF NOT EXISTS identity_revision_checkpoints (revision TEXT PRIMARY KEY REFERENCES identity_catalog_revisions(id), hash TEXT NOT NULL)',
    )
    .toArray();
  storage.sql
    .exec(
      'INSERT INTO identity_revision_checkpoints VALUES(?,?) ON CONFLICT(revision) DO UPDATE SET hash=excluded.hash',
      revisionId,
      hash,
    )
    .toArray();
}
