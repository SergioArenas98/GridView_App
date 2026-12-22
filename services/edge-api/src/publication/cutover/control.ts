/**
 * The one explicit, typed, fail-closed cutover control
 * ([ADR 0025](../../../../../docs/adr/0025-season-publication-authority-and-rollback-republication.md)
 * D12) - **absent, and therefore disabled, in development and production.**
 * What this repository's `env.staging` declares and what deployed staging
 * carries can differ; both are recorded in
 * `docs/technical/GridView_Environments.md`.
 *
 * D12 step 1 closes *new legacy mutation admission* for exactly one season
 * before a checkpoint is approved, and keeps it closed until the separate
 * activation confirmation resumes that season's mutators through the
 * sequencer. This value is how
 * that closure is represented in the repository: one environment variable, read
 * once at the composition boundary, naming one season and one of the two
 * cutover phases.
 *
 * ```
 * SEASON_PUBLICATION_CUTOVER_CONTROL=seed:2026
 * SEASON_PUBLICATION_CUTOVER_CONTROL=activate:2026
 * SEASON_PUBLICATION_CUTOVER_CONTROL=genesis:2027
 * SEASON_PUBLICATION_CUTOVER_CONTROL=activate:2026,genesis:2027
 * ```
 *
 * A comma-separated list gives each of several distinct seasons its own
 * phase, so a new season's genesis never requires changing the live one's.
 *
 * `genesis:` is the third, separate phase (ADR 0025 D12, "Amendment
 * (2026-10-20): production genesis"). It is for a season with **no earlier
 * release and no sequencer state**, which has nothing to seed: it permits only
 * the genesis operation, which records the season in the sequencer with no
 * release, and its first guarded publication then commits through the
 * sequencer. It closes the season's legacy admission exactly as `activate:`
 * does, so the season can never gain a legacy release.
 *
 * The two phases are deliberately separate values rather than one "cutover"
 * flag. D12 forbids combining seed and activation, so a mode that permits both
 * would put the two transitions behind a single operator act - exactly the
 * conflation the two-state `seeded`/`active` lifecycle exists to prevent.
 *
 * **Absent is disabled, and disabled preserves today's behaviour
 * byte-for-byte**: the composition wires the exact publication commands it
 * wires today, no season is paused, and the internal cutover routes report
 * `disabled` without reading any authority.
 *
 * **A malformed non-empty value is a bounded configuration failure, never a
 * silent disable.** An operator who typed `seed:20261` or `sead:2026` believes
 * a season is paused; resolving that to "disabled" would leave the season
 * openly mutable underneath them. It therefore throws the same
 * `ConfigurationError` an unknown `PROVIDER_MODE` throws, which the Worker
 * already maps to a bounded 500 with no raw value in the response or the log.
 *
 * **This control never activates anything by itself.** It only decides which
 * season is paused and which single cutover operation is *permitted to be
 * attempted*; every operation additionally requires the sequencer authority
 * mode, a reachable port, admin authentication and - for activation - an
 * explicit confirmation bound to the seeded fingerprint.
 */

import { isSeason } from '../sequencer/store';

/**
 * The resolved control.
 *
 * Development and production resolve to `disabled`; which phase `env.staging`
 * commits and deploys is recorded in `docs/technical/GridView_Environments.md`.
 * `seed` and `activate` both close the named season's legacy mutation
 * admission, permanently. They differ in which cutover operation they permit,
 * and in one more respect: under `activate` with a reachable sequencer, a
 * season whose durable authority is positively `active` and authoritative is
 * published and rolled back through the sequencer, while under `seed` it is
 * refused whatever the sequencer reports.
 */
export type SeasonCutoverControl =
  | { readonly kind: 'seed'; readonly season: number }
  | { readonly kind: 'activate'; readonly season: number }
  | { readonly kind: 'genesis'; readonly season: number };

/** No season named: every cutover operation is refused. */
export type DisabledCutoverControl = { readonly kind: 'disabled' };

/**
 * A single control (today's shape, kept so a one-season value resolves to
 * exactly what it always did), or `multiple`: one phase for each of two or
 * more distinct seasons, so a new season can be in `genesis:` while the
 * current one stays `activate:` or `genesis:`. Consumers read one season's
 * phase through {@link controlForSeason} and every named season through
 * {@link controlledSeasons}.
 */
export type CutoverControl =
  | DisabledCutoverControl
  | SeasonCutoverControl
  | {
      readonly kind: 'multiple';
      readonly controls: readonly SeasonCutoverControl[];
    };

export const disabledCutoverControl: DisabledCutoverControl = {
  kind: 'disabled',
};

/** The three phases, as the operator surface names them. */
export type CutoverPhase = 'seed' | 'activate' | 'genesis';

/**
 * `seed:YYYY`, `activate:YYYY` or `genesis:YYYY`, anchored, with no
 * surrounding whitespace tolerated - a value that needs trimming to be
 * understood is a value the operator did not write on purpose.
 */
const controlPattern = /^(seed|activate|genesis):(\d{4})$/;

/**
 * Parses the cutover control: the resolved value, or **`null` for a malformed
 * non-empty one**.
 *
 * An absent value and an empty string are both *disabled*: an unset Wrangler
 * variable and one set to `""` are the same statement, and neither is a
 * malformed attempt at naming a season. Everything else must parse exactly.
 *
 * `null` is deliberately a distinct answer from `disabled`, and the caller
 * (`resolveRuntimeConfig`) turns it into the same bounded `ConfigurationError`
 * an unknown `PROVIDER_MODE` produces. Collapsing the two here would be exactly
 * the silent disable D12 forbids. Parsing stays free of that error type so this
 * module has no import cycle with the configuration module that calls it.
 */
export function parseCutoverControl(
  value: string | undefined,
): CutoverControl | null {
  if (value === undefined || value === '') return disabledCutoverControl;
  const controls: SeasonCutoverControl[] = [];
  for (const item of value.split(',')) {
    const control = parseSeasonControl(item);
    if (control === null) return null;
    if (controls.some((other) => other.season === control.season)) return null;
    controls.push(control);
  }
  if (controls.length === 1) return controls[0]!;
  return { kind: 'multiple', controls };
}

/**
 * One `phase:YYYY` item. A list is comma-separated with no whitespace, and
 * names each season at most once: two phases for one season is exactly the
 * seed-and-activate conflation D12 forbids, so it is malformed.
 */
function parseSeasonControl(item: string): SeasonCutoverControl | null {
  const parts = controlPattern.exec(item);
  if (parts === null) return null;
  const season = Number(parts[2]);
  if (!isSeason(season)) return null;
  const kind = parts[1] as CutoverPhase;
  return { kind, season };
}

/** Every season-scoped control, in the order the value named them. */
export function seasonControls(
  control: CutoverControl,
): readonly SeasonCutoverControl[] {
  if (control.kind === 'disabled') return [];
  if (control.kind === 'multiple') return control.controls;
  return [control];
}

/** Every season the control names, and therefore pauses for legacy writes. */
export function controlledSeasons(control: CutoverControl): readonly number[] {
  return seasonControls(control).map((entry) => entry.season);
}

/** The phase this control gives `season`, or `disabled` if it names none. */
export function controlForSeason(
  control: CutoverControl,
  season: number,
): SeasonCutoverControl | DisabledCutoverControl {
  return (
    seasonControls(control).find((entry) => entry.season === season) ??
    disabledCutoverControl
  );
}

/** Whether this control closes legacy mutation admission for `season`. */
export function pausesSeason(control: CutoverControl, season: number): boolean {
  return controlForSeason(control, season).kind !== 'disabled';
}
