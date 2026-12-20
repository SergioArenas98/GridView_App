import { canonicalJson } from '../../ingest/canonical-json';
import { hashIdentityProjection } from '../discovery/keys';
import { requireCatalog } from './model';

/**
 * The export's evidence list: the revision's reviewed evidence, then the
 * import dossiers of its lineage, each evidence ID once. The first occurrence
 * wins, so a list without repeats is returned unchanged (same order, same
 * bytes). A repeat arises when a base import cites a dossier that is also an
 * import dossier of the lineage (the seed's): the reviewed snapshot then holds
 * it too. An evidence ID is the hash of its body, so a repeat with a different
 * body is corrupt state and is refused.
 */
export function exportEvidence(
  reviewed: readonly unknown[],
  imported: readonly unknown[],
): unknown[] {
  const byId = new Map<string, string>();
  const evidence: unknown[] = [];
  for (const e of [...reviewed, ...imported]) {
    const id = (e as { evidenceId?: unknown } | null)?.evidenceId;
    requireCatalog(typeof id === 'string', 'export-evidence-id');
    const body = canonicalJson(e);
    const seen = byId.get(id);
    if (seen !== undefined) {
      requireCatalog(seen === body, 'export-evidence-conflict');
      continue;
    }
    byId.set(id, body);
    evidence.push(e);
  }
  return evidence;
}

/** U5 read-only wrapper and canonical commitment, excluding exportHash itself. */
export async function administrativeExport(
  installationId: string,
  bundle: Record<string, unknown>,
  imports: readonly { revision: string; evidence: unknown }[],
) {
  const history = new Set(
    (bundle.history as { revisionId: string }[]).map((r) => r.revisionId),
  );
  const wrapper = {
    schemaVersion: 1,
    format: 'gridview-identity-admin-export/1',
    installationId,
    revision: bundle.revision,
    decisions: bundle.decisions,
    evidence: exportEvidence(
      (bundle.revision as { snapshot: { reviewEvidence?: unknown[] } }).snapshot
        .reviewEvidence ?? [],
      imports.filter((r) => history.has(r.revision)).map((r) => r.evidence),
    ),
    lineage: bundle,
  };
  return { ...wrapper, exportHash: await hashIdentityProjection(wrapper) };
}
