// Semantic rules for curated season media content (ADR 0032 D2, D4).
//
// JSON Schema proves each file's shape. These rules prove what a schema
// cannot: one descriptor source in its fixed place, association references and identities,
// one catalog per season in its fixed place, a current derived
// `catalogVersion`, and which seasons a changed shared descriptor affects.

import {
  CATALOG_ASSOCIATIONS,
  CATALOG_ASSOCIATION_LISTS,
  associationKey,
  canonicalJsonText,
  mediaAssetEligibilityProblems,
  normalizeMediaAsset,
  resolveSeasonMediaCatalog,
} from '../../src/contract/media-catalog/catalog.mjs';

/** The one authoritative descriptor source, relative to the repository. */
export const DESCRIPTOR_SOURCE_PATH = 'content/media/media-assets.json';

/** Where curated season catalogs live, one `<season>.json` per season. */
export const CATALOG_DIRECTORY = 'content/media/catalogs';

const SUBJECT_REGISTRY = Object.freeze({
  driverId: 'driver',
  constructorId: 'constructor',
  circuitId: 'circuit',
});

function posix(label) {
  return label.split('\\').join('/');
}

/**
 * Locates the authoritative descriptor source among every `media-assets`
 * document: at most one, and only at `DESCRIPTOR_SOURCE_PATH`. A mock or
 * development registry may not occupy that path.
 *
 * Returns `{ problems, source }`, where `source` is the authoritative
 * document's `{ label, data }` or `null` when none exists.
 */
export function locateDescriptorSource(documents) {
  const problems = [];
  const authoritative = documents.filter(
    (document) => document.data.status === 'authoritative',
  );
  for (const document of documents) {
    const atPath = posix(document.label) === DESCRIPTOR_SOURCE_PATH;
    if (document.data.status === 'authoritative' && !atPath) {
      problems.push({
        label: document.label,
        message: `the authoritative media descriptor source must be ${DESCRIPTOR_SOURCE_PATH}`,
      });
    }
    if (document.data.status !== 'authoritative' && atPath) {
      problems.push({
        label: document.label,
        message: `${DESCRIPTOR_SOURCE_PATH} must have status "authoritative"`,
      });
    }
  }
  if (authoritative.length > 1) {
    problems.push({
      label: authoritative[1].label,
      message: 'a second authoritative media descriptor source',
    });
  }
  return {
    problems,
    source:
      problems.length === 0 && authoritative.length === 1
        ? authoritative[0]
        : null,
  };
}

/** Checks unique ids and descriptor eligibility. */
export function validateDescriptorSource(data) {
  const problems = [];
  const descriptors = new Map();
  const ids = new Set();

  data.assets.forEach((asset, index) => {
    const at = `/assets/${index}`;
    if (ids.has(asset.id)) {
      problems.push(
        `${at} duplicate media asset id ${JSON.stringify(asset.id)}`,
      );
      return;
    }
    ids.add(asset.id);
    const before = problems.length;
    for (const problem of mediaAssetEligibilityProblems(asset)) {
      problems.push(
        `${at}${problem.path.split('.').join('/')} ${problem.code}`,
      );
    }
    if (problems.length === before) descriptors.set(asset.id, asset);
  });
  return { problems, descriptors };
}

/**
 * Validates every curated season catalog file.
 *
 * - each is stored as `content/media/catalogs/<season>.json`, once per season;
 * - association keys are unique per list;
 * - every association names a descriptor in the descriptor source, of the
 *   list's entity type, subject and category;
 * - every subject id is in the reviewed identity registries;
 * - the stored `catalogVersion` is the derived digest of the resolved
 *   catalog (the expected value is reported, so a curator copies it rather
 *   than computing it);
 * - `previousCatalogVersions`, the append-only list publication's
 *   stale-bundle safeguard reads, never lists the current version.
 *
 * `descriptors` maps id to descriptor (the descriptor source's valid
 * entries); `registryIds` holds `driver`, `constructor` and `circuit` id sets.
 * Returns `{ problems, resolved }`: problems as `{ label, message }`, and the
 * resolved published catalogs of the problem-free files, keyed by season.
 */
