/**
 * 2027 plan step 5: the ingest season and the cutover control each name a
 * list, so 2027 can be enabled while 2026 stays live, and a one-season value
 * resolves exactly as it always did.
 */
import { describe, expect, it } from 'vitest';

import { ConfigurationError } from '../../src/config/environment';
import { resolvePublicationCutoverControl } from '../../src/config/environment';
import { parseEnabledSeasons } from '../../src/ingest/service';
import {
  controlForSeason,
  controlledSeasons,
  parseCutoverControl,
  pausesSeason,
} from '../../src/publication/cutover/control';
import { cutoverGate } from '../../src/publication/cutover/gate';
import type { SeasonPublicationSequencerPort } from '../../src/publication/sequencer';
import { ingestContext, ingestFor } from '../ingest/support';

describe('SEASON_PUBLICATION_CUTOVER_CONTROL lists', () => {
  it('keeps one-season values exactly as they were', () => {
    expect(parseCutoverControl(undefined)).toEqual({ kind: 'disabled' });
    expect(parseCutoverControl('')).toEqual({ kind: 'disabled' });
    expect(parseCutoverControl('activate:2026')).toEqual({
      kind: 'activate',
      season: 2026,
    });
    expect(parseCutoverControl('genesis:2026')).toEqual({
      kind: 'genesis',
      season: 2026,
    });
  });

  it('gives each listed season its own phase', () => {
    const control = parseCutoverControl('activate:2026,genesis:2027')!;
    expect(control).toEqual({
      kind: 'multiple',
      controls: [
        { kind: 'activate', season: 2026 },
        { kind: 'genesis', season: 2027 },
      ],
    });
    expect(controlledSeasons(control)).toEqual([2026, 2027]);
    expect(controlForSeason(control, 2026).kind).toBe('activate');
    expect(controlForSeason(control, 2027).kind).toBe('genesis');
    expect(controlForSeason(control, 2028).kind).toBe('disabled');
    expect(pausesSeason(control, 2027)).toBe(true);
    expect(pausesSeason(control, 2028)).toBe(false);
  });

  it('fails closed on a malformed list', () => {
    for (const value of [
      'activate:2026,',
      ',genesis:2027',
      'activate:2026, genesis:2027',
      'activate:2026;genesis:2027',
      'seed:2026,activate:2026',
      'genesis:2027,genesis:2027',
      'activate:2026,genesis:20271',
    ]) {
      expect(parseCutoverControl(value), value).toBeNull();
      expect(() => resolvePublicationCutoverControl(value)).toThrow(
        ConfigurationError,
      );
    }
  });

  it('gates each season on its own phase', () => {
    const control = parseCutoverControl('genesis:2026,genesis:2027')!;
    const port = {} as SeasonPublicationSequencerPort;
    const authority = { mode: 'sequencer', port } as const;
    for (const season of [2026, 2027]) {
      expect(
        cutoverGate(control, 'production', authority, season, 'genesis').kind,
      ).toBe('ok');
      expect(
        cutoverGate(control, 'production', authority, season, 'seed'),
      ).toEqual({ kind: 'refused', refusal: 'phase-not-permitted' });
    }
    expect(
      cutoverGate(control, 'production', authority, 2028, 'genesis'),
    ).toEqual({ kind: 'refused', refusal: 'season-not-paused' });
    const mixed = parseCutoverControl('activate:2026,genesis:2027')!;
    expect(cutoverGate(mixed, 'staging', authority, 2026, 'genesis')).toEqual({
      kind: 'refused',
      refusal: 'phase-not-permitted',
    });
    expect(cutoverGate(mixed, 'staging', authority, 2027, 'genesis').kind).toBe(
      'ok',
    );
  });
});

describe('SEASON_BATCH_INGEST lists', () => {
  it('parses one season or distinct seasons, nothing else', () => {
    expect(parseEnabledSeasons('2026')).toEqual([2026]);
    expect(parseEnabledSeasons('2026,2027')).toEqual([2026, 2027]);
    for (const value of ['2026,', '2026, 2027', '2026,2026', '20261', 'x']) {
      expect(parseEnabledSeasons(value), value).toBeNull();
    }
  });

  it('admits 2026 alone exactly as before', async () => {
    const ctx = await ingestContext();
    const admitted = ingestFor(ctx, ctx.service, {
      enabledSeason: '2026',
    }).admit();
    if (typeof admitted === 'string') throw new Error(admitted);
    expect(admitted.seasons).toEqual([2026]);
  });

  it('refuses 2026,2027 while 2027 has no bundled season metadata', async () => {
    const ctx = await ingestContext();
    expect(
      ingestFor(ctx, ctx.service, { enabledSeason: '2026,2027' }).admit(),
    ).toBe('ingest-misconfigured');
  });

  it('admits 2026,2027 once both seasons have curated metadata', async () => {
    const ctx = await ingestContext();
    const record = (season: number) => ({
      kind: 'season-metadata',
      status: 'curated',
      season,
      datasetVersion: '2026.12.22.1',
      seasonLabel: `${season} label`,
    });
    const admitted = ingestFor(ctx, ctx.service, {
      enabledSeason: '2026,2027',
      seasonRecords: [record(2026), record(2027)],
    }).admit();
    if (typeof admitted === 'string') throw new Error(admitted);
    expect(admitted.seasons).toEqual([2026, 2027]);
  });

  it('requires a genesis control for every listed season in production', async () => {
    const ctx = await ingestContext();
    const record = (season: number) => ({
      kind: 'season-metadata',
      status: 'curated',
      season,
      datasetVersion: '2026.12.22.1',
      seasonLabel: null,
    });
    const admit = (control: string) =>
      ingestFor(ctx, ctx.service, {
        environment: 'production',
        enabledSeason: '2026,2027',
        seasonRecords: [record(2026), record(2027)],
        cutoverControl: parseCutoverControl(control)!,
      }).admit();
    expect(admit('genesis:2026')).toBe('genesis-control-required');
    expect(admit('genesis:2026,activate:2027')).toBe(
      'genesis-control-required',
    );
    expect(typeof admit('genesis:2026,genesis:2027')).not.toBe('string');
  });
});
