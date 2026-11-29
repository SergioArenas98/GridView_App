import sharp from 'sharp';
import { describe, expect, it } from 'vitest';

import {
  MEDIA_VARIANT_MAX_WIDTH,
  assertKeySegment,
  mediaObjectKey,
  mediaPublicUrl,
  ownerSegment,
} from '../../scripts/media/object-keys.ts';
import {
  MediaProcessingError,
  outputFormatFor,
  processMaster,
  roundRatio,
} from '../../scripts/media/process.ts';
import {
  rightsRecord,
  rotatedSyntheticMaster,
  syntheticMaster,
} from './support.ts';

describe('immutable object keys', () => {
  it('uses the asset-scoped versioned layout', () => {
    expect(
      mediaObjectKey({
        entityType: 'driver',
        entityId: 'test-shape',
        assetId: 'test-shape-portrait-v1',
        version: 'v1',
        variant: 'thumbnail',
        format: 'webp',
      }),
    ).toBe('media/drivers/test-shape/test-shape-portrait-v1/v1/thumbnail.webp');
  });

  it('gives distinct assets of one owner, version, variant and format distinct keys', () => {
    // M-G01: two cars of one constructor, both `v1`, both WebP, used to share
    // `media/constructors/test-team/v1/card.webp`.
    const key = (assetId: string) =>
      mediaObjectKey({
        entityType: 'constructor',
        entityId: 'test-team',
        assetId,
        version: 'v1',
        variant: 'card',
        format: 'webp',
      });
    expect(key('test-team-car-a')).toBe(
      'media/constructors/test-team/test-team-car-a/v1/card.webp',
    );
    expect(key('test-team-car-b')).toBe(
      'media/constructors/test-team/test-team-car-b/v1/card.webp',
    );
    expect(key('test-team-car-a')).not.toBe(key('test-team-car-b'));
  });

  it.each([
    ['empty', ''],
    ['parent traversal', '../test-shape'],
    ['a dot segment', '.'],
    ['a slash', 'test/shape'],
    ['a backslash', 'test\\shape'],
    ['uppercase', 'Test-Shape'],
    ['a doubled hyphen', 'test--shape'],
    ['a leading hyphen', '-test-shape'],
    ['a trailing hyphen', 'test-shape-'],
    ['a dot', 'test.shape'],
    ['whitespace', 'test shape'],
    ['percent-encoding', '%2e%2e'],
    ['a colon', 'driver:test-shape'],
    ['more than the GridViewId maximum of 96 characters', 'a'.repeat(97)],
  ])('rejects an asset id with %s', (_label, assetId) => {
    expect(() =>
      mediaObjectKey({
        entityType: 'driver',
        entityId: 'test-shape',
        assetId,
        version: 'v1',
        variant: 'thumbnail',
        format: 'webp',
      }),
    ).toThrow(/assetId/);
  });

  it('accepts an asset id at the GridViewId maximum length', () => {
    const assetId = 'a'.repeat(96);
    expect(
      mediaObjectKey({
        entityType: 'driver',
        entityId: 'test-shape',
        assetId,
        version: 'v1',
        variant: 'thumbnail',
        format: 'webp',
      }),
    ).toBe(`media/drivers/test-shape/${assetId}/v1/thumbnail.webp`);
  });

  it('maps every owner type to its path segment', () => {
    expect(ownerSegment('driver')).toBe('drivers');
    expect(ownerSegment('constructor')).toBe('constructors');
    expect(ownerSegment('circuit')).toBe('circuits');
    // The wire token is `grand_prix`; the path segment is kebab-case.
    expect(ownerSegment('grand_prix')).toBe('grand-prix');
  });

  it('keys a Grand Prix by its stable edition id', () => {
    expect(
      mediaObjectKey({
        entityType: 'grand_prix',
        entityId: '2026-belgian-grand-prix',
        assetId: '2026-belgian-grand-prix-hero',
        version: 'v2',
        variant: 'hero',
        format: 'webp',
      }),
    ).toBe(
      'media/grand-prix/2026-belgian-grand-prix/2026-belgian-grand-prix-hero/v2/hero.webp',
    );
  });

  it('gives every version and every variant a distinct key', () => {
    const keys = new Set(
      (['v1', 'v2'] as const).flatMap((version) =>
        (['thumbnail', 'card', 'detail', 'hero'] as const).map((variant) =>
          mediaObjectKey({
            entityType: 'driver',
            entityId: 'test-shape',
            assetId: 'test-shape-portrait',
            version,
            variant,
            format: 'webp',
          }),
        ),
      ),
    );
    expect(keys.size).toBe(8);
  });

  it('rejects a segment that could break stability or escape the prefix', () => {
    expect(() => assertKeySegment('../etc', 'entityId')).toThrow();
    expect(() => assertKeySegment('Test Shape', 'entityId')).toThrow();
    expect(() => assertKeySegment('', 'version')).toThrow();
  });

  it('joins a public URL without doubling the separator', () => {
    expect(mediaPublicUrl('https://m.test/', 'media/a/b.webp')).toBe(
      'https://m.test/media/a/b.webp',
    );
    expect(mediaPublicUrl('https://m.test', 'media/a/b.webp')).toBe(
      'https://m.test/media/a/b.webp',
    );
  });
});

