// Validates every curated-content file against its JSON Schema 2020-12
// schema. Reports the file, instance path and failing schema path.
//
// ADR 0033 D1: the published identity set (files without a `.mock` suffix)
// and the mock development files that back the mock provider and tests are
// separate document sets. Each is validated on its own; a mock file is never
// merged into the published set, so the two may diverge freely.
//
// Usage: node scripts/validate-content.mjs

import { readFileSync, readdirSync, statSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join, relative, sep } from 'node:path';
import Ajv2020 from 'ajv/dist/2020.js';
import addFormats from 'ajv-formats';

import { heading, printAjvErrors, summarize } from './lib/report.mjs';
import { validateAttributionDocument } from './lib/attribution-rules.mjs';
import { validateDriverSeasonEntries } from './lib/driver-entry-rules.mjs';
import {
  locateDescriptorSource,
  validateCatalogFiles,
  validateDescriptorSource,
} from './lib/media-content-rules.mjs';
import {
  validateEvidenceCoverage,
  validateMappingDocument,
  validateRegistryDocumentSet,
  validateSeasonalDocumentSet,
} from './lib/provider-mapping-rules.mjs';

const here = dirname(fileURLToPath(import.meta.url));
const repoRoot = join(here, '..', '..', '..');
const contentDir = join(repoRoot, 'content');
const schemasDir = join(contentDir, 'schemas');

const ajv = new Ajv2020({ allErrors: true, strict: false });
addFormats(ajv);

// Load and register every schema (each carries its own $id).
for (const file of readdirSync(schemasDir)) {
  if (!file.endsWith('.schema.json')) continue;
  ajv.addSchema(JSON.parse(readFileSync(join(schemasDir, file), 'utf8')));
}

// The `kind` discriminator in each content file selects its schema.
const kindToSchemaId = {
  'driver-registry':
    'https://gridview.local/schemas/driver-registry.schema.json',
  'constructor-registry':
    'https://gridview.local/schemas/constructor-registry.schema.json',
  'circuit-registry':
    'https://gridview.local/schemas/circuit-registry.schema.json',
  'event-registry': 'https://gridview.local/schemas/event-registry.schema.json',
  'driver-season-entries':
    'https://gridview.local/schemas/driver-season-entries.schema.json',
  'constructor-season-entries':
    'https://gridview.local/schemas/constructor-season-entries.schema.json',
  'media-assets': 'https://gridview.local/schemas/media-assets.schema.json',
  'media-rights': 'https://gridview.local/schemas/media-rights.schema.json',
  'media-catalog': 'https://gridview.local/schemas/media-catalog.schema.json',
  'provider-mappings':
    'https://gridview.local/schemas/provider-mappings.schema.json',
  'provider-evidence':
    'https://gridview.local/schemas/provider-evidence.schema.json',
  overrides: 'https://gridview.local/schemas/overrides.schema.json',
  'data-source-attribution':
    'https://gridview.local/schemas/data-source-attribution.schema.json',
  'season-metadata':
    'https://gridview.local/schemas/season-metadata.schema.json',
  'event-display-names':
    'https://gridview.local/schemas/event-display-names.schema.json',
};

function collectJsonFiles(dir) {
  const out = [];
  for (const name of readdirSync(dir)) {
    const full = join(dir, name);
    if (statSync(full).isDirectory()) {
      out.push(...collectJsonFiles(full));
    } else if (name.endsWith('.json')) {
      out.push(full);
    }
  }
  return out;
}

// Content files are every JSON under content/ except the schemas themselves.
const files = collectJsonFiles(contentDir).filter(
  (p) => !p.includes(`${sep}schemas${sep}`),
);

/** The kinds whose published files form the catalog's source set (ADR 0033 D1). */
const publishedIdentityKinds = new Set([
  'driver-registry',
  'constructor-registry',
  'circuit-registry',
  'event-registry',
  'provider-mappings',
  'provider-evidence',
  'season-metadata',
  'driver-season-entries',
  'constructor-season-entries',
  'event-display-names',
]);
const isMockIdentityFile = (label, kind) =>
  label.endsWith('.mock.json') && publishedIdentityKinds.has(kind);
/** Registry identities staged for a later season: no published source. */
const isStagedRegistryFile = (label, kind) =>
  label.endsWith('.development.json') && kind.endsWith('-registry');

