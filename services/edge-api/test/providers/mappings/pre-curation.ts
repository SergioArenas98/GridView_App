import { execFileSync } from 'node:child_process';
import { join } from 'node:path';

/**
 * The last commit before the curated dataset (ADR 0033 step 5): master after
 * PR #139. The 2026 driver, constructor and circuit dataset decisions pinned
 * the registry rows as they read then; curation has since replaced those rows
 * with curated facts. These tests keep proving each historical decision
 * against the rows it was made on, read from Git, while the curated rows are
 * pinned by test/identity/catalog/curated-content.test.ts.
 */
export const PRE_CURATION_COMMIT = 'd411a7ad8793d75d5b1ca72e770be26896308bac';

const repoRoot = join(__dirname, '..', '..', '..', '..', '..');

/** A repository file exactly as it read at `PRE_CURATION_COMMIT`. */
export function readPreCurationFile(...segments: string[]): string {
  return execFileSync(
    'git',
    ['show', `${PRE_CURATION_COMMIT}:${segments.join('/')}`],
    { cwd: repoRoot, encoding: 'utf8', maxBuffer: 4 * 1024 * 1024 },
  );
}
