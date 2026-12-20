/**
 * The administrative export lists each evidence ID once. Without a repeat the
 * export is byte-identical to the pre-fix one, so every export already
 * committed to (staging R2 and 165433c4, production P0) keeps its exportHash.
 */
import { describe, expect, it } from 'vitest';
import {
  administrativeExport,
  exportEvidence,
} from '../../../src/identity/catalog/admin-export';
import { CatalogValidationError } from '../../../src/identity/catalog/model';
import { hashIdentityProjection } from '../../../src/identity/discovery/keys';

/** The pre-fix wrapper, verbatim, as the byte reference. */
async function legacyExport(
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
    evidence: [
      ...((bundle.revision as { snapshot: { reviewEvidence?: unknown[] } })
        .snapshot.reviewEvidence ?? []),
      ...imports.filter((r) => history.has(r.revision)).map((r) => r.evidence),
    ],
    lineage: bundle,
  };
  return { ...wrapper, exportHash: await hashIdentityProjection(wrapper) };
}

const installation = '00000000-0000-4000-8000-00000000e0e0';
const seedRevision = '00000000-0000-4000-8000-0000000000a1';
const childRevision = '00000000-0000-4000-8000-0000000000a2';

async function dossier(label: string, extra: Record<string, unknown> = {}) {
  const content = {
    kind: 'review-dossier',
    rationale: 'Synthetic dossier ' + label,
    claims: [{ field: 'fullName', value: label, sourceField: null }],
    ...extra,
  };
  return { ...content, evidenceId: await hashIdentityProjection(content) };
}

function bundle(
  reviewEvidence: unknown[],
  history = [seedRevision, childRevision],
) {
  return {
    format: 'gridview-identity-revision-export/1',
    seed: { synthetic: true },
    revision: {
      revisionId: history.at(-1),
      snapshot: { drivers: [], reviewEvidence },
    },
    history: history.map((revisionId) => ({ revisionId })),
    decisions: history.map((_, i) => ({ decisionId: 'decision-' + i })),
  };
}

const ids = (evidence: unknown[]) =>
  evidence.map((e) => (e as { evidenceId: string }).evidenceId);

describe('exportEvidence', () => {
  it('leaves exports without a repeat byte-identical, with the same exportHash', async () => {
    const [a, b, c, d] = await Promise.all(
      ['A', 'B', 'C', 'D'].map((x) => dossier(x)),
    );
    const shapes: [
      string,
      unknown[],
      { revision: string; evidence: unknown }[],
    ][] = [
      // Staging R2 and 165433c4: the cited dossier is reviewed evidence, the
      // seed's import dossier is another one.
      ['staging', [a], [{ revision: seedRevision, evidence: b }]],
      // Production P0: no reviewed evidence, the seed's import dossier only.
      ['production P0', [], [{ revision: seedRevision, evidence: d }]],
      [
        'several',
        [a, c],
        [
          { revision: seedRevision, evidence: b },
          { revision: childRevision, evidence: d },
        ],
      ],
      // An import dossier of a revision outside this lineage is not listed.
      [
        'outside lineage',
        [a],
        [{ revision: '00000000-0000-4000-8000-0000000000ff', evidence: a }],
      ],
      ['empty', [], []],
    ];
    for (const [name, reviewed, imports] of shapes) {
      const before = await legacyExport(
        installation,
        bundle(reviewed),
        imports,
      );
      const after = await administrativeExport(
        installation,
        bundle(reviewed),
        imports,
      );
      expect(JSON.stringify(after), name).toBe(JSON.stringify(before));
      expect(after.exportHash, name).toBe(before.exportHash);
    }
  });

  it('lists a seed dossier once when the reviewed snapshot also holds it (production step 6)', async () => {
    const d = await dossier('seed');
    const imports = [{ revision: seedRevision, evidence: d }];
    const before = await legacyExport(installation, bundle([d]), imports);
    expect(ids(before.evidence)).toEqual([d.evidenceId, d.evidenceId]);

    const after = await administrativeExport(
      installation,
      bundle([d]),
      imports,
    );
    expect(ids(after.evidence)).toEqual([d.evidenceId]);
    const { exportHash, ...wrapper } = after;
    expect(exportHash).toBe(await hashIdentityProjection(wrapper));
    expect(exportHash).not.toBe(before.exportHash);
  });

  it('keeps the first occurrence and its order', async () => {
    const [a, b, d] = await Promise.all(['A', 'B', 'D'].map((x) => dossier(x)));
    expect(ids(exportEvidence([a, d], [d, b]))).toEqual(ids([a, d, b]));
  });

  it('refuses a repeated ID with a different body, and an entry without an ID', async () => {
    const d = await dossier('seed');
    const forged = { ...d, rationale: 'different body, same ID' };
    for (const [reviewed, imported, code] of [
      [[d], [forged], 'export-evidence-conflict'],
      [[d], [{ rationale: 'no ID' }], 'export-evidence-id'],
    ] as const) {
      let error: unknown;
      try {
        exportEvidence(reviewed, imported);
      } catch (e) {
        error = e;
      }
      expect(error).toBeInstanceOf(CatalogValidationError);
      expect((error as CatalogValidationError).code).toBe(code);
    }
  });

  it("rebuilds a child's export list from its parent's, as the rehearsal builder does", async () => {
    const [a, b, d] = await Promise.all(['A', 'B', 'D'].map((x) => dossier(x)));
    // [parent reviewed, child reviewed (a superset), lineage import dossiers]
    const cases: [unknown[], unknown[], unknown[]][] = [
      [[], [d], [d]], // production: the seed dossier is cited
      [[a], [a], [b]], // staging: an already reviewed dossier is cited
      [[a], [a, d], [b, d]], // a cited import dossier with another before it
    ];
    for (const [parent, child, imports] of cases) {
      const parentList = exportEvidence(parent, imports);
      expect(ids(exportEvidence(child, parentList))).toEqual(
        ids(exportEvidence(child, imports)),
      );
    }
    // Copying the parent's list (the earlier rehearsal) gets the last order wrong.
    expect(ids(exportEvidence([a], [b, d]))).not.toEqual(
      ids(exportEvidence([a, d], [b, d])),
    );
  });
});