export async function validateCatalogFiles(
  documents,
  { descriptors, registryIds },
) {
  const problems = [];
  const resolved = new Map();
  const seasons = new Set();
  for (const { label, data } of documents) {
    const fileProblems = [];
    const expected = `${CATALOG_DIRECTORY}/${data.season}.json`;
    if (posix(label) !== expected) {
      fileProblems.push(`season ${data.season} must be stored as ${expected}`);
    }
    if (seasons.has(data.season)) {
      fileProblems.push(`a second media catalog for season ${data.season}`);
    }
    seasons.add(data.season);

    for (const list of CATALOG_ASSOCIATION_LISTS) {
      const rule = CATALOG_ASSOCIATIONS[list];
      const keys = new Set();
      data[list].forEach((link, index) => {
        const at = `/${list}/${index}`;
        const key = associationKey(list, link);
        if (keys.has(key)) fileProblems.push(`${at} duplicate association key`);
        keys.add(key);
        for (const [field, registry] of Object.entries(SUBJECT_REGISTRY)) {
          if (field in link && !registryIds[registry].has(link[field])) {
            fileProblems.push(
              `${at}/${field} ${JSON.stringify(link[field])} is not in the ${registry} registry`,
            );
          }
        }
        const asset = descriptors.get(link.mediaId);
        if (asset === undefined) {
          fileProblems.push(
            `${at}/mediaId ${JSON.stringify(link.mediaId)} is not a valid descriptor in ${DESCRIPTOR_SOURCE_PATH}`,
          );
          return;
        }
        if (
          asset.entityType !== rule.entityType ||
          asset.entityId !== link[rule.subject]
        ) {
          fileProblems.push(`${at}/mediaId entity mismatch`);
        }
        if (asset.category !== rule.category) {
          fileProblems.push(`${at}/mediaId category mismatch`);
        }
      });
    }

    if (fileProblems.length === 0) {
      const catalog = await resolveSeasonMediaCatalog(data, descriptors);
      if (catalog.catalogVersion !== data.catalogVersion) {
        fileProblems.push(
          `/catalogVersion is stale: expected ${catalog.catalogVersion}`,
        );
      } else if (
        (data.previousCatalogVersions ?? []).includes(data.catalogVersion)
      ) {
        fileProblems.push(
          '/previousCatalogVersions lists the current catalogVersion',
        );
      } else {
        resolved.set(data.season, catalog);
      }
    }
    for (const message of fileProblems) problems.push({ label, message });
  }
  return { problems, resolved };
}

/**
 * The reviewer report (ADR 0032 D2): every descriptor that was added,
 * changed or removed between two descriptor sources, and for each, every
 * season whose curated catalog references it. A changed shared descriptor
 * changes the image for all of those seasons, so the reviewer confirms each.
 *
 * `base` and `head` are descriptor arrays; `catalogs` is an array of curated
 * catalog data from **both** states, so a season is listed when either the
 * old or the new catalog references the id (a removed descriptor is no longer
 * referenced by the new one). Deterministic: entries by asset id, seasons
 * ascending. Equality is canonical, so reordered keys or absent-versus-null
 * variants are not reported as changes.
 */
export function affectedSeasonsReport({ base, head, catalogs }) {
  const canonical = (asset) => canonicalJsonText(normalizeMediaAsset(asset));
  const before = new Map(base.map((asset) => [asset.id, canonical(asset)]));
  const after = new Map(head.map((asset) => [asset.id, canonical(asset)]));
  const seasonsByAsset = new Map();
  for (const catalog of catalogs) {
    for (const list of CATALOG_ASSOCIATION_LISTS) {
      for (const link of catalog[list]) {
        const seasons = seasonsByAsset.get(link.mediaId) ?? new Set();
        seasons.add(catalog.season);
        seasonsByAsset.set(link.mediaId, seasons);
      }
    }
  }
  const ids = [...new Set([...before.keys(), ...after.keys()])].sort();
  const entries = [];
  for (const id of ids) {
    const change = !before.has(id)
      ? 'added'
      : !after.has(id)
        ? 'removed'
        : before.get(id) === after.get(id)
          ? null
          : 'changed';
    if (change === null) continue;
    entries.push({
      assetId: id,
      change,
      seasons: [...(seasonsByAsset.get(id) ?? [])].sort((a, b) => a - b),
    });
  }
  return entries;
}

/** The report as review text, one line per entry. */
export function formatAffectedSeasonsReport(entries) {
  if (entries.length === 0) return 'No media descriptor changes.\n';
  return entries
    .map(
      (entry) =>
        `${entry.change.padEnd(7)} ${entry.assetId}: ${
          entry.seasons.length === 0
            ? 'no season references it'
            : `seasons ${entry.seasons.join(', ')}`
        }`,
    )
    .join('\n')
    .concat('\n');
}
