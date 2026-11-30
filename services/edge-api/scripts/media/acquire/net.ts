import { lookup as dnsLookup, type LookupAddress } from 'node:dns';
import { request as httpsRequest } from 'node:https';
import { BlockList, isIP } from 'node:net';

// The importer's only network path (ADR 0032 D10 network requirements).
//
// - an allowed-host list, HTTPS only, no credentials in URLs;
// - redirects followed manually, each hop re-validated, with a hop limit;
// - private, loopback, link-local and other non-public addresses refused at
//   connect time (the check runs inside the socket's DNS lookup, so a name that
//   re-resolves between check and connect cannot slip through);
// - connect and read timeouts and a streaming byte cap;
// - 403 and 429 stop the host for the rest of the run and honour Retry-After;
// - ETag / Last-Modified revalidation.
//
// It is not a proxy and never fetches a URL a user typed into an app.

export interface FetchPolicy {
  readonly allowedHosts: readonly string[];
  readonly maxBytes: number;
  readonly maxRedirects: number;
  readonly connectTimeoutMs: number;
  readonly readTimeoutMs: number;
  readonly userAgent: string;
}

export interface Validators {
  readonly etag?: string | null;
  readonly lastModified?: string | null;
}

export interface FetchResult {
  readonly status: number;
  /// The final URL after redirects.
  readonly url: string;
  readonly etag: string | null;
  readonly lastModified: string | null;
  readonly contentType: string | null;
  /// `null` for 304 and for any status other than 200.
  readonly body: Buffer | null;
}

/// One HTTP exchange with no redirect handling: what [safeGet] drives.
export interface Transport {
  (
    url: URL,
    headers: Readonly<Record<string, string>>,
    policy: FetchPolicy,
  ): Promise<{
    status: number;
    headers: Readonly<Record<string, string | undefined>>;
    body: Buffer | null;
  }>;
}

export class FetchRefusedError extends Error {
  override readonly name = 'FetchRefusedError';
}

export class HostStoppedError extends Error {
  override readonly name = 'HostStoppedError';
  readonly host: string;
  readonly status: number;
  readonly retryAfter: string | null;

  constructor(host: string, status: number, retryAfter: string | null) {
    super(
      `Host ${host} answered ${status}; it is stopped for this run${retryAfter ? ` (Retry-After: ${retryAfter})` : ''}.`,
    );
    this.host = host;
    this.status = status;
    this.retryAfter = retryAfter;
  }
}

/// Per-run memory of hosts that answered 403 or 429.
export class HostGate {
  readonly #stopped = new Map<string, HostStoppedError>();

  check(host: string): void {
    const stopped = this.#stopped.get(host);
    if (stopped) throw stopped;
  }

  stop(host: string, status: number, retryAfter: string | null): never {
    const error = new HostStoppedError(host, status, retryAfter);
    this.#stopped.set(host, error);
    throw error;
  }
}

const REDIRECTS = new Set([301, 302, 303, 307, 308]);

/// GET [url] under [policy]. A 200 returns the body; a 304 (when [validators]
/// were sent) returns no body; 404 and other statuses return no body. 403 and
/// 429 stop the host through [gate] and throw.
export async function safeGet(
  url: string,
  policy: FetchPolicy,
  options: {
    readonly validators?: Validators;
    readonly gate?: HostGate;
    readonly transport?: Transport;
  } = {},
): Promise<FetchResult> {
  const transport = options.transport ?? httpsTransport;
  const gate = options.gate ?? new HostGate();
  let current = checkUrl(url, policy);
  for (let hop = 0; ; hop++) {
    gate.check(current.host);
    const headers: Record<string, string> = {
      'user-agent': policy.userAgent,
      accept: '*/*',
    };
    if (options.validators?.etag) {
      headers['if-none-match'] = options.validators.etag;
    }
    if (options.validators?.lastModified) {
      headers['if-modified-since'] = options.validators.lastModified;
    }
    const response = await transport(current, headers, policy);
    if (REDIRECTS.has(response.status)) {
      if (hop >= policy.maxRedirects) {
        throw new FetchRefusedError(
          `Too many redirects (limit ${policy.maxRedirects}) from ${url}.`,
        );
      }
      const location = response.headers['location'];
      if (!location) {
        throw new FetchRefusedError(
          `Redirect without a Location from ${current}.`,
        );
      }
      current = checkUrl(new URL(location, current).toString(), policy);
      continue;
    }
    if (response.status === 403 || response.status === 429) {
      gate.stop(
        current.host,
        response.status,
        response.headers['retry-after'] ?? null,
      );
    }
    return {
      status: response.status,
      url: current.toString(),
      etag: response.headers['etag'] ?? null,
      lastModified: response.headers['last-modified'] ?? null,
      contentType: response.headers['content-type'] ?? null,
      body: response.status === 200 ? response.body : null,
    };
  }
}

/// Parses [value] and refuses anything that is not an HTTPS URL on an allowed
/// host with no credentials and no explicit non-default port.
export function checkUrl(value: string, policy: FetchPolicy): URL {
  let url: URL;
  try {
    url = new URL(value);
  } catch {
    throw new FetchRefusedError(`Not a URL: ${JSON.stringify(value)}.`);
  }
  if (url.protocol !== 'https:') {
    throw new FetchRefusedError(`Only HTTPS is allowed: ${url.origin}.`);
  }
  if (url.username || url.password) {
    throw new FetchRefusedError('URLs with credentials are refused.');
  }
  if (url.port !== '' && url.port !== '443') {
    throw new FetchRefusedError(`Non-default port refused: ${url.host}.`);
  }
  if (!policy.allowedHosts.includes(url.hostname)) {
    throw new FetchRefusedError(
      `Host ${url.hostname} is not on the allowed list.`,
    );
  }
  return url;
}

