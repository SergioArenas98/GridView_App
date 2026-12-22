/**
 * The G5 event-aware due-work planner (decision pack §5.2, §6.3; runtime
 * activation decisions O-3, O-7 and O-8).
 *
 * `planRun` is deterministic and pure: the same instant and ledger snapshot
 * always give the same plan. It reads no clock, sends nothing and writes
 * nothing. A plan is one of:
 *
 * - **nothing due**: no provider request at all;
 * - **an observation run**: only the due season-level resources among the
 *   calendar and both standings. It never publishes; a changed revision makes
 *   a publication due at the next tick;
 * - **a publication run**: the five season-level resources (six requests) and
 *   one race classification per selected round.
 *
 * Rounds and anchors come from the ledger's **last observed** calendar, never
 * from a calendar read in the same run. With no observed calendar the only
 * possible plan is a bootstrap calendar observation.
 *
 * A round is never planned before `anchor` + 1 h 30 min, whatever the
 * trigger. The selected rounds are every round with a recorded (accepted)
 * classification, plus every round with a cadence check due now (O-3). A
 * round still waiting for a result takes every hourly slot of the initial
 * window; one whose accepted result has nothing pending takes only the
 * confirmation slots (ADR 0028 D5). Missed checks collapse into one current
 * check; there is no catch-up burst.
 *
 * A publication is also due when the authority serves a release other than
 * the one this runtime last published or confirmed (`releaseDrifted`).
 *
 * A manual run is a forced publication run over every eligible round (O-8). It
 * follows the same eligibility, cannot name a round, ignores the limiter's
 * deferral (the limiter itself still decides) and consumes no due slot.
 *
 * **A stopped season** - held by an operator, or durably blocked (PR-E1) - is
 * never planned a publication for publication's sake: neither a due
 * publication nor drift makes one, and a manual run sends nothing at all, not
 * even a calendar bootstrap. Cadence checks, the weekly refreshes and a
 * scheduled bootstrap still observe, so the ledger keeps following upstream,
 * and the publication half then refuses to publish.
 *
 * Planning target only (O-7): the eventual cron is hourly at minute 17. The
 * planner does not depend on the cron; the committed cron is unchanged.
 */

import type {
  CalendarAnchor,
  ClassificationRecord,
  LedgerSnapshot,
  RefreshResource,
  SeasonRecord,
} from '../ledger/model';
import {
  FINAL_CHECK_SLOT,
  INITIAL_WINDOW_CHECKS,
  checkTime,
  currentSlot,
  isEligible,
  slotSetFor,
} from './cadence';
import { rescheduledClassificationRecord } from './classification';

export type RunTrigger = 'scheduled' | 'manual';

type SeasonResourceKind =
  | 'season-calendar'
  | 'season-circuits'
  | 'season-participants'
  | 'driver-standings'
  | 'constructor-standings';

/**
 * One planned request, spelled in the coordinator's resource vocabulary so it
 * is structurally a `CoordinatedResource`. Declared here rather than imported,
 * so the policy depends on no provider module.
 */
export type PlannedResource =
  | { readonly kind: SeasonResourceKind; readonly season: number }
  | {
      readonly kind: 'session-classification';
      readonly season: number;
      readonly round: number;
      readonly sessionType: 'race' | 'sprint';
    };

export type PlannedCheck =
  | {
      readonly round: number;
      readonly anchor: CalendarAnchor;
      readonly check: 'cadence';
      readonly slot: number;
    }
  | {
      readonly round: number;
      readonly anchor: CalendarAnchor;
      readonly check: 'reread' | 'manual';
    };

/** Why nothing is due. `publication-stopped` answers only a manual run. */
export type NothingDueReason =
  'no-work' | 'limiter-deferred' | 'publication-stopped';

