// Pure rules for the season media catalog (ADR 0032 D1, D2, D4).
//
// One owner for three things the Worker (M4), the curated-content validator
// and the tests must agree on byte for byte:
//
// - the catalog's association kinds and their natural keys;
// - the semantic rules a published `SeasonMediaCatalog` must satisfy beyond
//   its closed structural shape (`contract/normalized/season-media.ts`);
// - the derivation of `catalogVersion`.
//
// Plain JavaScript with a `.d.mts` declaration, like the other shared rule
// modules, so Node tooling can import it directly. It uses only ECMAScript
// and the Web Crypto / Encoding globals that both Node and the Workers runtime
// provide, and it performs no I/O.

/** The text prefixed to the canonical input before hashing. */
export const MEDIA_CATALOG_DIGEST_FORMAT = 'gv-media-catalog/1';

/** `sha256:` followed by 64 lower-case hexadecimal digits. */
export const CATALOG_VERSION_PATTERN = /^sha256:[0-9a-f]{64}$/;

/** A media asset version token, as the rights register defines it. */
export const MEDIA_VERSION_PATTERN = /^v[0-9]+$/;

/** The variant slots, in ascending size order. */
export const MEDIA_VARIANT_SLOTS = Object.freeze([
  'thumbnail',
  'card',
  'detail',
  'hero',
]);

/** The image formats the publication tooling produces. */
export const CATALOG_MEDIA_FORMATS = Object.freeze(['webp', 'png']);

/**
 * The four association lists, and what each requires of its asset.
 *
 * `subject` names the association field the asset's `entityId` must equal.
 */
export const CATALOG_ASSOCIATIONS = Object.freeze({
  driverPortraits: Object.freeze({
    entityType: 'driver',
    category: 'portrait',
    subject: 'driverId',
    fields: Object.freeze(['driverId', 'constructorId', 'mediaId']),
  }),
  constructorCars: Object.freeze({
    entityType: 'constructor',
    category: 'car',
    subject: 'constructorId',
    fields: Object.freeze(['constructorId', 'mediaId']),
  }),
  constructorLogos: Object.freeze({
    entityType: 'constructor',
    category: 'logo',
    subject: 'constructorId',
    fields: Object.freeze(['constructorId', 'mediaId']),
  }),
  grandPrixLayouts: Object.freeze({
    entityType: 'circuit',
    category: 'circuit_layout',
    subject: 'circuitId',
    fields: Object.freeze(['round', 'circuitId', 'mediaId']),
  }),
});

/** The association list names, in their fixed order. */
export const CATALOG_ASSOCIATION_LISTS = Object.freeze(
  Object.keys(CATALOG_ASSOCIATIONS),
);

/**
 * The natural key of one association within its list (ADR 0032 D1). The
 * season is implicit: one catalog covers one season.
 */
export function associationKey(list, link) {
  switch (list) {
    case 'driverPortraits':
      return `${link.driverId}|${link.constructorId}`;
    case 'constructorCars':
    case 'constructorLogos':
      return String(link.constructorId);
    case 'grandPrixLayouts':
      return String(link.round);
    default:
      throw new Error(`Unknown association list: ${String(list)}`);
  }
}

// --- Canonical form and digest ----------------------------------------------

const encoder = new globalThis.TextEncoder();

/** Orders two strings by their UTF-8 bytes, as the canonical JSON does. */
function compareUtf8(left, right) {
  if (left === right) return 0;
  const a = encoder.encode(left);
  const b = encoder.encode(right);
  const length = Math.min(a.length, b.length);
  for (let index = 0; index < length; index += 1) {
    if (a[index] !== b[index]) return a[index] < b[index] ? -1 : 1;
  }
  return a.length - b.length;
}

function isPlainObject(value) {
  const prototype = Object.getPrototypeOf(value);
  return prototype === Object.prototype || prototype === null;
}

function writeCanonical(value, indent) {
  if (value === null) return 'null';
  switch (typeof value) {
    case 'boolean':
      return value ? 'true' : 'false';
    case 'number':
      if (!Number.isFinite(value)) throw new TypeError('non-finite number');
      return JSON.stringify(value);
    case 'string':
      return JSON.stringify(value);
    case 'object':
      break;
    default:
      throw new TypeError('not a JSON value');
  }
  const inner = `${indent}  `;
  if (Array.isArray(value)) {
    if (value.length === 0) return '[]';
    const items = value.map((item) => {
      if (item === undefined) throw new TypeError('undefined array member');
      return `${inner}${writeCanonical(item, inner)}`;
    });
    return `[\n${items.join(',\n')}\n${indent}]`;
  }
  if (!isPlainObject(value)) throw new TypeError('not a plain object');
  const keys = Object.keys(value)
    .filter((key) => value[key] !== undefined)
    .sort(compareUtf8);
  if (keys.length === 0) return '{}';
  const members = keys.map(
    (key) =>
      `${inner}${JSON.stringify(key)}: ${writeCanonical(value[key], inner)}`,
  );
  return `{\n${members.join(',\n')}\n${indent}}`;
}

