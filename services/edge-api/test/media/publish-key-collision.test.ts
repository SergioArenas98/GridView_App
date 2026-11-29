import { describe, expect, it, vi } from 'vitest';

import { publishMedia } from '../../scripts/media/publish.ts';
import {
  FakeObjectStore,
  presentMaster,
  register,
  rightsRecord,
  syntheticMaster,
  testUse,
} from './support.ts';

// Asset-scoped keys make a collision between two approved assets unreachable
// through the rights gate, which already refuses a duplicated asset id. The
// intra-batch guard is defence in depth, so this file proves it is not vacuous:
// the key function is replaced by one that ignores asset identity, exactly the
// shape of the pre-M2a layout, and every planned collision must be refused
// before anything is written.
vi.mock('../../scripts/media/object-keys.ts', async (importOriginal) => {
  const original =
    await importOriginal<typeof import('../../scripts/media/object-keys.ts')>();
  return {
    ...original,
    mediaObjectKey: (
      options: Parameters<typeof original.mediaObjectKey>[0],
    ): string => original.mediaObjectKey({ ...options, assetId: 'collision' }),
  };
});

const BASE_URL = 'https://media.gridview.invalid';

const car = (id: string) =>
  rightsRecord({
    assetId: `test-team-car-${id}`,
    entityType: 'constructor',
    entityId: 'test-team',
    category: 'car',
    sourceFile: `masters/car-${id}.png`,
  });

function request(
  readMaster: (file: string) => Promise<Buffer>,
  overrides: Record<string, unknown> = {},
) {
  return {
    // Deliberately out of order: the report must not depend on register order.
    register: register(car('b'), car('a')),
    use: testUse,
    target: 'staging' as const,
    publicBaseUrl: BASE_URL,
    readMaster,
    probeMaster: presentMaster,
    ...overrides,
  };
}

const distinctMasters = async (file: string) =>
  file.endsWith('car-a.png')
    ? syntheticMaster(600, 300)
    : syntheticMaster(700, 300);

const identicalMasters = async () => syntheticMaster(600, 300);

const expectedCollisions = [
  {
    objectKey: 'media/constructors/test-team/collision/v1/card.webp',
    assetIds: ['test-team-car-a', 'test-team-car-b'],
  },
  {
    objectKey: 'media/constructors/test-team/collision/v1/thumbnail.webp',
    assetIds: ['test-team-car-a', 'test-team-car-b'],
  },
];

describe('intra-batch object-key collisions', () => {
  it('refuses a dry-run whose plan reuses an object key', async () => {
    const result = await publishMedia(request(distinctMasters));
    expect(result.outcome).toBe('blocked');
    expect(result.uploaded).toBe(false);
    // No manifest and no inventory a caller could mistake for a valid plan.
    expect(result.assets).toEqual([]);
    expect(result.objects).toEqual([]);
    expect(result.keyCollisions).toEqual(expectedCollisions);
    expect(result.reason).toContain('2 planned object key(s)');
  });

  it('refuses before any object-store read or write', async () => {
    const store = new FakeObjectStore();
    const heads: string[] = [];
    const watched = {
      head: (key: string) => {
        heads.push(key);
        return store.head(key);
      },
      put: store.put.bind(store),
    };
    const result = await publishMedia(
      request(distinctMasters, { upload: true, store: watched }),
    );
    expect(result.outcome).toBe('blocked');
    expect(result.uploaded).toBe(false);
    expect(result.keyCollisions).toEqual(expectedCollisions);
    expect(heads).toEqual([]);
    expect(store.puts).toEqual([]);
    expect(store.objects.size).toBe(0);
  });

  it('refuses a reused key even when both variants carry identical bytes', async () => {
    // Identical bytes are not a licence to deduplicate: two assets claiming one
    // key is a planning error, whatever the content.
    const store = new FakeObjectStore();
    const result = await publishMedia(
      request(identicalMasters, { upload: true, store }),
    );
    expect(result.outcome).toBe('blocked');
    expect(result.keyCollisions).toEqual(expectedCollisions);
    expect(store.puts).toEqual([]);
  });

  it('reports the same refusal on every run, whatever the register order', async () => {
    const first = await publishMedia(request(distinctMasters));
    const second = await publishMedia(
      request(distinctMasters, { register: register(car('a'), car('b')) }),
    );
    expect(second).toEqual(first);
  });
});
