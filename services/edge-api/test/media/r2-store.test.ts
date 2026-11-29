import { createHash } from 'node:crypto';

import { describe, expect, it } from 'vitest';

import { publishMedia } from '../../scripts/media/publish.ts';
import {
  IMMUTABLE_CACHE_CONTROL,
  R2ObjectStore,
  canonicalQuery,
  encodeKey,
  r2CredentialsFromEnv,
  signRequest,
} from '../../scripts/media/r2-store.ts';
import {
  presentMaster,
  register,
  rightsRecord,
  syntheticMaster,
  testUse,
} from './support.ts';

const ACCOUNT = '0123456789abcdef0123456789abcdef';
const SECRET = 'test-secret-never-printed';

/// An in-memory S3 endpoint: enough of HEAD/GET/PUT to exercise the adapter,
/// including R2's check of `x-amz-content-sha256` against the body.
function fakeR2() {
  const objects = new Map<string, { body: Buffer; headers: Headers }>();
  const requests: { method: string; url: string; headers: Headers }[] = [];
  const handler = async (
    input: string | URL | Request,
    init?: RequestInit,
  ): Promise<Response> => {
    const url = new URL(String(input));
    const headers = new Headers(init?.headers);
    const method = init?.method ?? 'GET';
    requests.push({ method, url: url.toString(), headers });
    if (!headers.get('authorization')?.startsWith('AWS4-HMAC-SHA256 ')) {
      return new Response('<Code>AccessDenied</Code>', { status: 403 });
    }
    const key = decodeURIComponent(url.pathname);
    if (url.searchParams.get('list-type') === '2') {
      const prefix = `${url.pathname}/${url.searchParams.get('prefix')}`;
      const keys = [...objects.keys()]
        .filter((k) => k.startsWith(prefix))
        .map(
          (k) =>
            `<Contents><Key>${k.slice(url.pathname.length + 1)}</Key></Contents>`,
        );
      return new Response(
        `<ListBucketResult><IsTruncated>false</IsTruncated>${keys.join('')}</ListBucketResult>`,
      );
    }
    if (method === 'PUT') {
      if (headers.get('if-none-match') === '*' && objects.has(key)) {
        return new Response('<Code>PreconditionFailed</Code>', { status: 412 });
      }
      const body = Buffer.from(init!.body as Uint8Array);
      const hash = createHash('sha256').update(body).digest('hex');
      if (hash !== headers.get('x-amz-content-sha256')) {
        return new Response('<Code>XAmzContentSHA256Mismatch</Code>', {
          status: 400,
        });
      }
      objects.set(key, { body, headers });
      return new Response(null, { status: 200 });
    }
    const object = objects.get(key);
    if (!object) return new Response(null, { status: 404 });
    const out = new Headers({ etag: '"etag"' });
    const meta = object.headers.get('x-amz-meta-sha256');
    if (meta) out.set('x-amz-meta-sha256', meta);
    return new Response(method === 'HEAD' ? null : object.body, {
      status: 200,
      headers: out,
    });
  };
  return { objects, requests, fetch: handler as typeof fetch };
}

function store(r2: ReturnType<typeof fakeR2>) {
  return new R2ObjectStore({
    accountId: ACCOUNT,
    accessKeyId: 'AKIDTEST',
    secretAccessKey: SECRET,
    bucket: 'gridview-media-staging',
    fetch: r2.fetch,
    now: () => new Date('2026-11-29T12:00:00Z'),
  });
}

describe('AWS Signature V4', () => {
  it('matches the published AWS S3 GET Object example', () => {
    const headers = signRequest({
      method: 'GET',
      url: new URL('https://examplebucket.s3.amazonaws.com/test.txt'),
      headers: { range: 'bytes=0-9' },
      payloadHash:
        'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
      accessKeyId: 'AKIAIOSFODNN7EXAMPLE',
      secretAccessKey: 'wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY',
      region: 'us-east-1',
      service: 's3',
      now: new Date('2013-05-24T00:00:00Z'),
    });
    expect(headers.authorization).toBe(
      'AWS4-HMAC-SHA256 Credential=AKIAIOSFODNN7EXAMPLE/20130524/us-east-1/s3/aws4_request, SignedHeaders=host;range;x-amz-content-sha256;x-amz-date, Signature=f0e8bdb87c964420e857bd35b5d6ed310bd44f0170aba48dd91039c6036bdb41',
    );
  });

  it('percent-encodes key segments but keeps slashes', () => {
    expect(encodeKey('media/a b/(x)!.webp')).toBe(
      'media/a%20b/%28x%29%21.webp',
    );
  });
});

