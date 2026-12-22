import type { SeasonContent } from './season-content-rules.mjs';
export function runSeasonContent(
  argv: string[],
): SeasonContent & { digest: string | null; out: string };