heading('curated content');
let failures = 0;
/** Structurally valid documents, kept for the semantic pass below. */
const parsedByKind = new Map();
/** Structurally valid mock identity documents: their own set (ADR 0033 D1). */
const mockByKind = new Map();
/** Structurally valid staged registries: checked against the published ids. */
const stagedByKind = new Map();
for (const file of files) {
  const label = relative(repoRoot, file);
  const raw = JSON.parse(readFileSync(file, 'utf8'));
  const kind = raw.kind;
  const schemaId = kindToSchemaId[kind];
  if (!schemaId) {
    console.error(`FAIL ${label}`);
    console.error(
      `  - (root) unknown or missing "kind": ${JSON.stringify(kind)}`,
    );
    failures += 1;
    continue;
  }
  const validate = ajv.getSchema(schemaId);
  // `$schema` is an editor hint, not domain data; schemas forbid extra keys.
  const data = { ...raw };
  delete data.$schema;
  if (validate(data)) {
    console.log(`ok   ${label}  (${kind})`);
    const set = isMockIdentityFile(label, kind)
      ? mockByKind
      : isStagedRegistryFile(label, kind)
        ? stagedByKind
        : parsedByKind;
    if (!set.has(kind)) set.set(kind, []);
    set.get(kind).push({ label, data });
  } else {
    printAjvErrors(label, validate.errors);
    failures += 1;
  }
}

// ---------------------------------------------------------------------------
// Semantic pass.
//
// JSON Schema cannot express composite-key uniqueness, target existence in
// another file, or coverage of the approved evidence corpus. Those rules live
// in ./lib/provider-mapping-rules.mjs and are applied here so there is still
// exactly one content-validation command.
// ---------------------------------------------------------------------------

heading('provider mapping semantics');

/**
 * Structural problems with the curated registries themselves.
 *
 * Collected rather than printed inline so they gate the dependent passes the
 * same way `validateSeasonalDocumentSet`'s problems already do: when the
 * canonical identity set is undecided, every target check below it is
 * meaningless and would only bury the real cause under a cascade.
 */
const registryProblems = [];

const registryIds = {
  driver: collectIds('driver-registry', 'drivers'),
  constructor: collectIds('constructor-registry', 'constructors'),
  circuit: collectIds('circuit-registry', 'circuits'),
  event: collectIds('event-registry', 'events'),
};

/**
 * Collects the canonical IDs a registry kind owns.
 *
 * The rule itself lives in `./lib/provider-mapping-rules.mjs` so it can be
 * unit tested directly, exactly like the seasonal document-set rule.
 */
function collectIds(kind, arrayKey) {
  const { problems, ids } = validateRegistryDocumentSet(
    kind,
    arrayKey,
    parsedByKind.get(kind) ?? [],
  );
  registryProblems.push(...problems);
  return ids;
}

const mappingDocuments = parsedByKind.get('provider-mappings') ?? [];
const evidenceDocuments = parsedByKind.get('provider-evidence') ?? [];

let semanticChecks = 0;

// One canonical document of each kind per season, paired one-to-one. Checked
// before coverage: a duplicate would otherwise let every document after the
// first bypass the evidence corpus entirely.
const { problems: structureProblems, mappingsBySeason } =
  validateSeasonalDocumentSet(mappingDocuments, evidenceDocuments);

for (const problem of [...registryProblems, ...structureProblems]) {
  semanticChecks += 1;
  failures += 1;
  console.error(`FAIL ${problem.label}`);
  console.error(`  - (root) ${problem.message}`);
}

if (registryProblems.length === 0 && structureProblems.length === 0) {
  for (const { label, data } of mappingDocuments) {
    semanticChecks += 1;
    const problems = validateMappingDocument(data, registryIds);
    if (problems.length === 0) {
      console.log(`ok   ${label}  (${data.mappings.length} mappings)`);
    } else {
      console.error(`FAIL ${label}`);
      for (const problem of problems) console.error(`  - ${problem}`);
      failures += 1;
    }
  }

  for (const { label, data } of evidenceDocuments) {
    semanticChecks += 1;
    // Safe: uniqueness and pairing were proven above, so exactly one mapping
    // document exists for this season.
    const mapping = mappingsBySeason.get(data.season)[0];
    const problems = validateEvidenceCoverage(data, mapping.data);
    if (problems.length === 0) {
      console.log(
        `ok   ${label}  (${data.identities.length} approved identities, ` +
          `${data.acknowledgedUnmapped.length} acknowledged unmapped)`,
      );
    } else {
      console.error(`FAIL ${label}`);
      for (const problem of problems) console.error(`  - ${problem}`);
      failures += 1;
    }
  }
}

