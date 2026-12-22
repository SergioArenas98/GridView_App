import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { mkdtemp, readFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { basename, join, resolve, sep } from 'node:path';
import { randomBytes } from 'node:crypto';
import { run } from '../../../scripts/identity/cli.mjs';
import {
  exportResponseBytes,
  identityClient,
  responseBytes,
  responseCapFor,
  revisionResponseBytes,
} from '../../../scripts/identity/client.mjs';

/**
 * ADR 0033 curated base import: the compact U5 export the CLI must read after
 * the import, measured from the 2026-12-20 rehearsal child exports. The
 * Worker carries it as `data` in its `{ data, requestId, replayed }` envelope.
 */
const realExports = { staging: 2_926_968, production: 2_259_470 };
const installation = '33333333-3333-4333-8333-333333333333',
  revision = '165433c4-1184-4c3d-8a3b-9b51975bb04f';

/** A Worker envelope whose `data` compact JSON is exactly `dataBytes` long. */
function body(dataBytes) {
  const data = { schemaVersion: 1, installationId: installation, pad: '' };
  data.pad = 'x'.repeat(dataBytes - JSON.stringify(data).length);
  expect(JSON.stringify(data).length).toBe(dataBytes);
  const value = { data, requestId: crypto.randomUUID(), replayed: false };
  return { text: JSON.stringify(value), value };
}
/** Streams the body in 64 KiB chunks, as a real response would. */
const transportFor = (text) =>
  vi.fn(
    async () =>
      new Response(
        new Blob([text]).stream().pipeThrough(
          new TransformStream({
            transform(chunk, controller) {
              for (let i = 0; i < chunk.length; i += 65536)
                controller.enqueue(chunk.subarray(i, i + 65536));
            },
          }),
        ),
        { status: 200, headers: { 'Content-Type': 'application/json' } },
      ),
  );

let root, env;
beforeEach(async () => {
  root = await mkdtemp(join(tmpdir(), 'gridview-u5-cli-'));
  env = {
    GRIDVIEW_IDENTITY_URL: 'http://127.0.0.1:8787',
    GRIDVIEW_IDENTITY_INSTALLATION_ID: installation,
    GRIDVIEW_IDENTITY_TOKEN: randomBytes(32).toString('base64url'),
  };
});
afterEach(async () => {
  if (
    resolve(root).startsWith(resolve(tmpdir()) + sep) &&
    basename(root).startsWith('gridview-u5-cli-')
  )
    await rm(root, { recursive: true, force: true });
});

describe('identity CLI export response bound', () => {
  it('reads a revision export up to 8 MiB and every other response up to 2 MiB', () => {
    expect(exportResponseBytes).toBe(8 * 1024 * 1024);
    expect(responseBytes).toBe(2 * 1024 * 1024);
    expect(responseCapFor(`/revisions/${revision}/export`)).toBe(
      exportResponseBytes,
    );
    // A revision inspection carries one revision (snapshot up to 4 MiB).
    expect(revisionResponseBytes).toBe(5 * 1024 * 1024);
    expect(responseCapFor(`/revisions/${revision}`)).toBe(
      revisionResponseBytes,
    );
    for (const path of [
      `/revisions/${revision}/export/extra`,
      '/revisions',
      '/health',
      '/operations/' + revision,
    ])
      expect(responseCapFor(path)).toBe(responseBytes);
  });

  it.each(Object.entries(realExports))(
    'saves the real %s export (%i bytes) to the output file',
    async (_environment, bytes) => {
      expect(bytes).toBeGreaterThan(responseBytes);
      const { text, value } = body(bytes);
      const out = join(root, 'export.json');
      const network = transportFor(text);
      await run(['export', '--revision', revision, '--out', out], env, {
        output: () => {},
        transport: network,
      });
      expect(network).toHaveBeenCalledTimes(1);
      expect(new URL(network.mock.calls[0][0]).pathname).toBe(
        `/internal/admin/identity/revisions/${revision}/export`,
      );
      expect(await readFile(out, 'utf8')).toBe(
        JSON.stringify(value.data, null, 2) + '\n',
      );
    },
  );

  it('still refuses an export response over 8 MiB and a 2 MiB+ read elsewhere', async () => {
    const config = {
      origin: 'http://127.0.0.1:8787',
      token: env.GRIDVIEW_IDENTITY_TOKEN,
    };
    await expect(
      identityClient(
        config,
        transportFor(body(exportResponseBytes).text),
      )(`/revisions/${revision}/export`),
    ).rejects.toThrow(/exceeded its limit/);
    await expect(
      identityClient(
        config,
        transportFor(body(realExports.staging).text),
      )('/revisions'),
    ).rejects.toThrow(/exceeded its limit/);
  });
});
