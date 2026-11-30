import { createHash, createHmac } from 'node:crypto';

import type { MediaObjectStore } from './publish.ts';

// Cloudflare R2 object store for media publication (ADR 0032 D9, M9).
//
// Talks to R2's S3-compatible endpoint with AWS Signature V4, using only
// `node:crypto` and `fetch`, so the tooling gains no dependency. It is the one
// real implementation of `MediaObjectStore`; `publishMedia` keeps every
// safeguard (rights, immutability, subject identity, dry-run by default).
//
// - `put` sends `x-amz-content-sha256` with the real payload hash, which R2
//   checks against the body, and records the same hash as `x-amz-meta-sha256`.
// - `head` returns that recorded hash. An object without it reports a hash no
//   upload can produce, so it is never treated as identical content.
// - Every object is served with a year-long immutable `Cache-Control`.
//
// Credentials come from the caller (the CLI reads environment variables) and
// never appear in an error message or a log line.

export const IMMUTABLE_CACHE_CONTROL = 'public, max-age=31536000, immutable';

/// The most a `get` reads. Only descriptors are read back, and they are small.
const MAX_GET_BYTES = 1024 * 1024;

export interface R2Credentials {
  readonly accountId: string;
  readonly accessKeyId: string;
  readonly secretAccessKey: string;
}

export interface R2StoreOptions extends R2Credentials {
  readonly bucket: string;
  /// Override for tests; defaults to `https://<accountId>.r2.cloudflarestorage.com`.
  readonly endpoint?: string;
  readonly fetch?: typeof fetch;
  readonly now?: () => Date;
}

export class R2ObjectStore implements MediaObjectStore {
  readonly #options: R2StoreOptions;
  readonly #endpoint: string;
  readonly #fetch: typeof fetch;
  readonly #now: () => Date;

  constructor(options: R2StoreOptions) {
    if (!/^[0-9a-f]{32}$/.test(options.accountId)) {
      throw new Error('The R2 account id must be 32 lower-case hex digits.');
    }
    if (!/^[a-z0-9][a-z0-9-]{1,61}[a-z0-9]$/.test(options.bucket)) {
      throw new Error(`Invalid R2 bucket name "${options.bucket}".`);
    }
    if (!options.accessKeyId || !options.secretAccessKey) {
      throw new Error('R2 access key id and secret access key are required.');
    }
    this.#options = options;
    this.#endpoint =
      options.endpoint ??
      `https://${options.accountId}.r2.cloudflarestorage.com`;
    this.#fetch = options.fetch ?? fetch;
    this.#now = options.now ?? (() => new Date());
  }

  async head(objectKey: string): Promise<{ contentHash: string } | null> {
    const response = await this.#send('HEAD', objectKey);
    if (response.status === 404) return null;
    await this.#ensureOk(response, 'HEAD', objectKey);
    const hash = response.headers.get('x-amz-meta-sha256');
    return {
      contentHash:
        hash !== null && /^[0-9a-f]{64}$/.test(hash)
          ? hash
          : `unverified:${response.headers.get('etag') ?? 'no-etag'}`,
    };
  }

  async get(objectKey: string): Promise<Buffer | null> {
    const response = await this.#send('GET', objectKey);
    if (response.status === 404) return null;
    await this.#ensureOk(response, 'GET', objectKey);
    const bytes = Buffer.from(await response.arrayBuffer());
    if (bytes.length > MAX_GET_BYTES) {
      throw new Error(
        `R2 object "${objectKey}" is ${bytes.length} bytes, over the ${MAX_GET_BYTES}-byte read limit.`,
      );
    }
    return bytes;
  }

