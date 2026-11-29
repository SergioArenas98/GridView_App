/// Why a master could not be turned into publishable variants. Stable codes, so a
/// refusal is deterministic and testable rather than a message to pattern-match.
export type MediaProcessingErrorCode =
  | 'input-empty'
  | 'input-too-large'
  | 'input-unsupported-format'
  | 'input-format-mismatch'
  | 'input-animated'
  | 'input-unreadable'
  | 'input-no-dimensions'
  | 'input-too-many-pixels'
  | 'input-decode-failed'
  | 'source-missing'
  | 'source-not-regular-file'
  | 'source-unreadable'
  | 'source-outside-register'
  | 'master-too-small'
  | 'output-invalid';

/// Processing refused a master. Thrown before any variant is returned, and so
/// before any object-store interaction: publication processes every master
/// before it touches the store.
export class MediaProcessingError extends Error {
  readonly code: MediaProcessingErrorCode;

  constructor(
    code: MediaProcessingErrorCode,
    message: string,
    options?: ErrorOptions,
  ) {
    super(message, options);
    this.name = 'MediaProcessingError';
    this.code = code;
  }
}
