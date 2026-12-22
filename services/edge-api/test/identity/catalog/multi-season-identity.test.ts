/**
 * The multi-season refactor leaves every 2026 output byte-identical.
 *
 * Each digest is the SHA-256 of the canonical JSON of one output, recorded
 * from the single-season code at origin/master 271ef8eb (PR #148) before the
 * refactor: the seed prepared from the published files (snapshot, sources and
 * every hash inside), the bundled repository context, the provider mapping
 * documents, the event display names, the season metadata and the published
 * source layout. A changed digest means the 2026 catalog changed.
 */

import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';

import { describe, expect, it } from 'vitest';

import { canonicalJson } from '../../../src/ingest/canonical-json';
import { bundledIdentityContent } from '../../../src/identity/catalog/bundled-context';
import { prepareSeed } from '../../../src/identity/catalog/seed';
import { publishedSourceSpec } from '../../../src/identity/catalog/source-layouts';
import { curatedEventNames } from '../../../src/providers/jolpica/curated-events';
import { curatedMappingDocuments } from '../../../src/providers/mappings';
import {
  curatedSeasonMetadata,
  curatedSeasons,
} from '../../../src/sync/coordinated/outcome/metadata';
import { publishedCorpus } from './published-corpus';

const digest = (value: unknown) =>
  createHash('sha256')
    .update(canonicalJson(value as never))
    .digest('hex');

const before = {
  seed: 'abea216eaad69a0e141122676a67d76029ec04f59076e33040219599fba3a6df',
  bundledSources:
    '5625915ee7dfb5c9385c9bcc750decf9b6b48dcb991e60fe43ba8f870e9e6170',
  bundledProjection:
    'c5ec050e21f50a2e64ccc9d3be50ad0e61fb17c5713580b34749333672416e8c',
  mappings: '6f778fd89b9842e1906e2ec9eb27cf65f6998a53554a6d5c2d0f8ad77c278c61',
  eventNames:
    '11da2f07149bcf968d8155602456342aa8d20aded744fa474f5479a0df492587',
  metadata: 'f41ba5e58191c685477260687c227d52142ed14ac0d5a0f381c924da3522e46d',
  spec: '081a497352a8ffe74db9a8ef278b71b5d26c544b58bf3fcf1c166d8f2b14c1dc',
};

describe('2026 output after the multi-season refactor', () => {
  it('is byte-identical to the single-season code', async () => {
    const bundled = bundledIdentityContent();
    expect({
      seed: digest(await prepareSeed(publishedCorpus())),
      bundledSources: digest(bundled.sourceDocuments),
      bundledProjection: digest(bundled.projectionInput),
      mappings: digest(curatedMappingDocuments()),
      eventNames: digest([...curatedEventNames()]),
      metadata: digest([curatedSeasons(), curatedSeasonMetadata(2026)]),
      spec: digest(publishedSourceSpec),
    }).toEqual(before);
  });

  it('keeps the published layout equal to source-spec.json, which the corpus scripts read', () => {
    const file = JSON.parse(
      readFileSync(
        join(__dirname, '../../../src/identity/catalog/source-spec.json'),
        'utf8',
      ),
    ) as Record<string, string>;
    expect({ ...publishedSourceSpec }).toEqual(file);
  });

  it('names the 2026 event display names explicitly and by default', () => {
    expect([...curatedEventNames(2026)]).toEqual([...curatedEventNames()]);
  });
});
