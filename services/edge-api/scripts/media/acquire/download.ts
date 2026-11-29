import { createHash } from 'node:crypto';
import { readFile } from 'node:fs/promises';
import { join } from 'node:path';

import {
  HostGate,
  HostStoppedError,
  mapBounded,
  safeGet,
  type FetchPolicy,
  type Transport,
} from './net.ts';
import { writeBytes } from './workspace.ts';

// Downloading originals with provenance (ADR 0032 D10 stages 5 and 7).
//
// Each URL is fetched with the validators of its last download, so an
// unchanged original costs a 304 and no bytes. A changed original replaces the
// workspace file and keeps the previous hash in its history; any rights record
// pinned to the old bytes then refuses publication through `sourceSha256`.
// Nothing downloaded here is an asset until a rights record approves it.

export interface ProvenanceRecord {
  readonly sourceUrl: string;
  readonly referencePage: string;
  /// Masters-root-relative path (or workspace path for fallbacks).
  readonly file: string;
  readonly firstObservedAt: string;
  readonly lastCheckedAt: string;
  readonly lastStatus: number;
  readonly etag: string | null;
  readonly lastModified: string | null;
  readonly contentType: string | null;
  readonly sha256: string | null;
  readonly bytes: number | null;
  readonly history: readonly { sha256: string; observedAt: string }[];
}

export type Provenance = Record<string, ProvenanceRecord>;

export interface DownloadJob {
  readonly sourceKey: string;
  readonly url: string;
  readonly referencePage: string;
  /// Where the bytes go on disk.
  readonly path: string;
  /// What provenance records as the file.
  readonly file: string;
}

export type DownloadOutcome =
  | 'downloaded'
  | 'unchanged'
  | 'changed'
  | 'missing'
  | 'failed'
  | 'host-stopped';

export interface DownloadResult {
  readonly sourceKey: string;
  readonly outcome: DownloadOutcome;
  readonly detail: string | null;
}

export async function downloadAll(
  jobs: readonly DownloadJob[],
  provenance: Provenance,
  policy: FetchPolicy,
  options: {
    readonly transport?: Transport;
    readonly concurrency?: number;
    readonly now?: () => Date;
  } = {},
): Promise<{ results: DownloadResult[]; provenance: Provenance }> {
  const gate = new HostGate();
  const now = options.now ?? (() => new Date());
  const updated: Provenance = { ...provenance };
  const results = await mapBounded(
    jobs,
    options.concurrency ?? 2,
    async (job) => {
      const previous = updated[job.sourceKey];
      const have = previous?.sha256 ? await fileHash(job.path) : null;
      const usable = have !== null && have === previous?.sha256;
      try {
        const response = await safeGet(job.url, policy, {
          gate,
          transport: options.transport,
          validators: usable
            ? { etag: previous!.etag, lastModified: previous!.lastModified }
            : undefined,
        });
        const at = now().toISOString();
        const base = {
          sourceUrl: job.url,
          referencePage: job.referencePage,
          file: job.file,
          firstObservedAt: previous?.firstObservedAt ?? at,
          lastCheckedAt: at,
          lastStatus: response.status,
        };
        if (response.status === 304 && usable) {
          updated[job.sourceKey] = { ...previous!, ...base };
          return {
            sourceKey: job.sourceKey,
            outcome: 'unchanged',
            detail: null,
          } as const;
        }
        if (response.status !== 200 || response.body === null) {
          updated[job.sourceKey] = {
            ...(previous ?? {
              etag: null,
              lastModified: null,
              contentType: null,
              sha256: null,
              bytes: null,
              history: [],
            }),
            ...base,
          };
          const outcome = response.status === 404 ? 'missing' : 'failed';
          return {
            sourceKey: job.sourceKey,
            outcome,
            detail: `HTTP ${response.status}`,
          } as const;
        }
        const sha256 = createHash('sha256').update(response.body).digest('hex');
        await writeBytes(job.path, response.body);
        const history = previous?.history ?? [];
        updated[job.sourceKey] = {
          ...base,
          etag: response.etag,
          lastModified: response.lastModified,
          contentType: response.contentType,
          sha256,
          bytes: response.body.length,
          history:
            history.at(-1)?.sha256 === sha256
              ? history
              : [...history, { sha256, observedAt: at }],
        };
        const changed = previous?.sha256 != null && previous.sha256 !== sha256;
        return {
          sourceKey: job.sourceKey,
          outcome: changed ? 'changed' : 'downloaded',
          detail: null,
        } as const;
      } catch (error: unknown) {
        const outcome =
          error instanceof HostStoppedError ? 'host-stopped' : 'failed';
        return {
          sourceKey: job.sourceKey,
          outcome,
          detail: error instanceof Error ? error.message : String(error),
        } as const;
      }
    },
  );
  return { results, provenance: updated };
}

async function fileHash(path: string): Promise<string | null> {
  try {
    return createHash('sha256')
      .update(await readFile(path))
      .digest('hex');
  } catch {
    return null;
  }
}

export function masterPath(mastersRoot: string, file: string): string {
  return join(mastersRoot, ...file.split('/'));
}
