/**
 * The policy and planner are wired, and unbound: only the orchestration
 * imports them, only the coordinated entry point imports that, and they reach
 * no network, Cloudflare, publication or wall-clock global. The resolver
 * still answers `null`, so every coordinated run stops at `ledger-unbound`
 * before the planner is reached.
 */

import { describe, expect, it } from 'vitest';

import { resolveReconciliationLedger } from '../../../../src/sync/coordinated/ledger-port';
import {
  importersOf,
  importsOf,
  readSource,
  sourceFiles,
} from '../source-graph';

const policyDir = 'sync/coordinated/policy/';
const read = readSource;
const policyFiles = () =>
  sourceFiles().filter((file) => file.startsWith(policyDir));

describe('the reconciliation policy is wired through one entry, unbound', () => {
  it('is imported only by the orchestration', () => {
    // Every relative import is resolved, so an import spelled from a sibling
    // directory (`../policy`) is found too. The observation orchestration is
    // imported only by the coordinated entry point (its own dormancy test),
    // and the outcome half only by it.
    // The exceptions are the operator verification (PR-E3) and the guarded
    // staging ingest, which each read the planner's eligibility rule
    // (`cadence.ts`) and nothing else.
    expect(importersOf(policyDir)).toEqual([
      'ingest/batch-verification.ts',
      'sync/coordinated/observation/observe.ts',
      'sync/coordinated/observation/outcomes.ts',
      'sync/coordinated/observation/revisions.ts',
      'sync/coordinated/operator/verification.ts',
      'sync/coordinated/outcome/decisions.ts',
      'sync/coordinated/outcome/publish.ts',
    ]);
    expect(
      importsOf('sync/coordinated/operator/verification.ts').filter((file) =>
        file.startsWith(policyDir),
      ),
    ).toEqual(['sync/coordinated/policy/cadence.ts']);
    expect(
      importsOf('ingest/batch-verification.ts').filter((file) =>
        file.startsWith(policyDir),
      ),
    ).toEqual(['sync/coordinated/policy/cadence.ts']);
    expect(importersOf('sync/coordinated/observation/')).toEqual([
      'ingest/batch-verification.ts',
      'sync/coordinated/run.ts',
    ]);
    expect(importersOf('sync/coordinated/outcome/')).toEqual([
      'identity/catalog/run-context.ts',
      'ingest/batch-verification.ts',
      'ingest/service.ts',
      'publication/sequenced/service.ts',
      'sync/coordinated/observation/observe.ts',
    ]);
    expect(resolveReconciliationLedger({})).toBeNull();
  });

  it('depends on the ledger model and nothing else', () => {
    expect(policyFiles().length).toBeGreaterThan(0);
    for (const file of policyFiles()) {
      const specifiers = [...read(file).matchAll(/from '([^']+)'/g)].map(
        (match) => match[1]!,
      );
      for (const specifier of specifiers) {
        expect(
          specifier === '../ledger/model' || specifier.startsWith('./'),
          `${file}: ${specifier}`,
        ).toBe(true);
      }
    }
  });

  it('reads no clock, network, Cloudflare or environment global', () => {
    for (const file of policyFiles()) {
      const code = read(file);
      expect(code, file).not.toMatch(
        /Date\.now\(|new Date\(\)|performance\.now/,
      );
      expect(code, file).not.toMatch(
        /\bfetch\(|cloudflare:|globalThis|process\.env/,
      );
      expect(code, file).not.toMatch(/Math\.random|crypto\./);
    }
  });
});
