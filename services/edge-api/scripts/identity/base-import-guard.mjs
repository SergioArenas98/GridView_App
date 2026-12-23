// The operator's local stop before an import-base request is sent. It mirrors
// the Worker (src/identity/catalog/base-import.ts and driver-links.ts), which
// decides again on the full evidence, including each linked driver's facts.

/** Canonical JSON with sorted keys, so key order never reads as a change. */
export const canonical = (value) =>
  JSON.stringify(value, (_, v) =>
    v && typeof v === 'object' && !Array.isArray(v)
      ? Object.fromEntries(
          Object.entries(v).sort(([a], [b]) => (a < b ? -1 : 1)),
        )
      : v,
  );

/**
 * A returning driver's link into a new season (ADR 0031, amendment
 * 2026-12-22): the same Jolpica driverId is bound to the same driver in an
 * earlier season, and never to anyone else.
 */
function continuesReviewedDriver(current, { key, targetId }) {
  const sameId = current.bindings.filter(
    (b) =>
      canonical({ ...b.key, season: 0 }) === canonical({ ...key, season: 0 }),
  );
  return (
    key.source === 'jolpica' &&
    key.providerField === 'driverId' &&
    sameId.some((b) => b.key.season < key.season) &&
    sameId.every((b) => b.targetId === targetId)
  );
}

/** The bindings an import adds to the current catalog. */
export function addedBindings(current, incoming) {
  const known = new Set(current.bindings.map((b) => canonical(b.key)));
  return incoming.bindings.filter((b) => !known.has(canonical(b.key)));
}

/** Whether an import tries what only an individual identity review may do. */
export function needsIdentityReview(current, incoming) {
  const drivers = new Set(current.drivers.map((d) => d.anchor.driverId));
  const targets = new Map(
    current.bindings.map((b) => [canonical(b.key), b.targetId]),
  );
  return (
    incoming.drivers.some((d) => !drivers.has(d.anchor.driverId)) ||
    addedBindings(current, incoming).some(
      (b) => b.key.entity === 'driver' && !continuesReviewedDriver(current, b),
    ) ||
    incoming.bindings.some((b) => {
      const target = targets.get(canonical(b.key));
      return target !== undefined && target !== b.targetId;
    })
  );
}
