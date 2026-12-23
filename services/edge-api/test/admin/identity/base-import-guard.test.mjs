import { describe, expect, it } from 'vitest';
import {
  addedBindings,
  needsIdentityReview,
} from '../../../scripts/identity/base-import-guard.mjs';

/** The CLI's local stop before `import-base`, against a 2026 catalog. */
const driver = (driverId) => ({ anchor: { driverId } });
const binding = (season, providerValue, targetId, extra = {}) => ({
  key: {
    season,
    source: 'jolpica',
    entity: 'driver',
    providerField: 'driverId',
    providerValue,
    ...extra,
  },
  targetId,
});
const current = {
  drivers: [driver('lando-norris'), driver('alexander-albon')],
  bindings: [
    binding(2026, 'norris', 'lando-norris'),
    binding(2026, 'albon', 'alexander-albon'),
  ],
};
const withBindings = (...added) => ({
  ...current,
  bindings: [...current.bindings, ...added],
});

describe('the local base-import guard', () => {
  it('lets a returning driver continue into a new season', () => {
    const incoming = withBindings(binding(2027, 'norris', 'lando-norris'));
    expect(needsIdentityReview(current, incoming)).toBe(false);
    expect(addedBindings(current, incoming)).toHaveLength(1);
  });

  it('ignores key order and unchanged bindings', () => {
    const [first] = current.bindings;
    const reordered = {
      targetId: first.targetId,
      key: Object.fromEntries(Object.entries(first.key).reverse()),
    };
    const incoming = { ...current, bindings: [reordered] };
    expect(addedBindings(current, incoming)).toEqual([]);
    expect(needsIdentityReview(current, incoming)).toBe(false);
  });

  it.each([
    [
      'a driver ID no earlier season has',
      binding(2027, 'aron', 'lando-norris'),
    ],
    [
      'a returning ID given to someone else',
      binding(2027, 'norris', 'alexander-albon'),
    ],
    ['a link into an earlier season', binding(2025, 'norris', 'lando-norris')],
    [
      'another provider',
      binding(2027, 4, 'lando-norris', {
        source: 'openf1',
        providerField: 'driver_number',
      }),
    ],
  ])('stops on %s', (_, added) => {
    expect(needsIdentityReview(current, withBindings(added))).toBe(true);
  });

  it('stops on a new driver and on a retargeted binding', () => {
    expect(
      needsIdentityReview(current, {
        ...current,
        drivers: [...current.drivers, driver('paul-aron')],
      }),
    ).toBe(true);
    expect(
      needsIdentityReview(current, {
        ...current,
        bindings: [binding(2026, 'norris', 'alexander-albon')],
      }),
    ).toBe(true);
  });

  it('allows new team, circuit and event bindings', () => {
    const incoming = withBindings(
      binding(2027, 'portimao', 'portimao', {
        entity: 'circuit',
        providerField: 'circuitId',
      }),
    );
    expect(needsIdentityReview(current, incoming)).toBe(false);
  });
});