export type RunPlan =
  | {
      readonly kind: 'nothing-due';
      readonly season: number;
      readonly trigger: RunTrigger;
      readonly reason: NothingDueReason;
      readonly resources: readonly [];
      readonly providerRequests: 0;
    }
  | {
      readonly kind: 'observation';
      readonly season: number;
      readonly trigger: RunTrigger;
      readonly advancesSchedule: boolean;
      /** No calendar has been observed: this run observes only it. */
      readonly bootstrap: boolean;
      readonly refresh: readonly RefreshResource[];
      readonly resources: readonly PlannedResource[];
      readonly providerRequests: number;
    }
  | {
      readonly kind: 'publication';
      readonly season: number;
      readonly trigger: RunTrigger;
      readonly advancesSchedule: boolean;
      readonly refresh: readonly RefreshResource[];
      readonly checks: readonly PlannedCheck[];
      readonly resources: readonly PlannedResource[];
      readonly providerRequests: number;
    };

export interface PlanInput {
  readonly now: Date;
  readonly snapshot: LedgerSnapshot;
  readonly trigger: RunTrigger;
}

/** Every publication run observes all five, in this order. */
const publicationRefresh: readonly RefreshResource[] = [
  'calendar',
  'circuits',
  'participants',
  'driver-standings',
  'constructor-standings',
];

/** Observation runs carry only these, and only when due. */
const observationRefresh: readonly RefreshResource[] = [
  'calendar',
  'driver-standings',
  'constructor-standings',
];

/** Refresh resources whose due time makes a publication run (§6.1). */
const publicationTriggers: readonly RefreshResource[] = [
  'circuits',
  'participants',
];

/** Modelled requests per resource: participants is drivers + constructors. */
const requestsPer: Readonly<Record<RefreshResource, number>> = {
  calendar: 1,
  circuits: 1,
  participants: 2,
  'driver-standings': 1,
  'constructor-standings': 1,
};

const resourceKinds: Readonly<Record<RefreshResource, SeasonResourceKind>> = {
  calendar: 'season-calendar',
  circuits: 'season-circuits',
  participants: 'season-participants',
  'driver-standings': 'driver-standings',
  'constructor-standings': 'constructor-standings',
};

function seasonResources(
  season: number,
  refresh: readonly RefreshResource[],
): PlannedResource[] {
  return refresh.map((resource) => ({ kind: resourceKinds[resource], season }));
}

function modelledRequests(refresh: readonly RefreshResource[]): number {
  return refresh.reduce((total, resource) => total + requestsPer[resource], 0);
}

function isDue(dueAt: string | null, now: Date): boolean {
  return dueAt === null || Date.parse(dueAt) <= now.getTime();
}

/** The slot a scheduled run should serve now, or `null` if none is due. */
export function dueSlot(
  record: ClassificationRecord | null,
  anchor: CalendarAnchor,
  now: Date,
): number | null {
  if (record !== null && record.terminalReason !== null) return null;
  const slot = currentSlot(anchor.anchor, now, slotSetFor(record));
  return slot > (record?.checkIndex ?? 0) ? slot : null;
}

/** The latest limiter deferral any record carries. */
function deferredUntil(snapshot: LedgerSnapshot): number {
  return snapshot.classifications.reduce((latest, { record }) => {
    const until = record.limiterDeferralUntil;
    return until === null ? latest : Math.max(latest, Date.parse(until));
  }, Number.NEGATIVE_INFINITY);
}

/**
 * The anchor a round is scheduled from: its record's, else the calendar's.
 * `records` already carries a moved race's re-anchored record.
 */
function anchorsByRound(
  calendar: readonly CalendarAnchor[],
  records: ReadonlyMap<number, ClassificationRecord>,
): CalendarAnchor[] {
  const anchors = new Map(calendar.map((entry) => [entry.round, entry]));
  for (const [round, record] of records) {
    anchors.set(round, {
      round,
      anchor: record.anchor,
      anchorKind: record.anchorKind,
    });
  }
  return [...anchors.values()].sort((left, right) => left.round - right.round);
}

/**
 * A moved race's re-anchored record, only while its new ceiling is still
 * ahead. Past it the restarted cadence has no check left but its last, and a
 * calendar alternating between two old starts would revive an abandoned
 * round on every change; the record keeps its anchor instead. The ledger
 * write follows the planned anchor (`recordRunObservations`), so this is the
 * only place the instant decides.
 */
