import type { PinnedJolpica, PublishedKind } from './jolpica-content-rules.mjs';
export const repoRoot: string;
export const sourceDir: string;
export const publishedFiles: Readonly<Record<PublishedKind, string>>;
export const valuesFile: string;
/** The values document extracted from a complete custody capture root. */
export function extractPinnedValues(
  captureRoot: string,
): Record<string, unknown>;
export function loadPinnedJolpica(file?: string): PinnedJolpica;
export function formatPublished(
  kind: PublishedKind,
  document: Record<string, unknown>,
): string;
export const zoneOf: (latitude: number, longitude: number) => string;
