/**
 * The Jolpica results port answering the sprint classification of one round
 * (`GET /ergast/f1/{season}/{round}/sprint/`).
 *
 * Every fixture is synthetic (`results-support.ts`): the sprint rows have the
 * race rows' shape under `SprintResults`, which is what the endpoint answers.
 * No captured response and no captured row is committed.
 */

import { describe, expect, it } from 'vitest';

import { validateRaceResult } from '../../../src/contract/normalized';
import type { RaceResult } from '../../../src/contract/types';
import {
  isWellFormedOutcome,
  payloadMatchesResource,
  validateCoordinatedPayload,
  type CoordinatedResource,
  type ProviderResourceOutcome,
} from '../../../src/providers/coordination';
import {
  ROUND,
  baseRows,
  emptyResultsEnvelope,
  resultRow,
  resultsEnvelope,
  resultsHarness,
  sprintResultsUrl,
} from './results-support';
import { SEASON } from './support';

const SPRINT: CoordinatedResource = {
  kind: 'session-classification',
  season: SEASON,
  round: ROUND,
  sessionType: 'sprint',
};

async function fetchSprint(body: unknown) {
  const harness = resultsHarness({ steps: [{ kind: 'json', body }] });
  const outcome = await harness.port.fetchResource({
    source: 'jolpica',
    resource: SPRINT,
  });
  return { ...harness, outcome };
}

function resultOf(outcome: ProviderResourceOutcome): RaceResult {
  if (outcome.outcome !== 'candidate') {
    throw new Error(`expected a candidate, got ${outcome.outcome}`);
  }
  if (outcome.payload.kind !== 'session-classification') {
    throw new Error('expected a classification payload');
  }
  return outcome.payload.result;
}

const sprintEnvelope = (rows: unknown = baseRows()) =>
  resultsEnvelope(rows, { collection: 'SprintResults' });

describe('a sprint classification', () => {
  it('makes exactly one request, to the sprint URL, with limit=100', async () => {
    const { calls, reservations, outcome } =
      await fetchSprint(sprintEnvelope());

    expect(calls.map((call) => call.url)).toEqual([sprintResultsUrl()]);
    expect(sprintResultsUrl()).toBe(
      'https://api.jolpi.ca/ergast/f1/2026/1/sprint/?limit=100',
    );
    expect(reservations).toEqual(['jolpica']);
    expect(isWellFormedOutcome(outcome)).toBe(true);
  });

  it('is a final sprint document under the canonical sprint identity', async () => {
    const { outcome } = await fetchSprint(sprintEnvelope());
    const result = resultOf(outcome);
    expect(result.sessionType).toBe('sprint');
    expect(result.status).toBe('final');
    expect(result.round).toBe(ROUND);
    expect(result.id).toBe(`${result.grandPrixId}-sprint-results`);
    expect(result.grandPrixId.startsWith(`${SEASON}-`)).toBe(true);
    expect(result.entries).toHaveLength(8);
    if (outcome.outcome !== 'candidate') throw new Error('no candidate');
    expect(payloadMatchesResource(SPRINT, outcome.payload)).toBe(true);
    expect(validateCoordinatedPayload(outcome.payload)).toEqual([]);
    expect(validateRaceResult(result, 'result')).toEqual([]);
  });

  it('carries every value from the provider rows, as the race port does', async () => {
    const sprint = resultOf((await fetchSprint(sprintEnvelope())).outcome);
    const raceHarness = resultsHarness({
      steps: [{ kind: 'json', body: resultsEnvelope(baseRows()) }],
    });
    const race = resultOf(
      await raceHarness.port.fetchResource({
        source: 'jolpica',
        resource: { ...SPRINT, sessionType: 'race' } as CoordinatedResource,
      }),
    );
    expect(race.id).toBe(`${race.grandPrixId}-race-results`);
    expect(sprint.grandPrixId).toBe(race.grandPrixId);
    expect(sprint.entries).toEqual(race.entries);
    expect(sprint.fastestLap).toEqual(race.fastestLap);
  });

  it('refuses rows carried under the race member', async () => {
    const { outcome } = await fetchSprint(resultsEnvelope(baseRows()));

    expect(outcome.outcome).toBe('failed');
    expect(outcome.outcome === 'failed' && outcome.reason).toBe(
      'invalid-payload',
    );
  });

  it('keeps a disqualified row unclassified, as dsq, with its laps and grid', async () => {
    const rows = baseRows();
    const last = rows[7] as Record<string, unknown>;
    rows[7] = resultRow({
      driverId: (last.Driver as Record<string, string>).driverId!,
      constructorId: (last.Constructor as Record<string, string>)
        .constructorId!,
      position: '8',
      positionText: 'D',
      status: 'Disqualified',
      points: '0',
      grid: '4',
      laps: '50',
    });
    const result = resultOf((await fetchSprint(sprintEnvelope(rows))).outcome);
    const dsq = result.entries[7]!;

    expect(dsq).toMatchObject({
      status: 'dsq',
      position: null,
      gridPosition: 4,
      laps: 50,
      points: 0,
      elapsedTimeMillis: null,
    });
  });

  it('answers a round with no sprint rows as unavailable, never an empty classification', async () => {
    const { outcome, calls } = await fetchSprint(emptyResultsEnvelope());
    const result = resultOf(outcome);

    expect(calls).toHaveLength(1);
    expect(result).toMatchObject({
      sessionType: 'sprint',
      status: 'unavailable',
      entries: [],
      fastestLap: null,
      round: ROUND,
    });
    expect(result.id).toBe(`${result.grandPrixId}-sprint-results`);
    expect(validateRaceResult(result, 'result')).toEqual([]);
  });

  it('is a mapping failure for an empty answer on a round no curated event names', async () => {
    const harness = resultsHarness({
      steps: [
        {
          kind: 'json',
          body: resultsEnvelope([], {
            races: [],
            total: '0',
            round: '99',
          }),
        },
      ],
    });
    const outcome = await harness.port.fetchResource({
      source: 'jolpica',
      resource: { ...SPRINT, round: 99 } as CoordinatedResource,
    });

    expect(outcome.outcome).toBe('mapping-failure');
  });
});
