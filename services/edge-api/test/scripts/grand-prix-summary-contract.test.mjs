import { expect, it } from 'vitest';
import {
  buildOpenApiAjv,
  compileSchema,
  loadOpenApi,
} from '../../scripts/lib/openapi-ajv.mjs';

const { ajv, ref } = buildOpenApiAjv(loadOpenApi());
const validate = compileSchema(ajv, ref, 'GrandPrixSummary');

const summary = {
  id: '2026-bahrain-grand-prix',
  season: 2026,
  round: 16,
  eventSlug: 'bahrain-grand-prix',
  name: 'Bahrain Grand Prix',
  circuitId: 'sepang',
  status: 'unknown',
  format: 'standard',
  hasResults: false,
};

it('allows old summaries, explicit null, and UTC race starts', () => {
  expect(validate(summary)).toBe(true);
  expect(validate({ ...summary, raceStartTime: null })).toBe(true);
  expect(validate({ ...summary, raceStartTime: '2026-10-04T07:00:00Z' })).toBe(
    true,
  );
});

it('refuses date-only, offset and invalid race starts', () => {
  for (const value of [
    '2026-10-04',
    '2026-10-04T15:00:00+08:00',
    '2026-02-31T07:00:00Z',
    42,
  ]) {
    expect(validate({ ...summary, raceStartTime: value })).toBe(false);
  }
});
