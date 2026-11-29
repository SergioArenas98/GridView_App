import { readFileSync, readdirSync } from 'node:fs';
import { readFile } from 'node:fs/promises';
import { createRequire } from 'node:module';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

import type { ValidateFunction } from 'ajv';
import { Ajv2020 } from 'ajv/dist/2020.js';

import type { MediaRightsRegister } from './rights.ts';
import { sourcePathProblem } from './source-files.ts';

// `ajv-formats` is CommonJS with only a default export, which `nodenext` and
// `bundler` resolution type differently; requiring it is identical under both.
const addFormats = createRequire(import.meta.url)(
  'ajv-formats',
) as typeof import('ajv-formats').default;

// Loads the media rights register through its canonical JSON Schema, the same
// way `npm run validate:content` checks it: Ajv (draft 2020-12) with every
// schema under `content/schemas`, and `$schema` treated as an editor hint.
//
// This decides only whether the register is *well formed*. Whether a record may
// be published is still the rights gate's decision (`rights.ts`), with its own
// refusal reasons: a structurally valid `pending` record loads here and is
// refused there.

const here = dirname(fileURLToPath(import.meta.url));
const schemasDir = resolve(here, '..', '..', '..', '..', 'content', 'schemas');
const RIGHTS_SCHEMA_ID =
  'https://gridview.local/schemas/media-rights.schema.json';

/// The register is not a well-formed media rights register. [problems] lists
/// every finding, in the validator's stable order.
export class MediaRegisterError extends Error {
  readonly problems: readonly string[];

  constructor(source: string, problems: readonly string[]) {
    super(
      `The media rights register ${source} is invalid:\n  - ${problems.join('\n  - ')}`,
    );
    this.name = 'MediaRegisterError';
    this.problems = problems;
  }
}

let compiled: ValidateFunction | undefined;

function rightsValidator(): ValidateFunction {
  if (compiled) return compiled;
  const ajv = new Ajv2020({ allErrors: true, strict: false });
  addFormats(ajv);
  for (const file of readdirSync(schemasDir).sort()) {
    if (!file.endsWith('.schema.json')) continue;
    ajv.addSchema(JSON.parse(readFileSync(join(schemasDir, file), 'utf8')));
  }
  const validate = ajv.getSchema(RIGHTS_SCHEMA_ID);
  if (!validate) throw new Error(`Schema ${RIGHTS_SCHEMA_ID} was not found.`);
  compiled = validate;
  return validate;
}

/// Parses and validates register [text]; [source] names it in errors.
export function parseRightsRegister(
  text: string,
  source = '(text)',
): MediaRightsRegister {
  let raw: unknown;
  try {
    raw = JSON.parse(text);
  } catch {
    throw new MediaRegisterError(source, ['is not valid JSON']);
  }
  if (typeof raw !== 'object' || raw === null || Array.isArray(raw)) {
    throw new MediaRegisterError(source, ['(root) must be a JSON object']);
  }
  const data: Record<string, unknown> = { ...(raw as Record<string, unknown>) };
  delete data.$schema;

  const validate = rightsValidator();
  if (!validate(data)) {
    throw new MediaRegisterError(
      source,
      (validate.errors ?? []).map((error) => {
        const extra =
          'additionalProperty' in error.params
            ? ` (${String(error.params.additionalProperty)})`
            : '';
        return `${error.instancePath || '(root)'} ${error.message ?? 'is invalid'}${extra}`;
      }),
    );
  }

  const register = data as unknown as MediaRightsRegister;
  const pathProblems = register.assets.flatMap((record, index) => {
    const problem = sourcePathProblem(record.sourceFile);
    return problem === null
      ? []
      : [
          `/assets/${index}/sourceFile ${JSON.stringify(record.sourceFile)} ${problem}`,
        ];
  });
  if (pathProblems.length > 0) {
    throw new MediaRegisterError(source, pathProblems);
  }
  return register;
}

/// Reads and validates the register file at [path].
export async function loadRightsRegister(
  path: string,
): Promise<MediaRightsRegister> {
  return parseRightsRegister(await readFile(path, 'utf8'), path);
}
