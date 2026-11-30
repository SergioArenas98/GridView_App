import { mkdir, readFile, rename, writeFile } from 'node:fs/promises';
import { dirname, isAbsolute, join, relative, resolve } from 'node:path';

// The private operator workspace (ADR 0032 D10). It lives outside Git: masters,
// acquisition inventories, review output and drafts never enter the
// repository. Layout:
//
//   <workspace>/
//     identity/<season>.json                    GridView identity snapshot
//     <source>/<season>/discovery.json          stage 1-2: candidates
//     <source>/<season>/mapping.json            stage 3: proposals + decisions
//     <source>/<season>/review.json             validation + fallback findings
//     masters/<source>/<season>/<kind>/<file>   originals (the --masters root)
//     fallbacks/<source>/<season>/<file>        the source's generic images
//     provenance.json                           one record per downloaded URL
//     drafts/media-rights.<source>-<season>.json  pending rights records
//     drafts/catalog-<season>.<source>.json     catalog associations draft
//     out/                                      publication CLI output

export class Workspace {
  readonly root: string;

  constructor(root: string, repoRoot: string) {
    this.root = resolve(root);
    const inside = relative(resolve(repoRoot), this.root);
    if (inside === '' || (!inside.startsWith('..') && !isAbsolute(inside))) {
      throw new Error(
        `The workspace ${this.root} is inside the repository. Masters must stay outside Git; choose a directory elsewhere.`,
      );
    }
  }

  identity(season: number): string {
    return join(this.root, 'identity', `${season}.json`);
  }

  stage(
    source: string,
    season: number,
    name: 'discovery' | 'mapping' | 'review',
  ): string {
    return join(this.root, source, String(season), `${name}.json`);
  }

  get masters(): string {
    return join(this.root, 'masters');
  }

  /// The masters-root-relative path for a downloaded original.
  masterFile(
    source: string,
    season: number,
    kind: string,
    sourceKey: string,
  ): string {
    return `${source}/${season}/${kind}/${sourceKey.split('/').at(-1)}.png`;
  }

  fallbackFile(source: string, season: number, sourceKey: string): string {
    return join(
      this.root,
      'fallbacks',
      source,
      String(season),
      `${sourceKey.split('/').at(-1)}.png`,
    );
  }

  get provenance(): string {
    return join(this.root, 'provenance.json');
  }

  draft(name: string): string {
    return join(this.root, 'drafts', name);
  }
}

export async function readJson<T>(path: string, fallback?: T): Promise<T> {
  let text: string;
  try {
    text = await readFile(path, 'utf8');
  } catch (error: unknown) {
    if (
      fallback !== undefined &&
      (error as { code?: string }).code === 'ENOENT'
    )
      return fallback;
    throw error;
  }
  return JSON.parse(text) as T;
}

/// Writes [value] as JSON through a temporary file and a rename, so a crash
/// never leaves a half-written inventory.
export async function writeJson(path: string, value: unknown): Promise<void> {
  await writeBytes(
    path,
    Buffer.from(`${JSON.stringify(value, null, 2)}\n`, 'utf8'),
  );
}

export async function writeBytes(path: string, bytes: Buffer): Promise<void> {
  await mkdir(dirname(path), { recursive: true });
  const temp = `${path}.part`;
  await writeFile(temp, bytes);
  await rename(temp, path);
}
