/**
 * ADR 0033 D2, point 1: the repository check that keeps mock development
 * data out of the published identity set.
 *
 * - Every source the catalog seals carries its pinned status. Until the
 *   curated-content change (ADR 0033 step 5) the published files keep the
 *   values and statuses they had as mock files; that change deletes
 *   `preCurationStatus` below, after which every published source must be
 *   `curated`. No `*.mock.json` file may ever claim `curated`.
 * - No published-path module reaches a `*.mock.json` or `*.development.json`
 *   file, proven on the module graph esbuild builds for the deployed bundle
 *   (ADR 0022 A9). Inside the Worker, only the mock provider imports mock
 *   content, and only `PROVIDER_MODE = "mock"` builds it.
 */
import { readFileSync, readdirSync } from 'node:fs';
import { dirname, join, relative, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { build, type Metafile } from 'esbuild';
import { beforeAll, describe, expect, it } from 'vitest';
import {
  legacySourceSpec,
  publishedSourceSpec,
} from '../../../src/identity/catalog/source-layouts';
import { curatedStatus } from '../../../src/identity/catalog/published-content';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '../../..');
const repository = resolve(root, '../..');

/**
 * Today's statuses of the published files, copied unchanged from the mock
 * and development files they replace. The season display names (ADR 0033
 * D6) are new and start as `development`. The curated-content PR deletes
 * this map; nothing else may be added to it.
 */
const preCurationStatus: Readonly<Record<string, string>> = {
  'content/registries/drivers.json': 'mock',
  'content/registries/constructors.json': 'mock',
  'content/registries/circuits.json': 'mock',
  'content/seasons/2026/driver-entries.json': 'mock',
  'content/seasons/2026/constructor-entries.json': 'mock',
  'content/registries/events.json': 'development',
  'content/seasons/2026/provider-mappings.json': 'development',
  'content/seasons/2026/provider-evidence.json': 'development',
  'content/seasons/2026/season-metadata.json': 'development',
  'content/seasons/2026/event-display-names.json': 'development',
};
const requiredStatus = (path: string) =>
  preCurationStatus[path] ?? curatedStatus;
const statusOf = (path: string) =>
  (
    JSON.parse(readFileSync(join(repository, path), 'utf8')) as {
      status?: unknown;
    }
  ).status;

/** The modules that build, seal or publish the identity set. */
const publishedEntryPoints = [
  // Coordinated observation and its Jolpica adapter.
  'src/sync/coordinated/composition.ts',
  'src/providers/jolpica/index.ts',
  'src/providers/mappings/index.ts',
  'src/sync/coordinated/outcome/metadata.ts',
  // The catalog: bundled sources, runtime pins, seed and base import.
  'src/identity/catalog/bundled-context.ts',
  'src/identity/catalog/run-context.ts',
  'src/identity/catalog/seed.ts',
  'src/identity/catalog/admin-workflow.ts',
  'src/identity/durable-object.ts',
  'src/admin/identity/service.ts',
  // Season-batch ingest and its offline generator.
  'src/ingest/service.ts',
  'scripts/season-batch/generate.ts',
];
const unpublishedContent = /\.(mock|development)\.json$/;
const contentPath = (input: string) =>
  relative(repository, resolve(root, input)).replaceAll('\\', '/');

async function moduleGraph(entryPoints: readonly string[]): Promise<Metafile> {
  const result = await build({
    absWorkingDir: root,
    entryPoints: [...entryPoints],
    bundle: true,
    write: false,
    metafile: true,
    format: 'esm',
    target: 'es2024',
    supported: { 'import-source': true },
    loader: { '.js': 'jsx', '.mjs': 'jsx', '.cjs': 'jsx' },
    conditions: ['workerd', 'worker', 'browser'],
    external: ['__STATIC_CONTENT_MANIFEST'],
    // Node built-ins of the offline generator; never content.
    platform: 'neutral',
    mainFields: ['module', 'main'],
    packages: 'external',
    outdir: 'published-content-graph',
    logLevel: 'silent',
  });
  return result.metafile;
}

let published: Metafile, worker: Metafile;
beforeAll(async () => {
  [published, worker] = await Promise.all([
    moduleGraph(publishedEntryPoints),
    moduleGraph(['src/index.ts']),
  ]);
}, 60_000);

describe('ADR 0033 D2 repository check', () => {
  it('pins every sealed source to its status, with no new exception', () => {
    expect(Object.keys(preCurationStatus).sort()).toEqual(
      Object.keys(publishedSourceSpec).sort(),
    );
    for (const path of Object.keys(publishedSourceSpec)) {
      expect(path).not.toMatch(unpublishedContent);
      expect(statusOf(path), path).toBe(requiredStatus(path));
    }
  });

  it('never marks a mock or development file curated', () => {
    const files = readdirSync(join(repository, 'content'), {
      recursive: true,
      encoding: 'utf8',
    })
      .map((p) => 'content/' + p.replaceAll('\\', '/'))
      .filter((p) => unpublishedContent.test(p));
    expect(files).toContain('content/registries/drivers.mock.json');
    for (const path of files) expect(statusOf(path), path).not.toBe('curated');
  });

  it('keeps the historical layout only as sealed history', () => {
    // Revisions sealed before ADR 0033 (R0, P0, R2) name the mock and
    // development files; each has a published counterpart except the mock
    // overrides, which leave the published set.
    const legacy = Object.keys(legacySourceSpec);
    for (const path of legacy) expect(path).toMatch(unpublishedContent);
    expect(
      legacy
        .map((p) => p.replace(unpublishedContent, '.json'))
        .filter((p) => !(p in publishedSourceSpec)),
    ).toEqual(['content/seasons/2026/overrides.json']);
  });

  it('reaches every published source and no mock or development file from the published paths', () => {
    const content = Object.keys(published.inputs)
      .filter((input) => input.endsWith('.json'))
      .map(contentPath);
    // Non-vacuous: the graph really contains the sealed sources.
    for (const path of Object.keys(publishedSourceSpec))
      expect(content, path).toContain(path);
    expect(content.filter((p) => unpublishedContent.test(p))).toEqual([]);
    expect(
      Object.keys(published.inputs).filter((p) => p.includes('providers/mock')),
    ).toEqual([]);
  });

  it('lets only the mock provider import mock content in the Worker, and only the factory reach it', () => {
    const importers = new Map<string, string[]>();
    for (const [file, input] of Object.entries(worker.inputs))
      for (const edge of input.imports)
        importers.set(edge.path, [...(importers.get(edge.path) ?? []), file]);
    const mockContent = [...importers.keys()].filter((p) =>
      unpublishedContent.test(p),
    );
    expect(mockContent.length).toBeGreaterThan(0);
    for (const path of mockContent)
      expect(importers.get(path), path).toEqual([
        'src/providers/mock/mock-provider.ts',
      ]);
    expect(importers.get('src/providers/mock/mock-provider.ts')).toEqual([
      'src/providers/factory.ts',
    ]);
    // The factory builds it only for `PROVIDER_MODE = "mock"`, which
    // production refuses and staging does not commit.
    expect(
      readFileSync(join(root, 'src/providers/factory.ts'), 'utf8'),
    ).toMatch(/if \(config\.providerMode !== 'mock'\) return null;/);
  });
});
