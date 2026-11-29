import { createHash } from 'node:crypto';

import { describe, expect, it } from 'vitest';

import {
  descriptorKey,
  priorDescriptorKeys,
} from '../../scripts/media/descriptor.ts';
import { publishMedia } from '../../scripts/media/publish.ts';
import type { MediaRightsRecord } from '../../scripts/media/rights.ts';
import {
  FakeObjectStore,
  presentMaster,
  register,
  rightsRecord,
  syntheticMaster,
  testUse,
} from './support.ts';

const BASE_URL = 'https://media.gridview.invalid';

async function upload(
  store: FakeObjectStore,
  record: MediaRightsRecord,
  master?: Buffer,
  extra: Record<string, unknown> = {},
) {
  const bytes = master ?? (await syntheticMaster(1600, 900));
  return publishMedia({
    register: register(record),
    use: testUse,
    target: 'staging',
    publicBaseUrl: BASE_URL,
    readMaster: async () => bytes,
    probeMaster: presentMaster,
    upload: true,
    store,
    ...extra,
  });
}

function sha(bytes: Buffer): string {
  return createHash('sha256').update(bytes).digest('hex');
}

describe('immutable descriptor objects', () => {
  it('writes one descriptor per id@version after its variants', async () => {
    const store = new FakeObjectStore();
    const result = await upload(store, rightsRecord());
    expect(result.outcome).toBe('uploaded');
    const key = descriptorKey('test-shape-portrait-v1', 'v1');
    expect(result.descriptors.map((d) => d.objectKey)).toEqual([key]);
    expect(store.puts.at(-1)).toBe(key);
    const body = JSON.parse((await store.get(key))!.toString('utf8'));
    expect(body.format).toBe('gv-media-descriptor/1');
    expect(body.asset.id).toBe('test-shape-portrait-v1');
    expect(body.objects).toHaveLength(result.objects.length);
  });

  it('is idempotent: an identical re-run writes nothing', async () => {
    const store = new FakeObjectStore();
    const master = await syntheticMaster(1600, 900);
    await upload(store, rightsRecord(), master);
    const writes = store.puts.length;
    const again = await upload(store, rightsRecord(), master);
    expect(again.outcome).toBe('uploaded');
    expect(store.puts.length).toBe(writes);
  });

  it('refuses a changed descriptor at an existing version', async () => {
    const store = new FakeObjectStore();
    await upload(store, rightsRecord());
    const writes = store.puts.length;
    const changed = await upload(
      store,
      rightsRecord({ attribution: 'A different credit' }),
    );
    expect(changed.outcome).toBe('blocked');
    expect(changed.reason).toContain('descriptors/test-shape-portrait-v1/v1');
    expect(store.puts.length).toBe(writes);
  });

  it.each([
    ['entity id', { entityId: 'other-shape' }],
    ['category', { category: 'hero' as const }],
    [
      'entity type',
      { entityType: 'constructor' as const, category: 'portrait' as const },
    ],
  ])('refuses a new version that changes the %s', async (field, change) => {
    const store = new FakeObjectStore();
    await upload(store, rightsRecord());
    const writes = store.puts.length;
    const moved = await upload(
      store,
      rightsRecord({ version: 'v2', ...change }),
      await syntheticMaster(1600, 902),
    );
    expect(moved.outcome).toBe('blocked');
    expect(moved.reason).toContain(`changes its ${field}`);
    expect(moved.reason).toContain('new asset id');
    expect(store.puts.length).toBe(writes);
  });

  it('accepts a correction of the same subject at a new version', async () => {
    const store = new FakeObjectStore();
    await upload(store, rightsRecord());
    const corrected = await upload(
      store,
      rightsRecord({ version: 'v3' }),
      await syntheticMaster(1600, 902),
    );
    expect(corrected.outcome).toBe('uploaded');
    expect(
      await store.get(descriptorKey('test-shape-portrait-v1', 'v3')),
    ).not.toBeNull();
  });

  it('refuses a version too high to check every earlier descriptor', () => {
    expect(() =>
      priorDescriptorKeys({ assetId: 'a-portrait', version: 'v1000' }),
    ).toThrow(/outside v1\.\.v999/);
  });

  it('lists every lower version, newest first', () => {
    expect(
      priorDescriptorKeys({ assetId: 'a-portrait', version: 'v3' }),
    ).toEqual([
      'media/descriptors/a-portrait/v2.json',
      'media/descriptors/a-portrait/v1.json',
    ]);
    expect(
      priorDescriptorKeys({ assetId: 'a-portrait', version: 'v1' }),
    ).toEqual([]);
  });
});

describe('sourceSha256 pinning', () => {
  it('publishes a master that matches its pinned hash', async () => {
    const master = await syntheticMaster(1600, 900);
    const result = await upload(
      new FakeObjectStore(),
      rightsRecord({ sourceSha256: sha(master) }),
      master,
      { requireSourceSha256: true },
    );
    expect(result.outcome).toBe('uploaded');
  });

  it('refuses a master whose bytes changed, before anything is written', async () => {
    const store = new FakeObjectStore();
    const result = await upload(
      store,
      rightsRecord({ sourceSha256: 'a'.repeat(64) }),
    );
    expect(result.outcome).toBe('refused');
    expect(result.refusals.map((r) => r.code)).toEqual([
      'source-sha256-mismatch',
    ]);
    expect(store.puts).toEqual([]);
  });

  it('requires the pin when masters come from an external root', async () => {
    const store = new FakeObjectStore();
    const result = await upload(store, rightsRecord(), undefined, {
      requireSourceSha256: true,
    });
    expect(result.outcome).toBe('refused');
    expect(result.refusals.map((r) => r.code)).toEqual([
      'source-sha256-missing',
    ]);
    expect(store.puts).toEqual([]);
  });
});
