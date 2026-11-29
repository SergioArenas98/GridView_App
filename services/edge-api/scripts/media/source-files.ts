import { constants } from 'node:fs';
import { lstat, open, realpath } from 'node:fs/promises';
import { dirname, isAbsolute, relative, resolve } from 'node:path';

import { MediaProcessingError } from './errors.ts';
import {
  MEDIA_INPUT_POLICY,
  declaredInputFormat,
  sniffInputFormat,
  type MediaInputPolicy,
} from './input-policy.ts';
import type { SourceMasterReader } from './publish.ts';
import type { SourceMasterProbe } from './rights.ts';

// Source masters are named in the rights register by `sourceFile`, which the
// schema defines as a path relative to the register file. These functions are
// the one place that turns that name into a file, so the CLI never depends on
// the process working directory.

/// Why [sourceFile] is not an acceptable register-relative path, or `null`.
///
/// Forward-slash relative paths only, below the register's directory: no
/// absolute or drive paths, no `.`/`..` or empty segments, no backslashes, no
/// colons (drive letters, alternate data streams) and no control characters.
export function sourcePathProblem(sourceFile: string): string | null {
  if (sourceFile.length === 0) return 'is empty';
  for (let i = 0; i < sourceFile.length; i++) {
    const code = sourceFile.charCodeAt(i);
    if (code < 0x20 || code === 0x7f) return 'contains a control character';
  }
  if (sourceFile.includes('\\')) return 'uses a backslash; use forward slashes';
  if (sourceFile.includes(':')) {
    return 'contains a colon; drive letters and streams are not allowed';
  }
  if (sourceFile.startsWith('/')) {
    return 'is absolute; it must be relative to the register file';
  }
  const segments = sourceFile.split('/');
  if (segments.some((segment) => segment === '')) {
    return 'has an empty path segment';
  }
  if (segments.some((segment) => segment === '.' || segment === '..')) {
    return 'contains a "." or ".." segment';
  }
  return null;
}

/// The absolute path of [sourceFile], resolved against the directory of the
/// register at [registerPath].
export function resolveSourceMaster(
  registerPath: string,
  sourceFile: string,
): string {
  return resolveUnderRoot(dirname(resolve(registerPath)), sourceFile);
}

/// The absolute path of [sourceFile] under the masters root [root], refusing
/// anything that is not a contained, register-style relative path.
export function resolveUnderRoot(root: string, sourceFile: string): string {
  const problem = sourcePathProblem(sourceFile);
  if (problem !== null) {
    throw new Error(
      `Invalid sourceFile ${JSON.stringify(sourceFile)}: it ${problem}.`,
    );
  }
  const base = resolve(root);
  const full = resolve(base, ...sourceFile.split('/'));
  const inside = relative(base, full);
  if (inside === '' || inside.startsWith('..') || isAbsolute(inside)) {
    throw new Error(
      `Invalid sourceFile ${JSON.stringify(sourceFile)}: it resolves outside the masters root.`,
    );
  }
  return full;
}

/// Reads the master at [path], refusing anything that is not a non-empty regular
/// file of at most [maxBytes]. The size is checked before reading, and at most
/// `maxBytes + 1` bytes are ever read, so a file that grows in between is still
/// refused rather than buffered without bound. A symbolic link as the final path
/// component is refused, not followed; containment against links or junctions
/// in *intermediate* directories is checked by [sourceMasterAccess].
export async function readSourceMaster(
  path: string,
  maxBytes: number,
): Promise<Buffer> {
  let info;
  try {
    info = await lstat(path);
  } catch (error: unknown) {
    throw new MediaProcessingError(
      'source-missing',
      `The source master ${JSON.stringify(path)} does not exist.`,
      { cause: error },
    );
  }
  if (!info.isFile()) {
    throw new MediaProcessingError(
      'source-not-regular-file',
      `The source master ${JSON.stringify(path)} is not a regular file (directories and links are refused).`,
    );
  }
  if (info.size === 0) {
    throw new MediaProcessingError(
      'input-empty',
      'The source master is empty.',
    );
  }
  if (info.size > maxBytes) {
    throw new MediaProcessingError(
      'input-too-large',
      `The source master is ${info.size} bytes, over the ${maxBytes}-byte limit.`,
    );
  }

  const handle = await openNoFollow(path);
  try {
    const buffer = Buffer.alloc(Math.min(info.size, maxBytes) + 1);
    let total = 0;
    while (total < buffer.length) {
      const { bytesRead } = await handle.read(
        buffer,
        total,
        buffer.length - total,
        total,
      );
      if (bytesRead === 0) break;
      total += bytesRead;
    }
    if (total > maxBytes) {
      throw new MediaProcessingError(
        'input-too-large',
        `The source master grew past the ${maxBytes}-byte limit while being read.`,
      );
    }
    if (total === 0) {
      throw new MediaProcessingError(
        'input-empty',
        'The source master is empty.',
      );
    }
    return buffer.subarray(0, total);
  } finally {
    await handle.close();
  }
}