describe('media processing', () => {
  it('produces every variant a large master supports', async () => {
    const asset = await processMaster(
      await syntheticMaster(1600, 900),
      rightsRecord(),
    );
    expect(asset.variants.map((v) => v.slot)).toEqual([
      'thumbnail',
      'card',
      'detail',
      'hero',
    ]);
    expect(asset.skippedSlots).toEqual([]);
  });

  it('puts the asset identity in every variant key', async () => {
    const record = rightsRecord();
    const asset = await processMaster(await syntheticMaster(1600, 900), record);
    expect(asset.variants).toHaveLength(4);
    for (const variant of asset.variants) {
      expect(variant.objectKey).toBe(
        mediaObjectKey({
          entityType: record.entityType,
          entityId: record.entityId,
          assetId: record.assetId,
          version: record.version,
          variant: variant.slot,
          format: asset.format,
        }),
      );
      expect(variant.objectKey).toBe(
        `media/drivers/test-shape/test-shape-portrait-v1/v1/${variant.slot}.webp`,
      );
    }
  });

  it('never upscales: a small master yields only the slots it can fill', async () => {
    // A 700px master must not become a 960px detail or a 1440px hero. Upscaling
    // invents detail that was never photographed.
    const asset = await processMaster(
      await syntheticMaster(700, 700),
      rightsRecord(),
    );
    expect(asset.variants.map((v) => v.slot)).toEqual(['thumbnail', 'card']);
    expect(asset.skippedSlots).toEqual(['detail', 'hero']);
    for (const variant of asset.variants) {
      expect(variant.width).toBeLessThanOrEqual(700);
    }
  });

  it('emits variants at exactly the documented maximum widths', async () => {
    const asset = await processMaster(
      await syntheticMaster(2000, 1000),
      rightsRecord(),
    );
    for (const variant of asset.variants) {
      expect(variant.width).toBe(MEDIA_VARIANT_MAX_WIDTH[variant.slot]);
    }
  });

  it('refuses a master too small for any variant rather than upscaling', async () => {
    await expect(
      processMaster(await syntheticMaster(80, 80), rightsRecord()),
    ).rejects.toBeInstanceOf(MediaProcessingError);
  });

  it('refuses a corrupt source', async () => {
    await expect(
      processMaster(Buffer.from('not an image at all'), rightsRecord()),
    ).rejects.toBeInstanceOf(MediaProcessingError);
  });

  it('outputs WebP by default', async () => {
    const asset = await processMaster(
      await syntheticMaster(1000, 1000),
      rightsRecord({ category: 'portrait' }),
    );
    expect(asset.format).toBe('webp');
    for (const variant of asset.variants) {
      expect(variant.objectKey.endsWith('.webp')).toBe(true);
      expect((await sharp(variant.bytes).metadata()).format).toBe('webp');
    }
  });

  it.each(['logo', 'circuit_layout'] as const)(
    'preserves PNG for %s, where line art and transparency matter',
    async (category) => {
      const asset = await processMaster(
        await syntheticMaster(1000, 1000, { alpha: true }),
        rightsRecord({ category }),
      );
      expect(asset.format).toBe('png');
      expect(outputFormatFor(category)).toBe('png');
      expect((await sharp(asset.variants[0]!.bytes).metadata()).format).toBe(
        'png',
      );
    },
  );

  it('emits no AVIF', async () => {
    // Phase 8B does not add a third format without measured evidence.
    const asset = await processMaster(
      await syntheticMaster(1600, 900),
      rightsRecord(),
    );
    for (const variant of asset.variants) {
      expect(variant.objectKey).not.toContain('.avif');
      expect(variant.format).not.toBe('avif');
    }
  });

  it('records the width, height and aspect ratio of what it produced', async () => {
    const asset = await processMaster(
      await syntheticMaster(1600, 900),
      rightsRecord(),
    );
    expect(asset.sourceWidth).toBe(1600);
    expect(asset.sourceHeight).toBe(900);
    expect(asset.aspectRatio).toBe(roundRatio(1600 / 900));
    for (const variant of asset.variants) {
      const meta = await sharp(variant.bytes).metadata();
      expect(variant.width).toBe(meta.width);
      expect(variant.height).toBe(meta.height);
    }
  });

  it('normalises orientation, so a rotated master produces upright output', async () => {
    // EXIF orientation 6 means "rotate 90°": the stored 1200x600 becomes an
    // upright 600x1200, and the no-upscale rule must be judged on the upright
    // dimensions rather than the stored ones.
    const asset = await processMaster(
      await rotatedSyntheticMaster(1200, 600),
      // The rotated master is a JPEG, so it is declared as one.
      rightsRecord({ sourceFile: 'masters/test-shape.jpg' }),
    );
    expect(asset.sourceWidth).toBe(600);
    expect(asset.sourceHeight).toBe(1200);
    expect(asset.variants.map((v) => v.slot)).toEqual(['thumbnail', 'card']);
  });

  it('strips metadata from every output', async () => {
    // An EXIF block can carry GPS coordinates, camera serials and timestamps.
    // None belongs in a published asset, and a timestamp would make bytes differ
    // between runs.
    const asset = await processMaster(
      await rotatedSyntheticMaster(1600, 900),
      rightsRecord({ sourceFile: 'masters/test-shape.jpg' }),
    );
    for (const variant of asset.variants) {
      const meta = await sharp(variant.bytes).metadata();
      expect(meta.exif).toBeUndefined();
      expect(meta.icc).toBeUndefined();
      expect(meta.orientation).toBeUndefined();
    }
  });

  it('is deterministic: the same input twice produces identical bytes and hashes', async () => {
    // Byte-for-byte reproducibility on one platform with a pinned toolchain. No
    // cross-platform claim is made here: native image tooling can differ between
    // platforms, so Linux CI is the canonical processing environment.
    const source = await syntheticMaster(1600, 900);
    const first = await processMaster(source, rightsRecord());
    const second = await processMaster(source, rightsRecord());

    expect(second.variants.map((v) => v.contentHash)).toEqual(
      first.variants.map((v) => v.contentHash),
    );
    expect(second.variants.map((v) => v.objectKey)).toEqual(
      first.variants.map((v) => v.objectKey),
    );
    expect(second.variants.map((v) => [v.width, v.height])).toEqual(
      first.variants.map((v) => [v.width, v.height]),
    );
    for (let i = 0; i < first.variants.length; i++) {
      expect(second.variants[i]!.bytes.equals(first.variants[i]!.bytes)).toBe(
        true,
      );
    }
  });

  it('gives different content different hashes', async () => {
    const a = await processMaster(
      await syntheticMaster(1600, 900),
      rightsRecord(),
    );
    const b = await processMaster(
      await syntheticMaster(1600, 901),
      rightsRecord(),
    );
    expect(a.variants[0]!.contentHash).not.toBe(b.variants[0]!.contentHash);
  });
});

