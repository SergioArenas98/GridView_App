// Builds a new season's identity content from its pinned Jolpica F1 values and
// the already reviewed earlier seasons (ADR 0031 and 0033, amendments of
// 2026-12-22). Pure: parsed documents in, new documents and one review plan
// out. It never changes its input. `season-content.mjs` is the command.
//
// What it may settle by itself is narrow:
//
// - a driver, constructor or circuit whose exact Jolpica id an earlier season
//   already maps keeps that GridView id;
// - a returning driver also needs the same given name, family name and date of
//   birth as the reviewed registry profile, exactly. The base import checks
//   the same three again;
// - a circuit or round with no earlier id is PROPOSED for an existing GridView
//   id only when its Jolpica name equals that row's reviewed name exactly.
//
// It creates no GridView id. Anything else is listed as a question and blocks
// the build. New drivers never block: they stay unmapped, and each gets its
// own candidate review after the import.
import {
  internalJolpicaNotice,
  laterCircuitsNote,
} from './jolpica-content-rules.mjs';

const driverFacts = ['givenName', 'familyName', 'dateOfBirth'];
const listed = {
  constructor: { table: 'constructors', id: 'constructorId', name: 'name' },
  circuit: { table: 'circuits', id: 'circuitId', name: 'circuitName' },
};

/** The one season every inventory URL of the pinned values names. */
export function capturedSeason(values) {
  const seasons = new Set(
    values.source.responses.flatMap(({ url }) => {
      const match =
        /\/f1\/(\d{4})\/(?:drivers|constructors|circuits|races)\//.exec(url);
      return match ? [Number(match[1])] : [];
    }),
  );
  if (seasons.size !== 1)
    throw new Error('The capture does not name exactly one season');
  return [...seasons][0];
}

/** Evidence text for one inventory: the exact response the value is in. */
function citation(values, inventory) {
  const found = values.source.responses.filter(({ url }) =>
    new RegExp(`/f1/\\d{4}/${inventory}/`).test(url),
  );
  if (found.length !== 1)
    throw new Error(`The capture has ${found.length} ${inventory} responses`);
  const { url, sha256 } = found[0];
  return (
    `Capture record: Jolpica F1 (CC BY-NC-SA 4.0) ${url} at ` +
    `${values.source.captureObservedAt}, HTTP 200, SHA-256 ${sha256}.`
  );
}

/** Jolpica id -> GridView id over every earlier season; never two targets. */
function earlierTargets(earlier, entity) {
  const found = new Map();
  for (const { mappings } of earlier)
    for (const m of mappings) {
      if (m.source !== 'jolpica' || m.entity !== entity) continue;
      const known = found.get(m.providerValue);
      if (known !== undefined && known !== m.gridviewId)
        throw new Error(`${entity} ${m.providerValue} has two earlier targets`);
      found.set(m.providerValue, m.gridviewId);
    }
  return found;
}

function requireUnique(rows, key, what) {
  const seen = new Set();
  for (const row of rows) {
    if (typeof row[key] !== 'string' || row[key] === '' || seen.has(row[key]))
      throw new Error(`Jolpica ${what} ${String(row[key])} is not unique`);
    seen.add(row[key]);
  }
}

const fold = (text) =>
  String(text ?? '')
    .normalize('NFD')
    .replace(/\p{M}/gu, '')
    .toLowerCase();

/** Reviewed people a new driver may already be. A hint only, never a match. */
function possiblePeople(registry, row) {
  const name = fold(`${row.givenName} ${row.familyName}`);
  return registry.drivers
    .filter(
      (d) =>
        fold(d.fullName) === name ||
        (d.dateOfBirth !== undefined && d.dateOfBirth === row.dateOfBirth),
    )
    .map((d) => d.id);
}

function planDrivers(values, registry, earlier) {
  const targets = earlierTargets(earlier, 'driver');
  requireUnique(values.drivers, 'driverId', 'driver');
  const returning = [];
  const changed = [];
  const rookies = [];
  for (const row of values.drivers) {
    const observed = Object.fromEntries(driverFacts.map((f) => [f, row[f]]));
    const gridviewId = targets.get(row.driverId);
    if (gridviewId === undefined) {
      rookies.push({
        driverId: row.driverId,
        observed,
        possiblePeople: possiblePeople(registry, row),
      });
      continue;
    }
    const profile = registry.drivers.find((d) => d.id === gridviewId);
    if (!profile) throw new Error(`${gridviewId} is not in the registry`);
    const differences = driverFacts
      .filter((f) => typeof row[f] !== 'string' || row[f] !== profile[f])
      .map((field) => ({
        field,
        reviewed: profile[field] ?? null,
        jolpica: row[field] ?? null,
      }));
    if (differences.length > 0)
      changed.push({ driverId: row.driverId, gridviewId, differences });
    else returning.push({ driverId: row.driverId, gridviewId, observed });
  }
  const present = new Set(values.drivers.map((d) => d.driverId));
  const absent = [...targets]
    .filter(([driverId]) => !present.has(driverId))
    .map(([driverId, gridviewId]) => ({ driverId, gridviewId }));
  return { returning, changed, rookies, absent };
}