if (semanticChecks === 0) {
  console.log('ok   no provider mapping content present');
}

// The mock registries back the mock provider and tests. They are checked as
// their own complete set, never against the published mappings.
heading('mock development registries');
for (const [kind, arrayKey] of [
  ['driver-registry', 'drivers'],
  ['constructor-registry', 'constructors'],
  ['circuit-registry', 'circuits'],
  ['event-registry', 'events'],
]) {
  const documents = mockByKind.get(kind) ?? [];
  if (documents.length === 0) continue;
  semanticChecks += 1;
  const { problems, ids } = validateRegistryDocumentSet(
    kind,
    arrayKey,
    documents,
  );
  if (problems.length === 0) {
    console.log(`ok   ${kind} mock set  (${ids.size} ids)`);
  } else {
    failures += 1;
    for (const problem of problems) {
      console.error(`FAIL ${problem.label}`);
      console.error(`  - (root) ${problem.message}`);
    }
  }
}

// Staged registries hold identities reserved for a later season. They are
// never a mapping target; an id already published would be a second owner.
heading('staged registries');
for (const [kind, arrayKey, entity] of [
  ['driver-registry', 'drivers', 'driver'],
  ['constructor-registry', 'constructors', 'constructor'],
  ['circuit-registry', 'circuits', 'circuit'],
  ['event-registry', 'events', 'event'],
]) {
  const documents = stagedByKind.get(kind) ?? [];
  if (documents.length === 0) continue;
  semanticChecks += 1;
  const { problems, ids } = validateRegistryDocumentSet(
    kind,
    arrayKey,
    documents,
  );
  const messages = problems.map((problem) => problem.message);
  for (const { data } of documents) {
    if (data.status !== 'development')
      messages.push('a staged registry must have status "development"');
  }
  for (const id of ids) {
    if (registryIds[entity].has(id))
      messages.push(`"${id}" is already in the published ${kind}`);
  }
  if (messages.length === 0) {
    console.log(`ok   ${kind} staged set  (${ids.size} ids)`);
  } else {
    failures += 1;
    console.error(`FAIL ${documents[0].label}`);
    for (const message of messages) console.error(`  - ${message}`);
  }
}

// ADR 0026 D7 identity, collection-wide id uniqueness and span consistency for
// every curated driver season entry document.
heading('driver season entry semantics');
for (const { label, data } of [
  ...(parsedByKind.get('driver-season-entries') ?? []),
  ...(mockByKind.get('driver-season-entries') ?? []),
]) {
  semanticChecks += 1;
  const problems = validateDriverSeasonEntries(data);
  if (problems.length === 0) {
    console.log(`ok   ${label}  (${data.entries.length} entries)`);
  } else {
    console.error(`FAIL ${label}`);
    for (const problem of problems) console.error(`  - ${problem}`);
    failures += 1;
  }
}

// Exactly one attribution record, whose version still identifies its content.
heading('data-source attribution');
const attributionDocuments = parsedByKind.get('data-source-attribution') ?? [];
semanticChecks += 1;
if (attributionDocuments.length !== 1) {
  failures += 1;
  console.error(
    `FAIL expected exactly one data-source-attribution record, found ${attributionDocuments.length}`,
  );
} else {
  const { label, data } = attributionDocuments[0];
  const problems = validateAttributionDocument(data);
  if (problems.length === 0) {
    console.log(
      `ok   ${label}  (${data.version}, ${data.sources.length} sources)`,
    );
  } else {
    console.error(`FAIL ${label}`);
    for (const problem of problems) console.error(`  - ${problem}`);
    failures += 1;
  }
}

// At most one curated metadata record per season, stored under that season.
heading('season metadata');
const seasonMetadata = parsedByKind.get('season-metadata') ?? [];
const metadataSeasons = new Set();
for (const { label, data } of seasonMetadata) {
  semanticChecks += 1;
  const expected = ['content', 'seasons', String(data.season)].join('/');
  const problems = [];
  if (!label.split(sep).join('/').startsWith(`${expected}/`)) {
    problems.push(`season ${data.season} must be stored under ${expected}/`);
  }
  if (metadataSeasons.has(data.season)) {
    problems.push(`a second season-metadata record for ${data.season}`);
  }
  metadataSeasons.add(data.season);
  if (problems.length === 0) {
    console.log(`ok   ${label}  (${data.season}, ${data.datasetVersion})`);
  } else {
    console.error(`FAIL ${label}`);
    for (const problem of problems) console.error(`  - ${problem}`);
    failures += 1;
  }
}