function followedMove(
  record: ClassificationRecord,
  moved: CalendarAnchor,
  now: Date,
): ClassificationRecord | null {
  if (checkTime(moved.anchor, FINAL_CHECK_SLOT).getTime() <= now.getTime()) {
    return null;
  }
  return rescheduledClassificationRecord(record, moved);
}

function selectChecks(
  input: PlanInput,
  calendar: readonly CalendarAnchor[],
): PlannedCheck[] {
  // A round with nothing observed follows a race the calendar has moved
  // (`rescheduledClassificationRecord`); any other keeps its record's anchor.
  const scheduled = new Map(calendar.map((entry) => [entry.round, entry]));
  const records = new Map(
    input.snapshot.classifications.map(({ record }) => {
      const moved = scheduled.get(record.round);
      const effective =
        moved === undefined
          ? record
          : (followedMove(record, moved, input.now) ?? record);
      return [record.round, effective];
    }),
  );
  const checks: PlannedCheck[] = [];
  for (const anchor of anchorsByRound(calendar, records)) {
    if (!isEligible(anchor.anchor, input.now)) continue;
    const round = anchor.round;
    if (input.trigger === 'manual') {
      checks.push({ round, anchor, check: 'manual' });
      continue;
    }
    const record = records.get(round) ?? null;
    const slot = dueSlot(record, anchor, input.now);
    if (slot !== null) {
      checks.push({ round, anchor, check: 'cadence', slot });
    } else if (record?.contentRevision != null) {
      checks.push({ round, anchor, check: 'reread' });
    }
  }
  return checks;
}

/**
 * The sprint rounds a publication run reads: every round whose calendar
 * carries a sprint start that is eligible, on the race checks' own offset.
 * Sprint classifications keep no ledger record: each publication run re-reads
 * them, exactly as it re-reads a race it has already classified.
 */
function sprintRounds(
  calendar: readonly CalendarAnchor[],
  now: Date,
): number[] {
  return calendar
    .filter(
      (entry) =>
        entry.sprintAnchor !== undefined && isEligible(entry.sprintAnchor, now),
    )
    .map((entry) => entry.round);
}

/**
 * Whether a sprint makes a publication run due on its own, so a Saturday
 * sprint is published before Sunday's race. It follows the race cadence's
 * initial window (`FIRST_CHECK_OFFSET_MS` after the sprint start, then
 * hourly, `INITIAL_WINDOW_CHECKS` checks): a slot is due when no publication
 * has been confirmed since that slot's check time. With no ledger record the
 * last confirmation stands in for the served slot; past the window, sprints
 * are only re-read by runs that are due for another reason.
 */
export function sprintPublicationDue(
  calendar: readonly CalendarAnchor[],
  confirmedAt: string | null,
  now: Date,
): boolean {
  const confirmed =
    confirmedAt === null ? Number.NEGATIVE_INFINITY : Date.parse(confirmedAt);
  return calendar.some((entry) => {
    if (entry.sprintAnchor === undefined) return false;
    const slot = currentSlot(entry.sprintAnchor, now);
    return (
      slot >= 1 &&
      slot <= INITIAL_WINDOW_CHECKS &&
      checkTime(entry.sprintAnchor, slot).getTime() > confirmed
    );
  });
}

/** What stops a season's publication until an operator acts. */
export type PublicationStop = 'operator-hold' | 'durable-block';

/**
 * The stop in force, or `null`. A hold wins over a durable block, because a
 * hold is the operator's own decision; either stops publication.
 */
export function publicationStop(
  record: SeasonRecord | null,
): PublicationStop | null {
  if (record === null) return null;
  if (record.operatorHold !== null) return 'operator-hold';
  if (record.durableBlock !== null) return 'durable-block';
  return null;
}

/**
 * Whether another writer replaced the release this runtime last published or
 * confirmed (runtime activation decision O-12): the reconciled authority
 * serves a version other than `lastPublication.activeVersion`.
 *
 * A rollback, an operator publication or a commit whose outcome was never
 * recorded all look the same here, and each makes a publication due, so a
 * version change that raced a no-change decision is found at the next tick
 * instead of waiting for the next cadence check. A season held `blocked` for
 * an operator is the exception: drift alone never retries it on a timer. A
 * stopped season is another: a rollback made under a hold is never undone by
 * drift (OD-3).
 */