/**
 * The GridView id for one constructor, circuit or round, and why. Order: the
 * owner's decision, the exact earlier Jolpica id, the exact reviewed name.
 */
function settle({ key, name, known, rows, earlierId, decisions }) {
  const decided = Object.hasOwn(decisions ?? {}, key)
    ? decisions[key]
    : undefined;
  if (decided !== undefined) {
    if (!known.has(decided))
      throw new Error(`Decision ${key}: ${decided} is not a reviewed id`);
    return { gridviewId: decided, basis: 'your decision' };
  }
  if (earlierId !== undefined)
    return { gridviewId: earlierId, basis: 'same Jolpica id as before' };
  const named = rows.filter((r) => r.name === name).map((r) => r.id);
  if (named.length === 1)
    return { gridviewId: named[0], basis: 'same name as the reviewed row' };
  return null;
}

function refuseUnusedDecisions(decisions, keys, what) {
  for (const key of Object.keys(decisions ?? {}))
    if (!keys.has(key))
      throw new Error(`Decision for unknown ${what} ${key} in this capture`);
}

function planEntity(entity, values, rows, earlier, decisions) {
  const { table, id, name } = listed[entity];
  requireUnique(values[table], id, entity);
  const targets = earlierTargets(earlier, entity);
  const known = new Set(rows.map((r) => r.id));
  refuseUnusedDecisions(
    decisions,
    new Set(values[table].map((r) => r[id])),
    entity,
  );
  return values[table].map((row) => ({
    entity,
    key: row[id],
    name: row[name],
    ...(settle({
      key: row[id],
      name: row[name],
      known,
      // A constructor is never proposed by name: teams are renamed and sold.
      rows: entity === 'constructor' ? [] : rows,
      earlierId: targets.get(row[id]),
      decisions,
    }) ?? { gridviewId: null, basis: null }),
  }));
}

function planEvents(values, rows, earlier, decisions) {
  requireUnique(values.races, 'round', 'round');
  const known = new Set(rows.map((r) => r.id));
  refuseUnusedDecisions(
    decisions,
    new Set(values.races.map((r) => r.round)),
    'round',
  );
  // The published race name of an earlier season is a reviewed name too.
  const names = earlier.flatMap(({ mappings }) =>
    mappings
      .filter((m) => m.source === 'jolpica' && m.entity === 'event')
      .map((m) => ({ id: m.gridviewId, name: m.providerValue.raceName })),
  );
  const candidates = [
    ...new Map(
      [...rows, ...names].map(({ id, name }) => [
        `${id}\n${name}`,
        { id, name },
      ]),
    ).values(),
  ];
  const circuits = new Set(values.circuits.map((c) => c.circuitId));
  return values.races.map((race, i) => {
    if (race.round !== String(i + 1))
      throw new Error(`Calendar round ${race.round} is out of sequence`);
    if (!circuits.has(race.circuitId))
      throw new Error(`Round ${race.round}: ${race.circuitId} is not listed`);
    return {
      entity: 'event',
      key: race.round,
      name: race.raceName,
      circuitId: race.circuitId,
      ...(settle({
        key: race.round,
        name: race.raceName,
        known,
        rows: candidates,
        earlierId: undefined,
        decisions,
      }) ?? { gridviewId: null, basis: null }),
    };
  });
}

/** One GridView id may be the target of only one Jolpica row of the season. */
function refuseSharedTargets(rows, what) {
  const seen = new Map();
  for (const { gridviewId, key } of rows) {
    if (gridviewId === null) continue;
    if (seen.has(gridviewId))
      throw new Error(
        `${what} ${seen.get(gridviewId)} and ${key} both target ${gridviewId}`,
      );
    seen.set(gridviewId, key);
  }
}

