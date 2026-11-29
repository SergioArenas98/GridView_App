import type { ValidationIssue } from '../contract/validation';
import { validateMeta } from '../contract/validation';
import type { StoredSnapshot } from '../storage/types';
import { validateSeasonMediaCatalog } from '../contract/normalized/season-media';

export interface SnapshotValidator {
  validate(document: StoredSnapshot): ValidationIssue[];
}

export class RuntimeSnapshotValidator implements SnapshotValidator {
  validate(document: StoredSnapshot): ValidationIssue[] {
    const issues = validateMeta(
      { ...document.meta, requestId: 'validation-request' },
      'season' in document.meta ? 'SeasonSnapshotMeta' : 'SnapshotMeta',
    );
    if (!isRecord(document.data)) {
      if (!Array.isArray(document.data)) {
        issues.push({ path: 'data', message: 'must be an object or array' });
      }
    }
    if (document.documentName === 'calendar' && !Array.isArray(document.data)) {
      issues.push({ path: 'data', message: 'must be an array' });
    }
    if (document.documentName === 'drivers' && !Array.isArray(document.data)) {
      issues.push({ path: 'data', message: 'must be an array' });
    }
    if (
      document.documentName === 'constructors' &&
      !Array.isArray(document.data)
    ) {
      issues.push({ path: 'data', message: 'must be an array' });
    }
    if (document.documentName === 'circuits' && !Array.isArray(document.data)) {
      issues.push({ path: 'data', message: 'must be an array' });
    }
    if (
      document.documentName === 'standings:drivers' &&
      !Array.isArray(document.data)
    ) {
      issues.push({ path: 'data', message: 'must be an array' });
    }
    if (
      document.documentName === 'standings:constructors' &&
      !Array.isArray(document.data)
    ) {
      issues.push({ path: 'data', message: 'must be an array' });
    }
    if (document.documentName === 'media') {
      // The closed catalog contract and its semantic rules (ADR 0032 D1),
      // for the season the document is published under. The derived digest
      // is checked where publication can await it (`media-policy.ts`).
      const season = 'season' in document.meta ? document.meta.season : null;
      if (typeof season !== 'number') {
        issues.push({ path: 'meta.season', message: 'is required' });
      } else {
        const checked = validateSeasonMediaCatalog(document.data, { season });
        for (const issue of checked.issues) {
          issues.push({ path: issue.path, message: issue.code });
        }
        for (const problem of checked.problems) {
          issues.push({ path: problem.path, message: problem.code });
        }
      }
    }
    if (JSON.stringify(document.data).includes('providerId')) {
      issues.push({
        path: 'data',
        message: 'must not expose provider identifiers',
      });
    }
    return issues;
  }
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === 'object' && value !== null && !Array.isArray(value);
}

export const runtimeSnapshotValidator = new RuntimeSnapshotValidator();