/**
 * Canonical JSON text: object keys sorted by UTF-8 bytes, two-space
 * indentation, `\n` line endings and one trailing newline. Byte-identical to
 * `canonicalJson` in `src/ingest/canonical-json.ts`, which a parity test pins.
 */
export function canonicalJsonText(value) {
  return `${writeCanonical(value, '')}\n`;
}

/**
 * One descriptor reduced to exactly the contract fields, with variants that
 * are absent and variants that are `null` treated alike (both mean "no such
 * variant"), so two spellings of one descriptor never hash differently.
 */
export function normalizeMediaAsset(asset) {
  const variants = {};
  for (const slot of MEDIA_VARIANT_SLOTS) {
    const variant = asset.variants?.[slot];
    if (variant === undefined || variant === null) continue;
    variants[slot] = {
      url: variant.url,
      width: variant.width ?? null,
      height: variant.height ?? null,
    };
  }
  return {
    id: asset.id,
    entityType: asset.entityType,
    entityId: asset.entityId ?? null,
    category: asset.category,
    format: asset.format,
    variants,
    aspectRatio: asset.aspectRatio ?? null,
    version: asset.version,
    attribution: asset.attribution ?? null,
    license: asset.license ?? null,
    fallbackCategory: asset.fallbackCategory ?? null,
  };
}

function normalizeLink(list, link) {
  const normalized = {};
  for (const field of CATALOG_ASSOCIATIONS[list].fields) {
    normalized[field] = link[field];
  }
  return normalized;
}

function compareKeys(list) {
  if (list === 'grandPrixLayouts') return (a, b) => a.round - b.round;
  return (a, b) =>
    compareUtf8(associationKey(list, a), associationKey(list, b));
}

/**
 * The digest input (ADR 0032 D4): the season, the descriptors and the four
 * association lists, normalized and in canonical order. `catalogVersion` is
 * never part of it, and neither is any other field of the input object.
 */
export function canonicalMediaCatalogInput(catalog) {
  const input = {
    season: catalog.season,
    assets: catalog.assets
      .map(normalizeMediaAsset)
      .sort((a, b) => compareUtf8(a.id, b.id)),
  };
  for (const list of CATALOG_ASSOCIATION_LISTS) {
    input[list] = catalog[list]
      .map((link) => normalizeLink(list, link))
      .sort(compareKeys(list));
  }
  return input;
}

/** The exact text whose UTF-8 bytes are hashed. Diagnostic, never logged. */
export function mediaCatalogDigestText(catalog) {
  return `${MEDIA_CATALOG_DIGEST_FORMAT}\n${canonicalJsonText(
    canonicalMediaCatalogInput(catalog),
  )}`;
}

/**
 * The derived `catalogVersion`: `sha256:` and the lower-case hexadecimal
 * SHA-256 of `mediaCatalogDigestText`.
 */
export async function deriveCatalogVersion(catalog) {
  const digest = await globalThis.crypto.subtle.digest(
    'SHA-256',
    encoder.encode(mediaCatalogDigestText(catalog)),
  );
  return `sha256:${[...new Uint8Array(digest)]
    .map((byte) => byte.toString(16).padStart(2, '0'))
    .join('')}`;
}

// --- Asset eligibility -------------------------------------------------------

const ELIGIBLE_ENTITY_TYPES = new Set(['driver', 'constructor', 'circuit']);
const ELIGIBLE_CATEGORIES = new Set([
  'portrait',
  'car',
  'logo',
  'circuit_layout',
]);
const SLUG_PATTERN = /^[a-z0-9]+(-[a-z0-9]+)*$/;

function isHttpsUrl(value) {
  if (typeof value !== 'string') return false;
  try {
    return new globalThis.URL(value).protocol === 'https:';
  } catch {
    return false;
  }
}

function isPositiveInteger(value) {
  return Number.isSafeInteger(value) && value > 0;
}

