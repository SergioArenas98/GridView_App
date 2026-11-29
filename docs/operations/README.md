# Operations documentation

Start with [current backend operations](../technical/GridView_Backend_Operations.md)
for production Jolpica transport, automatic race updates, failure handling,
alerts, maintenance and recovery. Its dated Phase 5B sections are historical.

| Document | Use |
|---|---|
| [Automatic updates](../release/automatic-updates.md) | Polling/settling cadence, failure matrix, budgets, accepted limitations and activation evidence |
| [Identity catalog runbook](GridView_Identity_Catalog_Runbook.md) | Authority, receipts, custody and recovery restrictions, with current-use notes |
| [Identity admin guide](GridView_Identity_Admin_U5_Guide.md) | Individual-role CLI/API contracts and exact-operation recovery |
| [U11 record](GridView_Identity_Catalog_U11.md) | Dated remote gates, approvals, cutover, recovery drill and production provenance |
| [Production release plan](../release/production-release-plan.md) | Existing Play identity, published 2.0.0+9 status, artifact custody and historical rollout procedures |
| [Jolpica closure audit](2026-11-25-jolpica-worktree-closure-audit.md) | Preservation inventory, private U8 evidence disposition, dependencies and approval-gated cleanup |

The older descriptions below retain their original phase context. U2-U10
reports, U11 approval/proposal packets, R0/P0 seeds and tracked preservation
records remain provenance. Read their dates and later amendments before using
a pending/unauthorized statement as current status. Raw logs, catalog exports,
credentials, backups, release bundles and mappings stay outside Git.

- `GridView_Staging_Edge_Runbook.md` — Cloudflare **staging** deployment of the
  edge API: account selection, config, secrets, deploy/dry-run, initial sync,
  public smoke, ETag/HEAD/304, admin-security, rollback, observability/redaction,
  scheduled handler, KV eventual-consistency and cache-purge limitations,
  Flutter staging run, and production prerequisites.

- `GridView_Provider_Mapping_Guide.md` — the curated provider-identifier
  mapping registry: how an unmapped-identity signal is detected and read, how
  to verify the intended GridView identity against the canonical registry, how
  to add a mapping or an intentional alias without changing a public ID, how a
  genuinely new entity is handled, how wrong mappings are corrected through
  code review, why duplicate/ambiguous/dangling records fail closed, which
  checks must run, and why string similarity and slug minting are forbidden.
  Current runtime authority follows the reviewed catalog (ADRs 0029-0031);
  the original dormant-registry phase is historical.

- `GridView_Frozen_Test_APK_Runbook.md` — the test-only frozen-data APK: a
  separately authorized Jolpica capture, offline generation, owner review,
  conversion to fixtures and a staging debug APK built from a throwaway
  `git archive` export. The APK shows a fixed snapshot and receives no live
  updates. Its original never-run status is historical; use the dated capture
  records before reusing this separately authorized procedure.

Original Phase 5B follow-up topics (now covered by the current documents above):

- Incident runbook.
- Release checklist.
- Legacy shutdown record.
- Synchronization and quota monitoring notes.

See `../technical/GridView_Backend_Scheme.md` (section 35) for the minimum
runbook scenarios.
