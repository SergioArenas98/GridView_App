import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';

import {
  MediaRegisterError,
  loadRightsRegister,
  parseRightsRegister,
} from '../../scripts/media/register.ts';
import { decideRights } from '../../scripts/media/rights.ts';
import { presentMaster, rightsRecord, testUse } from './support.ts';

const here = dirname(fileURLToPath(import.meta.url));
const repoRoot = resolve(here, '..', '..', '..', '..');

const register = (assets: unknown[] = [rightsRecord()], extra = {}) =>
  JSON.stringify({
    $schema: '../schemas/media-rights.schema.json',
    kind: 'media-rights',
    status: 'mock',
    assets,
    ...extra,
  });

function problems(text: string): readonly string[] {
  try {
    parseRightsRegister(text);
  } catch (error) {
    expect(error).toBeInstanceOf(MediaRegisterError);
    return (error as MediaRegisterError).problems;
  }
  throw new Error('expected the register to be refused');
}

describe('media rights register validation', () => {
  it('accepts the real production register, which is authoritative and empty', async () => {
    const real = await loadRightsRegister(
      join(repoRoot, 'content', 'media', 'media-rights.json'),
    );
    expect(real.kind).toBe('media-rights');
    expect(real.status).toBe('authoritative');
    expect(real.assets).toEqual([]);
  });

  it('accepts a valid register and ignores the $schema editor hint', () => {
    const parsed = parseRightsRegister(register());
    expect(parsed.assets).toHaveLength(1);
    expect('$schema' in parsed).toBe(false);
  });

  it('refuses text that is not JSON', () => {
    expect(problems('{ not json')[0]).toMatch(/not valid JSON/);
  });

  it('refuses a document that is not an object', () => {
    expect(problems('[]').join('\n')).toMatch(/object/);
  });

  it.each([
    ['a wrong kind', register(undefined, { kind: 'media-assets' })],
    ['an unknown status', register(undefined, { status: 'approved' })],
    ['an undeclared top-level key', register(undefined, { approvals: [] })],
    [
      'no assets array',
      JSON.stringify({ kind: 'media-rights', status: 'mock' }),
    ],
    [
      'a record missing a required field',
      register([{ ...rightsRecord(), licenceBasis: undefined }]),
    ],
    [
      'a record with an undeclared field',
      register([{ ...rightsRecord(), approvedBy: 'someone' }]),
    ],
    [
      'an unknown approval status',
      register([rightsRecord({ approvalStatus: 'granted' as never })]),
    ],
    ['an invalid version', register([rightsRecord({ version: '1' })])],
    [
      'a non-owner entity type',
      register([rightsRecord({ entityType: 'placeholder' as never })]),
    ],
    ['no territories', register([rightsRecord({ territories: [] })])],
    [
      'an asset id that is not a GridView id',
      register([rightsRecord({ assetId: 'Test_Shape' })]),
    ],
  ])('refuses a register with %s', (_label, text) => {
    expect(problems(text).length).toBeGreaterThan(0);
  });

  it('reports every problem, in a stable order', () => {
    const text = register([rightsRecord({ version: '1', territories: [] })]);
    const first = problems(text);
    expect(first.length).toBeGreaterThanOrEqual(2);
    expect(problems(text)).toEqual(first);
  });

  it.each([
    '/etc/master.png',
    'C:/masters/master.png',
    'c:master.png',
    '//server/share/master.png',
    '../master.png',
    'masters/../../master.png',
    './master.png',
    'masters//master.png',
    'masters\\master.png',
    'masters/master.png\u0000.jpg',
  ])('refuses the unsafe source path %j', (sourceFile) => {
    expect(
      problems(register([rightsRecord({ sourceFile })])).join('\n'),
    ).toMatch(/sourceFile/);
  });

  it('keeps schema validation separate from rights decisions', async () => {
    // A pending record is structurally valid: the schema accepts it, and the
    // rights gate - not the loader - refuses it, with its own reason.
    const parsed = parseRightsRegister(
      register([rightsRecord({ approvalStatus: 'pending' })]),
    );
    const decision = await decideRights(
      parsed.assets[0]!.assetId,
      parsed,
      testUse,
      presentMaster,
    );
    expect(decision.allowed).toBe(false);
    expect(
      decision.allowed ? [] : decision.refusals.map((r) => r.code),
    ).toEqual(['not-approved']);
  });
});
