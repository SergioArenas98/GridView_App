import sharp from 'sharp';
import { describe, expect, it } from 'vitest';

import { MediaProcessingError } from '../../scripts/media/errors.ts';
import {
  MEDIA_INPUT_FORMATS,
  MEDIA_INPUT_POLICY,
  declaredInputFormat,
  inspectMasterInput,
  sniffInputFormat,
} from '../../scripts/media/input-policy.ts';
import {
  SVG_MASTER,
  syntheticAnimatedPng,
  syntheticAnimatedWebp,
  syntheticMaster,
} from './support.ts';

async function master(format: 'png' | 'jpeg' | 'webp', w = 300, h = 200) {
  const png = await syntheticMaster(w, h);
  if (format === 'png') return png;
  return format === 'jpeg'
    ? sharp(png).jpeg().toBuffer()
    : sharp(png).webp().toBuffer();
}

async function refusal(promise: Promise<unknown>): Promise<string> {
  try {
    await promise;
  } catch (error) {
    expect(error).toBeInstanceOf(MediaProcessingError);
    return (error as MediaProcessingError).code;
  }
  throw new Error('expected a refusal');
}

describe('media input policy', () => {
  it('pins the provisional limits and formats', () => {
    expect(MEDIA_INPUT_POLICY).toEqual({
      maxEncodedBytes: 20 * 1024 * 1024,
      maxPixels: 40_000_000,
    });
    expect(MEDIA_INPUT_FORMATS).toEqual(['jpeg', 'png', 'webp']);
  });

  it.each([
    ['png', 'masters/a.png'],
    ['jpeg', 'masters/a.jpg'],
    ['jpeg', 'masters/a.JPEG'],
    ['webp', 'masters/a.webp'],
  ] as const)(
    'accepts a static %s master declared as %s',
    async (format, path) => {
      const input = await inspectMasterInput(await master(format), path);
      expect(input).toEqual({ format, width: 300, height: 200 });
    },
  );

  it('recognises formats by their signature bytes, not their name', async () => {
    expect(sniffInputFormat(await master('png'))).toBe('png');
    expect(sniffInputFormat(await master('jpeg'))).toBe('jpeg');
    expect(sniffInputFormat(await master('webp'))).toBe('webp');
    expect(sniffInputFormat(SVG_MASTER)).toBeNull();
    expect(sniffInputFormat(Buffer.from('RIFF\0\0\0\0WAVE'))).toBeNull();
    expect(declaredInputFormat('a/b.PNG')).toBe('png');
    expect(declaredInputFormat('a/b.jpeg')).toBe('jpeg');
    expect(declaredInputFormat('a/b.svg')).toBeNull();
    expect(declaredInputFormat('a/b')).toBeNull();
  });

  it('refuses an empty master', async () => {
    expect(
      await refusal(inspectMasterInput(Buffer.alloc(0), 'masters/a.png')),
    ).toBe('input-empty');
  });

  it('refuses bytes that are not an image', async () => {
    expect(
      await refusal(
        inspectMasterInput(Buffer.from('not an image'), 'masters/a.png'),
      ),
    ).toBe('input-unsupported-format');
  });

  it('refuses SVG whatever it is called, without handing it to a decoder', async () => {
    expect(await refusal(inspectMasterInput(SVG_MASTER, 'masters/a.svg'))).toBe(
      'input-unsupported-format',
    );
    expect(await refusal(inspectMasterInput(SVG_MASTER, 'masters/a.png'))).toBe(
      'input-unsupported-format',
    );
  });

  it('refuses GIF', async () => {
    const gif = await sharp(await syntheticMaster(30, 20))
      .gif()
      .toBuffer();
    expect(await refusal(inspectMasterInput(gif, 'masters/a.gif'))).toBe(
      'input-unsupported-format',
    );
    expect(await refusal(inspectMasterInput(gif, 'masters/a.png'))).toBe(
      'input-unsupported-format',
    );
  });

  it.each([
    'masters/a.gif',
    'masters/a.tiff',
    'masters/a',
    'masters/a.png.txt',
  ])(
    'refuses a valid PNG declared with the unsupported name %s',
    async (path) => {
      expect(await refusal(inspectMasterInput(await master('png'), path))).toBe(
        'input-unsupported-format',
      );
    },
  );

  it.each([
    ['png', 'masters/a.jpg'],
    ['jpeg', 'masters/a.webp'],
    ['webp', 'masters/a.png'],
  ] as const)('refuses %s content declared as %s', async (format, path) => {
    expect(await refusal(inspectMasterInput(await master(format), path))).toBe(
      'input-format-mismatch',
    );
  });

  it('refuses an animated WebP', async () => {
    expect(
      await refusal(
        inspectMasterInput(await syntheticAnimatedWebp(), 'masters/a.webp'),
      ),
    ).toBe('input-animated');
  });

  it('refuses an animated PNG (APNG)', async () => {
    expect(
      await refusal(
        inspectMasterInput(await syntheticAnimatedPng(), 'masters/a.png'),
      ),
    ).toBe('input-animated');
  });

  it('refuses a master whose header cannot be parsed', async () => {
    const webp = await master('webp');
    const truncated = webp.subarray(0, Math.floor(webp.length * 0.6));
    expect(await refusal(inspectMasterInput(truncated, 'masters/a.webp'))).toBe(
      'input-unreadable',
    );
  });

  describe('limits and their boundaries (test-specific policies)', () => {
    it('accepts a master of exactly the encoded byte limit and refuses one byte more', async () => {
      const png = await master('png');
      await expect(
        inspectMasterInput(png, 'masters/a.png', {
          maxEncodedBytes: png.length,
          maxPixels: 40_000_000,
        }),
      ).resolves.toMatchObject({ format: 'png' });
      expect(
        await refusal(
          inspectMasterInput(png, 'masters/a.png', {
            maxEncodedBytes: png.length - 1,
            maxPixels: 40_000_000,
          }),
        ),
      ).toBe('input-too-large');
    });

    it('applies the byte limit before looking at the content', async () => {
      // Not an image at all, but over the limit: the size refusal comes first.
      expect(
        await refusal(
          inspectMasterInput(Buffer.alloc(11, 0x41), 'masters/a.png', {
            maxEncodedBytes: 10,
            maxPixels: 40_000_000,
          }),
        ),
      ).toBe('input-too-large');
    });

    it('accepts exactly the decoded pixel limit and refuses one pixel more, from the header', async () => {
      const png = await master('png', 100, 100);
      await expect(
        inspectMasterInput(png, 'masters/a.png', {
          maxEncodedBytes: MEDIA_INPUT_POLICY.maxEncodedBytes,
          maxPixels: 10_000,
        }),
      ).resolves.toEqual({ format: 'png', width: 100, height: 100 });
      expect(
        await refusal(
          inspectMasterInput(png, 'masters/a.png', {
            maxEncodedBytes: MEDIA_INPUT_POLICY.maxEncodedBytes,
            maxPixels: 9_999,
          }),
        ),
      ).toBe('input-too-many-pixels');
    });
  });
});
