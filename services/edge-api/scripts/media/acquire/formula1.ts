import { HostGate, safeGet, type FetchPolicy, type Transport } from './net.ts';

// Source discovery for the official Formula 1 website (ADR 0032 D10 stage 1-2).
//
// Reads a fixed, small set of public pages and extracts references to the
// original media CDN. It follows no link it did not construct itself: the
// drivers, teams and season racing pages, then one page per race slug listed
// on the season page. A reference proves neither identity nor permission; it
// is only a candidate for mapping and review.
//
// Patterns observed on 2026-11-29 (Cloudinary on media.formula1.com):
//
//   portrait  common/f1/<season>/<team>/<code>/<season><team><code>right
//   car       common/f1/<season>/<team>/<season><team>carright
//   logo      common/f1/<season>/<team>/<season><team>logowhite
//   layout    common/f1/<season>/track/<season>track<key>detailed
//   fallback  d_common:f1:<season>:fallback:<kind>:<name>  (Cloudinary default)
//
// The original is requested with no transformation and no default image
// (`/image/upload/<public id>.png`), so a missing asset answers 404 instead of
// the silhouette fallback.

export const FORMULA1_SOURCE = 'formula1';
export const SITE = 'https://www.formula1.com';
export const CDN = 'https://media.formula1.com/image/upload';

export const FORMULA1_POLICY: FetchPolicy = {
  allowedHosts: ['www.formula1.com', 'media.formula1.com'],
  maxBytes: 20 * 1024 * 1024,
  maxRedirects: 3,
  connectTimeoutMs: 10_000,
  readTimeoutMs: 30_000,
  userAgent: 'GridView-media-importer/1.0 (operator-run)',
};

export type CandidateKind =
  'driver-portrait' | 'constructor-car' | 'constructor-logo' | 'circuit-layout';

export interface CandidateHints {
  readonly team?: string;
  readonly driverCode?: string;
  readonly raceSlug?: string;
  readonly eventName?: string;
  readonly trackKey?: string;
  /// Set when one layout is referenced from more than one race page; mapping
  /// then leaves it unresolved for the operator.
  readonly ambiguousRaces?: readonly string[];
}

export interface Candidate {
  readonly source: string;
  readonly season: number;
  readonly kind: CandidateKind;
  /// The CDN public id without extension: the stable source key.
  readonly sourceKey: string;
  readonly originalUrl: string;
  readonly referencePage: string;
  readonly hints: CandidateHints;
}

export interface Discovery {
  readonly source: string;
  readonly season: number;
  readonly discoveredAt: string;
  readonly pages: readonly { url: string; status: number }[];
  readonly candidates: readonly Candidate[];
  /// Public ids of the source's generic fallback images, for detection.
  readonly fallbacks: readonly {
    kind: string;
    sourceKey: string;
    originalUrl: string;
  }[];
}

export function originalUrl(sourceKey: string): string {
  return `${CDN}/${sourceKey}.png`;
}

/// Every `common/f1/<season>/...` public id referenced in [html], without
/// transformation segments or extension, deduplicated and sorted.
export function seasonPublicIds(html: string, season: number): string[] {
  const pattern = new RegExp(
    `common/f1/${season}/[a-z0-9]+(?:/[a-z0-9]+)*?(?=\\.(?:webp|png|jpg|jpeg|avif)\\b)`,
    'g',
  );
  return [...new Set(html.match(pattern) ?? [])].sort();
}

/// Classifies one public id, or `null` for anything outside the four kinds
/// (number artwork, other seasons, sponsors...).
export function classify(
  publicId: string,
  season: number,
): Pick<Candidate, 'kind' | 'hints'> | null {
  const s = String(season);
  const parts = publicId.split('/');
  if (
    parts.length < 4 ||
    parts[0] !== 'common' ||
    parts[1] !== 'f1' ||
    parts[2] !== s
  ) {
    return null;
  }
  const [, , , a, b, c] = parts;
  if (a === 'track' && parts.length === 5) {
    const match = new RegExp(`^${s}track([a-z0-9]+)detailed$`).exec(b!);
    return match
      ? { kind: 'circuit-layout', hints: { trackKey: match[1]! } }
      : null;
  }
  if (a === 'fallback') return null;
  if (parts.length === 5) {
    if (b === `${s}${a}carright`)
      return { kind: 'constructor-car', hints: { team: a! } };
    if (b === `${s}${a}logowhite`)
      return { kind: 'constructor-logo', hints: { team: a! } };
    return null;
  }
  if (
    parts.length === 6 &&
    /^[a-z]{6}[0-9]{2}$/.test(b!) &&
    c === `${s}${a}${b}right`
  ) {
    return { kind: 'driver-portrait', hints: { team: a!, driverCode: b! } };
  }
  return null;
}

/// The Cloudinary default-image (fallback) public ids referenced in [html].
export function fallbackIds(
  html: string,
  season: number,
): { kind: string; sourceKey: string }[] {
  const pattern = new RegExp(
    `d_common:f1:${season}:fallback:([a-z]+):([a-z0-9]+)\\.(?:webp|png)`,
    'g',
  );
  const found = new Map<string, string>();
  for (const match of html.matchAll(pattern)) {
    found.set(
      `common/f1/${season}/fallback/${match[1]}/${match[2]}`,
      match[1]!,
    );
  }
  return [...found]
    .sort(([a], [b]) => (a < b ? -1 : 1))
    .map(([sourceKey, kind]) => ({ kind, sourceKey }));
}

