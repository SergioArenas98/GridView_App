export interface LabelledDocument {
  readonly label: string;
  readonly data: Record<string, unknown> & {
    readonly status?: string;
    readonly season?: number;
  };
}

export interface LabelledProblem {
  readonly label: string;
  readonly message: string;
}

export interface AffectedSeasonsEntry {
  readonly assetId: string;
  readonly change: 'added' | 'changed' | 'removed';
  readonly seasons: readonly number[];
}

export const DESCRIPTOR_SOURCE_PATH: 'content/media/media-assets.json';
export const CATALOG_DIRECTORY: 'content/media/catalogs';

export function locateDescriptorSource(
  documents: readonly LabelledDocument[],
): {
  problems: LabelledProblem[];
  source: LabelledDocument | null;
};

export function validateDescriptorSource(
  data: { readonly assets: readonly unknown[] },
  register: {
    readonly status: string;
    readonly assets: readonly unknown[];
  } | null,
): { problems: string[]; descriptors: Map<string, unknown> };

export function validateCatalogFiles(
  documents: readonly LabelledDocument[],
  options: {
    readonly descriptors: ReadonlyMap<string, unknown>;
    readonly registryIds: {
      readonly driver: ReadonlySet<string>;
      readonly constructor: ReadonlySet<string>;
      readonly circuit: ReadonlySet<string>;
    };
  },
): Promise<{ problems: LabelledProblem[]; resolved: Map<number, unknown> }>;

export function affectedSeasonsReport(input: {
  readonly base: readonly unknown[];
  readonly head: readonly unknown[];
  readonly catalogs: readonly unknown[];
}): AffectedSeasonsEntry[];

export function formatAffectedSeasonsReport(
  entries: readonly AffectedSeasonsEntry[],
): string;
