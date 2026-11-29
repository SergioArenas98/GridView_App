import sharp from 'sharp';

import { MediaProcessingError } from './errors.ts';

// The input policy for source masters: one place that says what the pipeline
// accepts, so every caller (processing, the CLI probe, the bounded reader)
// applies the same rules.
//
// These are provisional engineering limits for operator-supplied masters. They
// are not tuned against representative media; revisit them with real sources.

/// Raster formats a master may be in. SVG, GIF, AVIF/HEIF, TIFF and every other
/// format are refused before any decoder sees them.
export const MEDIA_INPUT_FORMATS = ['jpeg', 'png', 'webp'] as const;

export type MediaInputFormat = (typeof MEDIA_INPUT_FORMATS)[number];

export interface MediaInputPolicy {
  /// Largest encoded master accepted, in bytes.
  readonly maxEncodedBytes: number;
  /// Largest decoded image accepted, in pixels (width x height).
  readonly maxPixels: number;
}

export const MEDIA_INPUT_POLICY: MediaInputPolicy = Object.freeze({
  maxEncodedBytes: 20 * 1024 * 1024,
  maxPixels: 40_000_000,
});

/// Options for every `sharp` instance that decodes a master.
///
/// `limitInputPixels` makes libvips itself refuse an oversized image, as a second
/// guard behind the explicit header check. `failOn: 'warning'` is sharp's current
/// default, pinned so a future default cannot silently accept a truncated or
/// corrupt master: with `failOn: 'none'`, a truncated JPEG decodes "successfully".
export function sharpInputOptions(
  policy: MediaInputPolicy = MEDIA_INPUT_POLICY,
) {
  return {
    limitInputPixels: policy.maxPixels,
    failOn: 'warning' as const,
  };
}

const EXTENSION_FORMAT: Readonly<Record<string, MediaInputFormat>> = {
  png: 'png',
  jpg: 'jpeg',
  jpeg: 'jpeg',
  webp: 'webp',
};

/// The format a source path declares through its extension, or `null` when the
/// extension is absent or not an accepted format.
export function declaredInputFormat(path: string): MediaInputFormat | null {
  const match = /\.([A-Za-z0-9]+)$/.exec(path);
  return match ? (EXTENSION_FORMAT[match[1]!.toLowerCase()] ?? null) : null;
}

/// The accepted format whose signature [bytes] starts with, or `null`.
///
/// Read from the content itself, never from a name or a MIME declaration.
export function sniffInputFormat(bytes: Uint8Array): MediaInputFormat | null {
  const at = (i: number) => bytes[i];
  if (
    bytes.length >= 8 &&
    at(0) === 0x89 &&
    at(1) === 0x50 &&
    at(2) === 0x4e &&
    at(3) === 0x47 &&
    at(4) === 0x0d &&
    at(5) === 0x0a &&
    at(6) === 0x1a &&
    at(7) === 0x0a
  ) {
    return 'png';
  }
  if (bytes.length >= 3 && at(0) === 0xff && at(1) === 0xd8 && at(2) === 0xff) {
    return 'jpeg';
  }
  if (
    bytes.length >= 12 &&
    ascii(bytes, 0, 4) === 'RIFF' &&
    ascii(bytes, 8, 12) === 'WEBP'
  ) {
    return 'webp';
  }
  return null;
}

/// Whether a PNG declares animation (APNG): an `acTL` chunk before the first
/// `IDAT`. libvips would silently use the default image, so this is checked
/// explicitly. A malformed chunk walk returns `false` and is left to the decoder.
export function isAnimatedPng(bytes: Uint8Array): boolean {
  let offset = 8;
  while (offset + 8 <= bytes.length) {
    const length =
      ((bytes[offset]! << 24) |
        (bytes[offset + 1]! << 16) |
        (bytes[offset + 2]! << 8) |
        bytes[offset + 3]!) >>>
      0;
    const type = ascii(bytes, offset + 4, offset + 8);
    if (type === 'acTL') return true;
    if (type === 'IDAT' || type === 'IEND') return false;
    offset += 12 + length;
  }
  return false;
}

