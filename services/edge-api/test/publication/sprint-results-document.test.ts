/**
 * The sprint classification document `grand-prix:{round}:sprint-results`:
 * its cache invalidation path and its canonical revision schema.
 */

import { describe, expect, it } from 'vitest';

import { publicUrlsForDocuments } from '../../src/cache/purge';
import { canonicalSchemaFor } from '../../src/publication/canonical/snapshot-schemas';
import { resolvePublicRoute } from '../../src/public/params';

describe('the sprint results document', () => {
  it('is purged at exactly the route that serves it', () => {
    const [url] = publicUrlsForDocuments('https://edge.example', 2026, [
      'grand-prix:13:sprint-results',
    ]);
    expect(url).toBe(
      'https://edge.example/v1/seasons/2026/grand-prix/13/sprint-results',
    );
    const resolved = resolvePublicRoute(new URL(url!));
    expect(resolved.match?.documentName).toBe('grand-prix:13:sprint-results');
  });

  it('is hashed with the race classification schema, never as an event', () => {
    expect(canonicalSchemaFor('grand-prix:13:sprint-results')).toBe(
      canonicalSchemaFor('grand-prix:13:results'),
    );
    expect(canonicalSchemaFor('grand-prix:13:sprint-results')).not.toBe(
      canonicalSchemaFor('grand-prix:13'),
    );
    expect(canonicalSchemaFor('grand-prix:13:sprint')).toBeNull();
  });
});
