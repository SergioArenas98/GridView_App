/**
 * ADR 0031, amendment 2026-12-22: a base import continues a driver binding
 * into a new season only for the same Jolpica id, already bound to the same
 * reviewed person, whose name and date of birth the new capture repeats.
 */
import { beforeAll, describe, expect, it } from 'vitest';

import schemas from '../../src/identity/catalog/content-schemas.cjs';
import { requireContinuedDriver } from '../../src/identity/catalog/driver-links';
import type { CatalogBinding } from '../../src/identity/catalog/model';
import type { ReviewedSnapshot } from '../../src/identity/catalog/revision';
import { prepareSeed } from '../../src/identity/catalog/seed';
import { publishedCorpus } from '../identity/catalog/published-corpus';
import { corpusWith2027 } from './synthetic-2027';

type Documents = ReviewedSnapshot['sourceDocuments'];
type Row = Record<string, unknown>;
const evidencePath = 'content/seasons/2027/provider-evidence.json';

let parent: ReviewedSnapshot, documents: Documents;
beforeAll(async () => {
  parent = (await prepareSeed(publishedCorpus())).snapshot as ReviewedSnapshot;
  documents = corpusWith2027().map((s) => ({
    path: s.path,
    document: JSON.parse(s.text) as Row,
  })) as unknown as Documents;
});

/** The 2027 binding that continues one 2026 Jolpica binding. */
function continued(value = 'max_verstappen'): CatalogBinding {
  const old = parent.bindings.find((b) => b.key.providerValue === value)!;
  return {
    ...old,
    key: { ...old.key, season: 2027 },
  } as CatalogBinding;
}

/** The 2027 documents with one driver's evidence row changed. */
function withEvidence(change: (row: Row) => Row, value = 'max_verstappen') {
  return documents.map((d) =>
    d.path !== evidencePath
      ? d
      : {
          ...d,
          document: {
            ...d.document,
            identities: (
              d.document as unknown as { identities: Row[] }
            ).identities.map((row) =>
              row.providerValue === value ? change(row) : row,
            ),
          },
        },
  ) as Documents;
}

const refused = (code: string) => expect.objectContaining({ code });
const attempt = (
  p: ReviewedSnapshot,
  d: Documents,
  binding: CatalogBinding,
) => {
  try {
    requireContinuedDriver(p, d, binding);
    return null;
  } catch (error) {
    return error;
  }
};

describe('continuing a driver into a new season', () => {
  it('accepts every returning Jolpica driver', () => {
    const drivers = parent.bindings.filter(
      (b) => b.key.source === 'jolpica' && b.key.entity === 'driver',
    );
    expect(drivers.length).toBeGreaterThan(30);
    for (const b of drivers)
      expect(
        attempt(parent, documents, continued(b.key.providerValue as string)),
      ).toBeNull();
  });

  it.each([
    ['givenName', 'Maximilian'],
    ['familyName', 'verstappen'],
    ['dateOfBirth', '1997-09-29'],
    ['dateOfBirth', null],
  ])('refuses a different %s (%s)', (field, value) => {
    const changed = withEvidence((row) => ({
      ...row,
      observedDriver: { ...(row.observedDriver as Row), [field]: value },
    }));
    expect(attempt(parent, changed, continued())).toEqual(
      refused('base-import-driver-facts-mismatch'),
    );
  });

  it('refuses a driver whose capture facts are absent', () => {
    const missing = withEvidence((row) =>
      Object.fromEntries(
        Object.entries(row).filter(([key]) => key !== 'observedDriver'),
      ),
    );
    expect(attempt(parent, missing, continued())).toEqual(
      refused('base-import-driver-facts-mismatch'),
    );
  });

  it('refuses a missing reviewed date of birth, even when both are null', () => {
    const p = structuredClone(parent);
    const target = continued().targetId;
    p.drivers.find((d) => d.anchor.driverId === target)!.profile.dateOfBirth =
      null;
    const changed = withEvidence((row) => ({
      ...row,
      observedDriver: { ...(row.observedDriver as Row), dateOfBirth: null },
    }));
    expect(attempt(p, changed, continued())).toEqual(
      refused('base-import-driver-facts-mismatch'),
    );
  });

  it('refuses a driver id no earlier season binds, and a retarget', () => {
    const forbidden = refused('base-import-driver-binding-forbidden');
    const unbound = {
      ...parent,
      bindings: parent.bindings.filter(
        (b) => b.key.providerValue !== 'max_verstappen',
      ),
    };
    expect(attempt(unbound, documents, continued())).toEqual(forbidden);
    expect(
      attempt(parent, documents, {
        ...continued(),
        targetId: 'lewis-hamilton',
      }),
    ).toEqual(forbidden);
    // A later season alone is not an earlier review.
    const earlier = continued();
    expect(
      attempt(parent, documents, {
        ...earlier,
        key: { ...earlier.key, season: 2025 },
      } as CatalogBinding),
    ).toEqual(forbidden);
  });

  it('refuses another provider: an OpenF1 car number is not a person', () => {
    const old = parent.bindings.find(
      (b) => b.key.source === 'openf1' && b.key.entity === 'driver',
    )!;
    expect(
      attempt(parent, documents, {
        ...old,
        key: { ...old.key, season: 2027 },
      } as CatalogBinding),
    ).toEqual(refused('base-import-driver-binding-forbidden'));
  });

  it('lets the evidence schema hold these facts on driver rows only', () => {
    const validate = (
      schemas as unknown as Record<string, (v: unknown) => boolean>
    ).provider_evidence!;
    // The catalog strips the editor hint before validating a source.
    const { $schema: hint, ...document } = documents.find(
      (d) => d.path === evidencePath,
    )!.document as Row;
    void hint;
    expect(validate(document)).toBe(true);
    const misplaced = structuredClone(document) as unknown as {
      identities: Row[];
    };
    misplaced.identities.find((r) => r.entity === 'circuit')!.observedDriver = {
      givenName: 'A',
      familyName: 'B',
      dateOfBirth: '2000-01-01',
    };
    expect(validate(misplaced)).toBe(false);
  });
});