/** Appends the staged rows this season uses, with their Jolpica facts. */
function newCircuitRows(plan, values, staged, published, zoneOf) {
  const existing = new Set(published.map((r) => r.id));
  return plan
    .filter((p) => p.gridviewId !== null && !existing.has(p.gridviewId))
    .map((p) => {
      const source = staged.find((r) => r.id === p.gridviewId);
      const jolpica = values.circuits.find((c) => c.circuitId === p.key);
      const latitude = Number(jolpica.lat);
      const longitude = Number(jolpica.long);
      const first = Number(values.circuitFirstSeason[p.key]);
      if (!Number.isFinite(latitude) || !Number.isFinite(longitude))
        throw new Error(`Jolpica ${p.key} has no coordinates`);
      return {
        id: source.id,
        name: jolpica.circuitName,
        timezone: zoneOf(latitude, longitude),
        locality: jolpica.locality,
        country: jolpica.country,
        countryCode: source.countryCode,
        latitude,
        longitude,
        // Absent for a venue that has not held a race yet.
        ...(Number.isInteger(first) ? { firstGrandPrixYear: first } : {}),
      };
    });
}

/**
 * The review plan and, when nothing is left to decide, the season's documents.
 *
 * @param {object} input
 * @param {number} input.season the season to build.
 * @param {string} input.datasetVersion `YYYY.MM.DD.N`.
 * @param {any} input.values pinned Jolpica values of that season.
 * @param {{season: number, mappings: any[]}[]} input.earlier reviewed seasons.
 * @param {{drivers: any, constructors: any, circuits: any, events: any}}
 *   input.registries the published registry documents.
 * @param {{circuits: any[], events: any[]}} input.staged staged rows.
 * @param {{constructors?: object, circuits?: object, events?: object}}
 *   [input.decisions] owner decisions: Jolpica id (or round) -> GridView id.
 * @param {(latitude: number, longitude: number) => string} input.zoneOf
 */
