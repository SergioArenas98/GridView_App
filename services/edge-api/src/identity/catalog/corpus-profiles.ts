/**
 * The closed set of reviewed seed corpora, identified by their dataset
 * version. R0 is the historical U3 corpus. P0 (U11 P4, the initial production
 * seed) is R0 plus exactly the reviewed Rafael Câmara identity and binding
 * from the activated staging catalog R1 (U11 Addendum O). C1 (ADR 0033 step
 * 5) is the first curated published corpus: P0's identities, bindings and
 * unresolved keys unchanged, with curated facts, venue zones and season
 * display names; it was never imported anywhere. C2 (ADR 0033 amendment A1)
 * replaces it as the published corpus: the same identities and bindings, with
 * every field Jolpica F1 provides copied from one pinned capture. It reaches
 * staging and production only as one reviewed base import. Any other corpus
 * is refused; there is no general driver curation through a seed.
 */
export interface CorpusProfile {
  readonly name: 'R0' | 'P0' | 'C1' | 'C2';
  /** The season whose reviewed corpus this is. */
  readonly season: number;
  readonly datasetVersion: string;
  /** Rows of the shared driver registry. */
  readonly drivers: number;
  /** Distinct canonical ids this season's own mappings target. */
  readonly constructors: number;
  readonly circuits: number;
  readonly events: number;
  /** Rows of this season's provider evidence. */
  readonly identities: number;
  readonly mappings: number;
  readonly acknowledged: number;
  /** November 2026 Jolpica driver keys that stay unresolved in this corpus. */
  readonly pendingKeys: readonly string[];
  /** The one reviewed identity and Jolpica binding P0 adds to R0; C1 keeps it. */
  readonly reviewedAddition: {
    readonly driver: { readonly id: string; readonly fullName: string };
    readonly providerValue: string;
  } | null;
}
export const corpusProfiles: readonly CorpusProfile[] = Object.freeze([
  Object.freeze({
    name: 'R0',
    season: 2026,
    datasetVersion: '2026.10.07.1',
    drivers: 33,
    constructors: 11,
    circuits: 24,
    events: 23,
    identities: 101,
    mappings: 94,
    acknowledged: 7,
    pendingKeys: Object.freeze([
      'rafael_camara',
      'gabriele_mini',
      'freddie_slater',
      'nikola_tsolov',
    ]),
    reviewedAddition: null,
  }),
  Object.freeze({
    name: 'P0',
    season: 2026,
    datasetVersion: '2026.11.22.1',
    drivers: 34,
    constructors: 11,
    circuits: 24,
    events: 23,
    identities: 101,
    mappings: 95,
    acknowledged: 6,
    pendingKeys: Object.freeze([
      'gabriele_mini',
      'freddie_slater',
      'nikola_tsolov',
    ]),
    reviewedAddition: Object.freeze({
      driver: Object.freeze({
        id: 'rafael-camara',
        fullName: 'Rafael Câmara',
      }),
      providerValue: 'rafael_camara',
    }),
  }),
  Object.freeze({
    name: 'C1',
    season: 2026,
    datasetVersion: '2026.12.20.1',
    drivers: 34,
    constructors: 11,
    circuits: 24,
    events: 23,
    identities: 101,
    mappings: 95,
    acknowledged: 6,
    pendingKeys: Object.freeze([
      'gabriele_mini',
      'freddie_slater',
      'nikola_tsolov',
    ]),
    reviewedAddition: Object.freeze({
      driver: Object.freeze({
        id: 'rafael-camara',
        fullName: 'Rafael Câmara',
      }),
      providerValue: 'rafael_camara',
    }),
  }),
  // C2 (ADR 0033 amendment A1): the Jolpica-first dataset. The same
  // identities, mappings and acknowledgements as C1; the reviewed addition
  // now carries its full name exactly as Jolpica F1 writes it.
  Object.freeze({
    name: 'C2',
    season: 2026,
    datasetVersion: '2026.12.20.2',
    drivers: 34,
    constructors: 11,
    circuits: 24,
    events: 23,
    identities: 101,
    mappings: 95,
    acknowledged: 6,
    pendingKeys: Object.freeze([
      'gabriele_mini',
      'freddie_slater',
      'nikola_tsolov',
    ]),
    reviewedAddition: Object.freeze({
      driver: Object.freeze({
        id: 'rafael-camara',
        fullName: 'Rafael Camara',
      }),
      providerValue: 'rafael_camara',
    }),
  }),
]);
