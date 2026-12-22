/**
 * The catalog byte budget for a second season (the 2027 plan).
 *
 * The 2026 part is real: the seed prepared from today's published files.
 * 2027 is synthetic and the same size as 2026: every seasonal row and file,
 * re-keyed to 2027. The modelled 2027 head revision carries both seasons and
 * the two base imports that bring them (the curated 2026 import, then one
 * importing both seasons), because a base import keeps its whole artifact in
 * the snapshot and again in the export's decisions.
 *
 * Sprint results (PR #148) are publication documents, not catalog content:
 * about 5.7 KB per sprint, so about 57 KB per release in 2027 (10 sprints).
 * The budget still reserves that much per release of a whole 2027 season (24
 * rounds) inside the export, so it holds even if they were ever sealed beside
 * the catalog.
 *
 * Bounds: one revision export within `catalogLimits.exportBytes` (4 MiB), the
 * export wrapper and runtime pin within twice that, and the snapshot (one
 * Durable Object SQLite row) within `catalogLimits.snapshotBytes` (2 MiB).
 */

import { describe, expect, it } from 'vitest';

import { canonicalJson, utf8 } from '../../../src/ingest/canonical-json';
import { catalogLimits } from '../../../src/identity/catalog/model';
import { prepareSeed } from '../../../src/identity/catalog/seed';
import { publishedCorpus } from './published-corpus';

const sprintBytesPerRelease2027 = 57 * 1024;
const releases2027 = 24;

const size = (value: unknown) => utf8(canonicalJson(value as never)).length;

/** A JSON value with every 2026 season marker re-keyed to 2027. */
function as2027<T>(value: T): T {
  return JSON.parse(
    JSON.stringify(value)
      .replaceAll('"season":2026', '"season":2027')
      .replaceAll('content/seasons/2026/', 'content/seasons/2027/')
      .replaceAll('2026-', '2027-'),
  ) as T;
}

const seasonal = (path: string) => path.startsWith('content/seasons/');

function baseImport(id: number, artifactSources: unknown[]) {
  const uuid = `00000000-0000-4000-8000-${String(id).padStart(12, '0')}`;
  return {
    decisionId: uuid,
    action: 'import-base',
    operationId: uuid,
    baseRevisionId: uuid,
    principalId: 'operator@example.invalid',
    credentialId: 'credential-0001',
    authMethod: 'individual-bearer',
    decidedAt: '2027-01-15T10:00:00.000Z',
    artifactSources,
    artifactHash: 'sha256:' + 'a'.repeat(64),
    evidenceIds: ['sha256:' + 'b'.repeat(64)],
    rationale: 'Reviewed base import for the 2027 budget model.',
    candidateId: null,
    expectedCandidateVersion: null,
    evidenceHead: 'sha256:' + 'c'.repeat(64),
  };
}

async function model() {
  const seed = await prepareSeed(publishedCorpus());
  const s = seed.snapshot;
  const keyed = <T extends { key: { season: number } }>(rows: T[]) => [
    ...rows,
    ...as2027(rows.filter((r) => r.key.season === 2026)),
  ];
  const sources2027 = as2027(seed.sources.filter((x) => seasonal(x.path)));
  const imports = [
    baseImport(1, [...seed.sources]),
    baseImport(2, [...seed.sources, ...sources2027]),
  ];
  const snapshot = {
    ...s,
    bindings: keyed(s.bindings),
    evidence: keyed(s.evidence),
    unresolved: keyed(s.unresolved),
    importDecisions: [
      ...s.importDecisions,
      ...as2027(s.importDecisions.filter((d) => seasonal(d.reference.path))),
    ],
    seasonContent: [...s.seasonContent, ...as2027(s.seasonContent)],
    sourceDocuments: [
      ...s.sourceDocuments,
      ...as2027(s.sourceDocuments.filter((d) => seasonal(d.path))),
    ],
    reviewEvidence: [],
    reviewBaseImports: imports,
  };
  const header = (sequence: number) => ({
    revisionId: `00000000-0000-4000-9000-${String(sequence).padStart(12, '0')}`,
    sequence,
    parentRevisionId: null,
    parentContentHash: null,
    catalogSchemaVersion: 1,
    contentHash: 'sha256:' + 'd'.repeat(64),
    createdAt: '2027-01-15T10:00:00.000Z',
    createdByPrincipal: 'operator@example.invalid',
    decisionIds: [
      `00000000-0000-4000-8000-${String(sequence).padStart(12, '0')}`,
    ],
    baseContentDigest: 'sha256:' + 'e'.repeat(64),
    snapshotByteLength: 0,
    candidateHeads: [],
  });
  const revision = { ...header(3), snapshot };
  const exported = {
    format: 'gridview-identity-revision-export/1',
    seed,
    revision,
    history: [1, 2, 3].map((n) => ({
      ...header(n),
      seasonContent: snapshot.seasonContent,
    })),
    decisions: imports,
  };
  const sprintAllowance = sprintBytesPerRelease2027 * releases2027;
  return {
    catalogExport: size(exported),
    seed2026: size(seed),
    snapshot2026: size(s),
    snapshot: size(snapshot),
    revision: size(revision),
    exported: size(exported) + sprintAllowance,
  };
}

describe('multi-season catalog capacity (2026 + synthetic 2027)', () => {
  it('raises the revision export bound to 4 MiB and keeps the row-sized snapshot bound', () => {
    expect(catalogLimits.exportBytes).toBe(4 * 1024 * 1024);
    expect(catalogLimits.snapshotBytes).toBe(2 * 1024 * 1024);
  });

  it('fits a two-season head revision, its lineage and the sprint allowance', async () => {
    const m = await model();
    // 2027 is a real second season: the seasonal content doubles.
    expect(m.snapshot).toBeGreaterThan(m.snapshot2026 * 1.5);
    // One Durable Object row, with at least a quarter of the bound spare.
    expect(m.snapshot).toBeLessThan(catalogLimits.snapshotBytes * 0.75);
    // The catalog export alone no longer fits the former 2 MiB bound (about
    // 2.32 MB), and leaves over a third of the new one spare ...
    expect(m.catalogExport).toBeGreaterThan(2 * 1024 * 1024);
    expect(m.catalogExport).toBeLessThan(catalogLimits.exportBytes * 0.6);
    // ... and still fits with a whole 2027 season of sprint documents beside
    // it (about 3.72 MB).
    expect(m.exported).toBeLessThan(catalogLimits.exportBytes);
    // The export wrapper repeats the revision beside the export.
    expect(m.exported + m.revision).toBeLessThan(catalogLimits.exportBytes * 2);
  });
});
