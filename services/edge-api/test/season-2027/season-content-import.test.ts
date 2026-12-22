/**
 * The generated new-season content through the real base import, and the
 * command's single approval (`scripts/identity/season-content.mjs`).
 */
import { createHash } from 'node:crypto';
import {
  existsSync,
  mkdtempSync,
  readFileSync,
  rmSync,
  writeFileSync,
} from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { afterAll, beforeAll, describe, expect, it, vi } from 'vitest';

import { valuesFile } from '../../scripts/identity/jolpica-content-files.mjs';
import { runSeasonContent } from '../../scripts/identity/season-content.mjs';
import {
  applyReviewedBase,
  type BaseImportDecision,
} from '../../src/identity/catalog/base-import';
import type { RepositorySource } from '../../src/identity/catalog/model';
import type { ReviewEvidence } from '../../src/identity/catalog/review';
import type { ReviewedSnapshot } from '../../src/identity/catalog/revision';
import { prepareSeed } from '../../src/identity/catalog/seed';
import { hashIdentityProjection } from '../../src/identity/discovery/keys';
import { publishedCorpus } from '../identity/catalog/published-corpus';
import {
  as2027,
  build,
  content,
  driver,
  pinned,
  readJson,
  relabel2027,
  type Documents,
  type Values,
} from './season-content-support';

// The builder's own profile stands in for the reviewed 2027 one.
const reviewed = vi.hoisted(() => ({ profiles: [] as unknown[] }));
vi.mock('../../src/identity/catalog/corpus-profiles', async (original) => {
  const real =
    await original<
      typeof import('../../src/identity/catalog/corpus-profiles')
    >();
  return {
    ...real,
    corpusProfiles: {
      find: (test: (p: unknown) => boolean) =>
        [...real.corpusProfiles, ...reviewed.profiles].find(test),
    },
  };
});

function source(path: string, document: Record<string, unknown>) {
  const text = JSON.stringify(document);
  return {
    path,
    text,
    fileHash: `sha256:${createHash('sha256').update(text).digest('hex')}`,
    documentVersion: document.schemaVersion ?? document.datasetVersion ?? null,
    sourceStatus: document.status,
    exactCommit: '0'.repeat(40),
    baseCommit: '0'.repeat(40),
  } as Omit<RepositorySource, 'semanticHash'>;
}

describe('the generated content through the real base import', () => {
  it('passes every source check and links exactly the returning drivers', async () => {
    const result = build(as2027);
    reviewed.profiles = [{ name: 'generated', ...result.profile }];
    const documents = result.documents as Documents;
    const registry: Record<string, string> = {
      'content/registries/circuits.json': 'circuit-registry',
      'content/registries/events.json': 'event-registry',
    };
    const generated = [
      'provider-mappings',
      'provider-evidence',
      'season-metadata',
      'event-display-names',
    ];
    const sources = [
      ...publishedCorpus().map((s) => {
        const kind = registry[s.path];
        return kind ? source(s.path, documents[kind]!) : s;
      }),
      ...generated.map((kind) =>
        source(`content/seasons/2027/${kind}.json`, documents[kind]!),
      ),
      // The two hand-curated files, still as the scaffold has them.
      ...['driver-entries', 'constructor-entries'].map((name) =>
        source(
          `content/seasons/2027/${name}.json`,
          content(`seasons/2027/${name}.json`),
        ),
      ),
    ].sort((a, b) => (a.path < b.path ? -1 : 1));
    const artifact = await prepareSeed(sources);
    const parent = (await prepareSeed(publishedCorpus()))
      .snapshot as ReviewedSnapshot;
    const support = [
      { evidenceId: `sha256:${'1'.repeat(64)}` },
    ] as unknown as ReviewEvidence[];
    const id = '00000000-0000-4000-8000-000000000001';
    const decision: BaseImportDecision = {
      decisionId: id,
      action: 'import-base',
      operationId: id,
      baseRevisionId: id,
      principalId: 'test',
      credentialId: 'test',
      authMethod: 'individual-bearer',
      decidedAt: '2027-01-15T10:00:00Z',
      artifactSources: artifact.sources,
      artifactHash: await hashIdentityProjection(artifact),
      evidenceIds: support.map((e) => e.evidenceId),
      rationale: 'Test import.',
      candidateId: null,
      expectedCandidateVersion: null,
      evidenceHead: await hashIdentityProjection(support),
    };
    const child = await applyReviewedBase(parent, decision, support);
    const linked = child.bindings
      .filter((b) => b.key.season === 2027 && b.key.entity === 'driver')
      .map((b) => [b.key.providerValue, b.targetId])
      .sort();
    expect(linked).toEqual(
      result.plan.drivers.returning
        .map((d) => [d.driverId, d.gridviewId])
        .sort(),
    );
    const hash2026 = (s: ReviewedSnapshot) =>
      s.seasonContent.find((c) => c.season === 2026)!.seasonProjectionHash;
    expect(hash2026(child)).toBe(hash2026(parent));
  }, 60000);
});

describe('the command and its single approval', () => {
  let folder: string, values2027: string;
  beforeAll(() => {
    folder = mkdtempSync(join(tmpdir(), 'gridview-season-content-'));
    values2027 = join(folder, 'values.json');
    const values = structuredClone(pinned);
    relabel2027(values);
    writeFileSync(values2027, JSON.stringify(values));
  });
  afterAll(() => rmSync(folder, { recursive: true, force: true }));
  const run = (name: string, ...more: string[]) =>
    runSeasonContent([
      ...['--season', '2027', '--dataset', '2027.01.15.1'],
      ...['--out', join(folder, name), ...more],
    ]);
  const list = (name: string) =>
    readFileSync(join(folder, name, 'approval.md'), 'utf8');
  const status = (name: string) =>
    readJson(join(folder, name, 'content/seasons/2027/provider-mappings.json'))
      .status;

  it('marks the files curated only for the exact approved digest', () => {
    const { digest } = run('first', '--values', values2027);
    expect(status('first')).toBe('development');
    expect(list('first')).toContain(digest!);
    run('approved', '--values', values2027, '--approve', digest!);
    expect(status('approved')).toBe('curated');
    const changed = readJson(values2027) as unknown as Values;
    driver(changed, 'norris').dateOfBirth = '1999-11-14';
    const other = join(folder, 'other.json');
    writeFileSync(other, JSON.stringify(changed));
    expect(() =>
      run('refused', '--values', other, '--approve', digest!),
    ).toThrow(/not this content's digest/);
    expect(existsSync(join(folder, 'refused'))).toBe(false);
  });

  it('refuses another season unless it is a rehearsal, never approvable', () => {
    expect(() => run('wrong', '--values', valuesFile)).toThrow(/is of 2026/);
    const { digest } = run('rehearsal', '--values', valuesFile, '--rehearsal');
    expect(list('rehearsal')).toContain('cannot be approved');
    expect(list('rehearsal')).not.toContain(digest!);
    const approve = ['--rehearsal', '--approve', digest!];
    expect(() => run('no', '--values', valuesFile, ...approve)).toThrow(
      /cannot be approved/,
    );
    expect(() => run('rehearsal', '--values', values2027)).toThrow(/exists/);
  });
});
