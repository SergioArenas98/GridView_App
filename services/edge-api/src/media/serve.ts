import { errorResponse } from '../http/envelope';

// Public media delivery from R2 through this Worker (ADR 0032 D9, M9).
//
// `GET|HEAD /media/<object key>` reads the `MEDIA_BUCKET` binding. Only variant
// keys in the immutable publication layout are served:
//
//     media/<owner>/<entity-id>/<asset-id>/v<N>/<variant>.<webp|png>
//
// Descriptor objects (`media/descriptors/...`) and anything else are not public.
// Objects are immutable, so responses carry a year-long immutable cache policy
// and the object's ETag, and `If-None-Match` answers 304.
//
// No binding (every environment until a bucket is provisioned) answers 404
// `RESOURCE_NOT_AVAILABLE`, exactly like an absent object.

const SEGMENT = '[a-z0-9]+(?:-[a-z0-9]+)*';
const MEDIA_KEY = new RegExp(
  `^media/(?:drivers|constructors|circuits|grand-prix)/${SEGMENT}/${SEGMENT}/v[0-9]{1,15}/(?:thumbnail|card|detail|hero)\\.(webp|png)$`,
);
const CONTENT_TYPE: Record<string, string> = {
  webp: 'image/webp',
  png: 'image/png',
};
export const MEDIA_CACHE_CONTROL = 'public, max-age=31536000, immutable';

export function isMediaPath(pathname: string): boolean {
  return pathname.startsWith('/media/');
}

/// The served object key for [pathname], or `null` when it is not a public
/// media variant key.
export function mediaKeyFor(pathname: string): string | null {
  const key = pathname.slice(1);
  return MEDIA_KEY.test(key) ? key : null;
}

export async function handleMediaRequest(
  request: Request,
  bucket: R2Bucket | undefined,
  requestId: string,
): Promise<Response> {
  const key = mediaKeyFor(new URL(request.url).pathname);
  if (key === null || bucket === undefined) return notAvailable(requestId);
  const extension = key.slice(key.lastIndexOf('.') + 1);

  if (request.method === 'HEAD') {
    const object = await bucket.head(key);
    if (object === null) return notAvailable(requestId);
    return new Response(null, {
      status: 200,
      headers: headersFor(object, extension, requestId),
    });
  }

  // Only If-None-Match: a failed If-Match must not turn into a 304.
  const etag = request.headers.get('If-None-Match');
  const object = await bucket.get(
    key,
    etag === null ? {} : { onlyIf: new Headers({ 'If-None-Match': etag }) },
  );
  if (object === null) return notAvailable(requestId);
  const headers = headersFor(object, extension, requestId);
  if (!('body' in object)) {
    // The precondition (If-None-Match) failed: the client already has it.
    headers.delete('Content-Length');
    return new Response(null, { status: 304, headers });
  }
  return new Response(object.body, { status: 200, headers });
}

function headersFor(
  object: R2Object,
  extension: string,
  requestId: string,
): Headers {
  return new Headers({
    'Content-Type': CONTENT_TYPE[extension] ?? 'application/octet-stream',
    'Cache-Control': MEDIA_CACHE_CONTROL,
    ETag: object.httpEtag,
    'Content-Length': String(object.size),
    'X-Content-Type-Options': 'nosniff',
    'X-Request-Id': requestId,
  });
}

function notAvailable(requestId: string): Response {
  return errorResponse(
    404,
    'RESOURCE_NOT_AVAILABLE',
    'The requested resource is not available.',
    false,
    requestId,
  );
}