/// Race page slugs listed on the season racing page, excluding testing.
export function raceSlugs(html: string, season: number): string[] {
  const pattern = new RegExp(`/en/racing/${season}/([a-z0-9-]+)`, 'g');
  const slugs = new Set<string>();
  for (const match of html.matchAll(pattern)) {
    if (!match[1]!.startsWith('pre-season-testing')) slugs.add(match[1]!);
  }
  return [...slugs].sort();
}

/// The main event name from a race page's JSON-LD (`SportsEvent` whose `@id`
/// is the page itself), or `null`.
export function eventName(
  html: string,
  season: number,
  slug: string,
): string | null {
  const marker = `"@type":"SportsEvent","@id":"${SITE}/en/racing/${season}/${slug}","name":"`;
  const start = html.indexOf(marker);
  if (start < 0) return null;
  const from = start + marker.length;
  const end = html.indexOf('"', from);
  if (end < 0 || end - from < 1 || end - from > 200) return null;
  return html.slice(from, end);
}

/// Builds candidates from one page's HTML.
export function candidatesFromPage(
  html: string,
  season: number,
  referencePage: string,
  extraHints: CandidateHints = {},
): Candidate[] {
  return seasonPublicIds(html, season).flatMap((sourceKey) => {
    const found = classify(sourceKey, season);
    if (found === null) return [];
    const hints =
      found.kind === 'circuit-layout'
        ? { ...found.hints, ...extraHints }
        : found.hints;
    return [
      {
        source: FORMULA1_SOURCE,
        season,
        kind: found.kind,
        sourceKey,
        originalUrl: originalUrl(sourceKey),
        referencePage,
        hints,
      },
    ];
  });
}

/// Fetches the pages and returns every candidate, first reference wins.
/// Pages are fetched one at a time with [spacingMs] between them.
export async function discoverFormula1(
  season: number,
  options: {
    readonly transport?: Transport;
    readonly spacingMs?: number;
    readonly now?: () => Date;
  } = {},
): Promise<Discovery> {
  const gate = new HostGate();
  const pages: { url: string; status: number }[] = [];
  const spacing = options.spacingMs ?? 500;
  const fetchPage = async (url: string): Promise<string | null> => {
    if (pages.length > 0 && spacing > 0)
      await new Promise((r) => setTimeout(r, spacing));
    const result = await safeGet(url, FORMULA1_POLICY, {
      gate,
      transport: options.transport,
    });
    pages.push({ url, status: result.status });
    return result.body?.toString('utf8') ?? null;
  };

  const byKey = new Map<string, Candidate>();
  const fallbacks = new Map<string, string>();
  const add = (html: string, page: string, hints?: CandidateHints) => {
    for (const candidate of candidatesFromPage(html, season, page, hints)) {
      const seen = byKey.get(candidate.sourceKey);
      if (!seen) {
        byKey.set(candidate.sourceKey, candidate);
      } else if (
        candidate.kind === 'circuit-layout' &&
        seen.hints.raceSlug !== candidate.hints.raceSlug
      ) {
        const races = [
          ...(seen.hints.ambiguousRaces ?? [seen.hints.raceSlug ?? '']),
          candidate.hints.raceSlug ?? '',
        ];
        byKey.set(candidate.sourceKey, {
          ...seen,
          hints: { trackKey: seen.hints.trackKey, ambiguousRaces: races },
        });
      }
    }
    for (const fallback of fallbackIds(html, season))
      fallbacks.set(fallback.sourceKey, fallback.kind);
  };

  let racing: string | null = null;
  for (const path of ['/en/drivers', '/en/teams', `/en/racing/${season}`]) {
    const html = await fetchPage(`${SITE}${path}`);
    if (html === null) continue;
    if (path.startsWith('/en/racing/')) racing = html;
    // Season listings show layouts without race context; race pages add it.
    add(
      html.replace(new RegExp(`common/f1/${season}/track/`, 'g'), 'ignored/'),
      `${SITE}${path}`,
    );
  }
  for (const slug of racing === null ? [] : raceSlugs(racing, season)) {
    const page = `${SITE}/en/racing/${season}/${slug}`;
    const html = await fetchPage(page);
    if (html === null) continue;
    add(html, page, {
      raceSlug: slug,
      eventName: eventName(html, season, slug) ?? undefined,
    });
  }

  return {
    source: FORMULA1_SOURCE,
    season,
    discoveredAt: (options.now ?? (() => new Date()))().toISOString(),
    pages,
    candidates: [...byKey.values()].sort((a, b) =>
      a.sourceKey < b.sourceKey ? -1 : 1,
    ),
    fallbacks: [...fallbacks].map(([sourceKey, kind]) => ({
      kind,
      sourceKey,
      originalUrl: originalUrl(sourceKey),
    })),
  };
}
