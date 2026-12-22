/**
 * Deterministic JSON text for season batches, and their digests.
 *
 * The same value always yields the same bytes, whatever order its keys were
 * built in: object keys are sorted by UTF-8 byte order, indentation is two
 * spaces, line endings are `\n` and the text ends with one newline. Readable
 * review diffs and a stable SHA-256 come from the same text.
 *
 * Only JSON values are accepted. `undefined` object members are omitted, as
 * `JSON.stringify` omits them; anything else that JSON cannot represent - a
 * non-finite number, `undefined` in an array, a function, a symbol, a bigint,
 * a non-plain object - is refused rather than silently converted.
 */

import { compareUtf8 } from '../publication/canonical/ordering';

export class CanonicalJsonError extends Error {
  constructor() {
    super('The value is not representable as canonical JSON.');
    this.name = 'CanonicalJsonError';
  }
}

function isPlainObject(value: object): boolean {
  const prototype = Object.getPrototypeOf(value) as unknown;
  return prototype === Object.prototype || prototype === null;
}

/** `record`'s present keys in canonical order. Parsed canonical text is
 * already in order, so the sort is skipped when nothing is out of place. */
function orderedKeys(record: Record<string, unknown>): string[] {
  const keys = Object.keys(record).filter((key) => record[key] !== undefined);
  for (let i = 1; i < keys.length; i += 1)
    if (compareUtf8(keys[i - 1]!, keys[i]!) > 0) return keys.sort(compareUtf8);
  return keys;
}

function write(value: unknown, indent: string): string {
  if (value === null) return 'null';
  switch (typeof value) {
    case 'boolean':
      return value ? 'true' : 'false';
    case 'number':
      if (!Number.isFinite(value)) throw new CanonicalJsonError();
      return JSON.stringify(value);
    case 'string':
      return JSON.stringify(value);
    case 'object':
      break;
    default:
      throw new CanonicalJsonError();
  }
  const inner = `${indent}  `;
  let out = '';
  if (Array.isArray(value)) {
    if (value.length === 0) return '[]';
    // By index, so a hole is refused like any other `undefined`.
    for (let i = 0; i < value.length; i += 1) {
      const item: unknown = value[i];
      if (item === undefined) throw new CanonicalJsonError();
      out += `${i === 0 ? '' : ',\n'}${inner}${write(item, inner)}`;
    }
    return `[\n${out}\n${indent}]`;
  }
  if (!isPlainObject(value)) throw new CanonicalJsonError();
  const record = value as Record<string, unknown>;
  const keys = orderedKeys(record);
  if (keys.length === 0) return '{}';
  for (const key of keys)
    out += `${out === '' ? '' : ',\n'}${inner}${JSON.stringify(key)}: ${write(record[key], inner)}`;
  return `{\n${out}\n${indent}}`;
}

/** The canonical text of `value`, ending in exactly one `\n`. */
export function canonicalJson(value: unknown): string {
  return `${write(value, '')}\n`;
}

/** Lower-case hexadecimal SHA-256 of `bytes`. */
export async function sha256Hex(bytes: Uint8Array): Promise<string> {
  const digest = await crypto.subtle.digest('SHA-256', bytes);
  return [...new Uint8Array(digest)]
    .map((byte) => byte.toString(16).padStart(2, '0'))
    .join('');
}

const encoder = new TextEncoder();

/** The UTF-8 bytes of `text`. */
export function utf8(text: string): Uint8Array {
  return encoder.encode(text);
}
