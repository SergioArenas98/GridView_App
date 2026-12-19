import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import type { RepositorySource } from '../../../src/identity/catalog/model';
import { publishedSourceSpec } from '../../../src/identity/catalog/source-layouts';

const repoRoot = join(__dirname, '..', '..', '..', '..', '..');

/**
 * The published identity files (ADR 0033 D1) read from the working tree, in
 * the shape a seed or base import carries. Unlike `loadCorpus`, which replays
 * the historical R0 and P0 corpora from Git under their sealed pre-split
 * layout, this is today's published layout. A test may pass `override` to
 * change one document's parsed content before its hashes are computed.
 */
export function publishedCorpus(
  override: (
    path: string,
    document: Record<string, unknown>,
  ) => void = () => {},
): Omit<RepositorySource, 'semanticHash'>[] {
  const commit = '0'.repeat(40);
  return Object.keys(publishedSourceSpec)
    .sort((a, b) => (a < b ? -1 : 1))
    .map((path) => {
      let text = readFileSync(join(repoRoot, path), 'utf8');
      const document = JSON.parse(text) as Record<string, unknown>;
      const before = JSON.stringify(document);
      override(path, document);
      if (JSON.stringify(document) !== before) text = JSON.stringify(document);
      return {
        path,
        text,
        fileHash: `sha256:${createHash('sha256')
          .update(Buffer.from(text, 'utf8'))
          .digest('hex')}` as const,
        documentVersion: (document.schemaVersion ??
          document.datasetVersion ??
          null) as RepositorySource['documentVersion'],
        sourceStatus: document.status as string,
        exactCommit: commit,
        baseCommit: commit,
      };
    });
}
