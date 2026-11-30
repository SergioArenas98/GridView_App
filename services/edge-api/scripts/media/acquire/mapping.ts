import { MEDIA_ASSET_ID_MAX_LENGTH } from '../object-keys.ts';
import type { MediaOwnerType, MediaRightsCategory } from '../rights.ts';
import type { Candidate, CandidateKind } from './formula1.ts';

// Mapping candidates to existing GridView identities and season context
// (ADR 0032 D10 stage 3). Pure and deterministic: the identity snapshot comes
// from GridView's own read API (or files), never from the source's naming.
//
// A proposal is only a proposal. Identity is confirmed by the operator, who
// sets `decision` to `accept` or `reject` (or edits the proposal) in the
// mapping file. Re-running the mapper keeps every decided entry as it is.
//
// Asset ids name one visual subject (D2): a season-specific image is its own
// subject, so the season is part of the id. A correction of the same image is a
// new version of the same id; a different image is a new id.

export interface IdentitySnapshot {
  readonly season: number;
  readonly drivers: readonly {
    driverId: string;
    fullName: string;
    constructorId: string;
  }[];
  readonly constructors: readonly {
    constructorId: string;
    name: string;
    shortName?: string | null;
  }[];
  readonly calendar: readonly {
    round: number;
    name: string;
    circuitId: string;
    eventSlug?: string;
  }[];
}

export interface Proposal {
  readonly assetId: string;
  readonly entityType: MediaOwnerType;
  readonly entityId: string;
  readonly category: MediaRightsCategory;
  readonly version: string;
  readonly season: number;
  readonly constructorId?: string;
  readonly round?: number;
  readonly circuitId?: string;
}

export type Decision = 'pending' | 'accept' | 'reject';

export interface MappingEntry {
  readonly sourceKey: string;
  readonly kind: CandidateKind;
  readonly status: 'mapped' | 'unresolved';
  readonly reason: string | null;
  readonly proposal: Proposal | null;
  readonly decision: Decision;
}

/// Lower-case ASCII letters and digits only (diacritics folded).
export function normalize(value: string): string {
  return value
    .normalize('NFD')
    .replace(/[̀-ͯ]/g, '')
    .toLowerCase()
    .replace(/[^a-z0-9]/g, '');
}

/// The source's six-letter driver code for a full name: the first three
/// letters of the first and of the last name ("Lando Norris" -> "lannor").
export function driverCode(fullName: string): string {
  const words = fullName.split(/\s+/).map(normalize).filter(Boolean);
  if (words.length < 2) return '';
  return `${words[0]!.slice(0, 3)}${words.at(-1)!.slice(0, 3)}`;
}

/// The GridView constructor for a source team slug: an exact normalized match
/// on id, name or short name, else a unique prefix match ("haasf1team" ->
/// "haas"), else `null`.
export function matchConstructor(
  team: string,
  identity: IdentitySnapshot,
): string | null {
  const names = identity.constructors.map((c) => ({
    id: c.constructorId,
    keys: [c.constructorId, c.name, c.shortName ?? '']
      .map(normalize)
      .filter(Boolean),
  }));
  const exact = names.filter((c) => c.keys.includes(team));
  if (exact.length === 1) return exact[0]!.id;
  if (exact.length > 1) return null;
  const prefix = names.filter((c) =>
    c.keys.some((k) => team.startsWith(k) || k.startsWith(team)),
  );
  return prefix.length === 1 ? prefix[0]!.id : null;
}

function unresolved(candidate: Candidate, reason: string): MappingEntry {
  return {
    sourceKey: candidate.sourceKey,
    kind: candidate.kind,
    status: 'unresolved',
    reason,
    proposal: null,
    decision: 'pending',
  };
}

function mapped(candidate: Candidate, proposal: Proposal): MappingEntry {
  if (proposal.assetId.length > MEDIA_ASSET_ID_MAX_LENGTH) {
    return unresolved(
      candidate,
      `Proposed asset id "${proposal.assetId}" is too long.`,
    );
  }
  return {
    sourceKey: candidate.sourceKey,
    kind: candidate.kind,
    status: 'mapped',
    reason: null,
    proposal,
    decision: 'pending',
  };
}

export function mapCandidate(
  candidate: Candidate,
  identity: IdentitySnapshot,
): MappingEntry {
  const season = identity.season;
  if (candidate.season !== season) {
    return unresolved(
      candidate,
      `Candidate season ${candidate.season} is not the snapshot season ${season}.`,
    );
  }
  if (candidate.kind === 'circuit-layout')
    return mapLayout(candidate, identity);

  const team = candidate.hints.team ?? '';
  const constructorId = matchConstructor(team, identity);
  if (constructorId === null) {
    return unresolved(
      candidate,
      `Source team "${team}" matches no unique GridView constructor.`,
    );
  }
  if (
    candidate.kind === 'constructor-car' ||
    candidate.kind === 'constructor-logo'
  ) {
    const category = candidate.kind === 'constructor-car' ? 'car' : 'logo';
    return mapped(candidate, {
      assetId: `${constructorId}-${season}-${category}`,
      entityType: 'constructor',
      entityId: constructorId,
      category,
      version: 'v1',
      season,
      constructorId,
    });
  }

  const letters = (candidate.hints.driverCode ?? '').slice(0, 6);
  const seated = identity.drivers.filter(
    (d) =>
      d.constructorId === constructorId && driverCode(d.fullName) === letters,
  );
  const ids = [...new Set(seated.map((d) => d.driverId))];
  if (ids.length !== 1) {
    return unresolved(
      candidate,
      ids.length === 0
        ? `No ${season} ${constructorId} driver has the code "${letters}".`
        : `Several ${constructorId} drivers share the code "${letters}": ${ids.join(', ')}.`,
    );
  }
  const driverId = ids[0]!;
  return mapped(candidate, {
    assetId: `${driverId}-${constructorId}-${season}-portrait`,
    entityType: 'driver',
    entityId: driverId,
    category: 'portrait',
    version: 'v1',
    season,
    constructorId,
  });
}

