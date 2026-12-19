# Architecture Decision Records

This directory contains the Architecture Decision Records (ADRs) for the
GridView reconstruction.

## Conventions

- One decision per file, numbered sequentially: `NNNN-short-title.md`.
- Status values: Proposed, Accepted, Superseded, Rejected.
- A superseded ADR is never deleted; it is marked Superseded with a link to
  its replacement.

## Index

| ADR | Title | Status |
|---|---|---|
| [0001](0001-retain-flutter-for-the-reconstruction.md) | Retain Flutter for the reconstruction | Accepted |
| [0002](0002-replace-spring-boot-backend-with-cloudflare-edge-api.md) | Replace Spring Boot backend with Cloudflare edge API | Accepted |
| [0003](0003-monorepo-with-flutter-at-repository-root.md) | Monorepo with Flutter at the repository root | Accepted |
| [0004](0004-drift-local-database.md) | Drift local database and database file identity | Accepted |
| [0005](0005-snapshot-conflict-and-freshness.md) | Snapshot conflict rule and freshness semantics | Accepted |
| [0006](0006-riverpod-state-and-result-pattern.md) | Riverpod state management and the result/state pattern | Accepted |
| [0007](0007-versioned-kv-publication-active-pointer.md) | Versioned KV publication with active pointer | Accepted |
| [0008](0008-weak-etag-strategy-with-request-ids.md) | Weak ETags with per-request request IDs | Accepted |
| [0009](0009-protected-staging-administration-token.md) | Protected administration with injected token | Accepted |
| [0010](0010-workers-kv-consistency-limitation.md) | Workers KV consistency limitation | Accepted |
| [0011](0011-typed-conditional-http-results.md) | Typed conditional HTTP results | Accepted |
| [0012](0012-304-with-missing-local-data-recovery.md) | Recovering from a 304 with missing local data | Accepted |
| [0013](0013-per-resource-refresh-deduplication.md) | Per-resource refresh deduplication | Accepted |
| [0014](0014-bootstrap-atomic-persistence-and-metadata-isolation.md) | Bootstrap atomic persistence and metadata isolation | Accepted |
| [0015](0015-application-synchronization-policy.md) | Application startup, foreground and manual synchronization policy | Accepted (amended 2026-11-29 by 0032) |
| [0016](0016-production-only-firebase-observability.md) | Production-only Firebase observability behind an application boundary | Accepted |
| [0017](0017-selected-non-fatal-reporting.md) | A narrow non-fatal allowlist with enum-only diagnostic context | Accepted |
| [0018](0018-advertising-not-retained-for-v1.md) | Advertising is not retained for v1 | Accepted |
| [0019](0019-formula-one-provider-legal-gate.md) | Formula 1 data sources under a public-licence compliance model | Accepted |
| [0020](0020-provider-source-observation-and-reconciliation.md) | Source observation, reconciled ordering and the settling design | Accepted |
| [0021](0021-hardened-provider-boundary-and-durable-object-rate-limiter.md) | Hardened outbound provider boundary and Durable Object rate limiter | Accepted |
| [0022](0022-curated-provider-identifier-mappings.md) | Curated provider-identifier mapping registry | Accepted |
| [0023](0023-multi-source-provider-coordination.md) | Multi-source provider coordination | Accepted |
| [0024](0024-deep-normalized-contract-validation.md) | Deep normalized-contract validation at the coordination boundary | Accepted |
| [0025](0025-season-publication-authority-and-rollback-republication.md) | Season publication authority and rollback republication | Accepted (D8 amended 2026-11-29 by 0032) |
| [0026](0026-season-participation-semantics-and-derivation.md) | Season participation semantics and derivation | Accepted |
| [0027](0027-legacy-preference-migration-and-storage-removal.md) | Legacy preference migration and legacy storage removal | Accepted |
| [0028](0028-automatic-end-to-end-season-updates.md) | Automatic end-to-end season updates | Accepted |

### Identity management ADRs

| ADR                                                                        | Title                                                      | Status   |
| -------------------------------------------------------------------------- | ---------------------------------------------------------- | -------- |
| [0029](0029-persistent-identity-discovery-and-reviewed-runtime-catalog.md) | Persistent identity discovery and reviewed runtime catalog | Accepted |
| [0030](0030-provider-driver-inventory-and-required-identity-closure.md)    | Provider driver inventory and required identity closure    | Accepted |
| [0031](0031-identity-review-authority-and-catalog-cutover.md)              | Identity review authority and catalog cutover              | Accepted |

### Media ADRs

| ADR | Title | Status |
| --- | --- | --- |
| [0032](0032-season-media-catalog.md) | Season media catalog | Accepted |

### Published content ADRs

| ADR | Title | Status |
| --- | --- | --- |
| [0033](0033-published-curated-content.md) | Published curated content | Accepted |

ADR 0033 was accepted on 2026-12-19. It records owner decisions D1-D9 of the
backend data remediation plan and the remediation sequence. It changes no
code, content, catalog revision or publication, and each step in its sequence
needs separate approval. ADRs 0019, 0022, 0023, 0028 and 0031 carry dated
notes that point to it. None is superseded.

ADR 0032 was accepted on 2026-11-29 as **architecture only**. Nothing in it is
implemented. M3-M11 each need separate approval, and the ADR authorizes no
deployment, provisioning, acquisition or publication. It amends two ADRs, and
each records its amendment as "Media amendment - 2026-11-29":

- ADR 0025 D8, for one document: a rollback carries the active release's
  `media` document forward (ADR 0032 D6; takes effect in M4);
- ADR 0015's first-use and automatic-scope policies: a successful first-use
  bootstrap is followed by one season media catalog refresh in the same run,
  and the current season's catalog joins the automatic core set (ADR 0032 D3;
  takes effect in M6).

## Identity architecture approval - 2026-11-13

ADRs 0029-0031 accept PO-1 through PO-8 under U0 only. Accepted denotes an
architectural decision, not implemented code, provisioned credentials or
deployment authorization. U1-U11 remain pending separate approval. ADRs 0009,
0020, 0022-0026 and 0028 retain their original reasoning and have dated partial
amendments/supplements; none is superseded in full. See the
[implementation roadmap](../technical/GridView_Implementation_Plan.md#31-identity-management-u0-approval-and-u1-u11-gates).