/**
 * What a descriptor must satisfy to appear in a season catalog, beyond the
 * generic `MediaAsset` contract it already passes: a real owner, a catalog
 * category, a register version token, a format the tooling produces, at least
 * one variant, measured variants on `https` URLs, a positive aspect ratio and a
 * licence. These are what `publishMedia` always emits.
 *
 * Returns `{ path, code }` problems; `path` is relative to the asset.
 */
export function mediaAssetEligibilityProblems(asset) {
  const problems = [];
  const add = (path, code) => problems.push({ path, code });
  if (!ELIGIBLE_ENTITY_TYPES.has(asset.entityType)) {
    add('.entityType', 'asset-entity-type');
  }
  if (!ELIGIBLE_CATEGORIES.has(asset.category)) {
    add('.category', 'asset-category');
  }
  if (
    typeof asset.entityId !== 'string' ||
    asset.entityId.length > 64 ||
    !SLUG_PATTERN.test(asset.entityId)
  ) {
    add('.entityId', 'asset-entity-id');
  }
  if (
    typeof asset.version !== 'string' ||
    !MEDIA_VERSION_PATTERN.test(asset.version)
  ) {
    add('.version', 'asset-version');
  }
  if (!CATALOG_MEDIA_FORMATS.includes(asset.format)) {
    add('.format', 'asset-format');
  }
  let present = 0;
  for (const slot of MEDIA_VARIANT_SLOTS) {
    const variant = asset.variants?.[slot];
    if (variant === undefined || variant === null) continue;
    present += 1;
    if (!isHttpsUrl(variant.url))
      add(`.variants.${slot}.url`, 'asset-variant-url');
    if (
      !isPositiveInteger(variant.width) ||
      !isPositiveInteger(variant.height)
    ) {
      add(`.variants.${slot}`, 'asset-variant-dimensions');
    }
  }
  if (present === 0) add('.variants', 'asset-no-variant');
  if (
    typeof asset.aspectRatio !== 'number' ||
    !Number.isFinite(asset.aspectRatio) ||
    asset.aspectRatio <= 0
  ) {
    add('.aspectRatio', 'asset-aspect-ratio');
  }
  if (typeof asset.license !== 'string' || asset.license.trim() === '') {
    add('.license', 'asset-license');
  }
  return problems;
}

// --- Published catalog semantics --------------------------------------------

/**
 * The semantic rules of a published `SeasonMediaCatalog` (ADR 0032 D1, D3),
 * for a value that already passed the closed structural validation:
 *
 * - its `season` is the season it was requested for;
 * - `catalogVersion` is `null` only for the empty catalog of a season with no
 *   curated catalog (state 2); a non-null value has the digest format;
 * - asset ids and association natural keys are unique;
 * - every association names an asset in `assets`, of the association's
 *   entity type, subject and category, and every asset is referenced;
 * - every asset is catalog-eligible (`mediaAssetEligibilityProblems`).
 *
 * The digest itself is checked by `catalogVersionIsCurrent`, which is
 * asynchronous. Returns `{ path, code }` problems in traversal order.
 */
export function seasonMediaCatalogProblems(catalog, { season }) {
  const problems = [];
  const add = (path, code) => problems.push({ path, code });

  if (catalog.season !== season) add('.season', 'season-mismatch');

  const lists = CATALOG_ASSOCIATION_LISTS;
  const empty =
    catalog.assets.length === 0 &&
    lists.every((list) => catalog[list].length === 0);
  if (catalog.catalogVersion === null) {
    if (!empty) add('.catalogVersion', 'null-version-not-empty');
  } else if (
    typeof catalog.catalogVersion !== 'string' ||
    !CATALOG_VERSION_PATTERN.test(catalog.catalogVersion)
  ) {
    add('.catalogVersion', 'catalog-version-format');
  }

  const assets = new Map();
  catalog.assets.forEach((asset, index) => {
    const at = `.assets[${index}]`;
    if (assets.has(asset.id)) {
      add(at, 'duplicate-asset');
      return;
    }
    assets.set(asset.id, asset);
    for (const problem of mediaAssetEligibilityProblems(asset)) {
      add(`${at}${problem.path}`, problem.code);
    }
  });

  const referenced = new Set();
  for (const list of lists) {
    const rule = CATALOG_ASSOCIATIONS[list];
    const keys = new Set();
    catalog[list].forEach((link, index) => {
      const at = `.${list}[${index}]`;
      const key = associationKey(list, link);
      if (keys.has(key)) add(at, 'duplicate-association');
      keys.add(key);
      const asset = assets.get(link.mediaId);
      if (asset === undefined) {
        add(`${at}.mediaId`, 'missing-asset');
        return;
      }
      referenced.add(link.mediaId);
      if (
        asset.entityType !== rule.entityType ||
        asset.entityId !== link[rule.subject]
      ) {
        add(`${at}.mediaId`, 'entity-mismatch');
      }
      if (asset.category !== rule.category) {
        add(`${at}.mediaId`, 'category-mismatch');
      }
    });
  }

  catalog.assets.forEach((asset, index) => {
    if (assets.get(asset.id) === asset && !referenced.has(asset.id)) {
      add(`.assets[${index}]`, 'unreferenced-asset');
    }
  });
  return problems;
}