export interface MasterInput {
  readonly format: MediaInputFormat;
  readonly width: number;
  readonly height: number;
}

/// Validates a master against [policy] from its bytes and header alone.
///
/// Order matters: the byte limit first (nothing is parsed beyond the bound), then
/// the declared and actual format, animation, and the decoded dimensions read
/// from the header - so an oversized image is refused before it is decoded. The
/// full decode, which also catches truncated and corrupt pixel data, is the one
/// processing already performs; it is not repeated here.
export async function inspectMasterInput(
  bytes: Buffer,
  declaredPath: string,
  policy: MediaInputPolicy = MEDIA_INPUT_POLICY,
): Promise<MasterInput> {
  if (bytes.length === 0) {
    throw new MediaProcessingError(
      'input-empty',
      'The source master is empty.',
    );
  }
  if (bytes.length > policy.maxEncodedBytes) {
    throw new MediaProcessingError(
      'input-too-large',
      `The source master is ${bytes.length} bytes, over the ${policy.maxEncodedBytes}-byte limit.`,
    );
  }
  const declared = declaredInputFormat(declaredPath);
  if (declared === null) {
    throw new MediaProcessingError(
      'input-unsupported-format',
      `"${declaredPath}" does not declare an accepted format (${MEDIA_INPUT_FORMATS.join(', ')}).`,
    );
  }
  const actual = sniffInputFormat(bytes);
  if (actual === null) {
    throw new MediaProcessingError(
      'input-unsupported-format',
      `The content of "${declaredPath}" is not ${MEDIA_INPUT_FORMATS.join(', ')}; SVG and every other format are refused.`,
    );
  }
  if (actual !== declared) {
    throw new MediaProcessingError(
      'input-format-mismatch',
      `"${declaredPath}" declares ${declared} but contains ${actual}.`,
    );
  }
  if (actual === 'png' && isAnimatedPng(bytes)) {
    throw new MediaProcessingError(
      'input-animated',
      'The source master is an animated PNG; only static images are accepted.',
    );
  }

  let metadata: sharp.Metadata;
  try {
    // Header only. The pixel limit is applied explicitly below, so libvips' own
    // limit is lifted here: otherwise an oversized header would be reported as
    // unreadable rather than as too many pixels.
    metadata = await sharp(bytes, {
      ...sharpInputOptions(policy),
      limitInputPixels: false,
    }).metadata();
  } catch (error: unknown) {
    throw new MediaProcessingError(
      'input-unreadable',
      'The source master header could not be read as an image.',
      { cause: error },
    );
  }
  if (metadata.format !== actual) {
    throw new MediaProcessingError(
      'input-format-mismatch',
      `The decoder reads the source master as ${metadata.format ?? 'unknown'}, not ${actual}.`,
    );
  }
  if ((metadata.pages ?? 1) > 1) {
    throw new MediaProcessingError(
      'input-animated',
      `The source master has ${metadata.pages} frames or pages; only single-frame images are accepted.`,
    );
  }
  const { width, height } = metadata;
  if (!width || !height) {
    throw new MediaProcessingError(
      'input-no-dimensions',
      'The source master reports no usable dimensions.',
    );
  }
  if (width * height > policy.maxPixels) {
    throw new MediaProcessingError(
      'input-too-many-pixels',
      `The source master is ${width}x${height} (${width * height} pixels), over the ${policy.maxPixels}-pixel limit.`,
    );
  }
  return { format: actual, width, height };
}

function ascii(bytes: Uint8Array, start: number, end: number): string {
  let text = '';
  for (let i = start; i < end; i++) text += String.fromCharCode(bytes[i] ?? 0);
  return text;
}
