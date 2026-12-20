/**
 * ADR 0033 D2, point 3: the runtime publication guard is enforced in staging
 * and production once each environment has activated its first curated
 * catalog revision (staging 165433c4 and production 8353d0ef, 2026-12-20).
 * Enforcing earlier, on a mock-sourced revision, would stop every scheduled run.
 *
 * These assertions pin that both published environments declare the guard
 * explicitly as `enforce`, that the others resolve it off, and that the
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

  it('production enforces the guard: its first curated revision is active (2026-12-20)', () => {
    expect(vars('production').PUBLISHED_CONTENT_GUARD).toBe('enforce');
    expect(guardOf('production')).toBe('enforce');
  });

  it.each(['', 'e2e'] as const)(
    'environment "%s" does not declare the guard and resolves it off',
    (environment) => {
      expect(vars(environment).PUBLISHED_CONTENT_GUARD).toBeUndefined();
      expect(guardOf(environment)).toBe('off');
    },
  );

  it('both published environments enforce the guard; none declares it off', () => {
    expect(
      rawConfig.match(/^PUBLISHED_CONTENT_GUARD\s*=\s*"enforce"/gm),
    ).toHaveLength(2);
    expect(rawConfig).not.toMatch(/^PUBLISHED_CONTENT_GUARD\s*=\s*"off"/m);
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
