import { mkdir, mkdtemp, rm, symlink, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { afterEach, beforeEach, describe, expect, it } from 'vitest';

import { MediaProcessingError } from '../../scripts/media/errors.ts';
import {
  readSourceMaster,
  resolveSourceMaster,
  sourceMasterAccess,
} from '../../scripts/media/source-files.ts';
import { SVG_MASTER, syntheticMaster } from './support.ts';

const policy = { maxEncodedBytes: 4096, maxPixels: 40_000_000 };

let root: string;
let registerPath: string;

beforeEach(async () => {
  // Each test owns one temporary root and removes it afterwards.
  root = await mkdtemp(join(tmpdir(), 'gridview-media-source-'));
  await mkdir(join(root, 'inventory', 'masters'), { recursive: true });
  registerPath = join(root, 'inventory', 'media-rights.json');
});

afterEach(async () => {
  await rm(root, { recursive: true, force: true });
});

async function refusal(promise: Promise<unknown>): Promise<string> {
  try {
    await promise;
  } catch (error) {
    expect(error).toBeInstanceOf(MediaProcessingError);
    return (error as MediaProcessingError).code;
  }
  throw new Error('expected a refusal');
}

describe('source master resolution', () => {
  it('resolves a source path relative to the register file, not the working directory', () => {
    expect(resolveSourceMaster(registerPath, 'masters/a.png')).toBe(
      join(root, 'inventory', 'masters', 'a.png'),
    );
    expect(resolveSourceMaster(registerPath, 'a.png')).toBe(
      join(root, 'inventory', 'a.png'),
    );
  });

  it.each(['../a.png', '/a.png', 'C:/a.png', 'masters\\a.png', './a.png'])(
    'refuses to resolve the unsafe source path %j',
    (sourceFile) => {
      expect(() => resolveSourceMaster(registerPath, sourceFile)).toThrow(
        /sourceFile/,
      );
    },
  );
});

describe('bounded source master reading', () => {
  it('reads a master within the limit', async () => {
    const png = await syntheticMaster(20, 20);
    const path = join(root, 'inventory', 'masters', 'a.png');
    await writeFile(path, png);
    expect(
      (await readSourceMaster(path, policy.maxEncodedBytes)).equals(png),
    ).toBe(true);
  });

  it('refuses a file over the limit without buffering it', async () => {
    const path = join(root, 'inventory', 'masters', 'big.png');
    await writeFile(path, Buffer.alloc(policy.maxEncodedBytes + 1, 1));
    expect(await refusal(readSourceMaster(path, policy.maxEncodedBytes))).toBe(
      'input-too-large',
    );
  });

  it('accepts exactly the limit', async () => {
    const path = join(root, 'inventory', 'masters', 'edge.png');
    await writeFile(path, Buffer.alloc(policy.maxEncodedBytes, 1));
    expect(
      (await readSourceMaster(path, policy.maxEncodedBytes)).byteLength,
    ).toBe(policy.maxEncodedBytes);
  });

  it('refuses an empty file, a directory and a missing file', async () => {
    const empty = join(root, 'inventory', 'masters', 'empty.png');
    await writeFile(empty, Buffer.alloc(0));
    expect(await refusal(readSourceMaster(empty, policy.maxEncodedBytes))).toBe(
      'input-empty',
    );
    expect(
      await refusal(readSourceMaster(join(root, 'inventory', 'masters'), 4096)),
    ).toBe('source-not-regular-file');
    expect(await refusal(readSourceMaster(join(root, 'nope.png'), 4096))).toBe(
      'source-missing',
    );
  });

  it('refuses a symbolic link rather than following it', async (context) => {
    const target = join(root, 'outside.png');
    await writeFile(target, await syntheticMaster(20, 20));
    const link = join(root, 'inventory', 'masters', 'link.png');
    try {
      await symlink(target, link);
    } catch {
      // Creating symbolic links needs a privilege Windows does not grant by
      // default; the guard is still exercised wherever links can be made.
      context.skip();
    }
    expect(await refusal(readSourceMaster(link, 4096))).toBe(
      'source-not-regular-file',
    );
  });
});

describe('source master probe (rights gate input)', () => {
  it('reports a missing master as missing', async () => {
    const { probe } = sourceMasterAccess(registerPath, policy);
    expect(await probe('masters/absent.png')).toEqual({
      exists: false,
      valid: false,
    });
  });

  it('reports a supported master whose content matches its name as valid', async () => {
    await writeFile(
      join(root, 'inventory', 'masters', 'a.png'),
      await syntheticMaster(20, 20),
    );
    const { probe } = sourceMasterAccess(registerPath, policy);
    expect(await probe('masters/a.png')).toEqual({ exists: true, valid: true });
  });

  it.each([
    ['SVG named .png', 'a.png', () => Promise.resolve(SVG_MASTER)],
    ['PNG named .jpg', 'a.jpg', () => syntheticMaster(20, 20)],
    ['an empty file', 'a.png', () => Promise.resolve(Buffer.alloc(0))],
    [
      'a file over the byte limit',
      'a.png',
      () => Promise.resolve(Buffer.alloc(policy.maxEncodedBytes + 1, 0x89)),
    ],
  ])('reports %s as present but invalid', async (_label, name, bytes) => {
    await writeFile(join(root, 'inventory', 'masters', name), await bytes());
    const { probe } = sourceMasterAccess(registerPath, policy);
    expect(await probe(`masters/${name}`)).toEqual({
      exists: true,
      valid: false,
    });
  });

  it('reads masters through the same register-relative resolution', async () => {
    const png = await syntheticMaster(20, 20);
    await writeFile(join(root, 'inventory', 'masters', 'a.png'), png);
    const { read } = sourceMasterAccess(registerPath, policy);
    expect((await read('masters/a.png')).equals(png)).toBe(true);
  });

  it('refuses a master reached through a linked directory outside the register', async (context) => {
    // A junction (Windows, no privilege needed) or a directory symlink used as
    // an intermediate path component: lexically inside, really outside.
    const outside = join(root, 'outside');
    await mkdir(outside);
    await writeFile(join(outside, 'a.png'), await syntheticMaster(20, 20));
    try {
      await symlink(
        outside,
        join(root, 'inventory', 'linked'),
        process.platform === 'win32' ? 'junction' : 'dir',
      );
    } catch {
      context.skip();
    }
    const { probe, read } = sourceMasterAccess(registerPath, policy);
    expect(await probe('linked/a.png')).toEqual({
      exists: true,
      valid: false,
    });
    expect(await refusal(read('linked/a.png'))).toBe('source-outside-register');
  });
});