  /// Creates [objectKey] only if it does not exist (`If-None-Match: *`), so two
  /// concurrent publishers cannot overwrite each other. A lost race (412) is
  /// not an error here: the caller's post-put HEAD compares the stored hash
  /// and refuses different content.
  async put(
    objectKey: string,
    bytes: Buffer,
    contentType: string,
  ): Promise<void> {
    const hash = sha256Hex(bytes);
    const response = await this.#send('PUT', objectKey, bytes, {
      'cache-control': IMMUTABLE_CACHE_CONTROL,
      'content-type': contentType,
      'if-none-match': '*',
      'x-amz-meta-sha256': hash,
    });
    if (response.status === 412) return;
    await this.#ensureOk(response, 'PUT', objectKey);
  }

  async list(prefix: string): Promise<string[]> {
    const keys: string[] = [];
    let token: string | null = null;
    for (let page = 0; page < 100; page++) {
      const query = new URLSearchParams({ 'list-type': '2', prefix });
      if (token !== null) query.set('continuation-token', token);
      const response = await this.#request(
        'GET',
        `${this.#bucketUrl()}?${query}`,
      );
      await this.#ensureOk(response, 'LIST', prefix);
      const xml = await response.text();
      for (const match of xml.matchAll(/<Key>([^<]*)<\/Key>/g)) {
        keys.push(unescapeXml(match[1]!));
      }
      const next =
        /<NextContinuationToken>([^<]*)<\/NextContinuationToken>/.exec(xml);
      if (!/<IsTruncated>true<\/IsTruncated>/.test(xml) || !next) return keys;
      token = unescapeXml(next[1]!);
    }
    throw new Error(`R2 listing of "${prefix}" exceeded 100 pages.`);
  }

  async #send(
    method: 'HEAD' | 'GET' | 'PUT',
    objectKey: string,
    body?: Buffer,
    extraHeaders: Record<string, string> = {},
  ): Promise<Response> {
    return this.#request(
      method,
      `${this.#bucketUrl()}/${encodeKey(objectKey)}`,
      body,
      extraHeaders,
    );
  }

  #bucketUrl(): string {
    return `${this.#endpoint}/${this.#options.bucket}`;
  }

  async #request(
    method: 'HEAD' | 'GET' | 'PUT',
    target: string,
    body?: Buffer,
    extraHeaders: Record<string, string> = {},
  ): Promise<Response> {
    const url = new URL(target);
    const payloadHash = sha256Hex(body ?? Buffer.alloc(0));
    const headers = signRequest({
      method,
      url,
      headers: extraHeaders,
      payloadHash,
      accessKeyId: this.#options.accessKeyId,
      secretAccessKey: this.#options.secretAccessKey,
      region: 'auto',
      service: 's3',
      now: this.#now(),
    });
    return this.#fetch(url, {
      method,
      headers,
      body: body === undefined ? undefined : new Uint8Array(body),
      redirect: 'error',
    });
  }

  async #ensureOk(
    response: Response,
    method: string,
    objectKey: string,
  ): Promise<void> {
    if (response.ok) return;
    const text = method === 'HEAD' ? '' : await safeText(response);
    const code = /<Code>([^<]{1,64})<\/Code>/.exec(text)?.[1];
    throw new Error(
      `R2 ${method} "${objectKey}" failed with HTTP ${response.status}${code ? ` (${code})` : ''}.`,
    );
  }
}

/// The R2 credentials from the environment, or a list of what is missing.
export function r2CredentialsFromEnv(
  env: Readonly<Record<string, string | undefined>>,
): R2Credentials | { readonly missing: readonly string[] } {
  const names = [
    'R2_ACCOUNT_ID',
    'R2_ACCESS_KEY_ID',
    'R2_SECRET_ACCESS_KEY',
  ] as const;
  const missing = names.filter((name) => !env[name]);
  if (missing.length > 0) return { missing };
  return {
    accountId: env.R2_ACCOUNT_ID!,
    accessKeyId: env.R2_ACCESS_KEY_ID!,
    secretAccessKey: env.R2_SECRET_ACCESS_KEY!,
  };
}

