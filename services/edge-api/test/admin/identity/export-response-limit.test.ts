import { describe, expect, it } from 'vitest';
import type { Env } from '../../../src/config/environment';
import { catalogLimits } from '../../../src/identity/catalog/model';
import { handleIdentityRequest } from '../../../src/admin/identity/routes';
import {
  AdminError,
  artifactLimit,
  exportResponseLimit,
  ordinaryLimit,
  replyReadLimitFor,
  reply,
  responseLimitFor,
  revisionDetailLimit,
} from '../../../src/admin/identity/responses';
import { credential, installation } from './support';

/**
 * ADR 0033 curated base import: the compact U5 export each environment must
 * serve after the import, measured from the 2026-12-20 rehearsal child
 * exports. The response carries it as `data` in its
 * `{ data, requestId, replayed }` envelope.
 */
const realExports = { staging: 2_926_968, production: 2_259_470 };
const revisionId = '165433c4-1184-4c3d-8a3b-9b51975bb04f';

/** An export-shaped `data` whose compact JSON is exactly `bytes` long. */
function dataOf(bytes: number) {
  const data = { schemaVersion: 1, installationId: installation, pad: '' };
  data.pad = 'x'.repeat(bytes - JSON.stringify(data).length);
  expect(JSON.stringify(data).length).toBe(bytes);
  return data;
}
const envelope = (data: object) => ({
  data,
  requestId: '00000000-0000-4000-8000-000000000000',
  replayed: false,
});
/** An envelope whose JSON is exactly `bytes` long (ASCII only). */
function envelopeOf(bytes: number) {
  const overhead = JSON.stringify(envelope(dataOf(0x100))).length - 0x100;
  const value = envelope(dataOf(bytes - overhead));
  expect(JSON.stringify(value).length).toBe(bytes);
  return value;
}

function refusedWith(run: () => unknown, code: string) {
  try {
    run();
  } catch (error) {
    expect(error).toBeInstanceOf(AdminError);
    expect((error as AdminError).code).toBe(code);
    return;
  }
  throw new Error('expected a refusal');
}

/** The Worker route in front of a catalog object that replies `bytes`. */
async function throughRoute(path: string, value: object) {
  const reader = credential(['reader']);
  const body = JSON.stringify(value);
  const env = {
    IDENTITY_ADMIN_MODE: 'read-only',
    IDENTITY_INSTALLATION_ID: installation,
    IDENTITY_REVIEWER_CREDENTIALS: JSON.stringify([reader.entry]),
    IDENTITY_CATALOG: {
      idFromName: (name: string) => name,
      get: () => ({
        fetch: async () =>
          new Response(body, {
            status: 200,
            headers: { 'Content-Type': 'application/json' },
          }),
      }),
    },
  } as unknown as Env;
  const response = await handleIdentityRequest(
    new Request('https://identity.test/internal/admin/identity' + path, {
      headers: { Authorization: 'Bearer ' + reader.token },
    }),
    env,
    'request-id',
  );
  return { response, text: await response.text(), body };
}

describe('identity revision export response bound', () => {
  it('is twice one revision export (8 MiB), the verifyCatalogFile and pin bound', () => {
    expect(exportResponseLimit).toBe(8 * 1024 * 1024);
    expect(exportResponseLimit).toBe(catalogLimits.exportBytes * 2);
    expect(responseLimitFor('export')).toBe(exportResponseLimit);
    expect(responseLimitFor('revisions-detail')).toBe(revisionDetailLimit);
    expect(revisionDetailLimit).toBe(catalogLimits.snapshotBytes + 1024 * 1024);
    expect(replyReadLimitFor('export')).toBe(exportResponseLimit);
    expect(replyReadLimitFor('revisions-detail')).toBe(revisionDetailLimit);
    expect(replyReadLimitFor('import-base')).toBe(artifactLimit);
    // One base import event carries its whole artifact.
    expect(responseLimitFor('history')).toBe(artifactLimit);
    expect(replyReadLimitFor('history')).toBe(artifactLimit);
    for (const operation of ['health', 'revisions', 'candidates'])
      expect(responseLimitFor(operation)).toBe(ordinaryLimit);
  });

  it.each(Object.entries(realExports))(
    'the catalog object serves the real %s export (%i bytes)',
    async (_environment, bytes) => {
      expect(bytes).toBeGreaterThan(artifactLimit);
      const value = envelope(dataOf(bytes));
      const response = reply(value, 200, {}, responseLimitFor('export'));
      expect(response.status).toBe(200);
      const text = await response.text();
      expect(text).toBe(JSON.stringify(value));
      expect(
        JSON.stringify((JSON.parse(text) as typeof value).data).length,
      ).toBe(bytes);
      // The same body is still refused by an ordinary operation's bound.
      refusedWith(
        () => reply(value, 200, {}, responseLimitFor('revisions')),
        'RESPONSE_TOO_LARGE',
      );
    },
  );

  it('still refuses an export response over 8 MiB', () => {
    expect(() =>
      reply(envelopeOf(exportResponseLimit), 200, {}, exportResponseLimit),
    ).not.toThrow();
    refusedWith(
      () =>
        reply(
          envelopeOf(exportResponseLimit + 1),
          200,
          {},
          responseLimitFor('export'),
        ),
      'RESPONSE_TOO_LARGE',
    );
  });

  it.each(Object.entries(realExports))(
    'the Worker route relays the real %s export (%i bytes) unchanged',
    async (_environment, bytes) => {
      const { response, text, body } = await throughRoute(
        `/revisions/${revisionId}/export`,
        envelope(dataOf(bytes)),
      );
      expect(response.status).toBe(200);
      expect(text).toBe(body);
    },
  );

  it('reads 8 MiB on export, 5 MiB on revision inspection and 2 MiB elsewhere', async () => {
    const detail = await throughRoute(
      `/revisions/${revisionId}`,
      envelopeOf(revisionDetailLimit + 1),
    );
    expect(detail.response.status).toBe(413);
    const inspected = await throughRoute(
      `/revisions/${revisionId}`,
      envelopeOf(revisionDetailLimit),
    );
    expect(inspected.response.status).toBe(200);
    const history = await throughRoute(
      '/revisions',
      envelopeOf(artifactLimit + 1),
    );
    expect(history.response.status).toBe(413);
    const oversized = await throughRoute(
      `/revisions/${revisionId}/export`,
      envelopeOf(exportResponseLimit + 1),
    );
    expect(oversized.response.status).toBe(413);
    const bound = await throughRoute(
      `/revisions/${revisionId}/export`,
      envelopeOf(exportResponseLimit),
    );
    expect(bound.response.status).toBe(200);
  });
});