const blocked = new BlockList();
for (const [network, prefix] of [
  ['0.0.0.0', 8],
  ['10.0.0.0', 8],
  ['100.64.0.0', 10],
  ['127.0.0.0', 8],
  ['169.254.0.0', 16],
  ['172.16.0.0', 12],
  ['192.0.0.0', 24],
  ['192.0.2.0', 24],
  ['192.168.0.0', 16],
  ['198.18.0.0', 15],
  ['198.51.100.0', 24],
  ['203.0.113.0', 24],
  ['224.0.0.0', 3],
] as const) {
  blocked.addSubnet(network, prefix, 'ipv4');
}
for (const [network, prefix] of [
  ['::', 128],
  ['::1', 128],
  ['64:ff9b::', 96],
  ['100::', 64],
  ['2001:db8::', 32],
  ['fc00::', 7],
  ['fe80::', 10],
  ['ff00::', 8],
] as const) {
  blocked.addSubnet(network, prefix, 'ipv6');
}

/// Whether [address] is not a public unicast address.
export function isNonPublicAddress(address: string): boolean {
  const family = isIP(address);
  if (family === 0) return true;
  if (family === 6) {
    const mapped = /^::ffff:(\d+\.\d+\.\d+\.\d+)$/i.exec(address);
    if (mapped) return blocked.check(mapped[1]!, 'ipv4');
    return blocked.check(address, 'ipv6');
  }
  return blocked.check(address, 'ipv4');
}

type LookupCallback = (
  error: NodeJS.ErrnoException | null,
  address: string | LookupAddress[],
  family?: number,
) => void;

/// A `dns.lookup` replacement that refuses a name when **any** of its
/// addresses is non-public.
export function guardedLookup(
  hostname: string,
  options: { all?: boolean; family?: number } | number,
  callback: LookupCallback,
): void {
  const opts = typeof options === 'number' ? { family: options } : options;
  dnsLookup(
    hostname,
    { family: opts.family ?? 0, all: true },
    (error, addresses) => {
      if (error) return callback(error, []);
      const list = addresses as LookupAddress[];
      const bad = list.find((a) => isNonPublicAddress(a.address));
      if (bad || list.length === 0) {
        const refused = Object.assign(
          new Error(`${hostname} resolves to a non-public address; refused.`),
          { code: 'EREFUSEDADDRESS' },
        );
        return callback(refused, []);
      }
      if (opts.all) return callback(null, list);
      return callback(null, list[0]!.address, list[0]!.family);
    },
  );
}

/// The real transport: one HTTPS GET with the guarded lookup, timeouts and a
/// streaming byte cap.
export const httpsTransport: Transport = (url, headers, policy) =>
  new Promise((resolve, reject) => {
    const req = httpsRequest(
      url.toString(),
      {
        method: 'GET',
        headers,
        lookup: guardedLookup as never,
        timeout: policy.readTimeoutMs,
      },
      (res) => {
        clearTimeout(connectTimer);
        const status = res.statusCode ?? 0;
        const responseHeaders: Record<string, string | undefined> = {};
        for (const [name, value] of Object.entries(res.headers)) {
          responseHeaders[name] = Array.isArray(value)
            ? value.join(', ')
            : value;
        }
        if (status !== 200) {
          res.resume();
          resolve({ status, headers: responseHeaders, body: null });
          return;
        }
        const declared = Number(res.headers['content-length'] ?? 'NaN');
        if (declared > policy.maxBytes) {
          req.destroy();
          reject(
            new FetchRefusedError(
              `Response of ${declared} bytes exceeds the ${policy.maxBytes}-byte cap.`,
            ),
          );
          return;
        }
        const chunks: Buffer[] = [];
        let total = 0;
        res.on('data', (chunk: Buffer) => {
          total += chunk.length;
          if (total > policy.maxBytes) {
            req.destroy();
            reject(
              new FetchRefusedError(
                `Response exceeded the ${policy.maxBytes}-byte cap.`,
              ),
            );
            return;
          }
          chunks.push(chunk);
        });
        res.on('end', () =>
          resolve({
            status,
            headers: responseHeaders,
            body: Buffer.concat(chunks),
          }),
        );
        res.on('error', reject);
      },
    );
    const connectTimer = setTimeout(() => {
      req.destroy(
        new FetchRefusedError(
          `Connect timeout after ${policy.connectTimeoutMs} ms: ${url.host}.`,
        ),
      );
    }, policy.connectTimeoutMs);
    req.on('timeout', () => {
      req.destroy(
        new FetchRefusedError(
          `Read timeout after ${policy.readTimeoutMs} ms: ${url.host}.`,
        ),
      );
    });
    req.on('error', (error) => {
      clearTimeout(connectTimer);
      reject(error);
    });
    req.end();
  });

/// Runs [task] over [items] with at most [limit] in flight, preserving order.
export async function mapBounded<T, R>(
  items: readonly T[],
  limit: number,
  task: (item: T, index: number) => Promise<R>,
): Promise<R[]> {
  const results = new Array<R>(items.length);
  let next = 0;
  const workers = Array.from(
    { length: Math.max(1, Math.min(limit, items.length)) },
    async () => {
      while (next < items.length) {
        const index = next++;
        results[index] = await task(items[index]!, index);
      }
    },
  );
  await Promise.all(workers);
  return results;
}
