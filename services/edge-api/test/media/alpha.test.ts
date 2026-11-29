import sharp from 'sharp';
import { describe, expect, it } from 'vitest';

import { processMaster } from '../../scripts/media/process.ts';
import {
  alphaAt,
  rightsRecord,
  syntheticAlphaMaster,
  syntheticMaster,
} from './support.ts';

/// Decoded RGBA pixels of one variant, plus a sampler by horizontal fraction
/// along the middle row.
async function decoded(bytes: Buffer) {
  const meta = await sharp(bytes).metadata();
  const { data, info } = await sharp(bytes)
    .ensureAlpha()
    .raw()
    .toBuffer({ resolveWithObject: true });
  const y = Math.floor(info.height / 2);
  const at = (f: number) => {
    const x = Math.min(info.width - 1, Math.floor(f * info.width));
    const o = (y * info.width + x) * 4;
    return { r: data[o]!, g: data[o + 1]!, b: data[o + 2]!, a: data[o + 3]! };
  };
  return { meta, info, data, at };
}

const MASTERS = ['png', 'webp'] as const;
const OUTPUTS = [
  ['portrait', 'webp'],
  ['logo', 'png'],
] as const;

describe('alpha preservation', () => {
  for (const masterFormat of MASTERS) {
    for (const [category, outputFormat] of OUTPUTS) {
      it(`keeps transparency from a ${masterFormat} master in every ${outputFormat} variant`, async () => {
        const source = await syntheticAlphaMaster(1600, 800, masterFormat);
        const asset = await processMaster(
          source,
          rightsRecord({
            category,
            sourceFile: `masters/test-shape.${masterFormat}`,
          }),
        );
        expect(asset.format).toBe(outputFormat);
        expect(asset.variants.map((v) => v.slot)).toEqual([
          'thumbnail',
          'card',
          'detail',
          'hero',
        ]);
        for (const variant of asset.variants) {
          const { meta, at } = await decoded(variant.bytes);
          expect(meta.format).toBe(outputFormat);
          // The channel survives encoding, not just the values below.
          expect(meta.hasAlpha, variant.slot).toBe(true);
          expect(meta.channels, variant.slot).toBe(4);

          // Band centres are far from any edge at every variant size.
          expect(at(0.125).a, `${variant.slot} transparent`).toBe(0);
          expect(at(0.875).a, `${variant.slot} opaque`).toBe(255);
          const half = at(0.375);
          expect(
            Math.abs(half.a - 128),
            `${variant.slot} half alpha ${half.a}`,
          ).toBeLessThanOrEqual(2);
          // A semi-transparent pixel keeps its colour rather than being
          // darkened by premultiplication without un-premultiplication, which
          // would leave red near 100 (200 x 0.5). Lossy WebP at quality 82
          // legitimately drifts a little: 14 was observed at thumbnail size, so
          // allow 32 - far from the ~100 that regression produces. This does
          // NOT test colour bleeding from hidden transparent pixels at an edge:
          // that shifts colour by about as much as lossy WebP's own noise.
          expect(
            Math.abs(half.r - 200),
            `${variant.slot} half red ${half.r}`,
          ).toBeLessThanOrEqual(32);

          // The soft edge stays soft: rising, with genuine intermediate values.
          const ramp = [0.53, 0.58, 0.625, 0.67, 0.72].map((f) => at(f).a);
          for (let i = 1; i < ramp.length; i++) {
            expect(
              ramp[i]!,
              `${variant.slot} ramp ${ramp}`,
            ).toBeGreaterThanOrEqual(ramp[i - 1]!);
          }
          expect(ramp[0]!).toBeGreaterThan(0);
          expect(ramp.at(-1)!).toBeLessThan(255);
          const mid = at(0.625).a;
          expect(
            Math.abs(mid - alphaAt(0.625)),
            `${variant.slot} ramp midpoint ${mid}`,
          ).toBeLessThanOrEqual(8);
        }
      });
    }
  }

  it('keeps an opaque master opaque and valid', async () => {
    for (const [category, outputFormat] of OUTPUTS) {
      const asset = await processMaster(
        await syntheticMaster(1000, 600),
        rightsRecord({ category }),
      );
      for (const variant of asset.variants) {
        const { meta, data } = await decoded(variant.bytes);
        expect(meta.format).toBe(outputFormat);
        for (let i = 3; i < data.length; i += 4) {
          if (data[i] !== 255) {
            throw new Error(`${variant.slot}: alpha ${data[i]} at byte ${i}`);
          }
        }
      }
    }
  });

  it('processes a transparent master deterministically', async () => {
    const source = await syntheticAlphaMaster(1600, 800, 'png');
    const record = rightsRecord({ sourceFile: 'masters/test-shape.png' });
    const first = await processMaster(source, record);
    const second = await processMaster(source, record);
    expect(second.variants.map((v) => v.contentHash)).toEqual(
      first.variants.map((v) => v.contentHash),
    );
  });
});