/**
 * Whether a published catalog's `catalogVersion` is the derived value. A
 * `null` version is current only for the empty catalog (state 2).
 */
export async function catalogVersionIsCurrent(catalog) {
  if (catalog.catalogVersion === null) {
    return (
      catalog.assets.length === 0 &&
      CATALOG_ASSOCIATION_LISTS.every((list) => catalog[list].length === 0)
    );
  }
  return catalog.catalogVersion === (await deriveCatalogVersion(catalog));
}

// --- Resolving a curated catalog ---------------------------------------------

/**
 * Resolves one association-only curated catalog against the descriptor
 * source into the published catalog's content: the referenced descriptors
 * (each once, ordered by id) and the association lists in canonical order.
 * `catalogVersion` is the derived digest.
 *
 * `descriptors` maps asset id to descriptor. The caller validates references
 * first; an unknown `mediaId` throws rather than being dropped silently.
 */
export async function resolveSeasonMediaCatalog(catalogFile, descriptors) {
  const used = new Set();
  const resolved = { season: catalogFile.season };
  for (const list of CATALOG_ASSOCIATION_LISTS) {
    resolved[list] = catalogFile[list]
      .map((link) => normalizeLink(list, link))
      .sort(compareKeys(list));
    for (const link of resolved[list]) used.add(link.mediaId);
  }
  resolved.assets = [...used].sort(compareUtf8).map((id) => {
    const descriptor = descriptors.get(id);
    if (descriptor === undefined) {
      throw new Error(`Unknown media asset ${JSON.stringify(id)}`);
    }
    return descriptor;
  });
  const catalogVersion = await deriveCatalogVersion(resolved);
  return {
    season: resolved.season,
    catalogVersion,
    assets: resolved.assets,
    driverPortraits: resolved.driverPortraits,
    constructorCars: resolved.constructorCars,
    constructorLogos: resolved.constructorLogos,
    grandPrixLayouts: resolved.grandPrixLayouts,
  };
}

/**
 * The synchronous twin of `resolveSeasonMediaCatalog`, for the Worker's
 * bundled content (ADR 0032 D4, D5): the same association ordering and the
 * same referenced descriptors, each reduced to its closed contract fields
 * (`normalizeMediaAsset`, which leaves the digest unchanged), with the
 * catalog file's own `catalogVersion`.
 *
 * It does not hash. `validate:content` refuses a file whose stored version is
 * not the derived one, and a test pins every bundled catalog to its digest,
 * so publication can read the version without awaiting a digest. An unknown
 * `mediaId` throws rather than being dropped silently.
 */
export function assembleSeasonMediaCatalog(
  catalogFile,
  descriptors,
  catalogVersion,
) {
  const used = new Set();
  const lists = {};
  for (const list of CATALOG_ASSOCIATION_LISTS) {
    lists[list] = catalogFile[list]
      .map((link) => normalizeLink(list, link))
      .sort(compareKeys(list));
    for (const link of lists[list]) used.add(link.mediaId);
  }
  const assets = [...used].sort(compareUtf8).map((id) => {
    const descriptor = descriptors.get(id);
    if (descriptor === undefined) {
      throw new Error(`Unknown media asset ${JSON.stringify(id)}`);
    }
    return normalizeMediaAsset(descriptor);
  });
  return {
    season: catalogFile.season,
    catalogVersion,
    assets,
    driverPortraits: lists.driverPortraits,
    constructorCars: lists.constructorCars,
    constructorLogos: lists.constructorLogos,
    grandPrixLayouts: lists.grandPrixLayouts,
  };
}

/** The published catalog of a season with no curated catalog (state 2). */
export function emptySeasonMediaCatalog(season) {
  return {
    season,
    catalogVersion: null,
    assets: [],
    driverPortraits: [],
    constructorCars: [],
    constructorLogos: [],
    grandPrixLayouts: [],
  };
}