export interface SignInput {
  readonly method: string;
  readonly url: URL;
  readonly headers: Readonly<Record<string, string>>;
  readonly payloadHash: string;
  readonly accessKeyId: string;
  readonly secretAccessKey: string;
  readonly region: string;
  readonly service: string;
  readonly now: Date;
}

/// AWS Signature Version 4 (header form). Returns every header to send,
/// including `authorization`, `x-amz-date` and `x-amz-content-sha256`. `host`
/// is signed but left for `fetch` to set.
export function signRequest(input: SignInput): Record<string, string> {
  const amzDate = input.now
    .toISOString()
    .replace(/[-:]/g, '')
    .replace(/\.\d{3}/, '');
  const day = amzDate.slice(0, 8);
  const signed: Record<string, string> = {
    host: input.url.host,
    'x-amz-content-sha256': input.payloadHash,
    'x-amz-date': amzDate,
  };
  for (const [name, value] of Object.entries(input.headers)) {
    signed[name.toLowerCase()] = value.trim().replace(/\s+/g, ' ');
  }
  const names = Object.keys(signed).sort();
  const canonicalRequest = [
    input.method,
    input.url.pathname,
    canonicalQuery(input.url.searchParams),
    names.map((name) => `${name}:${signed[name]}\n`).join(''),
    names.join(';'),
    input.payloadHash,
  ].join('\n');
  const scope = `${day}/${input.region}/${input.service}/aws4_request`;
  const stringToSign = [
    'AWS4-HMAC-SHA256',
    amzDate,
    scope,
    sha256Hex(Buffer.from(canonicalRequest, 'utf8')),
  ].join('\n');
  let key: Buffer = hmac(`AWS4${input.secretAccessKey}`, day);
  for (const part of [input.region, input.service, 'aws4_request']) {
    key = hmac(key, part);
  }
  const signature = hmac(key, stringToSign).toString('hex');
  const headers = Object.fromEntries(
    Object.entries(signed).filter(([name]) => name !== 'host'),
  );
  return {
    ...headers,
    authorization: `AWS4-HMAC-SHA256 Credential=${input.accessKeyId}/${scope}, SignedHeaders=${names.join(';')}, Signature=${signature}`,
  };
}

/// S3 URI encoding of an object key: every byte except unreserved characters
/// and `/` is percent-encoded.
export function encodeKey(objectKey: string): string {
  return objectKey
    .split('/')
    .map((segment) =>
      encodeURIComponent(segment).replace(
        /[!'()*]/g,
        (c) => `%${c.charCodeAt(0).toString(16).toUpperCase()}`,
      ),
    )
    .join('/');
}

function unescapeXml(value: string): string {
  return value
    .replace(/&lt;/g, '<')
    .replace(/&gt;/g, '>')
    .replace(/&quot;/g, '"')
    .replace(/&apos;/g, "'")
    .replace(/&amp;/g, '&');
}

/// The SigV4 canonical query string: every name and value fully
/// percent-encoded (including `/`), sorted by name.
export function canonicalQuery(params: URLSearchParams): string {
  const encode = (value: string) =>
    encodeURIComponent(value).replace(
      /[!'()*]/g,
      (c) => `%${c.charCodeAt(0).toString(16).toUpperCase()}`,
    );
  return [...params]
    .map(([k, v]) => [encode(k), encode(v)] as const)
    .sort(([a, x], [b, y]) =>
      a < b ? -1 : a > b ? 1 : x < y ? -1 : x > y ? 1 : 0,
    )
    .map(([k, v]) => `${k}=${v}`)
    .join('&');
}

function hmac(key: string | Buffer, data: string): Buffer {
  return createHmac('sha256', key).update(data, 'utf8').digest();
}

function sha256Hex(bytes: Buffer): string {
  return createHash('sha256').update(bytes).digest('hex');
}

async function safeText(response: Response): Promise<string> {
  try {
    return (await response.text()).slice(0, 2048);
  } catch {
    return '';
  }
}
