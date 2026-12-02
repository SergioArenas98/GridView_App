import { aroundAll, beforeEach, vi } from 'vitest';

/** Blocks global fetch during suite setup, tests and teardown. */
export function forbidProviderNetwork(message: string): void {
  function blockFetch(): void {
    vi.stubGlobal(
      'fetch',
      vi.fn(() => {
        throw Error(message);
      }),
    );
  }

  aroundAll(async (runSuite) => {
    try {
      blockFetch();
      await runSuite();
    } finally {
      vi.unstubAllGlobals();
    }
  });

  // Give each case its own call history while keeping the guard installed.
  beforeEach(blockFetch);
}
