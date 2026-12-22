type Json = Record<string, unknown>;
export interface PlannedIdentity {
  readonly entity: 'constructor' | 'circuit' | 'event';
  /** The Jolpica id, or the round for an event. */
  readonly key: string;
  readonly name: string;
  readonly circuitId?: string;
  readonly gridviewId: string | null;
  readonly basis: string | null;
}
interface DriverPlan {
  readonly returning: readonly {
    driverId: string;
    gridviewId: string;
    observed: Json;
  }[];
  readonly changed: readonly {
    driverId: string;
    gridviewId: string;
    differences: readonly {
      field: string;
      reviewed: string | null;
      jolpica: string | null;
    }[];
  }[];
  readonly rookies: readonly {
    driverId: string;
    observed: Json;
    possiblePeople: readonly string[];
  }[];
  readonly absent: readonly { driverId: string; gridviewId: string }[];
}
export interface SeasonContent {
  readonly plan: {
    readonly season: number;
    readonly datasetVersion: string;
    readonly drivers: DriverPlan;
    readonly constructors: readonly PlannedIdentity[];
    readonly circuits: readonly PlannedIdentity[];
    readonly events: readonly PlannedIdentity[];
    readonly questions: readonly PlannedIdentity[];
    readonly addedCircuits?: readonly Json[];
    readonly addedEvents?: readonly Json[];
  };
  /** By document kind; null while questions remain. */
  readonly documents: Readonly<Record<string, Json>> | null;
  readonly profile: Json | null;
}
export function capturedSeason(values: Json): number;
export function buildSeasonContent(input: {
  season: number;
  datasetVersion: string;
  values: Json;
  earlier: readonly { season: number; mappings: readonly Json[] }[];
  registries: Record<'drivers' | 'constructors' | 'circuits' | 'events', Json>;
  staged: { circuits: readonly Json[]; events: readonly Json[] };
  decisions?: Partial<
    Record<'constructors' | 'circuits' | 'events', Record<string, string>>
  >;
  zoneOf: (latitude: number, longitude: number) => string;
}): SeasonContent;
export function approvalList(
  content: SeasonContent,
  options: { source: Json; digest: string | null; rehearsal: boolean },
): string;