export function releaseDrifted(snapshot: LedgerSnapshot): boolean {
  const record = snapshot.seasonRecord?.record ?? null;
  const last = record?.lastPublication ?? null;
  if (last === null || snapshot.published === null) return false;
  if (record!.publicationDisposition?.state === 'blocked') return false;
  if (publicationStop(record) !== null) return false;
  return snapshot.published.activeVersion !== last.activeVersion;
}

export function planRun(input: PlanInput): RunPlan {
  const { now, snapshot, trigger } = input;
  const season = snapshot.season;
  const advancesSchedule = trigger === 'scheduled';
  const seasonRecord = snapshot.seasonRecord?.record ?? null;
  const calendar = seasonRecord?.calendarAnchors ?? null;
  const stopped = publicationStop(seasonRecord) !== null;

  if (trigger === 'manual' && stopped) {
    // A forced publication run could only be refused: it sends nothing, not
    // even a calendar bootstrap for a season held before its first run.
    return nothingDue(season, trigger, 'publication-stopped');
  }
  if (calendar === null) {
    // A failed bootstrap still waits for its calendar cadence; only a manual
    // run may ask again before then.
    if (
      trigger === 'scheduled' &&
      !isDue(seasonRecord?.refresh.calendar.nextDueAt ?? null, now)
    ) {
      return nothingDue(season, trigger, 'no-work');
    }
    const refresh: RefreshResource[] = ['calendar'];
    return {
      kind: 'observation',
      season,
      trigger,
      advancesSchedule,
      bootstrap: true,
      refresh,
      resources: seasonResources(season, refresh),
      providerRequests: modelledRequests(refresh),
    };
  }

  if (trigger === 'scheduled' && deferredUntil(snapshot) > now.getTime()) {
    return nothingDue(season, trigger, 'limiter-deferred');
  }

  const checks = selectChecks(input, calendar);
  const refreshDue = (resource: RefreshResource): boolean =>
    isDue(seasonRecord!.refresh[resource].nextDueAt, now);
  const publication =
    trigger === 'manual' ||
    checks.some((check) => check.check === 'cadence') ||
    publicationTriggers.some(refreshDue) ||
    (!stopped &&
      seasonRecord!.publicationDueAt !== null &&
      isDue(seasonRecord!.publicationDueAt, now)) ||
    (!stopped &&
      sprintPublicationDue(
        calendar,
        seasonRecord!.lastPublication?.confirmedAt ?? null,
        now,
      )) ||
    releaseDrifted(snapshot);

  if (publication) {
    const sprints = sprintRounds(calendar, now);
    const resources = [
      ...seasonResources(season, publicationRefresh),
      ...checks.map((check): PlannedResource => ({
        kind: 'session-classification',
        season,
        round: check.round,
        sessionType: 'race',
      })),
      ...sprints.map((round): PlannedResource => ({
        kind: 'session-classification',
        season,
        round,
        sessionType: 'sprint',
      })),
    ];
    return {
      kind: 'publication',
      season,
      trigger,
      advancesSchedule,
      refresh: publicationRefresh,
      checks,
      resources,
      providerRequests:
        modelledRequests(publicationRefresh) + checks.length + sprints.length,
    };
  }

  const refresh = observationRefresh.filter(refreshDue);
  if (refresh.length === 0) return nothingDue(season, trigger, 'no-work');
  return {
    kind: 'observation',
    season,
    trigger,
    advancesSchedule,
    bootstrap: false,
    refresh,
    resources: seasonResources(season, refresh),
    providerRequests: modelledRequests(refresh),
  };
}

function nothingDue(
  season: number,
  trigger: RunTrigger,
  reason: NothingDueReason,
): RunPlan {
  return {
    kind: 'nothing-due',
    season,
    trigger,
    reason,
    resources: [],
    providerRequests: 0,
  };
}