describe('R2 object store', () => {
  it('puts with an immutable cache policy and reads the hash back', async () => {
    const r2 = fakeR2();
    const s = store(r2);
    const bytes = Buffer.from('hello');
    expect(await s.head('media/x.webp')).toBeNull();
    await s.put('media/x.webp', bytes, 'image/webp');
    const put = r2.requests.find((r) => r.method === 'PUT')!;
    expect(put.url).toBe(
      `https://${ACCOUNT}.r2.cloudflarestorage.com/gridview-media-staging/media/x.webp`,
    );
    expect(put.headers.get('cache-control')).toBe(IMMUTABLE_CACHE_CONTROL);
    expect(put.headers.get('content-type')).toBe('image/webp');
    const hash = createHash('sha256').update(bytes).digest('hex');
    expect(await s.head('media/x.webp')).toEqual({ contentHash: hash });
    expect(await s.get('media/x.webp')).toEqual(bytes);
    expect(await s.get('media/missing.json')).toBeNull();
  });

  it('creates objects conditionally and lists by prefix', async () => {
    const r2 = fakeR2();
    const s = store(r2);
    await s.put(
      'media/descriptors/a-car/v1.json',
      Buffer.from('one'),
      'application/json',
    );
    // A concurrent writer got there first: the conditional put does not
    // overwrite, and the stored hash shows the other content.
    await s.put(
      'media/descriptors/a-car/v1.json',
      Buffer.from('two'),
      'application/json',
    );
    const put = r2.requests.filter((r) => r.method === 'PUT');
    expect(put.every((r) => r.headers.get('if-none-match') === '*')).toBe(true);
    expect((await s.get('media/descriptors/a-car/v1.json'))!.toString()).toBe(
      'one',
    );
    await s.put(
      'media/descriptors/a-car-2/v1.json',
      Buffer.from('x'),
      'application/json',
    );
    expect(await s.list('media/descriptors/a-car/')).toEqual([
      'media/descriptors/a-car/v1.json',
    ]);
  });

  it('encodes slashes in the canonical query string', () => {
    expect(
      canonicalQuery(
        new URLSearchParams({ prefix: 'media/a b', 'list-type': '2' }),
      ),
    ).toBe('list-type=2&prefix=media%2Fa%20b');
  });

  it('never treats an object without a recorded hash as identical', async () => {
    const r2 = fakeR2();
    r2.objects.set('/gridview-media-staging/media/x.webp', {
      body: Buffer.from('x'),
      headers: new Headers(),
    });
    expect((await store(r2).head('media/x.webp'))!.contentHash).toMatch(
      /^unverified:/,
    );
  });

  it('reports failures without the secret', async () => {
    const s = new R2ObjectStore({
      accountId: ACCOUNT,
      accessKeyId: 'AKIDTEST',
      secretAccessKey: SECRET,
      bucket: 'gridview-media-staging',
      fetch: (async () =>
        new Response('<Error><Code>AccessDenied</Code></Error>', {
          status: 403,
        })) as typeof fetch,
    });
    const error = await s.get('media/x.json').catch((e: Error) => e);
    expect(String(error)).toContain('HTTP 403 (AccessDenied)');
    expect(String(error)).not.toContain(SECRET);
  });

  it('validates its configuration', () => {
    const base = {
      accountId: ACCOUNT,
      accessKeyId: 'a',
      secretAccessKey: 'b',
      bucket: 'gridview-media-staging',
    };
    expect(() => new R2ObjectStore({ ...base, accountId: 'nope' })).toThrow();
    expect(
      () => new R2ObjectStore({ ...base, bucket: 'Bad_Bucket' }),
    ).toThrow();
    expect(() => new R2ObjectStore({ ...base, secretAccessKey: '' })).toThrow();
  });

  it('reads credentials from the environment and lists what is missing', () => {
    expect(r2CredentialsFromEnv({ R2_ACCOUNT_ID: ACCOUNT })).toEqual({
      missing: ['R2_ACCESS_KEY_ID', 'R2_SECRET_ACCESS_KEY'],
    });
  });

  it('carries a full publication: upload, verify, then an idempotent re-run', async () => {
    const r2 = fakeR2();
    const master = await syntheticMaster(1600, 900);
    const run = () =>
      publishMedia({
        register: register(rightsRecord()),
        use: testUse,
        target: 'staging',
        publicBaseUrl: 'https://media.gridview.invalid',
        readMaster: async () => master,
        probeMaster: presentMaster,
        upload: true,
        store: store(r2),
      });
    const first = await run();
    expect(first.outcome).toBe('uploaded');
    expect(r2.objects.size).toBe(first.objects.length + 1);
    const puts = r2.requests.filter((r) => r.method === 'PUT').length;
    const second = await run();
    expect(second.outcome).toBe('uploaded');
    expect(r2.requests.filter((r) => r.method === 'PUT').length).toBe(puts);
  });
});