export function buildSeasonContent(input) {
  const { season, datasetVersion, values, registries, staged, zoneOf } = input;
  const decisions = input.decisions ?? {};
  for (const key of Object.keys(decisions))
    if (!['constructors', 'circuits', 'events'].includes(key))
      throw new Error(`Unknown decision group ${key}`);
  if (!/^\d{4}\.\d{2}\.\d{2}\.[1-9]\d*$/.test(datasetVersion))
    throw new Error('The dataset version is not YYYY.MM.DD.N');
  const earlier = input.earlier.filter((e) => e.season < season);
  if (earlier.length === 0) throw new Error('No earlier reviewed season');
  for (const table of ['drivers', 'constructors', 'circuits', 'races'])
    if (!values[table]?.length) throw new Error(`The capture has no ${table}`);

  const drivers = planDrivers(values, registries.drivers, earlier);
  const constructors = planEntity(
    'constructor',
    values,
    registries.constructors.constructors,
    earlier,
    decisions.constructors,
  );
  const circuitRows = [...registries.circuits.circuits, ...staged.circuits];
  const circuits = planEntity(
    'circuit',
    values,
    circuitRows,
    earlier,
    decisions.circuits,
  );
  const eventRows = [...registries.events.events, ...staged.events];
  const events = planEvents(values, eventRows, earlier, decisions.events);
  refuseSharedTargets(constructors, 'Constructors');
  refuseSharedTargets(circuits, 'Circuits');
  refuseSharedTargets(events, 'Rounds');

  const questions = [...constructors, ...circuits, ...events].filter(
    (p) => p.gridviewId === null,
  );
  const plan = {
    season,
    datasetVersion,
    drivers,
    constructors,
    circuits,
    events,
    questions,
  };
  if (questions.length > 0) return { plan, documents: null, profile: null };

  const cite = {
    driver: citation(values, 'drivers'),
    constructor: citation(values, 'constructors'),
    circuit: citation(values, 'circuits'),
    event: citation(values, 'races'),
  };
  const fields = {
    driver: 'driverId',
    constructor: 'constructorId',
    circuit: 'circuitId',
    event: 'eventLocator',
  };
  const key = (entity, providerValue) => ({
    source: 'jolpica',
    entity,
    providerField: fields[entity],
    providerValue,
  });
  const mapped = [
    ...drivers.returning.map((d) => ({
      key: key('driver', d.driverId),
      gridviewId: d.gridviewId,
      observedDriver: d.observed,
    })),
    ...[...constructors, ...circuits].map((p) => ({
      key: key(p.entity, p.key),
      gridviewId: p.gridviewId,
    })),
    ...events.map((p) => ({
      key: key('event', {
        round: Number(p.key),
        raceName: p.name,
        circuitId: p.circuitId,
      }),
      gridviewId: p.gridviewId,
    })),
  ];
  const unmapped = [
    ...drivers.changed.map((d) => ({
      key: key('driver', d.driverId),
      reason: 'identity-pending-curation-review',
      detail:
        `Bound to ${d.gridviewId} in an earlier season, but this capture ` +
        `states a different ${d.differences.map((x) => x.field).join(', ')}. ` +
        'Needs its own review.',
    })),
    ...drivers.rookies.map((d) => ({
      key: key('driver', d.driverId),
      reason: 'no-canonical-gridview-identity',
      detail: 'No earlier season maps this driverId. Needs its own review.',
    })),
  ];
  const note =
    `INTERNAL ONLY. Generated by scripts/identity/season-content.mjs from the pinned ${capturedSeason(values)} ` +
    'Jolpica F1 capture; change the capture or the decisions, not this file. ' +
    internalJolpicaNotice;
  const usedEvents = new Set(events.map((p) => p.gridviewId));
  const published = new Set(registries.events.events.map((r) => r.id));
  const addedEvents = staged.events.filter(
    (r) => usedEvents.has(r.id) && !published.has(r.id),
  );
  const addedCircuits = newCircuitRows(
    circuits,
    values,
    staged.circuits,
    registries.circuits.circuits,
    zoneOf,
  );
  const documents = {
    'provider-mappings': {
      $schema: '../../schemas/provider-mappings.schema.json',
      kind: 'provider-mappings',
      schemaVersion: 2,
      status: 'development',
      season,
      note,
      mappings: mapped.map((m) => ({
        ...m.key,
        gridviewId: m.gridviewId,
        evidence: cite[m.key.entity],
      })),
    },
    'provider-evidence': {
      $schema: '../../schemas/provider-evidence.schema.json',
      kind: 'provider-evidence',
      schemaVersion: 1,
      status: 'development',
      season,
      note,
      identities: [
        ...mapped.map((m) => ({
          ...m.key,
          evidence: cite[m.key.entity],
          ...(m.observedDriver ? { observedDriver: m.observedDriver } : {}),
        })),
        ...unmapped.map((u) => ({ ...u.key, evidence: cite.driver })),
      ],
      acknowledgedUnmapped: unmapped.map(({ key: k, reason, detail }) => ({
        ...k,
        reason,
        detail,
      })),
    },
    'season-metadata': {
      $schema: '../../schemas/season-metadata.schema.json',
      kind: 'season-metadata',
      status: 'development',
      note: 'Generated by scripts/identity/season-content.mjs. Re-issue datasetVersion whenever the reviewed content of the season changes.',
      season,
      datasetVersion,
      seasonLabel: `${season} FIA Formula One World Championship`,
    },
    'event-display-names': {
      $schema: '../../schemas/event-display-names.schema.json',
      kind: 'event-display-names',
      status: 'development',
      note: `The ${season} display names in calendar order: each is the Jolpica F1 raceName of the round (ADR 0033 D6). ${internalJolpicaNotice}`,
      season,
      events: events.map((p) => ({ eventSlug: p.gridviewId, name: p.name })),
    },
    ...(addedCircuits.length > 0
      ? {
          'circuit-registry': {
            ...registries.circuits,
            note: registries.circuits.note + laterCircuitsNote(season),
            circuits: [...registries.circuits.circuits, ...addedCircuits],
          },
        }
      : {}),
    ...(addedEvents.length > 0
      ? {
          'event-registry': {
            ...registries.events,
            events: [...registries.events.events, ...addedEvents],
          },
        }
      : {}),
  };
  const profile = {
    season,
    datasetVersion,
    drivers: registries.drivers.drivers.length,
    constructors: constructors.length,
    circuits: circuits.length,
    events: events.length,
    identities: mapped.length + unmapped.length,
    mappings: mapped.length,
    acknowledged: unmapped.length,
    pendingKeys: [],
  };
  return {
    plan: { ...plan, addedCircuits, addedEvents },
    documents,
    profile,
  };
}

const cell = (value) => String(value ?? '-').replace(/[|\r\n]/g, ' ');
const table = (head, rows) =>
  rows.length === 0
    ? 'None.'
    : [
        `| ${head.join(' | ')} |`,
        `| ${head.map(() => '---').join(' | ')} |`,
        ...rows.map((r) => `| ${r.map(cell).join(' | ')} |`),
      ].join('\n');