// ADR 0033 D4: every curated venue zone is a known IANA name. The schema
// checks its shape; only the time-zone database can check membership.
heading('venue time zones');
for (const { label, data } of parsedByKind.get('circuit-registry') ?? []) {
  semanticChecks += 1;
  const problems = [];
  const zoned = data.circuits.filter(
    (row) => row.timezone !== undefined && row.timezone !== null,
  );
  for (const row of zoned) {
    try {
      new Intl.DateTimeFormat('en-US', { timeZone: row.timezone });
    } catch {
      problems.push(`circuit "${row.id}": unknown IANA time zone`);
    }
  }
  if (problems.length === 0) {
    console.log(`ok   ${label}  (${zoned.length} curated zones)`);
  } else {
    console.error(`FAIL ${label}`);
    for (const problem of problems) console.error(`  - ${problem}`);
    failures += 1;
  }
}

// ADR 0033 D6: one display-name document per season, stored under that
// season, naming exactly the events the season's provider mappings map.
heading('event display names');
const displayNameSeasons = new Set();
for (const { label, data } of parsedByKind.get('event-display-names') ?? []) {
  semanticChecks += 1;
  const expected = ['content', 'seasons', String(data.season)].join('/');
  const problems = [];
  if (!label.split(sep).join('/').startsWith(`${expected}/`)) {
    problems.push(`season ${data.season} must be stored under ${expected}/`);
  }
  if (displayNameSeasons.has(data.season)) {
    problems.push(`a second event-display-names record for ${data.season}`);
  }
  displayNameSeasons.add(data.season);
  const mapped = new Set(
    mappingDocuments
      .filter((m) => m.data.season === data.season)
      .flatMap((m) => m.data.mappings)
      .filter((m) => m.entity === 'event')
      .map((m) => m.gridviewId),
  );
  const named = data.events.map((row) => row.eventSlug);
  const seen = new Set();
  for (const slug of named) {
    if (seen.has(slug)) problems.push(`"${slug}" is named twice`);
    seen.add(slug);
    if (!registryIds.event.has(slug))
      problems.push(`"${slug}" is not in the event registry`);
    if (!mapped.has(slug))
      problems.push(`"${slug}" is not mapped in season ${data.season}`);
  }
  for (const slug of mapped)
    if (!seen.has(slug)) problems.push(`mapped event "${slug}" has no name`);
  if (problems.length === 0) {
    console.log(`ok   ${label}  (${data.season}, ${named.length} names)`);
  } else {
    console.error(`FAIL ${label}`);
    for (const problem of problems) console.error(`  - ${problem}`);
    failures += 1;
  }
}

heading('season media catalogs');
{
  const toLabel = ({ label, data }) => ({
    label: label.split(sep).join('/'),
    data,
  });
  const located = locateDescriptorSource(
    (parsedByKind.get('media-assets') ?? []).map(toLabel),
  );
  const report = (label, messages) => {
    semanticChecks += 1;
    if (messages.length === 0) return true;
    failures += 1;
    console.error(`FAIL ${label}`);
    for (const message of messages) console.error(`  - ${message}`);
    return false;
  };
  report(
    'media descriptor source location',
    located.problems.map((p) => `${p.label}: ${p.message}`),
  );
  let descriptors = new Map();
  if (located.source !== null) {
    const result = validateDescriptorSource(located.source.data);
    if (report(located.source.label, result.problems)) {
      console.log(
        `ok   ${located.source.label}  (${result.descriptors.size} descriptors)`,
      );
    }
    descriptors = result.descriptors;
  }
  const catalogs = (parsedByKind.get('media-catalog') ?? []).map(toLabel);
  if (catalogs.length > 0 && registryProblems.length > 0) {
    report('season media catalogs', [
      'identity registries are invalid; catalog identities were not checked',
    ]);
  } else if (catalogs.length > 0) {
    const result = await validateCatalogFiles(catalogs, {
      descriptors,
      registryIds,
    });
    for (const { label, data } of catalogs) {
      const messages = result.problems
        .filter((p) => p.label === label)
        .map((p) => p.message);
      if (report(label, messages)) {
        console.log(`ok   ${label}  (season ${data.season})`);
      }
    }
  } else {
    console.log('ok   no curated season media catalog present');
  }
}

process.exit(
  summarize('content files', files.length + semanticChecks, failures),
);
