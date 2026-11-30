import { describe, expect, it } from 'vitest';

import worker from '../../src/index';
import { MEDIA_CACHE_CONTROL, mediaKeyFor } from '../../src/media/serve';
import { createHarness } from '../support/edge-harness';

const KEY =
  'media/drivers/test-driver/test-driver-team-2026-portrait/v1/card.webp';
const BYTES = new Uint8Array([1, 2, 3, 4]);
const ETAG = '"abc123"';

/// Just enough of `R2Bucket` for the route: one object, `onlyIf` honoured for
/// `If-None-Match`.
function fakeBucket(objects: Record<string, Uint8Array>): R2Bucket {
  const meta = (key: string) => ({
    key,
    size: objects[key]!.length,
    httpEtag: ETAG,
  });
  return {
    head: async (key: string) => (objects[key] ? meta(key) : null),
    get: async (key: string, options?: { onlyIf?: Headers }) => {
      if (!objects[key]) return null;
      if (options?.onlyIf?.get('If-None-Match') === ETAG) return meta(key);
      return { ...meta(key), body: new Response(objects[key]).body };
    },
  } as unknown as R2Bucket;
}

function call(path: string, bucket?: R2Bucket, init: RequestInit = {}) {
  const harness = createHarness();
  const env = { ...harness.env, MEDIA_BUCKET: bucket };
  return worker.fetch(
    new Request(`https://api.gridview.test${path}`, init),
    env,
  );
}

describe('GET /media/*', () => {
  it('serves a variant with an immutable cache policy', async () => {
    const response = await call(`/${KEY}`, fakeBucket({ [KEY]: BYTES }));
    expect(response.status).toBe(200);
    expect(response.headers.get('Content-Type')).toBe('image/webp');
    expect(response.headers.get('Cache-Control')).toBe(MEDIA_CACHE_CONTROL);
    expect(response.headers.get('ETag')).toBe(ETAG);
    expect(new Uint8Array(await response.arrayBuffer())).toEqual(BYTES);
  });

  it('answers 304 when the client already holds the object', async () => {
    const response = await call(`/${KEY}`, fakeBucket({ [KEY]: BYTES }), {
      headers: { 'If-None-Match': ETAG },
    });
    expect(response.status).toBe(304);
    expect(await response.text()).toBe('');
  });

  it('supports HEAD with no body', async () => {
    const response = await call(`/${KEY}`, fakeBucket({ [KEY]: BYTES }), {
      method: 'HEAD',
    });
    expect(response.status).toBe(200);
    expect(response.headers.get('Content-Length')).toBe('4');
    expect(await response.text()).toBe('');
  });

  it('answers 404 without a binding, for a missing object and for a non-media key', async () => {
    expect((await call(`/${KEY}`)).status).toBe(404);
    expect((await call(`/${KEY}`, fakeBucket({}))).status).toBe(404);
    const descriptor =
      'media/descriptors/test-driver-team-2026-portrait/v1.json';
    const bucket = fakeBucket({ [descriptor]: BYTES });
    const response = await call(`/${descriptor}`, bucket);
    expect(response.status).toBe(404);
    const body = (await response.json()) as { error: { code: string } };
    expect(body.error.code).toBe('RESOURCE_NOT_AVAILABLE');
  });

  it('refuses writes', async () => {
    const response = await call(`/${KEY}`, fakeBucket({ [KEY]: BYTES }), {
      method: 'PUT',
    });
    expect(response.status).toBe(405);
  });

  it.each([
    ['media/descriptors/a/v1.json', null],
    ['media/drivers/a/b/v1/card.jpg', null],
    ['media/drivers/a/../b/v1/card.webp', null],
    ['media/drivers/A/b/v1/card.webp', null],
    ['media/teams/a/b/v1/card.webp', null],
    ['media/grand-prix/a/b/v12/hero.png', 'media/grand-prix/a/b/v12/hero.png'],
  ])('accepts only the variant layout: %s', (key, expected) => {
    expect(mediaKeyFor(`/${key}`)).toBe(expected);
  });
});
