import { mkdtemp, readFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';

import { afterEach, beforeEach, describe, expect, it } from 'vitest';

import {
  downloadAll,
  masterPath,
  type DownloadJob,
} from '../../scripts/media/acquire/download.ts';
import {
  FORMULA1_POLICY,
  candidatesFromPage,
  classify,
  discoverFormula1,
  eventName,
  fallbackIds,
  raceSlugs,
} from '../../scripts/media/acquire/formula1.ts';
import {
  driverCode,
  mapCandidates,
  matchConstructor,
  type IdentitySnapshot,
} from '../../scripts/media/acquire/mapping.ts';
import {
  FetchRefusedError,
  HostStoppedError,
  checkUrl,
  guardedLookup,
  isNonPublicAddress,
  mapBounded,
  safeGet,
  type Transport,
} from '../../scripts/media/acquire/net.ts';
import { reviewOne } from '../../scripts/media/acquire/review.ts';
import { Workspace } from '../../scripts/media/acquire/workspace.ts';
import { SVG_MASTER, syntheticMaster } from './support.ts';

// All page HTML below is synthetic: it reproduces only the URL shapes the
// importer recognises. No source content and no image is copied.

const S = 2026;
const CDN = 'https://media.formula1.com/image/upload';
const portrait = `common/f1/${S}/teamred/alpbet01/${S}teamredalpbet01right`;
const car = `common/f1/${S}/teamred/${S}teamredcarright`;
const logo = `common/f1/${S}/teamred/${S}teamredlogowhite`;
const track = `common/f1/${S}/track/${S}tracknorthparkdetailed`;
const fallback = `d_common:f1:${S}:fallback:driver:${S}fallbackdriverright.webp`;

const LISTING = `
  <img src="${CDN}/c_lfill,w_64/q_auto/${fallback}/v1740000001/${portrait}.webp">
  <img src="${CDN}/c_fit,w_876/q_auto/v1740000001/common/f1/${S}/teamred/alpbet01/${S}teamredalpbet01numberwhitefrless.webp">
  <img src="${CDN}/c_lfill,h_224/q_auto/v1740000001/${car}.webp">
  <img src="${CDN}/c_lfill,h_224/q_auto/v1740000001/${logo}.webp">
  <img src="${CDN}/v1740000001/common/f1/2025/teamred/2025teamredlogowhite.webp">
  <a href="/en/racing/${S}/north"></a><a href="/en/racing/${S}/pre-season-testing-1"></a>`;
const RACE = `
  <script>{"@type":"SportsEvent","@id":"https://www.formula1.com/en/racing/${S}/north","name":"FORMULA 1 NORTH GRAND PRIX ${S}"}</script>
  <img src="${CDN}/c_fit,h_704/q_auto/v1740000001/${track}.webp">`;

const identity: IdentitySnapshot = {
  season: S,
  drivers: [
    {
      driverId: 'alpha-beta',
      fullName: 'Alpha Beta',
      constructorId: 'team-red',
    },
    {
      driverId: 'gamma-delta',
      fullName: 'Gamma Delta',
      constructorId: 'team-blue',
    },
  ],
  constructors: [
    { constructorId: 'team-red', name: 'Team Red', shortName: null },
    { constructorId: 'team-blue', name: 'Team Blue', shortName: 'Blue' },
  ],
  calendar: [
    { round: 1, name: 'North Grand Prix', circuitId: 'north-park' },
    { round: 2, name: 'South Grand Prix', circuitId: 'south-ring' },
  ],
};

function response(
  status: number,
  body?: string | Buffer,
  headers: Record<string, string> = {},
) {
  return {
    status,
    headers,
    body: body === undefined ? null : Buffer.from(body),
  };
}

describe('network policy', () => {
  it('accepts only HTTPS URLs on allowed hosts with no credentials or odd ports', () => {
    expect(
      checkUrl('https://media.formula1.com/a.png', FORMULA1_POLICY).host,
    ).toBe('media.formula1.com');
    for (const bad of [
      'http://media.formula1.com/a.png',
      'https://evil.example/a.png',
      'https://user:pw@media.formula1.com/a.png',
      'https://media.formula1.com:8443/a.png',
      'not a url',
    ]) {
      expect(() => checkUrl(bad, FORMULA1_POLICY)).toThrow(FetchRefusedError);
    }
  });

  it.each([
    ['127.0.0.1', true],
    ['10.1.2.3', true],
    ['172.20.0.1', true],
    ['192.168.1.1', true],
    ['169.254.169.254', true],
    ['100.64.0.1', true],
    ['0.0.0.0', true],
    ['::1', true],
    ['fe80::1', true],
    ['fd00::1', true],
    ['::ffff:127.0.0.1', true],
    ['nonsense', true],
    ['104.16.0.1', false],
    ['2606:4700::1', false],
  ])('classifies %s as non-public: %s', (address, expected) => {
    expect(isNonPublicAddress(address)).toBe(expected);
  });

  it('refuses a name that resolves to loopback at connect time', async () => {
    const error = await new Promise<NodeJS.ErrnoException | null>((done) =>
      guardedLookup('localhost', {}, (e) => done(e)),
    );
    expect(error?.code).toBe('EREFUSEDADDRESS');
  });

  it('follows a redirect only to an allowed host, within the hop limit', async () => {
    const hops: string[] = [];
    const redirectTo =
      (target: string): Transport =>
      async (url) => {
        hops.push(url.toString());
        return hops.length === 1
          ? response(302, '', { location: target })
          : response(200, 'ok');
      };
    const ok = await safeGet('https://www.formula1.com/a', FORMULA1_POLICY, {
      transport: redirectTo('https://media.formula1.com/b'),
    });
    expect(ok.url).toBe('https://media.formula1.com/b');
    hops.length = 0;
    await expect(
      safeGet('https://www.formula1.com/a', FORMULA1_POLICY, {
        transport: redirectTo('https://evil.example/'),
      }),
    ).rejects.toThrow(/not on the allowed list/);
    const loop: Transport = async () =>
      response(301, '', { location: 'https://www.formula1.com/a' });
    await expect(
      safeGet('https://www.formula1.com/a', FORMULA1_POLICY, {
        transport: loop,
      }),
    ).rejects.toThrow(/Too many redirects/);
  });

  it('stops a host on 429 and honours Retry-After for the rest of the run', async () => {
    let calls = 0;
    const limited: Transport = async () => {
      calls++;
      return response(429, '', { 'retry-after': '120' });
    };
    const { HostGate } = await import('../../scripts/media/acquire/net.ts');
    const gate = new HostGate();
    const first = await safeGet(
      'https://media.formula1.com/a',
      FORMULA1_POLICY,
      { gate, transport: limited },
    ).catch((e) => e);
    expect(first).toBeInstanceOf(HostStoppedError);
    expect(first.retryAfter).toBe('120');
    await expect(
      safeGet('https://media.formula1.com/b', FORMULA1_POLICY, {
        gate,
        transport: limited,
      }),
    ).rejects.toThrow(HostStoppedError);
    expect(calls).toBe(1);
  });

  it('sends validators and returns no body for 304', async () => {
    let seen: Record<string, string> = {};
    const transport: Transport = async (_url, headers) => {
      seen = { ...headers };
      return response(304);
    };
    const result = await safeGet(
      'https://media.formula1.com/a',
      FORMULA1_POLICY,
      {
        transport,
        validators: {
          etag: '"e1"',
          lastModified: 'Mon, 02 Mar 2026 10:59:49 GMT',
        },
      },
    );
    expect(seen['if-none-match']).toBe('"e1"');
    expect(seen['if-modified-since']).toBe('Mon, 02 Mar 2026 10:59:49 GMT');
    expect(result.body).toBeNull();
  });

  it('bounds concurrency and keeps order', async () => {
    let active = 0;
    let peak = 0;
    const out = await mapBounded([1, 2, 3, 4, 5], 2, async (n) => {
      peak = Math.max(peak, ++active);
      await new Promise((r) => setTimeout(r, 5));
      active--;
      return n * 2;
    });
    expect(out).toEqual([2, 4, 6, 8, 10]);
    expect(peak).toBe(2);
  });
});

describe('Formula 1 discovery', () => {
  it('classifies only the four kinds of the season', () => {
    expect(classify(portrait, S)).toEqual({
      kind: 'driver-portrait',
      hints: { team: 'teamred', driverCode: 'alpbet01' },
    });
    expect(classify(car, S)?.kind).toBe('constructor-car');
    expect(classify(logo, S)?.kind).toBe('constructor-logo');
    expect(classify(track, S)).toEqual({
      kind: 'circuit-layout',
      hints: { trackKey: 'northpark' },
    });
    expect(
      classify(`common/f1/2025/teamred/2025teamredlogowhite`, S),
    ).toBeNull();
    expect(
      classify(
        `common/f1/${S}/teamred/alpbet01/${S}teamredalpbet01numberwhitefrless`,
        S,
      ),
    ).toBeNull();
    expect(
      classify(`common/f1/${S}/fallback/driver/${S}fallbackdriverright`, S),
    ).toBeNull();
  });

  it('extracts candidates, fallbacks, race slugs and the event name', () => {
    const found = candidatesFromPage(
      LISTING,
      S,
      'https://www.formula1.com/en/drivers',
    );
    expect(found.map((c) => c.kind).sort()).toEqual([
      'constructor-car',
      'constructor-logo',
      'driver-portrait',
    ]);
    expect(found.find((c) => c.kind === 'driver-portrait')!.originalUrl).toBe(
      `${CDN}/${portrait}.png`,
    );
    expect(fallbackIds(LISTING, S)).toEqual([
      {
        kind: 'driver',
        sourceKey: `common/f1/${S}/fallback/driver/${S}fallbackdriverright`,
      },
    ]);
    expect(raceSlugs(LISTING, S)).toEqual(['north']);
    expect(eventName(RACE, S, 'north')).toBe(`FORMULA 1 NORTH GRAND PRIX ${S}`);
  });

  it('crawls only the fixed pages and race pages it constructs', async () => {
    const fetched: string[] = [];
    const pages: Record<string, string> = {
      '/en/drivers': LISTING,
      '/en/teams': LISTING,
      [`/en/racing/${S}`]: LISTING + `<img src="${CDN}/v1/${track}.webp">`,
      [`/en/racing/${S}/north`]: RACE,
    };
    const transport: Transport = async (url) => {
      fetched.push(url.pathname);
      return pages[url.pathname]
        ? response(200, pages[url.pathname])
        : response(404);
    };
    const discovery = await discoverFormula1(S, { transport, spacingMs: 0 });
    expect(fetched).toEqual([
      '/en/drivers',
      '/en/teams',
      `/en/racing/${S}`,
      `/en/racing/${S}/north`,
    ]);
    const layout = discovery.candidates.find(
      (c) => c.kind === 'circuit-layout',
    )!;
    expect(layout.hints).toEqual({
      trackKey: 'northpark',
      raceSlug: 'north',
      eventName: `FORMULA 1 NORTH GRAND PRIX ${S}`,
    });
    expect(discovery.candidates).toHaveLength(4);
  });
});

describe('identity mapping', () => {
  const candidates = [
    ...candidatesFromPage(LISTING, S, 'p'),
    ...candidatesFromPage(RACE, S, 'r', {
      raceSlug: 'north',
      eventName: `FORMULA 1 NORTH GRAND PRIX ${S}`,
    }),
  ];

  it('derives driver codes and matches constructors', () => {
    expect(driverCode('Lando Norris')).toBe('lannor');
    expect(driverCode('Andrea Kimi Antonelli')).toBe('andant');
    expect(driverCode('Nico Hülkenberg')).toBe('nichul');
    expect(matchConstructor('teamred', identity)).toBe('team-red');
    expect(matchConstructor('teamblueracing', identity)).toBe('team-blue');
    expect(matchConstructor('nobody', identity)).toBeNull();
  });

  it('proposes season-scoped asset ids for every kind', () => {
    const entries = mapCandidates(candidates, identity);
    const ids = Object.fromEntries(
      entries.map((e) => [e.kind, e.proposal?.assetId]),
    );
    expect(ids).toEqual({
      'driver-portrait': 'alpha-beta-team-red-2026-portrait',
      'constructor-car': 'team-red-2026-car',
      'constructor-logo': 'team-red-2026-logo',
      'circuit-layout': 'north-park-2026-layout',
    });
    const layout = entries.find((e) => e.kind === 'circuit-layout')!.proposal!;
    expect(layout).toMatchObject({
      entityType: 'circuit',
      category: 'circuit_layout',
      round: 1,
      circuitId: 'north-park',
    });
    expect(
      entries.every((e) => e.decision === 'pending' && e.status === 'mapped'),
    ).toBe(true);
  });

  it('leaves unknown drivers and unmatched events unresolved', () => {
    const odd = [
      ...candidatesFromPage(
        `${CDN}/v1/common/f1/${S}/teamred/zzzzzz01/${S}teamredzzzzzz01right.png`,
        S,
        'p',
      ),
      ...candidatesFromPage(
        `${CDN}/v1/common/f1/${S}/track/${S}trackwestbaydetailed.png`,
        S,
        'r',
        {
          eventName: 'SOMEWHERE ELSE 2026',
        },
      ),
    ];
    const entries = mapCandidates(odd, identity);
    expect(entries.map((e) => e.status)).toEqual(['unresolved', 'unresolved']);
    expect(entries[0]!.reason).toContain('zzzzzz');
  });

  it('matches local-language event names by core name or by track key', () => {
    const local = [
      ...candidatesFromPage(
        `${CDN}/v1/common/f1/${S}/track/${S}tracksouthringdetailed.png`,
        S,
        'r',
        {
          eventName: 'FORMULA 1 GRAN PREMIO DEL SUR 2026',
          raceSlug: 'south',
        },
      ),
      ...candidatesFromPage(RACE, S, 'r', {
        eventName: 'FORMULA 1 GRANDE PREMIO NORTH 2026',
      }),
    ];
    const entries = mapCandidates(local, identity);
    expect(
      entries.map((e) => [e.proposal?.round, e.proposal?.circuitId]),
    ).toEqual([
      [2, 'south-ring'],
      [1, 'north-park'],
    ]);
  });

  it('keeps operator decisions and refuses two candidates for one catalog key', () => {
    const first = mapCandidates(candidates, identity);
    const decided = first.map((e) =>
      e.kind === 'constructor-car' ? { ...e, decision: 'reject' as const } : e,
    );
    const again = mapCandidates(candidates, identity, decided);
    expect(again.find((e) => e.kind === 'constructor-car')!.decision).toBe(
      'reject',
    );
    const twoTracks = [
      ...candidates,
      ...candidatesFromPage(
        `${CDN}/v1/common/f1/${S}/track/${S}tracknorthparkaltdetailed.png`,
        S,
        'r',
        {
          eventName: `NORTH GRAND PRIX ${S}`,
        },
      ),
    ];
    const clash = mapCandidates(twoTracks, identity).filter(
      (e) => e.kind === 'circuit-layout',
    );
    expect(clash.map((e) => e.status)).toEqual(['unresolved', 'unresolved']);
  });
});

describe('download and review', () => {
  let root: string;
  beforeEach(async () => {
    root = await mkdtemp(join(tmpdir(), 'gridview-media-acquire-'));
  });
  afterEach(async () => {
    await rm(root, { recursive: true, force: true });
  });

  function job(name: string): DownloadJob {
    const file = `formula1/${S}/driver-portrait/${name}.png`;
    return {
      sourceKey: name,
      url: `${CDN}/${name}.png`,
      referencePage: 'p',
      path: masterPath(root, file),
      file,
    };
  }

  it('downloads incrementally with validators, records provenance and history', async () => {
    let bytes = await syntheticMaster(400, 600);
    let etag = '"v1"';
    const transport: Transport = async (_url, headers) =>
      headers['if-none-match'] === etag
        ? response(304)
        : response(200, bytes, { etag, 'content-type': 'image/png' });
    const now = () => new Date('2026-11-29T12:00:00Z');
    const first = await downloadAll([job('a')], {}, FORMULA1_POLICY, {
      transport,
      now,
    });
    expect(first.results[0]!.outcome).toBe('downloaded');
    const record = first.provenance['a']!;
    expect(record).toMatchObject({
      etag: '"v1"',
      lastStatus: 200,
      bytes: bytes.length,
      sourceUrl: `${CDN}/a.png`,
    });
    expect(await readFile(job('a').path)).toEqual(bytes);

    const second = await downloadAll(
      [job('a')],
      first.provenance,
      FORMULA1_POLICY,
      { transport, now },
    );
    expect(second.results[0]!.outcome).toBe('unchanged');

    bytes = await syntheticMaster(400, 601);
    etag = '"v2"';
    const third = await downloadAll(
      [job('a')],
      second.provenance,
      FORMULA1_POLICY,
      { transport, now },
    );
    expect(third.results[0]!.outcome).toBe('changed');
    expect(third.provenance['a']!.history).toHaveLength(2);
  });

  it('reports a missing original and stops the host on 403', async () => {
    const missing = await downloadAll([job('m')], {}, FORMULA1_POLICY, {
      transport: async () => response(404),
    });
    expect(missing.results[0]!.outcome).toBe('missing');
    expect(missing.provenance['m']!.lastStatus).toBe(404);
    let calls = 0;
    const forbidden = await downloadAll(
      [job('x'), job('y')],
      {},
      FORMULA1_POLICY,
      {
        concurrency: 1,
        transport: async () => {
          calls++;
          return response(403);
        },
      },
    );
    expect(forbidden.results.map((r) => r.outcome)).toEqual([
      'host-stopped',
      'host-stopped',
    ]);
    expect(calls).toBe(1);
  });

  it('flags fallbacks by hash and dimensions, invalid and too-small masters', async () => {
    const entry = mapCandidates(
      candidatesFromPage(LISTING, S, 'p'),
      identity,
    ).find((e) => e.kind === 'driver-portrait')!;
    const master = await syntheticMaster(400, 600);
    const provenance = (sha256: string) => ({
      [entry.sourceKey]: {
        sourceUrl: 'u',
        referencePage: 'p',
        file: 'formula1/x.png',
        firstObservedAt: 't',
        lastCheckedAt: 't',
        lastStatus: 200,
        etag: null,
        lastModified: null,
        contentType: null,
        sha256,
        bytes: 1,
        history: [],
      },
    });
    const { createHash } = await import('node:crypto');
    const sha = createHash('sha256').update(master).digest('hex');
    expect((await reviewOne(entry, provenance(sha), master, [])).status).toBe(
      'ready',
    );
    expect(
      (
        await reviewOne(entry, provenance(sha), master, [
          { sha256: sha, width: 1, height: 1 },
        ])
      ).status,
    ).toBe('fallback');
    expect(
      (
        await reviewOne(entry, provenance(sha), master, [
          { sha256: 'x', width: 400, height: 600 },
        ])
      ).status,
    ).toBe('suspect-fallback');
    expect(
      (await reviewOne(entry, provenance(sha), SVG_MASTER, [])).status,
    ).toBe('invalid');
    expect(
      (
        await reviewOne(
          entry,
          provenance(sha),
          await syntheticMaster(96, 96),
          [],
        )
      ).status,
    ).toBe('too-small');
    expect(
      (
        await reviewOne(
          { ...entry, decision: 'reject' },
          provenance(sha),
          master,
          [],
        )
      ).status,
    ).toBe('rejected');
  });

  it('refuses a workspace inside the repository', () => {
    const repo = resolve(root, 'repo');
    expect(() => new Workspace(join(repo, 'ws'), repo)).toThrow(
      /inside the repository/,
    );
    expect(new Workspace(join(root, 'ws'), repo).masters).toBe(
      join(root, 'ws', 'masters'),
    );
  });
});
