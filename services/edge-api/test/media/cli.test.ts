import { execFile } from 'node:child_process';
import {
  mkdir,
  mkdtemp,
  readFile,
  rm,
  stat,
  writeFile,
} from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { afterEach, beforeEach, describe, expect, it } from 'vitest';

import { SVG_MASTER, rightsRecord, syntheticMaster } from './support.ts';

const here = dirname(fileURLToPath(import.meta.url));
const cli = resolve(here, '..', '..', 'scripts', 'media', 'cli.ts');

let root: string;

beforeEach(async () => {
  root = await mkdtemp(join(tmpdir(), 'gridview-media-cli-'));
});

afterEach(async () => {
  await rm(root, { recursive: true, force: true });
});

/// Runs the real CLI exactly as `npm run media:dry-run` does, from [cwd].
function dryRun(
  args: readonly string[],
  cwd: string,
): Promise<{ code: number; stdout: string; stderr: string }> {
  return new Promise((done) => {
    execFile(
      process.execPath,
      [
        '--experimental-strip-types',
        '--no-warnings',
        cli,
        'dry-run',
        '--base-url',
        'https://media.gridview.invalid',
        ...args,
      ],
      { cwd, timeout: 60_000 },
      (error, stdout, stderr) => {
        done({
          code: error ? ((error as { code?: number }).code ?? 1) : 0,
          stdout,
          stderr,
        });
      },
    );
  });
}

async function writeRegister(dir: string, assets: unknown[]) {
  await mkdir(join(dir, 'masters'), { recursive: true });
  const path = join(dir, 'media-rights.json');
  await writeFile(
    path,
    JSON.stringify({ kind: 'media-rights', status: 'mock', assets }),
  );
  return path;
}

describe('media CLI dry-run', () => {
  it('resolves masters relative to the register, from any working directory', async () => {
    const inventory = join(root, 'inventory');
    const registerPath = await writeRegister(inventory, [rightsRecord()]);
    await writeFile(
      join(inventory, 'masters', 'test-shape.png'),
      await syntheticMaster(600, 400),
    );
    const elsewhere = join(root, 'elsewhere');
    await mkdir(elsewhere);
    const out = join(root, 'out');

    const result = await dryRun(
      ['--register', registerPath, '--out', out],
      elsewhere,
    );
    expect(result.stderr).toBe('');
    expect(result.code).toBe(0);
    const manifest = JSON.parse(
      await readFile(join(out, 'media-manifest.json'), 'utf8'),
    ) as {
      assets: { id: string; variants: Record<string, { url: string }> }[];
    };
    expect(manifest.assets.map((a) => a.id)).toEqual([
      'test-shape-portrait-v1',
    ]);
    expect(manifest.assets[0]!.variants.card!.url).toBe(
      'https://media.gridview.invalid/media/drivers/test-shape/test-shape-portrait-v1/v1/card.webp',
    );
  }, 90_000);

  it('reads masters from an external --masters root and enforces sourceSha256', async () => {
    const master = await syntheticMaster(600, 400);
    const { createHash } = await import('node:crypto');
    const sha = createHash('sha256').update(master).digest('hex');
    const workspace = join(root, 'workspace', 'masters');
    await mkdir(join(workspace, 'synthetic'), { recursive: true });
    await writeFile(join(workspace, 'synthetic', 'shape.png'), master);
    const record = { ...rightsRecord(), sourceFile: 'synthetic/shape.png' };

    const pinned = await writeRegister(join(root, 'pinned'), [
      { ...record, sourceSha256: sha },
    ]);
    const ok = await dryRun(
      [
        '--register',
        pinned,
        '--masters',
        workspace,
        '--out',
        join(root, 'out'),
      ],
      root,
    );
    expect(ok.stderr).toBe('');
    expect(ok.code).toBe(0);

    const unpinned = await writeRegister(join(root, 'unpinned'), [record]);
    const refused = await dryRun(
      [
        '--register',
        unpinned,
        '--masters',
        workspace,
        '--out',
        join(root, 'out2'),
      ],
      root,
    );
    expect(refused.code).toBe(1);
    expect(refused.stderr).toContain('source-sha256-missing');
  }, 90_000);

  it('refuses a malformed register before processing or writing anything', async () => {
    const inventory = join(root, 'inventory');
    await mkdir(inventory, { recursive: true });
    const registerPath = join(inventory, 'media-rights.json');
    await writeFile(
      registerPath,
      JSON.stringify({ kind: 'media-rights', status: 'mock' }),
    );
    const out = join(root, 'out');

    const result = await dryRun(
      ['--register', registerPath, '--out', out],
      root,
    );
    expect(result.code).toBe(1);
    expect(result.stderr).toMatch(/media rights register/i);
    expect(result.stderr).toMatch(/assets/);
    await expect(stat(out)).rejects.toThrow();
  }, 90_000);

  it('refuses a master whose content is not the image it claims to be', async () => {
    const inventory = join(root, 'inventory');
    const registerPath = await writeRegister(inventory, [rightsRecord()]);
    await writeFile(join(inventory, 'masters', 'test-shape.png'), SVG_MASTER);
    const out = join(root, 'out');

    const result = await dryRun(
      ['--register', registerPath, '--out', out],
      root,
    );
    expect(result.code).toBe(1);
    expect(result.stderr).toMatch(
      /REFUSED test-shape-portrait-v1: source-master-invalid/,
    );
    const manifest = JSON.parse(
      await readFile(join(out, 'media-manifest.json'), 'utf8'),
    ) as { assets: unknown[] };
    expect(manifest.assets).toEqual([]);
  }, 90_000);

  it('keeps the empty production register a successful, empty dry-run', async () => {
    const out = join(root, 'out');
    const result = await dryRun(['--out', out], root);
    expect(result.code).toBe(0);
    expect(
      JSON.parse(await readFile(join(out, 'media-manifest.json'), 'utf8')),
    ).toEqual({ assets: [] });
    expect(
      JSON.parse(await readFile(join(out, 'object-inventory.json'), 'utf8')),
    ).toEqual([]);
  }, 90_000);
});