type Round = IdentitySnapshot['calendar'][number];

/// Layout-to-round rules, tried in order; the first one that matches exactly
/// one round wins. Official event names are often local-language ("GRAN
/// PREMIO D'ITALIA"), so the later rules compare the source's track key and
/// race slug with the GridView circuit id and event slug.
const LAYOUT_RULES: readonly {
  readonly name: string;
  readonly matches: (
    round: Round,
    event: string,
    keys: readonly string[],
  ) => boolean;
}[] = [
  {
    name: 'event name',
    matches: (r, event) =>
      normalize(r.name) !== '' && event.includes(normalize(r.name)),
  },
  {
    name: 'event name without "Grand Prix"',
    matches: (r, event) => {
      const core = normalize(r.name.replace(/grand prix/i, ''));
      return core.length >= 4 && event.includes(core);
    },
  },
  {
    name: 'track key or race slug',
    matches: (r, _event, keys) => {
      const ids = [r.circuitId, r.eventSlug ?? '']
        .map(normalize)
        .filter((v) => v.length >= 4);
      return keys.some((k) =>
        ids.some((id) => id.includes(k) || k.includes(id)),
      );
    },
  },
];

function mapLayout(
  candidate: Candidate,
  identity: IdentitySnapshot,
): MappingEntry {
  const { eventName, ambiguousRaces, trackKey, raceSlug } = candidate.hints;
  if (ambiguousRaces) {
    return unresolved(
      candidate,
      `Layout "${trackKey}" appears on several race pages: ${ambiguousRaces.join(', ')}.`,
    );
  }
  if (!eventName && !raceSlug)
    return unresolved(candidate, 'No race page context to match.');
  const event = normalize(eventName ?? '');
  const keys = [trackKey ?? '', raceSlug ?? '']
    .map(normalize)
    .filter((k) => k.length >= 4);
  for (const rule of LAYOUT_RULES) {
    const rounds = identity.calendar.filter((r) =>
      rule.matches(r, event, keys),
    );
    if (rounds.length > 1) {
      return unresolved(
        candidate,
        `By ${rule.name}, "${eventName ?? raceSlug}" matches several rounds: ${rounds.map((r) => r.round).join(', ')}.`,
      );
    }
    if (rounds.length === 1) {
      const { round, circuitId } = rounds[0]!;
      return mapped(candidate, {
        assetId: `${circuitId}-${identity.season}-layout`,
        entityType: 'circuit',
        entityId: circuitId,
        category: 'circuit_layout',
        version: 'v1',
        season: identity.season,
        round,
        circuitId,
      });
    }
  }
  return unresolved(
    candidate,
    `Event "${eventName ?? raceSlug}" (track "${trackKey}") matches no ${identity.season} round.`,
  );
}

/// The association key a proposal would occupy in a season catalog.
function associationKey(p: Proposal): string {
  switch (p.category) {
    case 'portrait':
      return `portrait:${p.entityId}:${p.constructorId}`;
    case 'circuit_layout':
      return `layout:${p.round}`;
    default:
      return `${p.category}:${p.constructorId}`;
  }
}

/// Maps every candidate, keeps each decided entry from [previous] verbatim, and
/// marks proposals that would claim the same catalog key as unresolved.
export function mapCandidates(
  candidates: readonly Candidate[],
  identity: IdentitySnapshot,
  previous: readonly MappingEntry[] = [],
): MappingEntry[] {
  const decided = new Map(
    previous
      .filter((e) => e.decision !== 'pending')
      .map((e) => [e.sourceKey, e]),
  );
  const entries = candidates.map(
    (c) => decided.get(c.sourceKey) ?? mapCandidate(c, identity),
  );
  const claims = new Map<string, string[]>();
  for (const e of entries) {
    if (e.proposal === null || e.decision === 'reject') continue;
    const key = associationKey(e.proposal);
    claims.set(key, [...(claims.get(key) ?? []), e.sourceKey]);
  }
  return entries.map((e) => {
    if (e.proposal === null || e.decision !== 'pending') return e;
    const claimants = claims.get(associationKey(e.proposal))!;
    return claimants.length > 1
      ? {
          ...e,
          status: 'unresolved',
          reason: `Catalog key claimed by ${claimants.length} candidates: ${claimants.join(', ')}.`,
          proposal: e.proposal,
        }
      : e;
  });
}