describe('master validation during processing', () => {
  async function code(promise: Promise<unknown>): Promise<string> {
    try {
      await promise;
    } catch (error) {
      expect(error).toBeInstanceOf(MediaProcessingError);
      return (error as MediaProcessingError).code;
    }
    throw new Error('expected processing to be refused');
  }

  it.each([
    ['png', 'masters/test-shape.png'],
    ['jpeg', 'masters/test-shape.jpg'],
    ['webp', 'masters/test-shape.webp'],
  ] as const)('processes a valid %s master', async (format, sourceFile) => {
    const png = await syntheticMaster(1000, 600);
    const source =
      format === 'png'
        ? png
        : format === 'jpeg'
          ? await sharp(png).jpeg().toBuffer()
          : await sharp(png).webp().toBuffer();
    const asset = await processMaster(source, rightsRecord({ sourceFile }));
    expect(asset.sourceWidth).toBe(1000);
    expect(asset.variants.map((v) => v.slot)).toEqual([
      'thumbnail',
      'card',
      'detail',
    ]);
  });

  it.each(['png', 'jpeg'] as const)(
    'refuses a truncated %s master whose header still parses',
    async (format) => {
      // The header survives truncation, so only a full decode can tell: that
      // decode is the one processing already performs to orient the master.
      const png = await syntheticMaster(600, 400);
      const whole = format === 'png' ? png : await sharp(png).jpeg().toBuffer();
      const truncated = whole.subarray(0, Math.floor(whole.length * 0.6));
      expect(
        await code(
          processMaster(
            truncated,
            rightsRecord({
              sourceFile: `masters/test-shape.${format === 'png' ? 'png' : 'jpg'}`,
            }),
          ),
        ),
      ).toBe('input-decode-failed');
    },
  );

  it.each([0.9, 0.6, 0.3])(
    'refuses a WebP master truncated to %s of its length',
    async (fraction) => {
      // A truncated WebP is refused already at its header, before any decode.
      const webp = await sharp(await syntheticMaster(600, 400))
        .webp()
        .toBuffer();
      expect(
        await code(
          processMaster(
            webp.subarray(0, Math.floor(webp.length * fraction)),
            rightsRecord({ sourceFile: 'masters/test-shape.webp' }),
          ),
        ),
      ).toBe('input-unreadable');
    },
  );

  it('refuses SVG, GIF and animated masters before producing a variant', async () => {
    const { SVG_MASTER, syntheticAnimatedWebp, syntheticAnimatedPng } =
      await import('./support.ts');
    const gif = await sharp(await syntheticMaster(300, 200))
      .gif()
      .toBuffer();
    expect(
      await code(
        processMaster(
          SVG_MASTER,
          rightsRecord({ sourceFile: 'masters/test-shape.png' }),
        ),
      ),
    ).toBe('input-unsupported-format');
    expect(
      await code(
        processMaster(
          gif,
          rightsRecord({ sourceFile: 'masters/test-shape.png' }),
        ),
      ),
    ).toBe('input-unsupported-format');
    expect(
      await code(
        processMaster(
          await syntheticAnimatedWebp(),
          rightsRecord({ sourceFile: 'masters/test-shape.webp' }),
        ),
      ),
    ).toBe('input-animated');
    expect(
      await code(processMaster(await syntheticAnimatedPng(), rightsRecord())),
    ).toBe('input-animated');
  });

  it('applies the decoded pixel limit and the byte limit it is given', async () => {
    const png = await syntheticMaster(400, 300);
    expect(
      await code(
        processMaster(png, rightsRecord(), {
          maxEncodedBytes: 20 * 1024 * 1024,
          maxPixels: 400 * 300 - 1,
        }),
      ),
    ).toBe('input-too-many-pixels');
    expect(
      await code(
        processMaster(png, rightsRecord(), {
          maxEncodedBytes: png.length - 1,
          maxPixels: 40_000_000,
        }),
      ),
    ).toBe('input-too-large');
    await expect(
      processMaster(png, rightsRecord(), {
        maxEncodedBytes: png.length,
        maxPixels: 400 * 300,
      }),
    ).resolves.toMatchObject({ sourceWidth: 400, sourceHeight: 300 });
  });
});
