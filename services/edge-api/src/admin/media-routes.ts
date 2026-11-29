/**
 * Season media operator routes (ADR 0032 D12), behind the protected admin
 * boundary (ADR 0009) like every `/internal/admin` route.
 *
 * - `POST /internal/admin/media/republish?season=YYYY` - curated
 *   republication of one season. The season is required and never inherited
 *   from `meta:current-season`. 200 when applied or idempotently skipped,
 *   409 for any other outcome.
 * - `GET /internal/admin/media/drift[?season=YYYY]` - the read-only drift
 *   report, for the named season or for every season the Worker bundles a
 *   curated record or catalog for.
 *
 * Both answer 409 `MEDIA_COMMANDS_UNAVAILABLE` where the sequencer authority
 * is not configured: legacy publication has no curated republication.
 */

import { jsonResponse } from '../http/envelope';
import type { CuratedMediaCommands } from '../publication/sequenced/curated-media';

export const mediaRepublishPath = '/internal/admin/media/republish';
export const mediaDriftPath = '/internal/admin/media/drift';

export function isMediaPath(pathname: string): boolean {
  return pathname === mediaRepublishPath || pathname === mediaDriftPath;
}

export async function handleMediaRequest(
  request: Request,
  url: URL,
  commands: CuratedMediaCommands | null,
  requestId: string,
): Promise<Response> {
  const expected = url.pathname === mediaRepublishPath ? 'POST' : 'GET';
  if (request.method !== expected) {
    return error(405, 'METHOD_NOT_ALLOWED', requestId, { Allow: expected });
  }
  if (commands === null) {
    return error(409, 'MEDIA_COMMANDS_UNAVAILABLE', requestId);
  }
  const keys = [...url.searchParams.keys()];
  if (keys.some((key) => key !== 'season')) {
    return error(400, 'INVALID_PARAMETER', requestId);
  }
  const raw = url.searchParams.get('season');
  const season = raw === null ? null : parseSeason(raw);
  if (raw !== null && season === null) {
    return error(400, 'INVALID_PARAMETER', requestId);
  }

  if (url.pathname === mediaRepublishPath) {
    if (season === null) return error(400, 'INVALID_PARAMETER', requestId);
    const result = await commands.republishCuratedMedia(season);
    const status =
      result.status === 'applied' || result.status === 'skipped' ? 200 : 409;
    return ok(result, requestId, status);
  }
  return ok(
    await commands.mediaDrift(season === null ? undefined : [season]),
    requestId,
  );
}

function parseSeason(value: string): number | null {
  if (!/^\d{4}$/.test(value)) return null;
  const season = Number(value);
  return season >= 1950 && season <= 2100 ? season : null;
}

function ok(data: unknown, requestId: string, status = 200): Response {
  return jsonResponse({ data, requestId }, status, requestId, {
    'Cache-Control': 'no-store',
  });
}

function error(
  status: number,
  code: string,
  requestId: string,
  headers: Record<string, string> = {},
): Response {
  return jsonResponse(
    { error: { code, message: messageFor(code), requestId } },
    status,
    requestId,
    { 'Cache-Control': 'no-store', ...headers },
  );
}

function messageFor(code: string): string {
  switch (code) {
    case 'METHOD_NOT_ALLOWED':
      return 'The requested method is not allowed.';
    case 'MEDIA_COMMANDS_UNAVAILABLE':
      return 'Season media operations need the sequencer publication authority.';
    default:
      return 'The request contains an invalid parameter.';
  }
}