/// Opens [path] read-only, with `O_NOFOLLOW` where the platform has it (not
/// Windows) so a final-component link swapped in after a check is not followed.
/// Failures become a typed refusal rather than a raw filesystem error.
async function openNoFollow(path: string) {
  try {
    return await open(
      path,
      constants.O_RDONLY |
        ((constants as { O_NOFOLLOW?: number }).O_NOFOLLOW ?? 0),
    );
  } catch (error: unknown) {
    throw new MediaProcessingError(
      'source-unreadable',
      `The source master ${JSON.stringify(path)} could not be opened.`,
      { cause: error },
    );
  }
}

/// Whether the real path of [path] lies inside the real masters root [root].
///
/// The lexical check in [resolveUnderRoot] and `lstat` on the final component
/// cannot see a symbolic link or Windows junction used as an *intermediate*
/// directory; resolving both real paths can.
async function realPathInsideRoot(
  root: string,
  path: string,
): Promise<boolean> {
  const base = await realpath(resolve(root));
  const real = await realpath(path);
  const inside = relative(base, real);
  return inside !== '' && !inside.startsWith('..') && !isAbsolute(inside);
}

/// The rights-gate probe and the publication reader for a register on disk, both
/// resolving `sourceFile` under the masters root and [policy]. The root is
/// [mastersRoot] when given (the operator workspace, ADR 0032 D10) and the
/// register's directory otherwise, which keeps the M2b behaviour unchanged.
///
/// Both refuse a master whose real path leaves the masters root, so a linked or
/// junctioned directory cannot redirect a read elsewhere.
///
/// The probe is deliberately light - existence, regular file, size bound, real
/// path inside the register directory and a signature that matches the declared
/// extension - so the rights gate can refuse an obviously unusable master for
/// every asset before any master is processed. It never throws: anything it
/// cannot establish is reported invalid. Full validation, including decoding,
/// happens in processing.
export function sourceMasterAccess(
  registerPath: string,
  policy: MediaInputPolicy = MEDIA_INPUT_POLICY,
  mastersRoot?: string,
): { readonly probe: SourceMasterProbe; readonly read: SourceMasterReader } {
  const root = resolve(mastersRoot ?? dirname(resolve(registerPath)));
  const probe: SourceMasterProbe = async (sourceFile) => {
    let path: string;
    try {
      path = resolveUnderRoot(root, sourceFile);
    } catch {
      return { exists: false, valid: false };
    }
    let info;
    try {
      info = await lstat(path);
    } catch {
      return { exists: false, valid: false };
    }
    if (
      !info.isFile() ||
      info.size === 0 ||
      info.size > policy.maxEncodedBytes
    ) {
      return { exists: true, valid: false };
    }
    try {
      if (!(await realPathInsideRoot(root, path))) {
        return { exists: true, valid: false };
      }
      const handle = await openNoFollow(path);
      try {
        const header = Buffer.alloc(16);
        const { bytesRead } = await handle.read(header, 0, header.length, 0);
        const actual = sniffInputFormat(header.subarray(0, bytesRead));
        const declared = declaredInputFormat(sourceFile);
        return { exists: true, valid: actual !== null && actual === declared };
      } finally {
        await handle.close();
      }
    } catch {
      return { exists: true, valid: false };
    }
  };
  const read: SourceMasterReader = async (sourceFile) => {
    const path = resolveUnderRoot(root, sourceFile);
    let inside: boolean;
    try {
      inside = await realPathInsideRoot(root, path);
    } catch (error: unknown) {
      throw new MediaProcessingError(
        'source-missing',
        `The source master ${JSON.stringify(sourceFile)} does not exist.`,
        { cause: error },
      );
    }
    if (!inside) {
      throw new MediaProcessingError(
        'source-outside-register',
        `The source master ${JSON.stringify(sourceFile)} resolves, through a link or junction, outside the masters root.`,
      );
    }
    return readSourceMaster(path, policy.maxEncodedBytes);
  };
  return { probe, read };
}
