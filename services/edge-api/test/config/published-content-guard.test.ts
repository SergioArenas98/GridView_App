/**
 * ADR 0033 D2, point 3: the runtime publication guard is present but off in
 * staging and production until each environment has activated its first
 * curated catalog revision. Their active revisions (staging R2, production
 * P0) are mock-sourced, so enforcing earlier would stop every scheduled run.
 *
 * These assertions pin that the guard is declared explicitly `off` in both
 * published environments, that no environment enforces it yet, and that the
 * configuration parser never reads an unknown value permissively.
 */
import { dirname, join } from 'node:path';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';
import { unstable_readConfig } from 'wrangler';
import { ConfigurationError } from '../../src/config/environment';
import { identityConfiguration } from '../../src/identity/catalog/run-context';

const configPath = join(
  dirname(fileURLToPath(import.meta.url)),
  '..',
  '..',
  'wrangler.toml',
);
const rawConfig = readFileSync(configPath, 'utf8').replace(/\r\n/g, '\n');

type Environment = '' | 'staging' | 'production' | 'e2e';
function vars(environment: Environment): Record<string, string> {
  const config = unstable_readConfig(
    { config: configPath, env: environment === '' ? undefined : environment },
    { hideWarnings: true },
  );
  return Object.fromEntries(
    Object.entries(config.vars).map(([k, v]) => [k, String(v)]),
  );
}
/** The resolved identity configuration, with a stand-in catalog binding. */
function guardOf(environment: Environment) {
  return identityConfiguration({
    ...vars(environment),
    IDENTITY_CATALOG: {
      idFromName: (name: string) => name,
      get: () => ({ fetch: () => Promise.reject(Error('no catalog')) }),
    } as never,
  }).publishedContentGuard;
}

describe('ADR 0033 D2 runtime publication guard configuration', () => {
  it('staging enforces the guard: its first curated revision is active (2026-12-20)', () => {
    expect(vars('staging').PUBLISHED_CONTENT_GUARD).toBe('enforce');
    expect(guardOf('staging')).toBe('enforce');
  });

  it('production declares the guard explicitly off until its first curated revision is active', () => {
    expect(vars('production').PUBLISHED_CONTENT_GUARD).toBe('off');
    expect(guardOf('production')).toBe('off');
  });

  it.each(['', 'e2e'] as const)(
    'environment "%s" does not declare the guard and resolves it off',
    (environment) => {
      expect(vars(environment).PUBLISHED_CONTENT_GUARD).toBeUndefined();
      expect(guardOf(environment)).toBe('off');
    },
  );

  it('only staging enforces the guard; production stays off', () => {
    expect(
      rawConfig.match(/^PUBLISHED_CONTENT_GUARD\s*=\s*"enforce"/gm),
    ).toHaveLength(1);
    expect(
      rawConfig.match(/^PUBLISHED_CONTENT_GUARD\s*=\s*"off"/gm),
    ).toHaveLength(1);
  });

  it('explains when to enforce next to each declaration', () => {
    for (const block of rawConfig
      .split(/^PUBLISHED_CONTENT_GUARD/m)
      .slice(0, -1))
      expect(block.split('\n').slice(-4).join('\n')).toMatch(
        /first curated catalog revision is active/,
      );
  });

  it('reads enforce and refuses every other value as a configuration error', () => {
    expect(
      identityConfiguration({ PUBLISHED_CONTENT_GUARD: 'enforce' })
        .publishedContentGuard,
    ).toBe('enforce');
    for (const value of ['', 'on', 'true', 'Enforce', 'OFF'])
      expect(() =>
        identityConfiguration({ PUBLISHED_CONTENT_GUARD: value }),
      ).toThrow(ConfigurationError);
  });
});
