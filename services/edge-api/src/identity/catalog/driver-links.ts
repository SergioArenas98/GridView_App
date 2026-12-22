/**
 * Continuing a driver binding into a new season through a base import
 * (ADR 0031, amendment 2026-12-22).
 *
 * A binding names its season, so every returning driver needs a new one. An
 * import may add it without an individual review only when the person was
 * already reviewed: the same Jolpica driverId is bound to the same driver in
 * an earlier season of the parent revision, never to anyone else, and the new
 * season's own Jolpica capture states the same given name, family name and
 * date of birth as the reviewed profile. Anything else (a new driver, another
 * provider, a changed or missing fact) still needs its own review.
 */
import { canonicalJson } from '../../ingest/canonical-json';
import { requireCatalog, type CatalogBinding } from './model';
import type { ReviewedSnapshot } from './revision';

const matchedFields = ['givenName', 'familyName', 'dateOfBirth'] as const;
type Documents = ReviewedSnapshot['sourceDocuments'];
type Row = Record<string, unknown>;

/** The person the new season's sealed evidence records for this key. */
function observedDriver(
  documents: Documents,
  key: CatalogBinding['key'],
): Row | undefined {
  const evidence = documents.find(
    (d) =>
      d.document.kind === 'provider-evidence' &&
      d.document.season === key.season,
  )?.document as { identities?: Row[] } | undefined;
  return evidence?.identities?.find(
    (r) =>
      r.source === key.source &&
      r.entity === key.entity &&
      r.providerField === key.providerField &&
      r.providerValue === key.providerValue,
  )?.observedDriver as Row | undefined;
}

export function requireContinuedDriver(
  parent: ReviewedSnapshot,
  documents: Documents,
  binding: CatalogBinding,
): void {
  const { key, targetId } = binding;
  const anySeason = (k: CatalogBinding['key']) =>
    canonicalJson({ ...k, season: 0 });
  const sameId = parent.bindings.filter(
    (b) => anySeason(b.key) === anySeason(key),
  );
  requireCatalog(
    key.source === 'jolpica' &&
      key.providerField === 'driverId' &&
      sameId.some((b) => b.key.season < key.season) &&
      sameId.every((b) => b.targetId === targetId),
    'base-import-driver-binding-forbidden',
  );
  const profile = parent.drivers.find(
    (d) => d.anchor.driverId === targetId,
  )?.profile;
  const observed = observedDriver(documents, key);
  requireCatalog(
    profile &&
      observed &&
      matchedFields.every(
        (field) =>
          typeof observed[field] === 'string' &&
          observed[field] === profile[field],
      ),
    'base-import-driver-facts-mismatch',
  );
}