/** The one list the owner approves. `digest` is null while questions remain. */
export function approvalList({ plan, profile }, { source, digest, rehearsal }) {
  const { drivers } = plan;
  const person = (o) => `${o.givenName ?? '?'} ${o.familyName ?? '?'}`;
  const by = (rows, basis) => rows.filter((p) => p.basis === basis);
  const attention = [...plan.constructors, ...plan.circuits].filter(
    (p) => p.gridviewId !== null && p.basis !== 'same Jolpica id as before',
  );
  const same = 'same Jolpica id as before';
  const parts = [
    `# ${plan.season} identity content: one approval`,
    rehearsal
      ? '**REHEARSAL.** The capture is of another season. This cannot be approved.'
      : null,
    `Dataset \`${plan.datasetVersion}\`. Source: Jolpica F1 capture of ${source.captureObservedAt}, \`capture.json\` SHA-256 \`${source.captureJsonSha256}\`.`,
    plan.questions.length > 0
      ? `## Decide first (${plan.questions.length})\n\nNothing was built. Put each answer in the decisions file, using an existing GridView ID.\n\n` +
        table(
          ['Kind', 'Jolpica ID or round', 'Jolpica name', 'Circuit'],
          plan.questions.map((q) => [q.entity, q.key, q.name, q.circuitId]),
        )
      : digest === null
        ? null
        : `Approving this list approves everything in sections 1 to 4, with digest \`${digest}\`. Section 5 is not covered.`,
    `## 1. Returning drivers linked (${drivers.returning.length})\n\nSame Jolpica ID as an earlier season, and the same first name, last name and birth date.\n\n` +
      table(
        ['GridView ID', 'Jolpica ID', 'Name', 'Born'],
        drivers.returning.map((d) => [
          d.gridviewId,
          d.driverId,
          person(d.observed),
          d.observed.dateOfBirth,
        ]),
      ),
    `## 2. Teams and circuits\n\n${by(plan.constructors, same).length} of ${plan.constructors.length} teams and ${by(plan.circuits, same).length} of ${plan.circuits.length} circuits keep the GridView ID their Jolpica ID already had. The others:\n\n` +
      table(
        ['Kind', 'GridView ID', 'Jolpica ID', 'Jolpica name', 'Why'],
        attention.map((p) => [p.entity, p.gridviewId, p.key, p.name, p.basis]),
      ),
    `## 3. Calendar (${plan.events.length})\n\n` +
      table(
        ['Round', 'Published name', 'GridView event', 'Circuit', 'Why'],
        plan.events.map((p) => [
          p.key,
          p.name,
          p.gridviewId,
          p.circuitId,
          p.basis,
        ]),
      ),
    `## 4. Added to the shared registries\n\n` +
      table(
        ['Kind', 'GridView ID', 'Name', 'Facts'],
        [
          ...(plan.addedCircuits ?? []).map((c) => [
            'circuit',
            c.id,
            c.name,
            `${c.locality}, ${c.country}; ${c.timezone}; first race ${c.firstGrandPrixYear ?? 'none yet'}; length and lap record not set`,
          ]),
          ...(plan.addedEvents ?? []).map((e) => ['event', e.id, e.name, '-']),
        ],
      ),
    `## 5. Not in this approval: individual reviews (${drivers.rookies.length + drivers.changed.length})\n\nEach stays unlinked until its own review after the import.\n\n**New drivers**\n\n` +
      table(
        ['Jolpica ID', 'Name', 'Born', 'May already be'],
        drivers.rookies.map((d) => [
          d.driverId,
          person(d.observed),
          d.observed.dateOfBirth,
          d.possiblePeople.join(', ') || '-',
        ]),
      ) +
      '\n\n**Known drivers whose facts changed**\n\n' +
      table(
        ['GridView ID', 'Jolpica ID', 'Field', 'Reviewed', 'Jolpica now'],
        drivers.changed.flatMap((d) =>
          d.differences.map((x) => [
            d.gridviewId,
            d.driverId,
            x.field,
            x.reviewed,
            x.jolpica,
          ]),
        ),
      ),
    `## For information: known drivers not in this capture (${drivers.absent.length})\n\n` +
      (drivers.absent.map((d) => d.gridviewId).join(', ') || 'None.'),
    profile
      ? `## Corpus profile\n\n\`\`\`json\n${JSON.stringify(profile, null, 2)}\n\`\`\``
      : null,
    'Data from [Jolpica F1](https://github.com/jolpica/jolpica-f1), [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/); this list stays under the same licence. GridView is unofficial and not affiliated with Formula 1 or the FIA.',
  ];
  return parts.filter((p) => p !== null).join('\n\n') + '\n';
}
