> **Identity architecture update, 2026-11-13:** [Section 31](#31-identity-management-u0-approval-and-u1-u11-gates)
> records approved U0 and the pending U1-U11 roadmap. This supplements Phase 9
> and the Definition of Ready; it authorizes no implementation or deployment.
> Existing investigation notes and their evidence limitations remain intact.

# GridView - Implementation Plan

## Current delivery status

Visual Evolution V1 is complete. [PR #122](https://github.com/SergioArenas98/GridView_App/pull/122)
merged on 1 December 2026 at 4cb87f0, with 3,423 Flutter tests passed,
one intentional skip, zero failures and all 85 canonical Linux goldens
matching exactly. The [design system](GridView_Design_System.md) describes the
implemented UI. The sections below retain the original reconstruction
phases and acceptance criteria.

The owner confirmed the 2.0.0 (9) Google Play release.
[Release record](../release/production-release-plan.md#published-release-and-artifact-custody--owner-confirmation-2026-11-25)
Production season updates are active per the
[operations record](GridView_Backend_Operations.md#current-production-operation-consolidated-2026-11-25).
Season media rendering is implemented, with no season media advertised in production and
rights-pending candidates held privately. [Media status](GridView_Media.md#22-season-media-status-and-local-review)

The V1 exploration archive is under Documents/GridView-Archive/
Visual-Evolution-V1-Closeout-2026-12-01 on the owner machine. Its manifest records
the integration commit, the V1 branch tip a363868, source paths and verification
hashes. The pre-cleanup repository is also recoverable from the
[PR #122 merge tree](https://github.com/SergioArenas98/GridView_App/tree/4cb87f0b923a7ef6faa1e9d259c61943a1b8642a).
Treat the prototypes, illustrations and comparison evidence as optional
historical research for a specific question.

## Document information

- Product: GridView
- Document type: Implementation Plan
- Version: 0.1
- Status: Draft
- Platform: Android
- Mobile technology: Flutter
- Backend technology: Cloudflare Workers with TypeScript
- Existing Android application ID: `com.sejuma.gridview`
- Related documents:
  - `GridView_PRD.md`
  - `GridView_App_Flow.md`
  - [Implemented design system](GridView_Design_System.md)
  - `GridView_TRD.md`
  - `GridView_Backend_Scheme.md`
- Product phase: Complete reconstruction of the existing application
- Document date: 2026-07-17

---

## 1. Purpose

This document defines the implementation sequence for reconstructing GridView while preserving the existing Google Play application identity.

It converts the product, design and technical decisions into an actionable delivery plan.

The plan establishes:

- Work phases.
- Dependencies.
- Milestones.
- Deliverables.
- Technical validation gates.
- Testing expectations.
- Migration activities.
- Release preparation.
- Legacy-system retirement.
- Definition of completion.

The plan is intentionally structured around validated vertical slices rather than building all backend, frontend or design work independently and integrating them only at the end.

---

## 2. Delivery principles

### 2.1 Build the foundation once

The reconstruction must create a stable basis for future features. Temporary shortcuts that reproduce the fragility of the legacy project are not acceptable.

### 2.2 Validate architecture through working features

The architecture should be proven through a complete vertical slice before it is repeated across every feature.

### 2.3 Use mocks before committing to the production provider

Mobile and backend development should progress using stable mock contracts while provider rights and licensing are resolved.

### 2.4 Keep the app usable throughout synchronization

The local database is the immediate source for UI rendering. Network requests update the database without blocking the whole application.

### 2.5 Integrate continuously

Every phase must leave the repository in a buildable and testable state.

### 2.6 Preserve the published application identity

The implementation may replace almost all code, but it must preserve:

- `com.sejuma.gridview`.
- Compatible signing.
- Monotonically increasing Android version codes.
- Upgrade compatibility with the current published application.

### 2.7 Scope discipline

The first reconstructed release includes only:

- Home.
- Calendar.
- Grand Prix details.
- Circuits.
- Drivers.
- Teams.
- Drivers' standings.
- Constructors' standings.
- Basic settings.

New ideas must be recorded for later phases rather than inserted into the v1 reconstruction.

---

## 3. Overall delivery model

The project will be implemented through the following phases:

```mermaid
flowchart TD
    P0[Phase 0: Security and preservation]
    P1[Phase 1: Repository and project foundation]
    P2[Phase 2: Contract and mock data]
    P3[Phase 3: Design system and app shell]
    P4[Phase 4: Vertical architecture proof]
    P5[Phase 5: Backend foundation]
    P6[Phase 6: Core domain and local data]
    P7[Phase 7: Feature implementation]
    P8[Phase 8: Media, localization and settings]
    P9[Phase 9: Provider integration]
    P10[Phase 10: Hardening and migration]
    P11[Phase 11: Google Play release]
    P12[Phase 12: Legacy retirement]

    P0 --> P1
    P1 --> P2
    P2 --> P3
    P2 --> P4
    P3 --> P4
    P4 --> P5
    P4 --> P6
    P5 --> P7
    P6 --> P7
    P7 --> P8
    P5 --> P9
    P8 --> P10
    P9 --> P10
    P10 --> P11
    P11 --> P12
```

Some phases may overlap once their dependencies are satisfied, but release gates must remain sequential.

---

## 4. Milestones

| Milestone | Outcome |
|---|---|
| M0 | Legacy project secured and preserved |
| M1 | New repository structure and CI operational |
| M2 | GridView API v1 contract and fixtures approved |
| M3 | Design system and navigation shell operational |
| M4 | End-to-end vertical slice working offline |
| M5 | Cloudflare backend foundation deployed to staging |
| M6 | All core data stored and queried through Drift |
| M7 | All core product screens implemented with mock/staging data |
| M8 | Media, localization, settings and accessibility baseline completed |
| M9 | Adopted data sources integrated under their public licence, and production snapshots generated. **No provider approval is involved** — see [ADR 0019](../adr/0019-formula-one-provider-legal-gate.md) |
| M10 | Release candidate passes migration, performance and quality gates |
| M11 | Reconstructed app released through Google Play |
| M12 | Railway, Spring Boot and MySQL retired |

---

## 5. Phase 0 - Security repair and project preservation

## 5.1 Objective

Secure the legacy infrastructure and preserve a recoverable reference before reconstruction begins.

## 5.2 Tasks

### Security

- Rotate the exposed Railway/MySQL credentials.
- Review whether the exposed credentials are still active.
- Remove credentials from the current backend configuration.
- Rewrite or purge the secret from Git history.
- Confirm that Firebase service-account files are not tracked.
- Confirm that Android signing files are not tracked.
- Disable or protect public scraper-trigger endpoints.
- Review Railway logs for unusual access.
- Revoke unused API keys and tokens.

### Preservation

- Create a Git tag for the current production-compatible frontend.
- Create a Git tag for the final legacy backend state.
- Record the latest Google Play `versionCode` and `versionName`.
- Confirm the production application ID.
- Confirm Play App Signing status.
- Back up the upload key securely.
- Export any legacy data that may be useful as reference.
- Record the current production backend URL.
- Capture representative screenshots and functional behavior.
- Store legacy JSON examples for migration and regression testing.

### Documentation

- Add a prominent legacy/deprecation note to the backend README.
- Record known security incidents and remediation.
- Create the initial Architecture Decision Record directory.
- Add ADRs for retaining Flutter and replacing the backend.

## 5.3 Deliverables

- Rotated credentials.
- Sanitized active repositories.
- Legacy source tags.
- Signing and Play Console verification record.
- Legacy behavior inventory.
- Security remediation checklist.

## 5.4 Exit criteria

- No known live database credential remains in Git.
- Production signing access is confirmed.
- The current application can be rebuilt or referenced from a tag.
- Public write-trigger scraper routes are disabled or secured.
- Reconstruction can proceed without risking loss of the published-app identity.

---

## 6. Phase 1 - Repository and project foundation

## 6.1 Objective

Transform the existing frontend repository into the primary GridView monorepo and establish reproducible development workflows.

## 6.2 Repository tasks

- Rename the repository to `GridView` if desired.
- Keep the Flutter project at the repository root.
- Add:
  - `services/edge-api/`
  - `content/`
  - `docs/`
  - `docs/adr/`
  - `scripts/`
  - `.github/workflows/`
- Remove tracked build artifacts.
- Remove `android/app/.cxx/` from tracking.
- Replace narrow generated-file ignores with correct directory ignores.
- Add secret and environment-file patterns to `.gitignore`.
- Add editor configuration.
- Add contribution and branching guidance.
- Replace the minimal README with project setup instructions.

## 6.3 Flutter baseline tasks

- Pin the chosen Flutter stable SDK.
- Upgrade Android build configuration carefully.
- Preserve `com.sejuma.gridview`.
- Create development, staging and production flavors.
- Configure non-production application IDs.
- Establish environment configuration.
- Remove unused dependencies from the legacy application.
- Remove Unity Ads.
- Remove legacy Hive integration after migration planning is in place.
- Add strict analyzer configuration.
- Add code-generation commands.
- Add localization generation.
- Verify a clean development build.

## 6.4 Backend baseline tasks

- Initialize the TypeScript Worker project.
- Configure Wrangler environments.
- Create dev/staging/production Worker names.
- Configure KV namespaces.
- Configure R2 staging and production buckets.
- Add TypeScript strict mode.
- Add linting and formatting.
- Add local Worker tests.
- Add configuration validation.

## 6.5 CI tasks

Create pull-request workflows for:

- Flutter formatting.
- Flutter analysis.
- Flutter unit and widget tests.
- Development Android build.
- TypeScript type checking.
- Backend linting.
- Backend tests.
- Curated-content schema validation.
- Secret scanning.

## 6.6 Deliverables

- Buildable monorepo.
- Reproducible Flutter and Worker environments.
- Initial CI pipeline.
- Environment separation.
- Updated repository documentation.

## 6.7 Exit criteria

- A clean clone can build the Flutter dev application.
- A clean clone can run the Worker locally.
- Pull requests run automated quality checks.
- No generated build artifacts are tracked.
- Production application ID remains unchanged.

---

## 7. Phase 2 - API contract, domain vocabulary and mock data

## 7.1 Objective

Define the shared language between backend and mobile before implementing production integrations.

## 7.2 Domain tasks

Finalize the meaning and relationships of:

- Season.
- Driver.
- Constructor.
- Circuit.
- Grand Prix.
- Session.
- Driver season entry.
- Constructor season entry.
- Driver standing.
- Constructor standing.
- Race result.
- Race result entry.
- Media asset.
- Data freshness.

## 7.3 Identifier tasks

Define stable identifiers for:

- Drivers.
- Constructors.
- Circuits.
- Grand Prix events.

Create mapping fixtures for representative entities.

## 7.4 OpenAPI tasks

Create `gridview-api-v1.yaml` covering:

- Status.
- Bootstrap.
- Home.
- Season metadata.
- Calendar.
- Grand Prix details.
- Race results.
- Driver standings.
- Constructor standings.
- Driver list and detail.
- Constructor list and detail.
- Circuit list and detail.
- Content manifest.
- Error responses.

## 7.5 Fixture tasks

> **Status correction (Phase 8C-3).** These scenarios exist and are validated in
> the **Edge API contract corpus** under
> `services/edge-api/test/fixtures/api/v1/`, which remains the single source of
> truth for contract fixtures. They are **not** all present in the **app's**
> bundled development inventory, `assets/dev_fixtures/`, which currently contains
> only `home.json`, `grand-prix-2026-12.json` and `grand-prix-2026-13.json`.
> There is no bundled bootstrap or current-season response, so
> `FixtureGridViewApi` returns `notFound` for both and every season-scoped screen
> shows "Season unavailable".
>
> This is a **development-tooling gap**. It does not affect the production or
> staging HTTP path, production never falls back to fixtures, and it does not
> block Phase 8 engineering closure. The follow-up — deriving the app's bundled
> inventory from the already-validated contract corpus rather than authoring new
> data — belongs to the owner of this section and of §8.8. It is **not fixed**,
> and fixture mode is **not** removed.

Create validated fixtures for:

- Standard weekend.
- Sprint weekend.
- Upcoming event.
- Current event.
- Completed event.
- Cancelled session.
- Postponed event.
- Fractional championship points.
- Missing optional profile fields.
- Mid-season driver change.
- Constructor rebranding.
- Provider failure.
- Stale snapshot.
- Empty first-launch state.

## 7.6 Curated content tasks

Create JSON schemas and initial content for:

- Driver registry.
- Constructor registry.
- Circuit registry.
- Season entries.
- Media metadata.
- Provider-ID mappings.
- Manual overrides.

## 7.7 Client contract tasks

- Implement API DTOs.
- Implement JSON generation.
- Implement mapping tests.
- Define internal failure categories.
- Define freshness metadata behavior.
- Confirm nullability and numeric types.
- Confirm UTC and timezone rules.

## 7.8 Deliverables

- Approved OpenAPI v1 document.
- Domain glossary.
- Stable-ID policy.
- Mock API responses.
- Curated-content schemas.
- Contract tests.

## 7.9 Exit criteria

- Flutter can parse all fixture responses.
- Backend can validate and serve all fixture responses.
- Unknown optional fields do not break parsing.
- Missing values remain null instead of false zero values.
- Sprint and standard weekends fit the same contract.
- The contract is sufficient for every v1 screen.

---

## 8. Phase 3 - Design system and application shell

## 8.1 Objective

Implement the reusable visual and navigation foundation without depending on production data.

## 8.2 Theme tasks

- Implement GridView color tokens.
- Implement dark theme.
- Decide whether light theme ships in v1.
- Integrate Sora and Inter if final licensing and package size are acceptable.
- Implement typography tokens.
- Implement spacing, radius and elevation tokens.
- Implement semantic colors.
- Implement safe team-color contrast helpers.

## 8.3 Component tasks

Implement and document:

- App bar.
- Bottom navigation.
- Section header.
- Segmented control.
- Status chip.
- Primary and secondary buttons.
- Hero card.
- Data card.
- Session row.
- Standings row.
- Driver row.
- Team row.
- Circuit row.
- Result row.
- Skeleton loader.
- Error state.
- Empty state.
- Offline/stale notice.
- Reserved advertisement container.
- Remote-image placeholder.

## 8.4 Navigation tasks

- Configure `go_router`.
- Implement the four primary branches:
  - Home.
  - Calendar.
  - Standings.
  - Explore.
- Implement Settings as a secondary route.
- Preserve branch state.
- Implement unknown-route handling.
- Add typed entity routes.
- Verify Android system back.
- Verify duplicate-route prevention.

## 8.5 Screen skeleton tasks

Create responsive screen structures for:

- Home.
- Calendar.
- Grand Prix detail.
- Standings.
- Explore.
- Driver detail.
- Team detail.
- Circuit detail.
- Settings.

Use fixture or placeholder data only.

## 8.6 Accessibility tasks

- Add semantics to shared components.
- Verify touch-target sizes.
- Verify text scaling.
- Verify focus and traversal behavior.
- Verify information is not color-only.
- Establish contrast testing.

## 8.7 Deliverables

- Reusable design-system components.
- App navigation shell.
- Screen skeletons.
- Dark-theme golden tests.
- Accessibility baseline.

## 8.8 Exit criteria

- All routes are navigable with mock data. **Qualified since Phase 8C-3:** this
  was satisfied for the Phase 3 screen skeletons, and every route remains
  navigable and fully exercised in the widget/golden suites, which inject their
  own fixtures. It is **not** currently true of the **bundled**
  `assets/dev_fixtures/` inventory: that bundle carries only `home.json` and two
  Grand Prix rounds, with no bootstrap or current-season response, so a
  `DATA_SOURCE=fixture` build cannot resolve the current season and every
  season-scoped screen renders "Season unavailable". See §7.5 and
  [GridView_Synchronization.md](GridView_Synchronization.md) §8.1.
- Primary navigation preserves state.
- Comparable screens behave consistently.
- Core components render correctly at supported text sizes.
- No production data dependency exists.

---

## 9. Phase 4 - Vertical architecture proof

## 9.1 Objective

Prove the complete architecture using one small but representative user journey before multiplying the pattern.

## 9.2 Selected vertical slice

```text
Home next Grand Prix card
    -> Home controller
    -> repository
    -> mock GridView API
    -> API DTO validation
    -> Drift transaction
    -> local database stream
    -> UI render
    -> offline reopen
    -> Grand Prix detail route
    -> media placeholder/cache
```

## 9.3 Tasks

### Local database

- Initialize Drift.
- Export the initial schema.
- Add season, circuit, Grand Prix and session tables.
- Add synchronization metadata.
- Enable foreign keys.
- Add representative indexes.
- Add transaction tests.

### Data flow

- Implement API client.
- Implement request cancellation.
- Implement timeout policy.
- Implement error mapping.
- Implement repository contract.
- Implement mock remote data source.
- Implement local data source.
- Implement synchronization command.
- Implement stale-while-revalidate behavior.
- Deduplicate simultaneous requests.

### UI flow

- Read Home data from local database streams.
- Render initial loading only when no local data exists.
- Preserve cached data during refresh.
- Show a non-blocking failure state.
- Open Grand Prix detail with stable route parameters.
- Verify back navigation.

### Observability

- Add request IDs.
- Add structured logging.
- Add placeholder crash/performance hooks.
- Ensure logs do not expose response bodies or keys.

### Tests

- Unit mapping tests.
- Repository tests.
- Database tests.
- Widget loading/data/error tests.
- Integration test for online first launch.
- Integration test for offline second launch.

## 9.4 Architecture review

After the slice works, review:

- Folder structure.
- Provider granularity.
- DTO/domain/database mapping overhead.
- State-management approach.
- Database query design.
- Error model.
- Code-generation strategy.
- Test ergonomics.
- Performance.

Any major architecture correction must occur now, before every feature adopts the pattern.

## 9.5 Deliverables

- End-to-end working slice.
- Architecture review notes.
- Updated ADRs.
- Approved reusable feature template.

## 9.6 Exit criteria

- The app opens with local data while offline.
- Remote refresh updates the local database.
- The UI reacts to local data.
- Failed refresh does not erase content.
- Navigation works.
- Tests demonstrate the entire path.
- The team accepts the pattern for broader implementation.

---

## 10. Phase 5 - Backend foundation

## 10.1 Objective

Deploy a staging GridView API capable of serving normalized snapshots independently of the external production provider.

## 10.2 Worker tasks

- Implement routing.
- Implement response envelopes.
- Implement error envelopes.
- Implement request IDs.
- Implement parameter validation.
- Implement `ETag`.
- Implement `If-None-Match` and `304`.
- Implement cache headers.
- Implement HEAD behavior.
- Implement structured logging.
- Implement status endpoint.

## 10.3 KV tasks

- Implement snapshot storage abstraction.
- Implement versioned keys.
- Implement active-version pointer.
- Implement previous-version rollback.
- Implement synchronization metadata.
- Implement content-version metadata.
- Implement local/mock KV adapter for tests.

## 10.4 Synchronization tasks

- Implement scheduled handler.
- Implement due-job calculation.
- Implement mock provider adapter.
- Implement snapshot validation.
- Implement atomic publication.
- Implement previous-snapshot preservation.
- Implement quota-state model.
- Implement protected manual synchronization.

## 10.5 Derived snapshot tasks

Generate:

- Bootstrap.
- Home.
- Calendar.
- Grand Prix details.
- Driver list.
- Constructor list.
- Circuit list.
- Driver standings.
- Constructor standings.

## 10.6 Administration tasks

Provide controlled operations for:

- Full synchronization.
- Single-resource synchronization.
- Home rebuild.
- Rollback.
- Cache purge.
- Quota inspection.
- Last-sync inspection.

## 10.7 Testing tasks

- Route tests.
- `ETag` tests.
- Cache-header tests.
- Invalid-parameter tests.
- Atomic-publication tests.
- Rollback tests.
- Provider-failure tests.
- Quota-low tests.
- Protected-route tests.

## 10.8 Deliverables

- Staging Worker.
- Staging KV.
- Protected sync operation.
- Mock provider.
- OpenAPI-aligned endpoints.
- Automated backend tests.

## 10.9 Exit criteria

- Staging API serves the approved contract.
- Public requests do not call the provider.
- A failed sync preserves the active snapshot.
- Rollback works.
- Cache behavior is verified.
- Flutter can synchronize from staging.

---

## 11. Phase 6 - Complete local data and repository layer

## 11.1 Objective

Complete the offline-first data foundation for all v1 features.

## 11.2 Database schema tasks

Add and test:

- Seasons.
- Drivers.
- Constructors.
- Driver season entries.
- Constructor season entries.
- Circuits.
- Grand Prix events.
- Sessions.
- Driver standings.
- Constructor standings.
- Race results.
- Race result entries.
- Media metadata.
- Synchronization metadata.

## 11.3 Query tasks

Implement local queries for:

- Home snapshot composition.
- Ordered calendar.
- Next event.
- Latest completed event.
- Grand Prix detail.
- Current session.
- Drivers by season.
- Constructors by season.
- Circuits by season.
- Driver standings.
- Constructor standings.
- Driver detail with season entry.
- Team detail with line-up.
- Circuit detail with related event.
- Race result entries.

## 11.4 Repository tasks

Implement:

- Season repository.
- Calendar repository.
- Grand Prix repository.
- Driver repository.
- Constructor repository.
- Circuit repository.
- Standings repository.
- Home repository.
- Content/media repository.

## 11.5 Synchronization tasks

- Implement bootstrap synchronization.
- Implement resource-level freshness.
- Persist API `ETag` values.
- Process `304` responses.
- Use transactional collection replacement.
- Preserve local data after invalid remote responses.
- Prevent overlapping refreshes.
- Support manual refresh.
- Support application-foreground refresh.

## 11.6 Migration tasks

- Define schema version 1.
- Add migration test harness.
- Export schema snapshots.
- Document migration workflow.
- Add CI migration verification.

## 11.7 Deliverables

- Complete Drift schema.
- DAOs and repositories.
- Synchronization orchestration.
- Database migration tests.
- Offline query coverage.

## 11.8 Exit criteria

- Every v1 screen can be supplied from local data.
- All remote updates pass through repositories.
- No widget directly calls Dio or Drift.
- Database migrations are reproducible.
- Offline behavior works for all synchronized entities.

---

## 12. Phase 7 - Core feature implementation

## 12.1 Objective

Implement all product screens using staging/mock API data and the completed local data layer.

Features should be implemented in dependency-aware order.

---

## 12.2 Feature 1 - Calendar and Grand Prix

### Tasks

- Implement Calendar controller.
- Implement chronological event list.
- Highlight next event.
- Preserve scroll position.
- Support completed/current/upcoming/postponed/cancelled states.
- Implement Grand Prix hero.
- Implement session schedule.
- Support sprint and standard weekends.
- Implement local timezone presentation.
- Implement result availability state.
- Link to Circuit detail.
- Link result entries to Driver and Team detail.
- Add loading, partial, empty, error and offline states.
- Add unit, widget and integration tests.

### Completion gate

- Every fixture weekend format renders correctly.
- Session order comes from data rather than hardcoded assumptions.
- Calendar changes do not require a mobile release.

---

## 12.3 Feature 2 - Standings

### Tasks

- Implement Drivers/Constructors selector.
- Implement driver standings.
- Implement constructor standings.
- Support fractional points.
- Add leader emphasis.
- Show freshness metadata.
- Preserve selected table and scroll position.
- Navigate to Driver and Team details.
- Preserve cached standings on refresh failure.
- Add tests.

### Completion gate

- Standings are correctly ordered.
- Missing values do not appear as false zeroes.
- Background refresh leaves data visible.

---

## 12.4 Feature 3 - Drivers

### Tasks

- Implement driver list.
- Implement driver sorting.
- Decide whether search ships.
- Implement driver detail hero.
- Implement current team association.
- Implement standing summary.
- Implement optional statistics.
- Hide missing sections cleanly.
- Link to Team detail.
- Add image fallbacks.
- Add tests.

### Completion gate

- Current-season driver/team relationships are season-aware.
- Mid-season changes fit the data model.
- Driver detail remains useful without optional biography/media.

---

## 12.5 Feature 4 - Teams

### Tasks

- Implement constructor list.
- Implement team identity cards.
- Implement Team detail.
- Implement current line-up.
- Implement standing summary.
- Implement team facts.
- Apply team colors through contrast-safe helpers.
- Link to Driver details.
- Add tests.

### Completion gate

- Line-ups are season-aware.
- Team rebranding does not change stable identity.
- Missing media does not break layout.

---

## 12.6 Feature 5 - Circuits

### Tasks

- Implement circuit list.
- Implement Circuit detail.
- Implement layout-image area.
- Implement physical facts.
- Implement related Grand Prix.
- Support placeholders.
- Add tests.

### Completion gate

- Every current-season circuit is reachable.
- Circuit-to-event and event-to-circuit navigation avoid duplicate loops.
- Units are consistently formatted.

---

## 12.7 Feature 6 - Home

Home should be completed after its dependencies are stable.

### Tasks

- Implement season-context resolver.
- Implement pre-event state.
- Implement race-weekend state.
- Implement post-race state.
- Implement next Grand Prix hero.
- Implement session timing block.
- Implement championship leader cards.
- Implement latest result.
- Implement upcoming events.
- Implement freshness state.
- Link every card to its related detail.
- Add tests for temporal states.

### Completion gate

- The next relevant event is immediately understandable.
- Home is useful from cached data.
- Partial data produces a coherent screen.
- No non-essential request blocks startup.

---

## 13. Phase 8 - Media, localization, settings and platform services

## 13.1 Objective

Complete cross-cutting product capabilities after core screens are stable.

## 13.2 Media tasks

These split into engineering, which Phase 8 owns and has delivered, and external
operator actions, which Phase 8 cannot perform and does not own.

**Engineering — delivered in Phase 8B (merged, PR #1):**

- Create media-processing script. **Done** — deterministic, offline dry-run,
  no credentials required.
- Generate WebP variants. **Done** — never upscales, never overwrites an
  immutable object key.
- Implement remote image component. **Done** — `GvRemoteImage`, data-agnostic.
- Implement disk cache policy. **Done** — one shared bounded cache; image bytes
  never enter Drift.
- Implement placeholders. **Done** — one stable fallback for every no-image
  state, at the same size, with no broken-image icon and no URL on screen.
- Implement the media URL policy. **Done** — HTTPS only, non-empty host, no
  embedded credentials; the loopback relaxation must be injected explicitly and
  no environment selects it.
- Verify no oversized image is used in small rows. **Done** — a pure
  size-and-DPR variant selector decides before the widget is built.
- Profile list scrolling and memory. **Measured in Phase 8C-3 as provisional
  evidence**, on the authorized HONOR DNP-NX9 in profile mode: placeholder-only
  Explore scrolling (2 025 frames across six category/cache-state captures) and
  240 repeated-navigation round trips with no monotonic heap retention. Recorded
  in [GridView_Performance.md](GridView_Performance.md). The DNP-NX9 is
  **flagship-class, not representative mid-range**, and no media existed to
  scroll, so this is **not** representative-device acceptance: that is deferred
  to Phase 10 (§15) and the real-media measurements to the media-publication
  owner.

**External operator actions — reassigned, not completed:**

- Define approved media inventory. **Not done. External.**
- Collect rights and attribution metadata. **Not done. External.**
- Upload staging media to R2. **Not done. External** — no R2 bucket is
  provisioned in any environment.
- Publish media manifest. **Not done. External** — blocked by the two above.

These four are **prerequisites for media publication**, and they are tracked on
the operator checklist in their owning phase. They are **not blockers for Phase
8 engineering closure** — see §13.9.

**Media initiative (2026-11).** Hardening work since Phase 8 is merged: M2a
(asset-scoped object keys, PR #114) and M2b (input policy, register validation
and source safeguards, PR #117). The season-aware architecture and its M3-M11
roadmap are accepted in
[ADR 0032](../adr/0032-season-media-catalog.md) (2026-11-29). Each phase
needs separate approval, and none of it is implemented yet.

## 13.3 Localization tasks

- Establish English source ARB.
- Implement Spanish translations.
- Remove hardcoded user-facing text.
- Localize dates, times and numbers.
- Test text expansion.
- Test fallback language.
- Review Formula 1 proper-name behavior.

## 13.4 Settings tasks

Implement:

- Language.
- Theme.
- Time display if retained.
- Data source and acknowledgements.
- Privacy policy.
- App version.
- Feedback/contact.

## 13.5 Firebase tasks

- Decide whether existing Firebase projects are retained.
- Configure dev/staging/production Firebase.
- Integrate Crashlytics.
- Integrate Performance Monitoring.
- Add global error capture.
- Add selected non-fatal reports.
- Verify release-like symbol handling.

## 13.6 Advertising tasks

**Closed: advertising is not retained for v1.** See
[ADR 0018](../adr/0018-advertising-not-retained-for-v1.md). The PRD (§17) says
advertising *may* remain, so it was optional rather than mandatory, and the §25
decision deadline — before Phase 8 production integration — passed with no
approval to integrate it.

No task in this subsection is performed in Phase 8. There is no advertising SDK,
no consent SDK, no ad unit, no ad request and no advertising runtime; the
forbidden-dependency gate in `android/app/build.gradle` fails the build if
`play-services-ads` is ever resolved. The production AdMob **application ID**
`meta-data` is preserved unchanged as published-app identity (§2.6) and is inert
without the SDK. `GvAdContainer` remains a development catalogue component only,
unreachable from every live production route. Dev and staging need no test ad
units, because there is no integration to point at one.

The original task list is retained below as the starting point a future
advertising phase would work from. It describes no Phase 8 work.

<details>
<summary>Superseded task list (a future advertising phase only)</summary>

- Retain Google Mobile Ads only.
- Remove Unity Ads.
- Configure test IDs outside production.
- Implement consent flow where required.
- Initialize after first frame.
- Reserve ad layout space.
- Verify ad failure does not affect content.
- Avoid interstitial ads in v1.

</details>

## 13.7 Accessibility tasks

The original task list is preserved above the outcome, because it is what the
phase set out to do. The classification below records what actually happened,
under the product-priority decision documented in
[GridView_Accessibility.md](GridView_Accessibility.md) §5.

- Run screen-reader review.
- Run text-scale review.
- Run contrast review.
- Verify semantic state announcements.
- Verify reduced-motion behavior where applicable.
- Fix clipping and small-touch targets.

**Outcome (Phase 8C-3):**

- Automated semantics baseline — **complete.** 111 passing tests in `test/a11y`,
  plus the component-level suites; reading order, semantic flags, identifier
  suppression, EN/ES.
- Touch-target verification — **complete**, including under 200% text.
- Text-scale matrix — **complete.** 200% across every width, locale and theme.
- Contrast verification — **complete**, for both themes, **with one confirmed
  exception**: the selected segmented-control label draws 14 px bold text on the
  decorative red at 3.55:1 in the dark palette, below the 4.5:1 small-text
  threshold. Pre-existing, unfixed and recorded in
  [GridView_Accessibility.md](GridView_Accessibility.md) §4.11.
- Reduced-motion automated verification — **complete**, with a non-vacuity guard.
- Populated TalkBack review — **executed once**, on the dedicated emulator
  against public staging data, with human-heard confirmation. Findings recorded
  in [GridView_Accessibility.md](GridView_Accessibility.md) §4 and **not fixed**.
- Further manual screen-reader polish — **deferred, non-blocking.** No longer a
  Phase 8 engineering exit criterion.
- Formal accessibility certification — **outside v1 scope.** None is claimed.

What the text-scale matrix establishes at 200% is bounded, and worth stating
precisely: no `RenderFlex` overflow exception, the important semantic labels
still present, the applicable 48 dp touch-target minimum, and a surviving
`Scrollable` where it asserts one.

It does **not** detect visual truncation. A `Text` that ellipsizes under
`maxLines` keeps its full semantics label and throws no exception, so the suite
stays green through it. Small-touch-target coverage is therefore established;
**absence of visible clipping at 200% is not**, and is neither claimed nor
disproven here.

## 13.8 Deliverables

- R2 media pipeline — **the pipeline is implemented**; the R2 bucket itself is
  not provisioned, which is an external operator action (§13.2).
- English and Spanish UI.
- Settings screens.
- Crash/performance monitoring.
- ~~Controlled advertising integration.~~ Not applicable: advertising is not
  retained for v1 ([ADR 0018](../adr/0018-advertising-not-retained-for-v1.md)).
- Accessibility review report — **delivered** as
  [GridView_Accessibility.md](GridView_Accessibility.md).
- Performance evidence report — **delivered** as
  [GridView_Performance.md](GridView_Performance.md), with its provisional,
  partial and blocked classifications intact.

## 13.9 Exit criteria

Each criterion is assessed honestly below. A deferred or blocked measurement is
never recorded as satisfied.

- **Every user-facing string is localized — satisfied.** ARB parity and the
  existing localization coverage hold, subject to the previously documented
  development-only catalogue copy, which is unreachable in production.
- **Missing media always has a stable fallback — satisfied.** Confirmed on a
  physical device during Phase 8C-3: every media slot rendered the same stable
  placeholder at the same size, with no broken-image icon, no error text, no URL
  on screen and no layout shift, including where a detail request was genuinely
  attempted and failed.

**Resolving the media-publication conflict.** Phase 8 engineering closure
requires the *implemented* media architecture: variant selection, the stable
fallback, the URL policy, the cache behaviour, and the operator publication
pipeline. All of these exist and are merged.

It does **not** require GridView to display a published image. No Formula 1
media rights have been approved and no R2 bucket is provisioned, so the approved
inventory is empty and nothing has been published. A placeholder is therefore
the **correct** rendered outcome of a working architecture, not evidence of a
missing one.

Rights approval, R2 provisioning, media upload and manifest publication are
**external operator actions**, reassigned to the operator checklist and their
owning phase (§13.2). They remain **visible prerequisites for media
publication** and are **not marked complete**. They do not block Phase 8
engineering closure, and no engineering work is waiting on them.
- **Crash reports arrive from a release-like build — satisfied by Phase 8C-2.**
  Console-confirmed from a production **debug** pass and from a **release-like**
  pass built from a signed, R8-minified, non-debuggable production release APK.
  No staging Firebase project exists, and none is claimed: dev and staging own no
  Firebase configuration at all.
- **Ads never block startup — not applicable, because advertising is not
  retained for v1** ([ADR 0018](../adr/0018-advertising-not-retained-for-v1.md)).
  Deliberately *not* recorded as satisfied: nothing would be proved by it. No
  advertising integration was built, so none was tested, and the risk this
  criterion guards against cannot occur because its cause does not exist.
- **Settings persist correctly — satisfied.**
- **Core screens meet the selected v1 accessibility baseline — satisfied under
  the revised product-priority decision.** The automated baseline is implemented
  and retained (111 `test/a11y` tests within a 1977-test suite); one populated
  manual TalkBack review was executed with human-heard confirmation; and the
  screen-reader polish issues it found are documented and deferred in
  [GridView_Accessibility.md](GridView_Accessibility.md) §4.
  **This does not state that every accessibility defect is fixed** — four
  confirmed duplicate-announcement findings, a focus-restoration gap, an
  unrepeated keyboard observation and one confirmed dark-theme contrast
  shortfall on the selected segmented-control label (§4.11) remain open and
  unfixed. Manual TalkBack validation is no longer a Phase 8 engineering exit
  criterion.

## 13.10 Performance tasks — outcome

Classified against the evidence in
[GridView_Performance.md](GridView_Performance.md). No partial or blocked
measurement is converted into a pass.

- P9 offstage-prefetch regression guard — **complete**, permanently automated.
- Placeholder / reference-device profiling — **complete as provisional
  evidence** on flagship hardware with no media present.
- Repeated-navigation memory — **complete without media pressure.**
- Representative mid-range acceptance — **deferred to Phase 10 (§15).** The
  TRD requirement is unchanged; only its acceptance owner and phase move.
- Real-media decode and cache-pressure measurements (P2, populated P4, P3 under
  pressure) — **deferred until approved media publication exists**, and owned by
  the media-publication owner.
- Startup and app-size measurements (P7 / P8, P10) — **remain Phase 10.**
- Thresholds — **still not invented.** No agreed threshold exists for janky
  frames, memory, disk-cache bytes, image-cache occupancy or rebuild counts.

## 13.11 Phase 8 status

**Phase 8C-3 engineering implementation and evidence collection are complete on
this branch, with explicitly documented deferrals.**

**Phase 8 engineering scope is ready for review and may be formally closed after
this branch is merged and post-merge CI is green.** Neither the merge nor the
post-merge CI run has happened yet, and neither is claimed here. Release
readiness remains separately blocked by the external Play and privacy
requirements tracked in
[`../release/play-store-baseline.md`](../release/play-store-baseline.md).

---

## 14. Phase 9 - Production provider integration

**Phase 9 has started. Phase 9A is complete and merged** (PR #7, merge commit
`b233da4`), **and its post-merge CI is green. Phase 9B implementation has
started**: Phase 9B-1 (2026-08-23) closed **G6** and **G10 / G-k**,
Phase 9B-2 (2026-08-23) closed **G7** and **G-f**, Phase 9B-3 (2026-08-25)
closed **G8 / G-e**, Phase 9B-4 (2026-08-26) closed **G4 / G-c**, and
Phase 9B-5 (2026-09-02) closed **deep normalized-contract validation** - the
[ADR 0023](../adr/0023-multi-source-provider-coordination.md) D14 activation
gate - together with the deferred **F3**, **F4** and **F5** referential
findings. **Phase 9B (2026-09-20) added a fixture-tested Jolpica
`season-calendar` port** (§14.0.16). It is **dormant**: it is absent from the
runtime composition and from the Worker entry point's import closure, it is not
registered with the coordination seam and not selectable through
`PROVIDER_MODE`, no production coordinator or event-aware scheduler invokes it,
and the dry-run bundle is byte-identical to the baseline. It consumes the
curated event and circuit mappings only when exercised directly by tests, and
**no deployed or application path consumes it**. **Phase 9B (2026-09-22) added a
second, equally dormant `season-circuits` port** (§14.0.17) on the same terms:
not registered, not reachable from the Worker, never used for a provider
request, with a byte-identical dry-run bundle. **Phase 9B (2026-09-23) decided
the season-participation semantics** ([ADR 0026](../adr/0026-season-participation-semantics-and-derivation.md),
§14.0.18) as documentation only. Nothing implements it. **Phase 9B (2026-09-24)
added a third, equally dormant `season-participants` port** (§14.0.21), which
implements only the identity half of that decision: two sequential requests,
canonical drivers and constructors, one constructor season entry per
constructor and no driver entry. It needed [ADR 0023 amendment A1](../adr/0023-multi-source-provider-coordination.md#amendment-a1---ordered-attempts-and-interrupted-executions)
(ordered multi-request attempts and an `interrupted` outcome). It is not
registered, not reachable from the Worker and was never used for a provider
request, and the dry-run bundle is byte-identical. **Phase 9B (2026-09-26)
added a fourth, equally dormant race-results port** (§14.0.22) for the race
`session-classification` only, under the curator decisions of
[ADR 0023 amendment A2](../adr/0023-multi-source-provider-coordination.md#amendment-a2---jolpica-race-result-normalization).
It derives no span, is not registered and was not used for a provider
request, and the dry-run bundle is byte-identical. **Phase 9B (2026-09-26)
added participation-span derivation to season assembly** (§14.0.24) on the
equally dormant coordination path; no provider was contacted and the dry-run
bundle is byte-identical. **Phase 9B (2026-09-26) added the A7 `hasResults`
derivation to season assembly** (§14.0.25) on the same dormant path, again
with no provider request and a byte-identical bundle. **Phase 9B (2026-09-27)
added the ADR 0026 D14-D16 publication guard to the sequenced publication
path** (§14.0.26). **A second 2026-09-27 change connected the dormant
coordinated bridge exclusively to that guarded path** (§14.0.27), with no
legacy fallback, which closes ADR 0026 D12 items 10, 12 and 13; coordination
itself stays dormant and unwired. **A third 2026-09-27 change added a fifth,
equally dormant Jolpica port for driver and constructor standings**
(§14.0.28), under the curator decisions of
[ADR 0023 amendment A3](../adr/0023-multi-source-provider-coordination.md#amendment-a3---jolpica-standings-normalization);
it is not registered, was not used for a provider request, and the dry-run
bundle is byte-identical. Everything else remains open: **no complete Jolpica adapter - event schedules and
non-race session classifications are unimplemented - and no
event-aware scheduler,
reconciliation or provenance state machine, live provider mode, production cron
or provider request exists**. GridView's application code, the Worker provider
client and the rate limiter have made no provider request; the only requests on
record are authorized research requests - roughly 25 on 2026-08-19 and one
calendar-evidence request on 2026-09-19 (Provider Evaluation §8.1, §8.8).
*Since then, two more separately authorized captures ran: the participant
identity lists on 2026-09-23 (Provider Evaluation §8.9, §8.10) and 14
race-results requests on 2026-09-24 (Provider Evaluation §8.11).*
`PROVIDER_MODE` still admits exactly `mock | none` and production remains
`"none"`. See §14.0 and §14.0.5-§14.0.9. *Superseded in part on 2026-09-27
(§14.0.29): `PROVIDER_MODE` now also admits `coordinated`, in staging and
production only. No environment selects it, and a selected coordinated mode
still makes no provider request, because the reconciliation ledger it
requires is unbound. Production remains `"none"`.*
*Updated 2026-09-27 (§14.0.30): the ledger's storage foundation now exists as
an exported but unregistered, unbound Durable Object class. The resolver still
answers `null`, so that remains true.*
*Updated 2026-09-27 (§14.0.31): the reconciliation policy and due-work planner
now exist as pure functions that nothing imports. The resolver still answers
`null`, so that remains true.*
*Updated 2026-09-28 (§14.0.34): the observation half of the orchestration now
exists as injected code that no Worker module imports. The resolver still
answers `null`, so that remains true.*
*Updated 2026-09-29 (§14.0.35): the publication half and the outcome commit
now exist as well, injected and unconnected. The resolver still answers
`null`, so that remains true.*
*Updated 2026-10-05 (§14.0.38): the reconciliation operator routes now exist
in the Worker. The resolver still answers `null`, so every one of them, and
the coordinated rollback, is refused as `ledger-unbound`.*

## 14.0 Phase 9A status

Phase 9A ran as a research, evaluation and licensing-basis pass on 2026-08-19.
Its licence-compliance analysis, permitted-use mapping, mandatory obligations,
feasibility evidence, dual-source design, quota model, residual-risk record,
optional clarification templates and code audit are in
[GridView_Provider_Evaluation.md](GridView_Provider_Evaluation.md), and the
decision it produced is
[ADR 0019](../adr/0019-formula-one-provider-legal-gate.md) (**Accepted** as an
architecture and product-risk decision, not as provider approval).

| Item | Status |
|---|---|
| Provider evaluation and licensing basis | **Complete and merged** — PR #7, merge commit `b233da4`, post-merge CI green. Phase 9A was documentation-only. |
| Licensing basis | **Settled: the public CC BY-NC-SA 4.0 licence** published by OpenF1 and Jolpica. For uses inside its scope, the licence is the permission. |
| Individual provider permission | **Not required and not awaited.** Outreach is an optional courtesy channel only. **No inquiry has been sent**, and no waiting period exists. |
| Provider approval | **None.** No provider, and no Formula 1 entity, has approved, endorsed or reviewed GridView. None has been asked. |
| Formula 1 rights clearance | **Not obtained and not claimed.** A licensor can only license rights it holds, and CC BY-NC-SA 4.0 §2(b) does not license trademark rights. Accepted as residual risk. |
| Production provider adapter | **Not implemented and not activated.** Production remains `PROVIDER_MODE = "none"`; the mock provider is unchanged. |
| Phase 9B entry decisions (E5a, E5b, E6) | **Recorded 2026-08-21** in [ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md). Documentation and contract-description only — no adapter, no live request, no infrastructure change. |
| Phase 9B-1 (source-aware accounting and quota foundation) | **Implemented 2026-08-23** (§14.0.5). Typed provider identity, typed per-source request accounting and per-source locally modelled quota state. No adapter, no request and no deployment at implementation. Now in staging version `985115b7-…` (2026-09-12; see the note below this table), on the existing mock-provider synchronization path only: staging's `PROVIDER_MODE` is `"mock"` and no real source is contacted. |
| Phase 9B-2 (outbound hardening and per-provider rate limiter) | **Implemented 2026-08-23** (§14.0.6). One hardened outbound boundary and a Durable Object rate limiter with one identity per real source. No adapter, no request, and no Cloudflare provisioning or deployment at implementation. The 2026-09-12 staging deployment (version `985115b7-…`) later provisioned and bound the staging `PROVIDER_RATE_LIMITER` namespace and carries the `ProviderRateLimiter` class; there is no evidence that the class or any object instance has been invoked. The hardened HTTP client is not reachable from the Worker entry point, no live provider adapter exists and `PROVIDER_MODE` remains `"mock"`, so no provider request is possible. |
| Phase 9B-3 (curated provider-identifier mapping registry) | **Implemented 2026-08-25** (§14.0.7). A season-qualified, exactly-matched, fail-closed identifier mapping registry with structural and semantic validation. **Dormant: no adapter consumes it.** No request and nothing deployed at implementation. It is in the operator-recorded source tree of staging version `985115b7-…`, but nothing outside `src/providers/mappings/` imports it, so it is not reachable from the Worker entry point and not in the deployed bundle. |
| Phase 9B-4 (multi-source provider coordination) | **Implemented 2026-08-26** (§14.0.8). A typed, deterministic, fail-closed coordination seam over independent per-source resource ports, superseding the whole-season provider call. **Dormant: no adapter consumes it and no port is registered.** No request and nothing deployed at implementation. The coordination seam is in the operator-recorded source tree of staging version `985115b7-…` but is not reachable from the Worker entry point, so it is not in the deployed bundle; the slice's publication-path corrections (version inventory, rejected-publication classification) are, on the existing mock-provider path. |
| Phase 9B-5 (deep normalized-contract validation) | **Implemented 2026-09-02** (§14.0.9). Field-by-field validation of every normalized value an adapter produces, at the coordination boundary. **Dormant: no adapter produces one.** No request and nothing deployed at implementation. `src/contract/normalized/` is in the operator-recorded source tree of staging version `985115b7-…`, but only the dormant coordination seam imports it, so it is not in the deployed bundle. |
| Phase 9B-6 (snapshot revision identity) | **Partially implemented 2026-09-03** (§14.0.10). The canonical revision input and `snapshotRevision` hashing exist and are tested; **they have no production caller and no published value changed.** The observation clock is **blocked** on a serialization guarantee Workers KV cannot provide; 9B-6b's Mechanism and Integration slices build the mechanism that would provide it but leave it disabled and unprovisioned (*staging provisioning followed on 2026-09-12; the mechanism is still disabled — see the 9B-6b row*). **Still open** — not closed by 9B-6b below, and not closed by the 2026-09-16 staging activation either: the staging cutover that unblocks the serialization mechanism is complete for season 2026, but no publication has run through the sequencer since, so `snapshotRevision` still has no production caller and no `snapshotObservedAt` is computed or published. |
| Phase 9B-6b (season publication authority and rollback republication) | **Design decision recorded 2026-09-05**; **Mechanism slice implemented 2026-09-06**; **Integration slice implemented 2026-09-08** (§14.0.11), [ADR 0025](../adr/0025-season-publication-authority-and-rollback-republication.md). The two-phase protocol is now wired into the publisher, rollback and public-read paths through `SequencedPublicationService` and a `PublicationAuthorityMode` composition boundary — **disabled by default**: no environment sets `SEASON_PUBLICATION_AUTHORITY`, the composition builds the exact legacy `SnapshotPublisher`, and no path performs a Durable Object lookup. **Still dormant for deployment at that slice: no `wrangler.toml` binding, `[exports]` entry, migration or Durable Object namespace declares the class; nothing is provisioned, deployed, seeded, cut over or activated;** legacy KV pointers remain authoritative in every deployed environment. `snapshotRevision` still has **no production caller** (the integrated path that would compute one is gated off), the resource-level `sourceObservedAt` half of G-i is unimplemented, and **Phase 9B-6 and gap G-i remain operationally open** — closing them requires the separately authorized staging provisioning + cutover (*superseded in part 2026-09-12: provisioning is done — see the end of this row; the cutover sequence remains*). **Integration review corrections (2026-09-08)**, six independently reproduced Codex findings on PR #18, all bounded to the Integration slice and none a new design decision: an explicit sequencer selection with no reachable binding now fails closed instead of resolving to `legacy` (absent/unrecognised configuration still resolves to `legacy`, unchanged); `meta:current-season` and the content-metadata sidecar moved out of the candidate write phase into post-commit maintenance; a cross-season publication now purges the outgoing season's aliases, resolved through that season's own authority; a propagation fallback is served non-cacheable (`no-store`, no `CDN-Cache-Control`, no validator); snapshot `ETag` material now includes the immutable publication version, so a rollback republication cannot reuse its historical target's validator (internal only — no public DTO or OpenAPI field); and a strictly older ordinary candidate is reported `rejected`/`older-source-updated-at` again, the benign completed no-op the publication contract already defined. No binding, migration, provisioning, deployment, cutover or activation accompanied them. **Staging cutover preparation slice (2026-09-10)** — the repository-side half of §14.0.11 item 3: the class is now a named Worker export with an `[exports.SeasonPublicationSequencer]` SQLite entry and a `SEASON_PUBLICATION_SEQUENCER` binding for **`env.staging` only** (production declares none; still no `[[migrations]]` block), a default-off `SEASON_PUBLICATION_CUTOVER_CONTROL` closes one named season's legacy publication and rollback admission before `SnapshotPublisher` is reached, and an authenticated internal `CutoverPreparationService` implements D12's migration and its separate activation confirmation. **Declared is not deployed:** no `wrangler deploy`, no Cloudflare resource, no namespace, no seed, no activation, no remote variable or secret, no provider contact and no call to a deployed endpoint; both `SEASON_PUBLICATION_AUTHORITY` and `SEASON_PUBLICATION_CUTOVER_CONTROL` are unset in every committed environment, staging still uses legacy pointers and production is untouched. D12's pre-cutover historical-floor precondition is now **represented** (a closed operator-evidence union with a required audit reference) and **not satisfied** for any real environment. **Staging provisioning (2026-09-12)** — the operator-recorded source tree at the reviewed `master` commit `ea8b68a0f106f36913d386064645b79cf1c10e1b` (Cloudflare records only source `Upload` and does not attest the commit; see the Staging provisioning row of §14.0.11) was deployed to the existing staging Worker (new active version `985115b7-abb3-4346-8845-d8ff41c80cf6`, superseding the 2026-07-20 Phase 5B version `5c24d00e-dc4e-46cf-a4d4-99b09e97e12a`), carrying every edge change merged since July in its source tree (only modules reachable from the Worker entry point are bundled; see the note below this table) and provisioning **two** Durable Object bindings and namespaces there — `SEASON_PUBLICATION_SEQUENCER` and `PROVIDER_RATE_LIMITER` — neither looked up by any deployed code path. The provider path stays closed because `PROVIDER_MODE` is `mock` and no live adapter exists. **Publication authority is still disabled** and **admission was still open in that deployed version**: `SEASON_PUBLICATION_AUTHORITY` and `SEASON_PUBLICATION_CUTOVER_CONTROL` remained unset in every deployed environment, no season was paused, no checkpoint was approved, no seed, activation or endpoint smoke occurred, and production was neither deployed nor contacted. **Admission-closure configuration prepared (2026-09-12, repository only)** — the authenticated operator explicitly selected season 2026; `services/edge-api/wrangler.toml` declared `SEASON_PUBLICATION_CUTOVER_CONTROL = "seed:2026"` under `[env.staging.vars]` only, not yet deployed at that point. **Superseded the same day: admission closure — DONE (2026-09-12).** A separately authorized `wrangler deploy --env staging` uploaded that configuration from operator-recorded source revision `d3de839a7b297c060e6e4ee7cf1d9974a198be93`, replacing staging version `985115b7-abb3-4346-8845-d8ff41c80cf6` with `00012c06-6c09-4b2f-b24c-02d6e51ec08d` at 100% traffic. Season 2026's legacy publication and rollback admission is now closed in deployed staging; `SEASON_PUBLICATION_AUTHORITY` remains absent everywhere and no checkpoint, seed or activation occurred. **Phase 9B-6 and both halves of G-i remain operationally open.** *Superseded in part 2026-09-15: staging version `cccdcf11-…` made `SEASON_PUBLICATION_AUTHORITY = "sequencer"` live, and season 2026 was seeded; it is not authoritative and not active. See the Next action row.* **Superseded again 2026-09-16:** staging version `c297d260-c81b-4110-bdf2-7572e1206af3` made `activate:2026` live, one authenticated activation request committed the `seeded → active` transition, and the post-activation verification passed. Season 2026 is now **active and authoritative in staging**; the legacy pointers remain present and unchanged but are no longer authoritative for it. Production is untouched and unauthorized. See the Next action row. |
| Phase 9B event identity decision | **Decision recorded 2026-09-16** (§14.0.12), as a dated amendment to [ADR 0022](../adr/0022-curated-provider-identifier-mappings.md#amendment-2026-09-16-grand-prix-event-identity): a curated event registry owns an immutable `eventSlug`, Jolpica events resolve through a complete season-scoped locator, and the calendar status, `hasResults`, missing-time and dormancy-proof semantics are fixed. |
| Phase 9B event-registry mechanism | **Implemented 2026-09-19** (§14.0.13), dormant and unbundled: the curated event registry, the `event` mapping entity, the composite locator key, `CanonicalRegistries` events, schemas, `validate:content` coverage and tests. **The `hasResults` assembly change (A7) and the Jolpica adapter are still not implemented**; the mechanism slice itself contacted no provider and deployed nothing. *The registry was committed empty by that slice; the 2026 dataset followed the same day - see the next row.* |
| Phase 9B 2026 event dataset | **Curated 2026-09-19** (§14.0.14): 23 curator-approved `eventSlug` identities, and a reviewed mapping and evidence entry for every one of the 23 Jolpica locators observed by one separately authorized calendar request that day (Provider Evaluation §8.8). Point-in-time, dormant, nothing deployed. **Circuit coverage completed 2026-09-20** (§14.0.15, Provider Evaluation §8.8.1): all 23 observed circuits are curated and mapped, so **the calendar resource is no longer blocked on data**. **Superseded 2026-09-20** (§14.0.16): a fixture-tested Jolpica `season-calendar` port now exists and consumes these mappings when exercised directly by tests. It is dormant - outside the runtime composition and import closure, not registered or selectable through `PROVIDER_MODE`, invoked by no production coordinator or event-aware scheduler - so no deployed or application path consumes it. The **complete Jolpica adapter and the A7 assembly change remain unimplemented**. |
| Phase 9B 2026 constructor identity dataset | **Curated 2026-09-23** (§14.0.19, Provider Evaluation §8.9): all 11 observed Jolpica `constructorId`s are mapped to 11 curated constructors, from one separately authorized constructor-list request that day. `audi` continues `sauber` (current canonical name and short name now `Audi` by curator decision; season entrant names stay season-scoped), and `rb` maps to `racing-bulls`. Five new identity-only rows were added. **Driver identity coverage remains incomplete**, participant identities as a whole are not complete, and no drivers, constructors or participants port exists. Dormant, nothing deployed. |
| Phase 9B 2026 driver identity dataset | **Curated 2026-09-23** (§14.0.20, Provider Evaluation §8.10): all 32 observed Jolpica `driverId`s are mapped to curated drivers, from the driver-list response of the same separately authorized capture. 25 identity-only rows were added (nine from name-only provider rows), so the registry holds 33 drivers; `antonelli` maps to `andrea-kimi-antonelli`, and `max-verstappen` and `lando-norris` lost their unreliable `permanentNumber`. OpenF1 `driver_number` `12` stays acknowledged and unmapped. **Participant identity coverage is complete at 32 of 32 drivers and 11 of 11 constructors, but no drivers, constructors or participants port exists** and the ADR 0026 implementation prerequisites remain open. Dormant, nothing deployed. *Superseded in part 2026-09-24 (§14.0.21): a dormant participants port now exists.* |
| Phase 9B Jolpica season-participants port | **Implemented 2026-09-24** (§14.0.21), fixture-tested and **dormant**. A third Jolpica port answers `season-participants` only, with two sequential requests (`/{season}/drivers/?limit=100`, then `/{season}/constructors/?limit=100`). It returns the 32 canonical drivers, the 11 canonical constructors, one `ConstructorSeasonEntry` per constructor and an empty `driverEntries` (ADR 0026 D10, D11). [ADR 0023 amendment A1](../adr/0023-multi-source-provider-coordination.md#amendment-a1---ordered-attempts-and-interrupted-executions) lets an outcome report every request it made, in order, and adds a closed `interrupted` outcome. The port is not registered with any coordinator, is absent from every Worker bundle and has never contacted the provider. **No participation span, race-result derivation or publication path exists**, and the ADR 0026 publication prerequisites remain open. Nothing deployed. |
| Phase 9B Jolpica race-results port | **Implemented 2026-09-26** (§14.0.22), fixture-tested and **dormant**. A fourth Jolpica port answers the race `session-classification` only, with one request (`/{season}/{round}/results/?limit=100`), and returns one `final` `RaceResult` with every row, under the curator decisions C-1 to C-9 of [ADR 0023 amendment A2](../adr/0023-multi-source-provider-coordination.md#amendment-a2---jolpica-race-result-normalization). It was designed from the private capture of 2026 rounds 1-14 (Provider Evaluation §8.11), in which every identity maps and the `liam-lawson` change at round 12 makes ADR 0026 D12 item 1 a real blocker. The port is not registered with any coordinator, is absent from every Worker bundle and was not used to contact the provider. **No participation span, `hasResults` derivation or publication path exists**, and the ADR 0026 publication prerequisites remain open. Nothing deployed. |
| Phase 9B split driver participation | **Implemented 2026-09-26** (§14.0.23): ADR 0026 D12 items 1 to 5. `SeasonDriverSummary` gains the required `entryId`, `startRound` and `endRound` (additive v1), and the season Drivers collection publishes one row per `DriverSeasonEntry`. Driver detail selects the open span, else the latest start, on the server and the client. The D7 entry identity is implemented and enforced (`driver-entry-identity`), and the new closed relations `result-entry-span` and `driver-entry-support` prove classification-span integrity in both directions. The client persists every span under its published id and words null/null as "From season start". **Span derivation, A7 and D12 items 6 to 13 (including D14-D16) remain unimplemented**; all four Jolpica ports stay dormant, no provider was contacted and nothing was deployed. |
| Phase 9B assembly driver-span derivation | **Implemented 2026-09-26** (§14.0.24), fixture-tested and **dormant**. Season assembly derives every `DriverSeasonEntry` from its selected, classified race classifications (ADR 0026 D3-D8, D11): one span per maximal run of consecutive classified rounds for one driver and one constructor, D7 ids, `role: race`, null race number and short code. A calendar round at or before the latest classified race round without a classification withholds the season (D4). The participants contribution stays empty, and D12 item 11 is implemented by the existing `duplicate-identity` check over the derived collection. Over the preserved rounds 1-14 evidence it derives exactly 24 spans, including `2026-liam-lawson-12` and `2026-yuki-tsunoda-12`. **A7, D12 items 6 to 10, 12 and 13 and D14-D16 remain unimplemented**; the coordination path and all four Jolpica ports stay dormant, no provider was contacted and nothing was deployed. |
| Phase 9B assembly `hasResults` derivation | **Implemented 2026-09-26** (§14.0.25), fixture-tested and **dormant**. ADR 0022 A7 and ADR 0026 D12 item 6: season assembly sets each event's `hasResults` to exactly whether its round has a selected `final` or `provisional` race classification. The calendar value, calendar status and clock establish nothing, and `unavailable` and `unknown` yield `false`. `event-has-results` and `result-event` are unchanged, and the Jolpica-only participation restriction still withholds a non-Jolpica classified race. Over the preserved 2026 evidence, rounds 1-14 derive `true` and rounds 15-23 `false`, the same 24 spans are derived, and the candidate passes the full preflight. **D12 items 7 to 10, 12 and 13 and D14-D16 remain unimplemented**; the coordination path and all four Jolpica ports stay dormant, no provider was contacted and nothing was deployed. |
| Phase 9B publication guard (sequenced path) | **Implemented 2026-09-27** (§14.0.26), not deployed. ADR 0026 D14-D16 on the sequenced publication path, for ordinary publication and rollback alike. A pure guard of classified rounds and `(round, driver, constructor)` facts is derived from the candidate's and the active release's results documents. D14 and D15 containment is checked before `prepare`, and a mandatory `expectedPredecessor` compare-and-swap inside `prepare` binds it to the active release (D16). `finalize` asserts the binding, and a lost `prepare` or `finalize` answer is uncertain rather than `state-corrupt`. No durable state was added. At the time D12 items 10, 12 and 13 stayed open, because the coordinated bridge still named the legacy `SnapshotPublisher`; §14.0.27 closes them. Deploying it is cutover-sensitive for staging season 2026. |
| Phase 9B coordinated guarded publication | **Implemented 2026-09-27** (§14.0.27), **dormant**, not deployed. ADR 0023 D11 (amended) and ADR 0026 D12 items 10, 12 and 13. `CoordinatedSeasonPublication` publishes only through `SequencedPublicationService.publishGuarded`: the D14/D15 comparison, the expected-predecessor `prepare`, the candidate write and `finalize`. A season without active sequencer authority fails as `guard-authority-not-sequenced`, with no legacy fallback; ordinary synchronization and admin publication keep theirs. Nothing constructs or invokes the coordinated path, no provider is registered, and `PROVIDER_MODE` still admits only `mock` and `none`. |
| Phase 9B Jolpica standings port | **Implemented 2026-09-27** (§14.0.28), fixture-tested and **dormant**. A fifth Jolpica port answers `driver-standings` and `constructor-standings` only, with one request per call (`/{season}/driverstandings/?limit=100` or `/{season}/constructorstandings/?limit=100`), under the curator decisions S-1 to S-13 of [ADR 0023 amendment A3](../adr/0023-multi-source-provider-coordination.md#amendment-a3---jolpica-standings-normalization). A driver listing several constructors gets `constructorId: null`; the round is validated and dropped. Round coherence with the selected classifications and empty-table replacement remain **open activation questions**. Not registered; no provider request; dry-run bundle byte-identical. *(Superseded in part, and true when written. Since §14.0.29 the port is routed by `JolpicaResourcePort` and bundled, but constructed in no committed configuration. Since 2026-09-28 the round is carried internally and round coherence is implemented, dormant (§14.0.33); the staging predecessor gate is not implemented.)* |
| Phase 9B coordinated runtime composition | **Implemented 2026-09-27** (§14.0.29), **reachable but dormant**, not deployed. `PROVIDER_MODE` admits `coordinated` in staging and production only, and no committed environment selects it. One `JolpicaResourcePort` routes the five ports, with no OpenF1 port. One paced limiter (260 ms or more, deferral final) and one hardened client are shared per run. The bridge is bound to the guarded sequenced publication. The G9 ledger is an unbound interface, so every coordinated run ends as `ledger-unbound` with zero provider requests. `/v1/status` reads through the publication authority. G5, G9, round coherence, empty-standings replacement, attribution, the no-change gate and O-3 to O-16 are open. |
| Phase 9B reconciliation ledger storage foundation (C1) | **Implemented 2026-09-27** (§14.0.30), **dormant**, not deployed. Owner decision O-6: one global SQLite-backed `ReconciliationLedger` Durable Object, intended to be addressed as `reconciliation` once bound. Storage and protocol only: a closed, versioned record model with strict runtime validation; fenced per-season leases with a 10-minute lifetime; versioned conditional commits applied all-or-nothing; the global operator-backlog capacity of 60, counted atomically; an append-only superseded-revision history of 16 that refuses instead of evicting; and a published-revision cache written only by reconciliation from the authoritative release. The class is a named Worker export with **no** `[exports]` entry, migration or binding, and `resolveReconciliationLedger` still answers `null`, so every coordinated run still ends as `ledger-unbound`. No §10.4.1 transition, corroboration, settling, G5 planning, no-change gate or run orchestration exists. G5 and G9 remain open. |
| Phase 9B reconciliation policy and due-work planner (C2) | **Implemented 2026-09-27** (§14.0.31), **not connected**, not deployed. Under owner decisions O-3, O-4, O-5(a) and O-7 (a planning target only), with the clock always an explicit input: the ADR 0020 §10.4.1 transitions and D2.1-D2.9 for race classifications; refresh transitions for the five season-level resources; the O-5(a) whole-season publishability decision; and the G5 planner. The planner answers nothing due, an observation run or a publication run, with +5/+9/+15/+24 h then daily checks to day 14, missed-check collapse, `anchor + 5 h` eligibility, full-backfill rereads and manual force. The C1 schema v1 was refined in place with `contentRevision` and `calendarAnchors`. Nothing imports the policy, and every coordinated run still stops at `ledger-unbound`. **G5 and G9 are not complete**: the runtime orchestration, the no-change gate, ordering, round coherence, empty-standings replacement and attribution remain. |
| Phase 9B standings round coherence | **Implemented 2026-09-28** (§14.0.33), **dormant**, not deployed. [ADR 0023 A3.5](../adr/0023-multi-source-provider-coordination.md) item 1: a candidate season carries standings only when both tables describe the latest selected, classified race round, and before any classified race only as empty tables with no stated round. Otherwise the whole candidate is withheld as `standings-round-incoherent`. The round is internal to the coordination payload, so the public DTOs, OpenAPI and Flutter are unchanged. Item 2 (empty replacement) rests on D14 **and a coherent predecessor**: a separate read-only staging gate on the active release is required before activation and is **not** implemented. Runtime activation and O-9 stay open. |
| Phase 9B coordinated observation orchestration (C3) | **Implemented 2026-09-28** (§14.0.34), **injected and not connected**, not deployed. It covers decision-pack §6.6 steps 1-5 for one season: fenced lease, authority read and published-revision reconciliation, the C2 planner (nothing due sends nothing), one bounded coordination through the composition's routing port, hardened client, pacer and limiter, the C2 policy over the selected observations, one transactional ledger commit, and lease release. A failed check records only its attempt. A deferral or cancellation is not a check. Lease expiry, authority failure, a malformed selection and a commit failure all fail closed. No Worker module imports it, every coordinated run still stops at `ledger-unbound`, and the bundle is byte-identical. **Not in this slice:** `publishGuarded`, the publishability decision, the O-12 no-change gate, O-13 ordering, O-14 metadata, the outcome commit and runtime activation. **G5 and G9 are not complete.** *(Superseded in part on 2026-09-29 by §14.0.35: everything in that list except runtime activation now exists, injected.)* |
| Phase 9B coordinated publication outcome (C4) | **Implemented 2026-09-29** (§14.0.35), **injected and not connected**, not deployed. It covers decision-pack §6.6 steps 6-9 under the same fenced lease: publishability from the committed records, one prepared candidate with curated metadata (O-14) and a strictly monotonic ordering input (O-13), the O-12 no-change gate (digest plus a fresh authority read), at most one `publishGuarded`, and an outcome commit with a durable next-due decision on every path. A later run resolves an unfinished publication against the authority. Drift from another writer makes a publication due. Staged corrections and D14/D15 refusals are held `blocked`. No Worker module imports it, every coordinated run still stops at `ledger-unbound`, and bindings, modes and the cron are unchanged. The bundle grows 5,252 B in four already-bundled modules. **Still open:** operator disposition, alerts, the A3.5 staging predecessor gate, O-9, O-15, O-16, binding and activation. **G5 and G9 are not complete.** |
| Phase 9B operator holds, durable blocks and T12 storage (E1) | **Implemented 2026-09-30** (§14.0.37), **dormant**, not deployed. It covers the owner-approved OD-1 to OD-8, and records O-15 and O-16 (defined verbatim in ADR 0020, "E1") without completing or authorizing any activation step. An operator **hold** and a run-set **durable block** now live in the season record, independent of the transient publication disposition. No run, crash or recovery can erase them. Every scheduled, cadence, refresh, drift, manual and recovery path refuses publication through either. The fenced, version-checked, idempotent store operations `operate` (hold, release, clear block) and `dispose` (T12) are the only writers of that state and of the staged slots and backlog removals: `commit` refuses them. A superseded revision on a settled round, and a correction the full backlog cannot take, now durably block instead of looping hourly. A hold-gated coordinated rollback prerequisite exists as a function. The ledger resolver is still `null`, and no route, binding, mode or cron changed. The bundle grows 15,400 B in the exported ledger package. **Still open:** the E2 operator routes and attention line, E3 verification, the O-16 genesis design, verified production alerting, O-9, the A3.5 gate run and activation. |
| Phase 9B operator routes and attention line (E2) | **Implemented 2026-10-05** (§14.0.38), **not deployed, never run**. Five authenticated routes under `/internal/admin/reconciliation`: a read-only inspection, hold, release-hold, clear-block and the T12 disposition. Each validates its whole request before reaching the ledger, then makes one fenced, version-checked, idempotent E1 operation under the season lease. In `coordinated` mode the existing rollback route now requires an operator hold, with D14/D15 unchanged. `mock` and `none` are unchanged. The injected orchestration writes one bounded `reconciliation.attention` line on every scheduled run while a season is held or durably blocked, or the backlog is at 48 or 60 of 60. The resolver is still `null`, so every route answers `ledger-unbound`, and no deployed Worker writes the attention line. **Still open:** connecting the orchestration, binding the ledger, verified production alert delivery, E3, PR-G, O-9, the A3.5 gate run and activation. |
| Phase 9B operator verification (E3) | **Implemented 2026-10-05** (§14.0.39), **not deployed, never run**. `POST /internal/admin/reconciliation/verification` verifies one staged correction (T11-T11c) on an explicit, authenticated operator request. It validates a strict request, then takes the season lease. It checks the staged target, the review lock and the round's earliest time before reserving capacity. It then makes **one** classification request through the composed coordinated runtime, with no retry. A new fenced, version-checked, idempotent store operation, `verify`, records the result: a candidate, a corroborated competing correction and the review lock, or only the attempt for a failure. `verify` is now the only writer of a competing correction. The OD-7 answer compares the result with the **published** document: counts, sorted driver IDs and changed field names, never values. A verification never disposes, publishes, clears a hold or block, or changes accepted or published content. The resolver is still `null`, so the route answers `ledger-unbound`. **Still open:** every actual verification (provider contact), connecting the orchestration, binding the ledger, verified production alert delivery, PR-G, O-9, the A3.5 gate run and activation. |
| Phase 9B verification generation rotation (E4) | **Implemented 2026-10-06** (§14.0.40), **not deployed, never run**. It is the explicit recovery from a full 32-entry E3 verification history, under the owner-approved R-1 to R-7. Each round now has a persisted verification generation. A verification names the generation it was formed against, which is checked under the lease before the limiter or transport and again in the ledger transaction, so a resend from before a rotation is refused with no provider request and no write. A read-only route returns one round's whole history and its digest for a private archive. An authenticated rotation then clears that history, raises the generation and records a bounded receipt. It requires an operator hold, a full history, no review lock, and a matching record version, generation and archived digest. It changes nothing else. ADR 0020 "E4" narrows E3's replay promise to "within its generation". The resolver is still `null`, so both routes answer `ledger-unbound`. **Still open:** every actual verification or rotation, connecting the orchestration, binding the ledger, verified production alert delivery, PR-G, O-9, the A3.5 gate run and activation. |
| Phase 9B coordinated entry points (wired, unbound) | **Implemented 2026-10-06** (§14.0.41), **not deployed, not active**. The scheduled handler and `POST /internal/admin/sync/full` in `coordinated` mode now reach the one §6.6 orchestration (C3/C4, with the E1/E2 stops and attention line) through `runCoordinatedSync`. There is no second publication path and no legacy fallback. A gate checks every dependency before anything is composed, and the resolver is still `null`, so every coordinated run in every environment is refused as `ledger-unbound`. There is no lease, reservation, request or publication write: a manual run answers `503`, and a scheduled run writes its bounded withheld line. `mock` and `none` reproduce a recorded baseline trace exactly. **G5 and G9 are not complete.** **Still open:** the ledger `[exports]` entry, binding and resolver, selecting `coordinated`, every deployment, the hourly cron, O-9, O-10, the A3.5 gate run, the first provider-backed run, verified production alert delivery, PR-G, and a run-budget decision. *(The run budget was decided and implemented on 2026-10-06, §14.0.42.)* |
| Phase 9B coordinated run budget | **Implemented 2026-10-06** (§14.0.42), **wired, unbound, not active**, not deployed. Owner decisions RB-1 to RB-8 (RB-4 modified): one budget for scheduled and manual runs, started at lease acquisition. The provider phase is aborted 240 s later. Immediately before the reservation commit, an intent gate requires elapsed time ≤ 300 s and ≥ 300 s of lease left, or withholds the publication as `run-budget-exhausted` with the existing `retry` (scheduled +1 h; a manual run moves no due time). Nothing after the intent commit is cancelled. A request aborted in flight counts as sent but is a cancelled observation for the ledger (dated ADR 0020 amendment), and a late response is never accepted. Manual HTTP status unchanged; no client signal is read (a platform stop after a disconnect is a hard stop the existing recovery covers). **O-10, G5 and G9 are not complete.** **Still open:** the two RB-7 activation checks (Workers Paid before step 3; real CPU measured on the first authorized staging runs before the hourly cron), and every activation step. |
| Phase 9B reconciliation ledger resolver | **Implemented 2026-10-06** (§14.0.43), **preparatory, unbound, not active**, not deployed. `resolveReconciliationLedger(env)` reads one optional `RECONCILIATION_LEDGER` Durable Object binding instead of answering a hard-coded `null`. It fails closed: an absent binding, or one without a namespace's `idFromName` and `get`, answers `null`, and resolving performs no lookup. No `[exports]` entry, binding, migration, provider mode, cron or deployment configuration changed, and no committed environment declares the binding. So the resolver still answers `null` everywhere, and every coordinated run stops at `ledger-unbound` before any lease, reservation, request or publication write. `mock` and `none` replay the baseline trace with a binding present and never look it up. **Activation step 1 stays open; O-10, G5 and G9 are not complete.** *(A staging declaration committed on 2026-10-07, §14.0.44, was removed the same day before any deployment, §14.0.45.)* |
| Phase 9B staging ledger binding | **Removed 2026-10-07 before any deployment** (§14.0.45); **Stage B parked** under the owner's no-cost requirement (no Workers Paid, no paid service; the account is on Workers Free). No environment declares the binding or registers the class, and none was ever deployed or provisioned. Staging resolves again to the two Durable Objects Stage A deployed (`cc8d9a54-…`, operator-recorded source `3228725`); development and production are unchanged. The dormant ledger implementation and resolver stay. *Superseded record:* **Committed 2026-10-07** (§14.0.44), **not deployed, not provisioned, not active**. `wrangler.toml` registers the `ReconciliationLedger` class (SQLite) and declares the `RECONCILIATION_LEDGER` binding for `env.staging` only, through a staging `exports` table that restates the two top-level registrations. Development and production resolve to byte-identical configuration. No migration. Staging stays `mock`, production `none`, the cron `17 3 * * *`. Under `mock` and `none` a bound namespace is never looked up. A staging deployment carrying it is cutover-sensitive (staging runbook §6, "Reconciliation ledger binding"). **Activation step 1 stays open; O-10, G5 and G9 are not complete.** |
| Phase 9B offline season-batch generator | **Implemented 2026-10-07** (§14.0.46), **dormant and offline**, never run against provider data, not deployed. `npm run season-batch:generate` replays one recorded Jolpica capture, through a replay-only transport, into the existing hardened HTTP client, the five Jolpica ports, the coordinator, `assembleSeasonSource`, `generateSnapshotSet`, the runtime snapshot validator and the D14/D15 guard derivation. It writes a deterministic `artifact.json` plus `manifest.json` (hashes, provenance, `use: review-only`) outside the repository, and fails closed on any missing, extra, altered or inconsistent resource. It sends no request, reads no credential, publishes nothing, and is not part of the Worker bundle (dry-run bundle unchanged, `052590b6…728d`). **Not authorized by it:** a real provider capture, a guarded ingest, a staging publication, a test-APK build. |
| Phase 9B test-only frozen-data APK path | **Implemented 2026-10-07** (§14.0.47), **offline, never run on real data**, nothing deployed. `npm run season-batch:fixtures` converts a reviewed batch into the fixtures `FixtureGridViewApi` loads plus a `frozen-dataset.json` descriptor, refusing anything that does not match the reviewed manifest. `npm run season-batch:frozen-apk` builds a staging debug APK in fixture mode from a throwaway `git archive` export. That build is labelled "Frozen test data captured <date>" and credits Jolpica's snapshot; the normal app, the production flavor and the attribution record (then `dormant`; `active` since §14.0.52) are unchanged. **Such an APK shows a fixed snapshot and receives no live updates.** **Not authorized by it:** a real capture, a real-data APK build. |
| Phase 9B guarded staging season-batch ingest | **Implemented 2026-10-12** (§14.0.51), **disabled then in every committed environment**, not deployed, never run. **Since 2026-10-13 committed staging enables it** (§14.0.53: `SEASON_BATCH_INGEST = "2026"`, `PROVIDER_MODE = "none"`, no cron). Committed development still leaves it unset; committed production sets it since 2026-10-21, under `genesis:2026` only (§14.0.60). **Live staging carries and enables the route since 2026-10-13** (`3b3b8273-…`, now `453af4fb-…`; two batches committed through it). The rest of this row records the state at implementation. `POST /internal/admin/season/ingest` verifies one operator-reviewed batch (reviewed manifest digest, artifact and per-document digests, curated metadata, attribution credit, deep source validation, referential integrity, eligible-round completeness, byte-exact regeneration of the documents from the source), regenerates the documents at the Worker clock and publishes them only through `publishGuarded`, bound to the release the batch was reviewed against (`expectedActiveVersion`). It refuses before reading the body unless `SEASON_BATCH_INGEST` names the season (unset everywhere), the environment is staging, `PROVIDER_MODE` is not `coordinated`, the sequencer is reachable and the attribution record credits Jolpica as `active` (committed `active` since `data-sources-v2`, §14.0.52; live staging bundles it since 2026-10-13). `npm run season-batch:submission` builds the body offline with the same verification. **Not authorized by it:** enabling or deploying it, a capture, a submission, O-9/DP-7. |
| Phase 9B Jolpica batch attribution (O-9) | **Committed 2026-10-13** (§14.0.52), not deployed. `data-sources-v2` credits Jolpica F1 `active`, meaning published only through operator-run, reviewed batches; the app and API wording deny automatic retrieval and never claim data is shown, so they stay true between an ingest-capable deployment and the first batch. ADR 0021 A1 and ADR 0023 A4 record the operator-run path (DP-9). The owner accepted this meaning of `active` on 2026-10-13. **Not authorized by it:** enabling or deploying the ingest, a capture, a submission. |
| Phase 9B staging season-batch ingest configuration (PR-4, DP-6(b)) | **Committed 2026-10-13** (§14.0.53), **deployed the same day** (`3b3b8273-…`; current `453af4fb-…`, verified 2026-10-21). The rest of this row records the state when committed. Committed `env.staging` sets `SEASON_BATCH_INGEST = "2026"`, moves `PROVIDER_MODE` from `mock` to `none` and replaces the `17 3 * * *` cron with an explicit `crons = []`. Development, production, the bindings and the absent ledger are unchanged. **Deployed staging is unchanged:** Stage A `cc8d9a54-…`, `mock`, `17 3 * * *`, no ingest route, so it serves the mock release and refuses any batch. Committed and live now differ in `PROVIDER_MODE` and the cron, so the deployment is cutover-sensitive (staging runbook §6). A `wrangler rollback` would not restore the cron. **Not authorized by it:** the deployment (DP-4), a capture (DP-3), a submission. |
| Phase 9B off-calendar circuit `jeddah` (gap M8) | **Curator-approved 2026-10-08** (§14.0.48; proposed 2026-10-07), dormant, nothing deployed. The first authorized frozen-APK capture showed 24 circuit-resource rows against 23 calendar races; the unmapped 24th row, `jeddah`, withheld the season. Approved: circuit identity `jeddah-corniche` ("Jeddah Corniche Circuit"), its exact mapping and evidence (Provider Evaluation §8.13), and 2026 `datasetVersion` `2026.10.07.1`. No race or season entry; ADR 0022 D10 unchanged. |
| Phase 9B A3.5 staging predecessor gate | **Implemented 2026-09-29** (§14.0.36), **read-only and never run**, not deployed. [ADR 0023 A3.5](../adr/0023-multi-source-provider-coordination.md) item 2 requires it before any staging activation. `checkStandingsPredecessor` reads the season's sequencer-active, authoritative release and passes only when both standings tables agree and are non-empty exactly when a race round is classified. Everything else, including a missing, unreadable or malformed document and an unavailable or non-sequenced authority, is a closed refusal. It is reachable only through the admin route `GET /internal/admin/publication/standings-predecessor?season=YYYY`. A published table carries no round, so the gate cannot prove which round a table describes. It writes nothing and changes no publication path, binding, mode, cron, ledger resolver or attribution status. **Still open:** running it on staging (the deployed staging Worker contains it since Stage A, 2026-10-07; running it is its own explicit operator step), O-9, O-15, O-16 and activation. |
| Next action | **A separate production-readiness assessment and an explicit operator decision** (§14.0.11 item 3); the season-2026 staging cutover it follows is **complete (2026-09-16)** and needs no further operator procedure. Staging provisioning is **done** (2026-09-12): the sequencer and rate-limiter bindings and namespaces are live in staging. Since 2026-09-15 the sequencer is looked up, and since the 2026-09-16 activation season 2026 is active and authoritative there, so the legacy KV pointers are no longer authoritative for it. Admission closure for season 2026 is **done** (2026-09-12): a separately authorized `wrangler deploy --env staging` uploaded `SEASON_PUBLICATION_CUTOVER_CONTROL = "seed:2026"` from source revision `d3de839a7b297c060e6e4ee7cf1d9974a198be93`, replacing staging version `985115b7-…` with `00012c06-6c09-4b2f-b24c-02d6e51ec08d` at 100% traffic; season 2026's legacy publication and rollback admission is now closed. **Inventory recovery executed (2026-09-13):** no retained season-2026 version recorded an exact `__inventory`, so a separately authorized recovery window ran (§14.0.11 item 3). It reopened admission as version `38b5169a-…` from `master` `d50ef2f…`, made exactly one publication (`20260913183106443-4f683541`, with its exact `__inventory`), and re-closed admission as version `c35f99c0-…` from `549bb5f…` with `seed:2026`. The reclosure configuration is merged (PR #24, `ca5142a`). **Client baseline recorded (2026-09-14)** through `authorized-client-baseline-reset` ([ADR 0025 D12, "What the authorized client-baseline reset supplies (2026-09-14)"](../adr/0025-season-publication-authority-and-rollback-republication.md#what-the-authorized-client-baseline-reset-supplies-2026-09-14)). The eligible clients are the `gv_phase8c2_verify` emulator and the reference phone, the HONOR DNP-NX9, which is the operator's Honor 400 Pro. Its 2026-09-13 decommissioning record was invalidated when it was reintroduced. The evidence PR merged (PR #28), the checkpoint audit re-ran and passed, and the operator approved the exact checkpoint on 2026-09-15. **Seed authority deployed and season 2026 seeded (2026-09-15):** staging version `cccdcf11-0eb0-44cf-8854-1ceb0eb30e2c` made `SEASON_PUBLICATION_AUTHORITY = "sequencer"` live with `seed:2026`. One authenticated seed request then committed season 2026 as `seeded` on its first attempt; it is not authoritative and not active ([ADR 0025 D12, "What the season-2026 seed supplies (2026-09-15)"](../adr/0025-season-publication-authority-and-rollback-republication.md#what-the-season-2026-seed-supplies-2026-09-15)). **Staging cutover complete (2026-09-16).** A separately authorized, cutover-sensitive deployment of `master` `36b0fd21c31c78a7b213f5c542f4367f8471c1e0` replaced version `cccdcf11-…` with `c297d260-c81b-4110-bdf2-7572e1206af3` at 100% traffic (between `2026-09-16T16:02:49.010Z` and `16:03:09.042Z` UTC; version created `16:03:01.459Z`), moving the control from `seed:2026` to `activate:2026` with `sequencer` unchanged and no other intended change. **It activated nothing and needed no rollback**: immediately afterwards season 2026 was still seeded, non-authoritative and admission-closed. Under a further authorization, exactly one authenticated activation `POST` (request `48bc9ea7-87bf-42a6-ae1e-da45e3dbf9fa`, 481-byte body, SHA-256 `ca3766731417914103aff9b9801bcffb8e2c6d9d89b6b67064541bc5707f0fa7`, HTTP `200`, `no-store`) committed the `seeded → active` transition under the approved fingerprint, so `admissionClosed` became `false` and **the activation alone resumed the mutators, with no third deployment** ([ADR 0025 D12, "What the season-2026 activation supplies (2026-09-16)"](../adr/0025-season-publication-authority-and-rollback-republication.md#what-the-season-2026-activation-supplies-2026-09-16)). `CutoverActivationReceipt` is the HTTP response shape; **no durable receipt object or KV receipt key exists**, and the durable proof is the authority record itself. Post-activation verification passed read-only the same day: the official smoke ran once unmodified for **41 checks and exit code 0**, correct ETag/`HEAD`/`304` behaviour on three routes, **twelve concurrent `200`s with no `429` or `5xx`**, combined **p95 94.7 ms** against the internal cached-public-API target of p95 at most 300 ms, and **163 local fallback tests** across eleven files; the live state was byte-identical to its baseline and the KV key set identical by name (2328 keys: 2321 snapshot, 7 non-snapshot) ([ADR 0025 D12, "What the post-activation verification supplies (2026-09-16)"](../adr/0025-season-publication-authority-and-rollback-republication.md#what-the-post-activation-verification-supplies-2026-09-16)). **The Phase 9B-6 staging observation-clock dependency is closed to the extent D12 establishes: the season-2026 staging cutover is complete.** Both halves of G-i stay open — no publication has run through the sequencer since activation, so `snapshotRevision` still has no production caller, and the resource-level `sourceObservedAt` half is unimplemented. **The next step is a separate production-readiness assessment and an explicit operator decision, not an automatic production rollout.** Production has no Worker, KV namespace, sequencer binding, admin token or provider configuration; no real provider was exercised; the provisional 60 requests-per-minute limit is not enforced in Worker code; no monthly availability was demonstrated; no live fallback failure was injected; no legacy pointer was deleted; and no phone or emulator participated in this verification. It is **not** production activation and **not** a provider adapter. Independently, **continue Phase 9B implementation** (§14.3-§14.7) from the Jolpica adapter, which the coordination seam is still missing. **Amended 2026-09-16:** no Jolpica resource that produces a `GrandPrix` or `Session` can start until the curated event registry, the `event` mapping support and curated event mapping data for its season exist (§14.0.12). **Amended 2026-09-19:** the registry and `event` mapping **mechanism** now exist and are dormant (§14.0.13), but the curated event **dataset** does not - the registry is committed empty and no complete locator is recorded anywhere - so those resources stay blocked. The next Phase 9B task is **creation and review of the curated event dataset from separately authorized evidence, not adapter registration.** **Amended again 2026-09-19:** the 2026 event dataset now exists (§14.0.14), so event identity no longer blocks those resources for 2026; **circuit coverage did** - after the five mappings approved on 2026-09-19 (Provider Evaluation §8.8.1), 17 of the 23 observed Jolpica circuit identifiers still had no curated circuit mapping. **Amended 2026-09-20:** that gap is closed (§14.0.15, Provider Evaluation §8.8.1) - all 23 observed circuits are curated and mapped - so **no dataset blocks a Jolpica calendar resource for 2026 any more**. **The remaining next steps are the Jolpica adapter itself and the A7 `hasResults` assembly change, both still unimplemented**, not more curation. The OpenF1 real-network path stays locked until a justified session-end bound is recorded with its official source and access date. **Amended 2026-09-23:** constructor identity coverage for 2026 is complete at 11 of 11 (§14.0.19), but driver identity coverage is not, so ADR 0026 participants work stays blocked on the driver dataset and the ADR 0026 implementation prerequisites (§14.0.18). **Amended again 2026-09-23:** driver identity coverage for 2026 is complete too, at 32 of 32 (§14.0.20), so no identity dataset blocks ADR 0026 participants work for 2026 any more. **The participants port and the ADR 0026 implementation prerequisites (§14.0.18) remain unimplemented**, and a deploy of a `master` containing the new driver identities changes the staging mock snapshot, so it is cutover-sensitive. *Amended 2026-09-24:* the dormant, fixture-tested participants identity port now exists (§14.0.21). It is not registered, and every other ADR 0026 implementation and publication prerequisite remains open. |

**Implementation-time versus current staging state.** In the Phase 9B-1 to
9B-5 rows, "at implementation" records what each slice itself did: none of
them deployed or provisioned anything. The 2026-09-12 staging deployment —
version `985115b7-abb3-4346-8845-d8ff41c80cf6`, deployed from the
operator-recorded source tree `ea8b68a` (Cloudflare does not attest the
commit; see the Staging provisioning row of §14.0.11) — later carried that
source into staging. Wrangler bundles only modules reachable from
`src/index.ts`, so what each row says is or is not in the deployed bundle comes
from a local `wrangler deploy --dry-run --env staging` bundle of the same
executable source; it was not read back from Cloudflare. Being deployed is not
being enabled: that deployment authorized or activated no provider,
publication or cutover path, no live provider adapter exists, and deployed
staging's `PROVIDER_MODE` was then `"mock"`; it is `"none"`, committed and
live, since the 2026-10-13 deployment (see "Live staging" below).

**Stage A (2026-10-07).** In the Phase 9B rows implemented up to
§14.0.43, "not deployed" records the state at implementation. Staging
version `cc8d9a54-e2ed-4475-8696-d2e5ec66b275`, deployed on 2026-10-07 from
operator-recorded source `3228725`, carries all of that code: among it the
publication guard, the coordinated runtime composition and entry points,
C2 to C4, E1 to E4, the run budget, the ledger resolver and the A3.5 gate.
Deployed is not active. Deployed staging stays on `mock` with its
`17 3 * * *` cron (committed staging: `none` with no cron since §14.0.53), and
no environment binds a ledger (§14.0.45). Every reconciliation route refuses with `503`, and
nothing coordinated runs. The A3.5 gate, the E3 verification and the E4
rotation have never been run, and the only route call is one E2
`inspect` GET, which was refused. No further deploy is needed for any of
them to exist in staging. Activating them still needs every step those
rows list.

**Live staging (verified read-only 2026-10-21).** The Stage A paragraph above
is dated. Staging has since been redeployed three times:
- `3b3b8273-…` on 2026-10-13 (from `6ce0ed6`): `PROVIDER_MODE = none`,
  `SEASON_BATCH_INGEST = 2026`, no schedule, `data-sources-v2`;
- `ddf551e9-…` on 2026-10-18 (from `0cfa312`);
- `453af4fb-e478-42a2-abd6-acdaa1d6473f` on 2026-10-19 (from `d351118`), the
  current version at 100%.

Its variables equal the committed `[env.staging.vars]`, and its schedules are
`[]`. Season 2026 is active at `pm1-000000000001d-aed72435`, published by the
second of two reviewed batches (2026-10-14 and 2026-10-19). Where a row below
says the ingest route or its configuration is "not deployed", or that
deployed staging is `mock`, that was true when written; see staging runbook
§2, "Live staging state".

### 14.0.1 Product constraints governing Phase 9

Recorded on 2026-08-19 and binding on every provider decision:

| # | Constraint |
|---|---|
| C1 | Provider budget for v1 is **EUR 0** |
| C2 | GridView remains **free** while it relies on non-commercial data sources |
| C3 | **No monetisation**: no advertising, in-app purchases, subscriptions, affiliate links or sponsorship |
| C4 | Any future monetisation requires written commercial permission from every affected provider, or migration to a provider whose licence permits it — and **reopens the provider decision** |
| C5 | **No live telemetry or live timing** is required |
| C6 | Freshness objective for **provisional** results, points and standings: **30-60 minutes after a session ends** |
| C7 | Freshness objective for **reconciled** data: **within 24 hours**, subject to provider availability |
| C8 | **Reliability and replaceability matter more** than in-session updates |

C3 restates an existing state rather than removing anything: advertising was
already absent from v1 per
[ADR 0018](../adr/0018-advertising-not-retained-for-v1.md). **It is not the
removal of an implemented advertising SDK, because none exists.** While these
sources are in use, C1–C3 are **licence compliance requirements**, not merely
product preferences: CC BY-NC-SA 4.0 permits use only for NonCommercial
purposes.

**C6 and C7 are GridView objectives, not provider guarantees.** Neither source
publishes an SLA, an uptime commitment or a correctness guarantee, and both
disclaim them. Reconciliation latency is currently **unmeasured**.

### 14.0.2 Adopted direction

A **dual-source, zero-cost, post-session model**, operating under the public
CC BY-NC-SA 4.0 licence each project publishes. **For uses inside that licence's
scope, the licence is the permission**; separate written permission from either
project is not required before Phase 9B.

| Source | Role | Status |
|---|---|---|
| **OpenF1** | *Provisional* post-session classification, points and championship state | **Specified but NOT unlocked** — see below |
| **Jolpica F1** | *Complete* season metadata, calendar, session times, participants, circuits, historical depth, and *reconciled* final results and standings | **Selected and unlocked** — only two **dormant, fixture-tested ports** exist, `season-calendar` (§14.0.16) and `season-circuits` (§14.0.17); they are outside the runtime composition and import closure, are not selectable through `PROVIDER_MODE`, and the **complete adapter and every other Jolpica resource remain unimplemented**, so no deployed or application path consumes them and nothing is running |

**The OpenF1 path is locked, and Phase 9B must not implement it as though it
were live.** OpenF1's data is free only outside a live window that closes **30
minutes after a session actually ends**. A delayed or red-flagged session moves
that boundary, so GridView may only fetch from a **justified upper bound** on
the actual end — and where no such bound exists, it **skips the session
entirely**.

**No usable bound is recorded today.** The one candidate that looked serviceable
— the scheduled start of the next session — is unsound, because delays cascade
and its timestamp passes while the earlier session is still running.
Consequently:

- the skip rule applies to **every** session;
- **Jolpica is the source for all data**, including session schedules — once its
  complete adapter is built. Today only the **dormant, fixture-tested Jolpica
  `season-calendar`, `season-circuits` and `season-participants` ports and
  the race-results port** exist (§14.0.16, §14.0.17, §14.0.21, §14.0.22) and
  **no OpenF1 adapter exists at all**; all four ports are absent from the
  runtime composition and import closure, are not registered or selectable
  through `PROVIDER_MODE`, and no production coordinator or event-aware
  scheduler invokes them, so no deployed or application path consumes them,
  nothing is running and production remains
  `PROVIDER_MODE = "none"`;
- **the C6 freshness objective is not met by any implemented mechanism**;
- **no GridView request reaches OpenF1 by any route** — there is no baseline
  poll, metadata refresh or health check outside the gated path.

Recording a bound, with an official source and access date, is the **first Phase
9B item** on this path. Until then the OpenF1 adapter may be built and tested
against fixtures, but it must not be enabled against the live service.

Sportmonks is **rejected for v1 on budget grounds only** (C1) and is the named
fallback if C1 or C3 is relaxed. API-Sports remains unselected and unverified.

The licence carries mandatory obligations — non-commercial operation,
attribution in the app and the public API documentation, ShareAlike on adapted
data and derived datasets, no additional downstream restrictions, and an
excluded-material list covering logos, photographs, audio, broadcasts, branding
and live telemetry. These are Phase 9B implementation requirements and release
requirements, not optional polish.

### 14.0.3 Phase 9B entry criteria

Phase 9B may begin once Phase 9A is merged and its post-merge CI is green,
provided all twelve criteria below hold. They are of **two kinds**, matching
[GridView_Provider_Evaluation.md](GridView_Provider_Evaluation.md) §15.2.1:

- **State checks** — something that must be true of the repository *now*. E1
  (unmonetised), E9 (no protected imports) and E10 (no approval claimed) are
  licence-critical states, and writing the requirement down does **not** satisfy
  them; the state itself must hold at the moment of entry.
- **Specification checks** — whether a requirement is decided and written down
  clearly enough to build against.

Neither kind requires Phase 9B's own output, which would be circular.
Verification that a requirement was *built* belongs to §14.8 and the release
sweep. Every one is objective and verifiable in
this repository. **No provider email, reply or waiting period is a
prerequisite.** Full detail in
[GridView_Provider_Evaluation.md](GridView_Provider_Evaluation.md) §15.2.

> **Status mirror, not the owner.** The authoritative status table is
> [GridView_Provider_Evaluation.md](GridView_Provider_Evaluation.md) §15.2; this
> one summarises it and must not diverge. As of **2026-08-21** — Phase 9A merged
> and its post-merge CI green, and the Phase 9B-0 entry-decision package
> recorded in [ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md) —
> **all twelve hold and Phase 9B implementation may begin.** Entry is not
> release approval (§14.0.4), and none of the §14.3-§14.7 work has started.

| # | Criterion | Status |
|---|---|---|
| E1 | The product remains **unmonetised** | **Holds** (state check, verified 2026-08-21) |
| E2 | **Both current licence notices are recorded**, with source URL and access date | **Holds** |
| E3 | **Attribution requirements are part of the implementation plan** — in the app and in the public API documentation | **Holds** (specified; built in §14.3, verified at §14.8) |
| E4 | The **separation of provider-derived data from application source code is specified** | **Holds** |
| E5 | The normalized data output has a **documented ShareAlike strategy** | **Holds** |
| E5a | **Both halves of the absent-recency-signal problem are decided** — the `sourceUpdatedAt` conflict ([GridView_Provider_Evaluation.md](GridView_Provider_Evaluation.md) §10.7.1) **and** the residual reconciled-ordering risk (§10.9.1), which share one root cause. Neither source publishes an update timestamp, yet the field is contract-required and is [ADR 0005](../adr/0005-snapshot-conflict-and-freshness.md)'s primary conflict key. | **Decided** — [ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md) §1 (publish the snapshot-level `snapshotObservedAt` under `sourceUpdatedAt`, bound to `snapshotRevision`; the resource-level `sourceObservedAt` stays internal and is never published, D1.12; field stays required, wire shape unchanged) and §2 (residual ordering risk accepted with monitoring) |
| E5b | The **five settling invariants are recorded and accepted as binding** ([GridView_Provider_Evaluation.md](GridView_Provider_Evaluation.md) §10.4.1). The design itself is a §14.3 task verified at exit, not an entry condition | **Satisfied at entry** — ADR 0020 §3. The design was additionally completed early (Evaluation §10.4.1); its **implementation** is still a §14.3 task verified at §14.8 |
| E6 | **Live-window and rate-limit restrictions are written down as binding requirements** | **Specified and binding** — ADR 0020 §5. **Not implemented**; the OpenF1 real-network path stays locked until a session-end bound is recorded |
| E7 | **Independent per-source disablement is specified** — the switches themselves are §14.3 work and are verified at exit | **Holds** |
| E8 | The **provider-neutrality requirement for the public DTO contract is recorded** | **Holds** |
| E9 | **No protected images, logos or branding are imported** | **Holds** (state check, verified 2026-08-21) |
| E10 | **No provider is described as officially approving GridView** | **Holds** (state check, verified 2026-08-21) |

ADR 0019 records the structural seams Phase 9B must add, the largest being that
the current single-call provider interface cannot express two sources with
different roles. **None of G1-G10 has been implemented, scaffolded or stubbed.**

### 14.0.4 Release remains separately gated

Phase 9B entry is not release approval. Public release remains subject to the
existing Play, privacy, media and production-environment gates, **plus a final
licence-compliance sweep** verifying the non-commercial, attribution,
ShareAlike, no-additional-restrictions and excluded-material obligations in the
shipped build and the published API documentation.

### 14.0.5 Phase 9B-1 status - source-aware accounting and quota foundation

Implemented on **2026-08-23**. Documentation-plus-code, entirely inside the
Worker: **no provider was contacted, no outbound request was made or made
possible, and no Cloudflare resource, binding, secret, migration or deployment
was added or changed.**

| Item | Status |
|---|---|
| **G6 - untyped provider call counting** | **Implemented.** The `as unknown as { callCount?: unknown }` cast is gone. `FormulaOneProvider` requires a typed `sourceId`, a `quotaPolicy` and a `requestMetrics()` method, so an adapter that omits telemetry fails to compile rather than silently reporting zero. `SyncResult` keeps its `providerCallCount` lifetime total and adds typed `providerRequests` detail: operation-scoped and lifetime attempt counts, split by canonical source and by synchronization job category, with successful, failed and rate-limited attempts counted separately. A failure and a rate-limit rejection both count as attempted requests. |
| **G10 / G-k - quota state with the wrong windows and no per-source identity** | **Implemented.** The fixed `dailyLimit` / `dailyRemaining` / `perMinuteLimit` / `perMinuteRemaining` shape is replaced by an extensible per-source window collection carrying usage, remaining capacity, window start and reset, a bounded burst-saturation streak, last provider success and failure, `Retry-After`, usage by job category and a derived warning level. OpenF1 is modelled as per-second and per-minute, Jolpica as per-second and per-hour, and **no adopted source is given a daily bucket**. The mock limits are marked test-only. Persistence is source-specific (`quota:provider:<sourceId>`) in both the memory and KV implementations. |
| **G4 and every other Phase 9B gap** | **Still open at the end of 9B-1.** G7 - the outbound HTTP helper and the per-provider rate limiter - was subsequently **closed by Phase 9B-2** (§14.0.6), G8 - the provider-ID mapping registry - by **Phase 9B-3** (§14.0.7), and G4 - the multi-source coordination mechanism - by **Phase 9B-4** (§14.0.8); everything below remains open. No provider adapter, no multi-source coordinator, no event-aware scheduling (G5), no production cron (G3/G-b), no reconciliation or provisional/reconciled state (G9), no `sourceObservedAt` / `snapshotRevision` / `snapshotObservedAt` persistence, no operator backlog, no attribution or ShareAlike publication surface. |
| Provider modes | **Unchanged.** `PROVIDER_MODE` admits exactly `mock` and `none`; production is `"none"`; the mock provider remains the only runtime provider. Canonical source identifiers are internal and never reach a v1 DTO, the OpenAPI schema or a generated fixture. |
| OpenF1 | **Still fail-closed and still incapable of a real request** ([ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md) §5). Recording its published window policy is quota modelling, not an unlock: no adapter exists and the session-end bound remains unrecorded. |

The warning semantics implemented are the ones in
[GridView_Backend_Scheme.md](GridView_Backend_Scheme.md) §16.1: sustained
windows escalate at 30%, 15% and 5% remaining; a single saturated burst window
is normal pacing pressure and does not follow that progression; repeated burst
saturation stays observable; a provider rate-limit rejection is critical and
preserves `Retry-After`; the most severe relevant condition wins. **This is
quota modelling and alert-state calculation, which is a different concern from
the per-provider rate limiter**; that limiter was delivered separately by Phase
9B-2 (§14.0.6).

### 14.0.6 Phase 9B-2 status - outbound hardening and the per-provider rate limiter

Implemented on **2026-08-23**. Code and configuration only, entirely inside the
Worker: **no provider was contacted, no request was made or made possible, and
no Cloudflare resource was provisioned or deployed.**

| Item | Status |
|---|---|
| **G7 - HTTP hardening and rate limiter** | **Implemented.** One hardened outbound boundary supplies every Backend Scheme §23.3 control, and the per-provider rate limiter is a Durable Object with one identity per canonical real source, reserving across every published window atomically. |
| **G-f - outbound hardening helper** | **Closed** with the same boundary, including Jolpica's mandatory identifying `User-Agent`. |
| **G4, G5, G9 and everything else** | **Still open at the end of 9B-2.** G8 - the provider-ID mapping registry - was subsequently **closed by Phase 9B-3** (§14.0.7), and G4 - the multi-source coordination mechanism - by **Phase 9B-4** (§14.0.8). No Jolpica or OpenF1 adapter, no event-aware scheduling, no production cron, no reconciliation or provenance persistence, no operator backlog, no attribution or ShareAlike publication surface. |
| Provider modes | **Unchanged.** `PROVIDER_MODE` admits exactly `mock` and `none`; staging is `mock`, production is `none`; the mock provider remains the only runtime provider and stays deterministic and network-free. |
| OpenF1 | **Still fail-closed** ([ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md) §5). Recording its origin and published windows is hardening and pacing, not an unlock: no adapter exists and the session-end bound is still unrecorded. |
| Cloudflare | The `PROVIDER_RATE_LIMITER` Durable Object binding and its SQLite `exports` entry are declared and validated locally. **Nothing is provisioned or deployed**, and while the namespace is unbound every reservation resolves to `unavailable`, so no request can be issued. **Superseded for staging on 2026-09-12** (§14.0.11): staging version `985115b7-abb3-4346-8845-d8ff41c80cf6` bound it and created its staging namespace; production has never been deployed. Nothing reserves through it — no adapter exists and no production module constructs the hardened client — and staging stays off the network because `PROVIDER_MODE` is `mock` with no live adapter, not because of the binding. |

**A reservation is not a provider attempt.** A local deferral or an unavailable
limiter means nothing left GridView, so it increments no request ledger, no
quota usage and no provider success or failure timestamp. A typed
`ProviderRequestNotAttemptedError` carries that case and deliberately does not
extend `ProviderError`, so the synchronization service cannot record a failed
attempt for a request that never happened. An upstream HTTP 429 remains an
attempted, rate-limited request.

A deferral carries a deterministic `retryAt` for a future scheduler. **Acting
on it is G5 event-aware scheduling, which remains open**, and nothing in this
phase reschedules anything.

The **10-second timeout** and **2 MiB response cap** are chosen engineering
constants, not published provider figures. They are tunable only while
preserving the bounded-wait and bounded-memory invariants they enforce.

### 14.0.7 Phase 9B-3 status - the curated provider-identifier mapping registry

Implemented on **2026-08-25**. Curated content, validation and Worker code
only: **no provider was contacted, no request was made or made possible, and
nothing was provisioned or deployed.**

| Item | Status |
|---|---|
| **G8 / G-e - provider-ID mapping registry (mechanism)** | **Implemented.** A curated, version-controlled, season-qualified registry keyed on season, source, entity kind, exact provider field and exact provider value together, with an immutable typed resolver that fails closed. Backend Scheme §8.1 is satisfied: unknown provider entities fail synchronization validation instead of minting an unstable ID. |
| Matching | **Exact typed equality only.** The value type is part of the key, so integer `1` is never string `"1"`. No case folding, trimming before lookup, punctuation removal, transliteration, whitespace collapsing, slug generation, substring matching, display-name fallback, fuzzy matching or cross-field fallback exists anywhere in resolution, and a test asserts the modules contain no such primitive. |
| Validation | **Structural and semantic.** JSON Schema 2020-12 owns one record (closed discriminated union of the six valid combinations, `additionalProperties: false`, bounded strings, no empty or whitespace-padded value, safe-integer bounds, public-ID grammar). Composite-key uniqueness, target existence in the matching curated registry and evidence coverage are enforced semantically, both inside the existing `npm run validate:content`. |
| Failure mode | **All-or-nothing.** One malformed, duplicated, ambiguous or dangling record means no index is exposed at all and every lookup answers `registry-invalid`. There is no valid subset and no last-entry-wins behaviour. |
| Operational signal | One bounded structured event (`failureCategory: provider_mapping_unresolved`) carrying source, season, entity kind, provider field and a closed failure reason, plus the bounded exact provider value in a single **internal** diagnostic field. No registry, mapping record, upstream payload or exception body is serialized. |
| Provider-ID containment | **Unchanged and extended.** Provider identifiers appear only in the curated mapping and evidence content, the internal diagnostic log field and narrowly scoped internal tests. Tests assert they reach no public v1 response, no OpenAPI text, no public fixture, no published snapshot and no Flutter-facing artifact. |
| Operator workflow | A **reviewed repository change**, documented in [GridView_Provider_Mapping_Guide.md](../operations/GridView_Provider_Mapping_Guide.md). There is no admin mutation endpoint and no KV, Durable Object or database store. |
| **G-l - mapping dataset coverage** | **Open, and deliberately so.** The mechanism is complete; the dataset is not. Only identifiers already recorded in Provider Evaluation §8 are mapped. Including the proposed November diagnostic additions, six approved identities are explicitly acknowledged as unmapped. **Proposal 2026-11-12:** the [offline staging proxy investigation](../operations/2026-11-12-jolpica-mapping-investigation.md) records four additional Jolpica driver keys without canonical identities; they stay blocked pending evidence and curation. *Updated 2026-11-22 (U11 P4):* `rafael_camara` is now mapped to `rafael-camara` (Rafael Câmara), reviewed and activated in staging catalog R1 (U11 Addendum O); the other three stay blocked. September driver coverage below does not establish November coverage. *Updated 2026-09-23 (§14.0.19, §14.0.20):* all three are OpenF1 values (`driver_number` `12`, `Cadillac`, `Racing Bulls`) whose canonical GridView identity now exists but whose OpenF1 mapping has not been approved. The circuit portion is complete at 24 of 24 circuit-resource rows (the 23 calendar circuits of §8.8.1 and, since 2026-10-07, the off-calendar `jeddah`, §14.0.48), and so are the 2026 Jolpica constructor (11 of 11) and driver (32 of 32) portions. *Updated 2026-10-07 (§14.0.48):* the circuit resource has a 24th, off-calendar row, `jeddah`, whose identity and mapping the curator approved on 2026-10-08. Every one blocks the affected resource. This is tracked separately from G8 so "the registry works" is never read as "the season is mapped". |
| **G4, G5, G9 and everything else** | **Still open at the end of 9B-3.** G4 - the multi-source coordination mechanism - was subsequently **closed by Phase 9B-4** (§14.0.8). No Jolpica or OpenF1 adapter, no event-aware scheduling (G5), no production cron (G3/G-b), no reconciliation or provisional/reconciled state (G9), no `sourceObservedAt` / `snapshotRevision` / `snapshotObservedAt` persistence, no operator backlog, no attribution or ShareAlike publication surface. |
| Provider modes | **Unchanged.** `PROVIDER_MODE` admits exactly `mock` and `none`; staging is `mock`, production is `none`. |
| OpenF1 | **Still fail-closed** ([ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md) §5). Recording its field names and a driver number is curation, not an unlock. |

**The registry is dormant.** No adapter consumes it, and a test asserts that no
runtime module outside `src/providers/mappings/` imports it. The mock provider
emits GridView-owned identities and therefore neither needs nor may have a
mapping: `mock` is not a member of the mapping-source union at all.

**Coverage is bounded by recorded evidence.** Only identifiers already recorded
in [GridView_Provider_Evaluation.md](GridView_Provider_Evaluation.md) §8 are
seeded; nothing was fetched, scraped, inferred from a display name or recalled
from memory. Two of the four §8.5 constructor-name disagreements -
`Cadillac` and `Racing Bulls` - have **no canonical GridView
constructor identity** (the curated registry holds six constructors against the
eleven on the recorded grid), so they are left unmapped with a written reason
rather than having an ID minted for them. No OpenF1 `circuit_key` value is
recorded anywhere, so no OpenF1 circuit mapping could be seeded. **This does not
establish live-provider coverage**, and nothing here authorizes production
synchronization or public release.

> **Note 2026-09-23.** The six-constructor figure above describes the registry
> at Phase 9B-3. The 2026 constructor dataset (§14.0.19) curated `cadillac` and
> `racing-bulls` and brought the registry to 11. The OpenF1 `Cadillac` and
> `Racing Bulls` values remain unmapped, now because no OpenF1 mapping has been
> approved rather than for want of an identity.

### 14.0.8 Phase 9B-4 status - multi-source provider coordination

Implemented on **2026-08-26**. Worker code, tests and documentation only: **no
provider was contacted, no request was made or made possible, and nothing was
provisioned or deployed.**

| Item | Status |
|---|---|
| **G4 / G-c - the provider interface cannot express two sources** | **Implemented as a mechanism.** The whole-season `fetchSeasonSource(season, jobs)` assumption is superseded by a typed multi-source coordination seam in `services/edge-api/src/providers/coordination/`. Provider Evaluation §10.10 is satisfied: the adapters are independent ports and reconciliation lives above them. |
| Adapter independence | **Structural.** A port is asked for one resource and answers with one typed outcome. It receives the source identity, the resource identity and the caller's cancellation signal and nothing else - not the plan, not another source's outcome, not the selection. A test asserts the request shape carries no additional field. |
| Request granularity | **Per resource, per source.** A closed discriminated union of resource identities carrying season, and round or session scope only where the resource genuinely has one. The job category used for accounting is **derived** from the resource kind by a total function, never supplied by the caller, and **no resource kind maps to `home-rebuild`** - a derived document can never become a provider request. |
| Source role and capability | **Owned above the adapters and closed.** Jolpica is `reconciled` over every coordinated resource; OpenF1 is `provisional` over the documented post-session result and championship resources only, with **no** telemetry, live-timing, media, baseline-metadata refresh or health-check exception. A request outside a source's capability is skipped with a bounded typed reason **before** the adapter is called, so it can never reserve capacity or reach transport. |
| OpenF1 | **Still fail-closed** ([ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md) §5, D5.1-D5.8). Eligibility is an already-decided input the coordinator consumes, never a bound it calculates, and **no bound is recorded** - the production policy constant is `null`. Absence, `null`, a bare number, a wrong discriminant, a non-integer, a non-positive or absurd value and an extra property all mean **locked**. A locked source performs no reservation, no transport and no attempted-request accounting. |
| Outcome taxonomy | **Closed, and structurally honest.** Not-attempted (`source-locked`, `source-unavailable`, `resource-unsupported`, `rate-limit-deferred`, `limiter-unavailable`, `cancelled`), attempted failure (`provider-rate-limited`, `provider-unavailable`, `invalid-payload`) and coordination failure (`malformed-outcome`, `adapter-error`, `mapping-unresolved`, `coordination-invariant`) are separate. The not-attempted variant **carries no attempt field at all**, so counting one as a provider request is unrepresentable rather than merely forbidden. |
| Selection | **Declared role only.** `reconciled` outranks `provisional`, and that table is the whole decision. Arrival time, completion order, plan order, payload size, truthiness, display-name similarity and string comparison are unreachable from selection. A provisional payload therefore never overwrites a reconciled one, is returned only for a resource the provisional source can serve, and is never relabelled as reconciled. |
| Partial success | **First class.** Each resource carries its own selection plus every considered source's contribution, including the diagnostic outcome of a source that lost. One failing resource never blocks an independent one, and a healthy subset never conceals an invariant violation. A duplicate logical resource **rejects the whole plan fail-closed** with nothing attempted - never last-entry-wins, never a silent canonicalization. |
| Accounting | **Exactly once per real request.** An outcome carries a bounded transport reference identifying the single physical request it came from; one response serving several derived resources is counted once while crediting every job category it served. A reference is scoped to its source - the adapters are independent and share no token namespace, so the same string from both is two requests, never deduplicated - and a same-source reference claiming a different attempt outcome fails the later contribution closed. A 429 stays an attempted, source-attributed, rate-limited request; a limiter deferral stays not attempted and may carry `retryAt` as **data only**. The one knowing under-report is an adapter that throws instead of answering: the coordinator will not invent an attempt it cannot observe, and the Durable Object reservation ledger - not these counts - is the pacing authority. |
| Mapping | **Contained, not duplicated.** Identity resolution stays with the adapter and the Phase 9B-3 registry raises its own bounded signal there. An unmapped identity or an invalid registry fails only the affected contribution; unrelated resources continue. No coordination module imports the registry, and nothing infers, normalizes or mints an identity. |
| Publication and last-known-good | **Unchanged.** The coordinator never publishes and never writes an active pointer. One guarded step assembles a complete season or withholds with a bounded gap reason, and calls the existing publisher **at most once** from one call site with no loop and no retry. A cancelled run, a rejected plan, an unavailable planned resource, a missing required resource and a calendar round without a race classification are distinct and none reaches the publisher. A publisher failure leaves the prior active release serving. |
| Cancellation and concurrency | **Bounded.** A pre-cancelled run performs no reservation, adapter call, accounting write or publication; a mid-run cancellation stops scheduling further operations and never publishes; a granted reservation is not returned. Cancellation and timeout stay distinguishable. Overlap is an explicit pool with a hard ceiling, defaulting to **sequential** exactly as the synchronization service is today. |
| Operational signals | Three bounded structured events - contribution, selection and run summary - carrying only operation, season, source id, source role, resource kind, job category, status, attempted flag, closed failure reason, validated `retryAt` / `retryAfter` and integer counts. No payload, snapshot body, entity identity, transport reference or raw exception is ever logged. |
| **G5** | **Open and untouched.** The coordinator executes an explicit plan and computes no event offset, session-relative window or recurring cadence; a test asserts the coordination modules contain none of the scheduler's primitives. |
| **G9** | **Open and untouched.** No source role, provenance value or reconciliation state is persisted and no schema changes. `sourceUpdatedAt` and the rest of the snapshot metadata are supplied by the caller, exactly as the mock provider supplies them today, because deriving them is G9. |
| **G1, G3, G-l** | **Open.** No live provider mode, no production cron, and the mapping dataset is still limited to identifiers already recorded in Provider Evaluation §8. |
| **Deep normalized-contract validation** | **Open, and an activation gate.** `SnapshotValidator` is structural - snapshot metadata, required top-level document shape and provider neutrality - not a deep per-field OpenAPI validator, and this is stated rather than implied. Per-field validation of normalized output is an **adapter** responsibility, and a real Jolpica or OpenF1 adapter must not be registered or enabled until its normalized outputs pass the authoritative contract validators. The gate belongs to G1 and to the adapter work; it is not evidence of reconciliation running today. The coordinator-owned **normalized outcome** does **not** close this gate: it guarantees that every value the coordinator uses after the port boundary - variant, attempt reference and outcome, reason, retry hints and payload - is a copy taken once and validated as taken, not that the payload satisfies the public contract field by field. The **session-to-event** identity relation does not close it either: it is one declared identity rule enforced in the referential preflight, not per-field validation. |
| Version transitions | **Recoverable.** Each version records the exact set of document names generation produced; completeness, rollback eligibility, cache invalidation and the operator purge all derive from that one set rather than from the collection documents, which are known to omit documents a version really carries. `setActiveVersion` is the commit point and `previous:{season}` is written after it, so a failed publication can no longer overwrite the one version a default rollback reaches, and an already-active rollback is a bounded no-op. Every expected storage or purge failure in rollback returns a bounded result naming the phase instead of a rejected promise. |
| Payload ownership | **Detached at the boundary.** An accepted candidate payload is the coordinator's own snapshot, taken the instant the adapter's outcome crosses the boundary and before the next operation in the plan can run. Resource binding is evaluated against that snapshot and the **same** snapshot is stored, selected, assembled and published, so an adapter that keeps and mutates the object it returned, refills one buffer for its next request, or answers through a stateful accessor cannot change a contribution after it was classified. Detachment uses the platform `structuredClone`, never a JSON round trip, which normalizes rather than copies. A payload that cannot be detached - a function-valued field, a hostile proxy - is contained as the existing bounded `malformed-outcome` contribution: never selected, never assembled, never published, with the real request still accounted exactly once and `attempted` still true, and a healthy fallback still able to carry the resource. This is an aliasing and time-of-check/time-of-use guarantee and is **not** deep normalized-contract validation. |
| Boundary closure | **Plan, attempt and payload.** The plan object is validated as untrusted input - closed root shape, bounded season, array `resources` read by index, all reflection contained - so a hostile plan becomes a bounded `plan-rejected` run with no port call, no accounting and no hostile detail logged. Resource identities are closed with the same `Reflect.ownKeys` / `Object.hasOwn` / `in` mechanism the outcome boundary uses, and a validated identity is executed as a frozen copy whose fields were read once. A transport attempt is shape-closed, and a `null` or array candidate payload is refused before resource validation. |
| Season entry identity | **Both keys checked.** A season entry has two independent stored identities - the row's own `id` and the participant it names. Only the second was checked for constructor entries, so two entries naming different teams under one entry `id` collided on the primary key. Both entry collections are now checked on both identities, and the documented multiplicities (split driver participation spans, historical circuit lap-record drivers) stay accepted. |
| Rejected publication | **Classified explicitly.** Only `older-source-updated-at` is a benign completed no-op; `contract-validation`, `active-version-incomplete` and every other integrity refusal fail the synchronization, preserve `lastCompletedAt`, mark no due job successful and log `sync.failed`. One exhaustive switch with no default, so a new reason is a compile error rather than a silent success. |
| Provider modes | **Unchanged.** `PROVIDER_MODE` admits exactly `mock` and `none`; staging is `mock`, production is `none`. |

**The seam is dormant.** No Jolpica adapter and no OpenF1 adapter exists, so no
port is registered anywhere in production wiring, and a test asserts that no
runtime module outside `src/providers/coordination/` consumes the coordinator.
`SynchronizationService` is deliberately **not** rewired: every branch would be
unreachable today, which is a dead duplicate orchestration path beside the
service that actually runs. The mock provider continues to serve the
synchronization path unchanged.

**G4 is closed as a coordination mechanism, not as working reconciliation.**
Real multi-source synchronization is not operating, has never run, and cannot
run until an adapter exists. Nothing here authorizes a live provider mode, a
cron trigger, a deployment, production synchronization or public release.

### 14.0.9 Phase 9B-5 status - deep normalized-contract validation

Implemented on **2026-09-02**. Worker code, tests and documentation only: **no
provider was contacted, no request was made or made possible, and nothing was
provisioned or deployed.**

| Item | Status |
|---|---|
| **Deep normalized-contract validation** | **Implemented as a mechanism**, closing the [ADR 0023](../adr/0023-multi-source-provider-coordination.md) D14 activation gate ([ADR 0024](../adr/0024-deep-normalized-contract-validation.md)). `src/contract/normalized/` validates a normalized value field by field - property presence, exact primitive types, integer versus general number, finiteness, identifier grammar, patterned strings, enumerated vocabularies, calendar dates, RFC 3339 date-times, absolute URLs, array elements and nested objects - over every entity the seven `CoordinatedPayload` variants carry. |
| Authority | **Explicit and ordered.** `src/contract/types.ts` decides which properties exist (declared without `?` means present; absent optionals are represented as `null`, and only `MediaVariants` declares optional keys). `docs/api/gridview-api-v1.yaml` decides what values may be; its `required` list is the floor a *consumer* may rely on, not a licence for a producer to omit a declared property. |
| Bounds | **Only what the contract states.** `position >= 1`, `round >= 1` and the season range are enforced. No sign or range rule is invented for wins, podiums, laps, lengths, corner counts, coordinates, aspect ratios, durations, gaps or points, and tests pin those as accepted. |
| Unknown properties | **Refused**, including symbol-keyed and non-enumerable own keys. This is the producing direction and does not contradict the tolerant-consumer posture: `snapshots/generator.ts` carries a normalized entity into `driver:{id}`, `constructor:{id}`, `circuit:{id}`, `grand-prix:{round}`, `grand-prix:{round}:results`, `standings:*`, `home` and `bootstrap` **verbatim**, so an undeclared property is provider-controlled content published unexamined. Both consumer-tolerance fixtures are asserted to be *refused* by the producing rule, so the distinction is pinned rather than assumed. `unknown` stays a valid enum member - it is what an adapter must normalize an unrecognised token into - while the raw token is refused. |
| Where it runs | **The coordination boundary**, after outcome normalization, after payload detachment and after resource binding, on the same detached snapshot that is later selected, assembled and published. Publication is deliberately not the place: a document reaching the publisher was already assembled from candidates. `RuntimeSnapshotValidator` keeps its existing structural scope **unchanged**. |
| Failure containment | The **existing** `invalid-payload` attempted-failure contribution. No new reason, status or vocabulary. The contribution stays `attempted`, the transport is counted exactly once, the payload is never selected, assembled or published, a healthy fallback still carries the resource, an independent resource is unaffected, and the run is not tainted. |
| Redaction | An issue says **where** and **what kind**, never **what**. Structural paths and closed codes only - no value, no key name, no upstream token - and the issue list reaches neither a contribution nor a log line. |
| Hostile input | **Contained, never executed.** Accessor-backed, inherited, prototype-polluted, symbol-keyed, non-enumerable, sparse-array and throwing-proxy cases all answer bounded issues rather than throwing. Every declared field is read once through the shared `ownDataProperty` discipline, which moved to `src/runtime/` so the contract validator and the coordination package can share one implementation without either depending on the other. |
| Bounds on traversal | A documented collection cap and issue cap, both an order of magnitude above real season data. **No depth limit is invented**: the schema is finite and non-recursive, so traversal depth is bounded statically. |
| **F3 / F4 / F5** | **Closed**, and recorded in the repository rather than only in PR #12's discussion. Three independent relations join the closed `seasonRelations` vocabulary: `event-identity` (`calendar[].id` must equal `{season}-{eventSlug}`), `constructor-entry-identity` (`{season}-{constructorId}`) and `driver-entry-span` (no inverted or overlapping participation spans, mirroring `CompetitorDao._validateDriverSpans()` including its null-bound semantics and its treatment of touching spans). No symmetric identity relation is added for a *driver* season entry, because §6.7 appends a start round for a split seat and its identity is therefore not a strict function of the payload. |
| Non-vacuity | The curated mock season and every production public fixture validate clean, so the gate is demonstrably openable rather than merely closed. |
| **G1, G3, G5, G9, G-l** | **Open.** No live provider mode, no production cron, no event-aware scheduling, no persisted provenance or provisional/reconciled state, and the mapping dataset is still limited to identifiers already recorded in Provider Evaluation §8. |
| Adapters | **Still none.** Registering a real adapter remains gated on that adapter's own normalization being correct for its source: this validator proves conformance of what an adapter produces, not that it maps its provider's semantics correctly, which is per-source work needing recorded evidence. |
| OpenF1 | **Still fail-closed** ([ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md) §5). No maximum-session-duration bound is recorded; the production policy constant is still `null`. |
| Attribution and ShareAlike | **Still outstanding.** No per-source attribution or ShareAlike publication surface exists. |
| Provider modes | **Unchanged.** `PROVIDER_MODE` admits exactly `mock` and `none`; staging is `mock`, production is `none`. |

**The seam stays dormant.** No class implements `ProviderResourcePort`, no
production module constructs `MultiSourceCoordinator`,
`SynchronizationService` remains on the single-provider path, the rate-limiter
namespace remains unbound (at that phase; staging's was provisioned on
2026-09-12, §14.0.11), and the existing dormancy assertions are unchanged
and green. Nothing here authorizes a live provider mode, a cron trigger, a
deployment, production synchronization or public release.

### 14.0.10 Phase 9B-6 status - snapshot revision identity (partial)

Implemented on **2026-09-03**, as the **inert half** of the block. Worker code,
tests and documentation only: **no provider was contacted, no request was made
or made possible, nothing was provisioned or deployed, and no published value
changed.**

| Item | Status |
|---|---|
| **Canonical revision input** | **Implemented.** A schema-aware canonical representation of the normalized public `data` payload plus its `schemaVersion`, one declaration per snapshot key (`src/publication/canonical/snapshot-schemas.ts`). The input is **constructed**, never filtered out of a serialized envelope, so every [ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md) D1.7 exclusion holds by construction. |
| **`snapshotRevision`** | **Implemented.** SHA-256 over the UTF-8 bytes of a length-framed canonical text prefixed `gv-canon/1`, rendered `sha256:<64 hex digits>`. Both the canonical text and the digest encoding are pinned by test. |
| Determinism | UTF-8 byte key ordering with a dedicated comparator (JavaScript's default UTF-16 unit order is **not** the documented rule); ordered arrays kept in domain order; exactly two arrays declared unordered, each with its stable GridView identity; absent/null collapsed only for the properties the contract declares with `?`; RFC 3339 canonicalized to UTC without truncating fractional precision and without `Date`; one canonical numeric spelling. |
| `freshness` | **Excluded wholesale.** `HomeData.freshness` is the one place excluded metadata lives inside `data`, and all five of its properties are D1.7 exclusions - `sourceUpdatedAt` among them, which would otherwise be hashed into the input that derives it. |
| Precision | ADR 0020's "fixed precision" is implemented as **one canonical spelling**, not a digit cap. Truncating to the publication clock's millisecond would make two distinct instants share a revision, which contradicts the wire contract Phase 9B-5 deliberately accepts. Recorded as an ADR implementation note, not a change to the decision. |
| Hostile input | **Contained, never executed.** Every property is taken once through the shared `ownDataProperty` discipline, records are classified by prototype, and every reflective trap that can throw is contained. The public boundary never throws; a mismatch becomes a bounded marker carrying the *kind* of mismatch, never the value. |
| **`snapshotObservedAt` / D1.9-D1.11** | **Not implemented, and D1.10 is blocked.** The assignment `max(now, previous + 1 ms)` must be computed pre-commit from the pair the active pointer names, and two publications for one season can both reach `SnapshotPublisher` - the staging cron and the protected `/internal/admin/sync/full`, which forces every job and always publishes. Both read the same pointer, neither observes the other, and the commit order is decided by interleaving, so two changed revisions can receive equal or decreasing timestamps. Workers KV offers no compare-and-set and no cross-isolate lock ([ADR 0007](../adr/0007-versioned-kv-publication-active-pointer.md), [ADR 0010](../adr/0010-workers-kv-consistency-limitation.md)). Closing it needs a mechanism that genuinely serializes the assignment - an infrastructure decision Phase 9B-6 was not authorized to take. |
| **`meta.sourceUpdatedAt`** | **Unchanged.** Still the provider-supplied value; staging still publishes the mock provider's constant. No wire, DTO, OpenAPI, Drift or client change. |
| **G-i** | **Open, in both halves.** Neither the published-snapshot half nor the resource-level half is complete. *(2026-09-16: the staging cutover that unblocks the serialization mechanism is complete for season 2026 — §14.0.11 item 3 — but no publication has run through the sequencer since activation, so `snapshotObservedAt` is still neither computed nor published, and the resource-level half is still unimplemented. Both halves stay open.)* |
| **G1, G3, G5, G9, G-l** | **Open.** No live provider mode, no production cron, no event-aware scheduling, no persisted provenance or provisional/reconciled state, and no curated identity work. |
| Adapters | **Still none.** |
| OpenF1 | **Still fail-closed.** No maximum-session-duration bound is recorded; the production policy constant is still `null`. |
| Provider modes | **Unchanged.** `PROVIDER_MODE` admits exactly `mock` and `none`; staging is `mock`, production is `none`. |

**The seam stays dormant.** No class implements `ProviderResourcePort`, no
production module constructs `MultiSourceCoordinator`,
`SynchronizationService` remains on the single-provider path, the rate-limiter
namespace remains unbound (at that phase; staging's was provisioned on
2026-09-12, §14.0.11), and `src/publication/snapshot-revision.ts` has **no
production caller at all**. Nothing here authorizes a live provider mode, a cron
trigger, a deployment, production synchronization or public release.

### 14.0.11 Phase 9B-6b — Season publication authority and rollback republication (design; Mechanism + Integration slices implemented)

Recorded on **2026-09-05** as a design decision:
[ADR 0025](../adr/0025-season-publication-authority-and-rollback-republication.md).
The **Mechanism slice** of the separated future work below was implemented on
**2026-09-06**, review-corrected on **2026-09-07** (three P2 findings) and
residual-corrected on **2026-09-08** (R1 decoder cross-field invariants and
request binding, R2 tokenless pending-slot cleanup request form, R3 total
instant handling at the accepted upper boundary — all code-level, no design
decision changed). The **Integration slice** was implemented on **2026-09-08**:
the two-phase protocol is now wired into the publisher, rollback and
public-read paths through `SequencedPublicationService` and a
`PublicationAuthorityMode` composition boundary that is **disabled by default**.
**None of this closes Phase 9B-6 or gap G-i, and none of it provisions,
deploys, seeds, cuts over or activates anything** — see the row above.

**What the staging cutover preparation slice added, and its boundary
(2026-09-10):**

| Item | Status |
|---|---|
| Durable Object export and registration | **Declared, not provisioned** at this slice (*superseded 2026-09-12: provisioned in staging — see the Staging provisioning row below*). `SeasonPublicationSequencer` is a named export of the Worker entry point — which is how Wrangler resolves a `class_name` — and `wrangler.toml` declares `[exports.SeasonPublicationSequencer]` with `storage = "sqlite"`, the same supported `exports` form `ProviderRateLimiter` already uses. **No `[[migrations]]` block**, which conflicts with `exports`. `ProviderRateLimiter`'s own declaration is unchanged. A local non-mutating `wrangler deploy --dry-run --env staging` and `wrangler types` both resolve the configuration without contacting Cloudflare. |
| Staging binding | **Declared, not provisioned** at this slice (*superseded 2026-09-12: provisioned in staging — see the Staging provisioning row below*). `SEASON_PUBLICATION_SEQUENCER` is bound for `env.staging` only. **Production declares no season-publication binding at all**, so a production deployment cannot reach the class even by accident. Declaring the binding creates no namespace; `SEASON_PUBLICATION_AUTHORITY` is still unset everywhere, so nothing performs the lookup. |
| Cutover control | **Added, unset in every committed environment.** `SEASON_PUBLICATION_CUTOVER_CONTROL` accepts exactly `seed:<supported season>` or `activate:<supported season>`. Absent or empty is disabled and preserves today's behaviour exactly; a **malformed non-empty value is a bounded `ConfigurationError`**, the same one an unknown `PROVIDER_MODE` produces, never a silent disable. |
| Admission closure | **Implemented, engaged by nothing.** When the control names a season, `CutoverPausedPublicationCommands` wraps the composed publication surface, so **that season's** publication and rollback are refused before `SnapshotPublisher` is reached, with the new bounded `season-paused-for-cutover` reason whose synchronization consequence is `failed` — an operational refusal, not the benign `older-source-updated-at` no-op. Every other season is untouched, the operator cache purge stays available, and public reads keep resolving through the legacy authority while the season is `uninitialized` or `seeded`. It is an **admission-closure boundary, not a quiescence guarantee**: no sleep is presented as proof that admission is closed, and nothing claims an already-admitted invocation has drained. |
| Operator checkpoint and fingerprint | **Implemented.** An authenticated operator names the season, the exact `activeVersion`, an optional `previousVersion`, an opaque migration identity and one closed historical-floor evidence variant. **No `sourceOrderingInput` field exists** and no fingerprint may be supplied: it is derived from a canonical, length-framed rendering of every checkpoint field (`cutover1:<64 hex>`, bounded to the sequencer's opaque-identifier charset), with a distinct absent marker for a nullable component. No checkpoint field is ever inferred from a live legacy pointer. |
| Migration (D12 steps 2-10) | **Implemented.** Reads the checkpoint's versions by **exact immutable versioned key** — never `active:{season}`/`previous:{season}`, never `listVersions` — under a bounded, injectable, deterministic retry budget that covers inventory, document and provenance-sidecar reads alike; validates every named document; computes revisions with the existing canonical `snapshotRevision`; imports each `meta.sourceUpdatedAt` as the initial `snapshotObservedAt`; resolves provenance by calling the **shared rollback resolver verbatim**. **Active is mandatory** (any inventory, document, timestamp or provenance failure aborts with no Durable Object state written); **previous is best-effort** (any failure, at first read or at the step-9 recheck, drops both the pointer and its timestamp contribution and seeds `null`). The high-water mark is the maximum of the active timestamps, surviving previous timestamps, the migration clock and any audited upper bound, computed **after** the rechecks. No sidecar is created or backfilled and no legacy pointer moves. |
| Activation (D12 step 11) | **Prepared, never executed.** A separate method and route requiring staging, an explicit `sequencer` mode, a reachable port, `activate:<same season>`, a season already reporting `seeded`, an explicit `true` confirmation, and a **locally recomputed** fingerprint matching the seeded one. Seed mode cannot activate, activate mode cannot seed, no helper does both, and a seed never activates as a side effect. An identical retry is idempotent; any mismatch fails closed with the seeded attempt untouched. |
| Internal operator routes | **Added, authenticated, absent from the public contract.** `GET /internal/admin/publication/cutover/status?season=YYYY`, `POST …/seed`, `POST …/activate`, all behind the existing `ADMIN_TOKEN`, all `Cache-Control: no-store`, none in `gridview-api-v1.yaml`. Bodies are decoded and validated at runtime; the season is never inherited from `meta:current-season`; status distinguishes **disabled**, **unavailable**, **uninitialized**, **seeded** and **active** and never infers authority from a legacy pointer; responses carry a bounded refusal or a safe operator receipt and never a token, secret, storage key or unrestricted Durable Object state. |
| Historical-floor precondition | **Represented, not satisfied.** A closed union of D12's four alternatives, each with a required opaque audit reference; an audited upper bound is folded into the high-water-mark seed before the fingerprint-bound seed commits. The code records and validates operator-supplied evidence and **never treats a `listVersions` scan as proof of completeness**. Satisfying it for a real environment remains a separate operator obligation. |
| Provisioning, deployment, activation | **None** at this slice (*staging provisioning followed on 2026-09-12 — see below; activation is still none*). No `wrangler deploy`, no Cloudflare resource created or modified, no Durable Object seeded, no season activated, no remote environment variable or secret changed, no provider contacted and no deployed endpoint called. **Staging still uses legacy pointers; production is untouched.** |
| Tests | **104 added, 2526 total, all green.** Default-off and malformed-control fail-closed, season-scoped admission closure, fingerprint determinism and per-field sensitivity, the full mandatory/best-effort migration matrix, bounded retry success and exhaustion, both rechecks, high-water-mark composition, idempotent and conflicting seeds, every activation guard, and the admin boundary driven through the real Worker. No test sleeps, deploys or reaches the network. |
| Review corrections (2026-09-10) | **Two reproduced PR #19 findings corrected, 68 regression tests added, 2594 total.** (1) An identical seed retry recomputed its high-water mark from a later clock and reported `conflicting-cutover-seed`; the service now retrieves the seed committed under the checkpoint's fingerprint first — through a read-only, request-bound `recover-cutover-seed` sequencer command with a named, cross-checked decoder — and re-presents it unchanged, so a retry reuses the committed seed and floor without re-reading legacy artifacts; two overlapping identical attempts that both found the season uninitialized resolve to `seeded` and `already-seeded` through exactly one post-conflict recovery and one unchanged re-presentation, while a different checkpoint still conflicts and an irreconcilable committed seed fails closed as `committed-seed-incoherent`. (2) Provenance resolution now shares the bounded retry budget, retrying only an unreadable sidecar; malformed, absent-required and invalid legacy provenance still fail at once. No fingerprint, authority or configuration change, and no deployment, provisioning, seed or activation. |
| Staging provisioning (2026-09-12) | **One `wrangler deploy --env staging` from the operator-recorded source tree at the reviewed `master` commit `ea8b68a0f106f36913d386064645b79cf1c10e1b`.** Immediately before deploying, the operator verified that local `HEAD`, its upstream and `origin/master` were all at that commit; Cloudflare records the version's source only as `Upload`, with no tag, deployment message or git commit, so it does not attest the tree ([ADR 0025 D12, "What staging provisioning supplies"](../adr/0025-season-publication-authority-and-rollback-republication.md#what-staging-provisioning-supplies-2026-09-12)). New active version `985115b7-abb3-4346-8845-d8ff41c80cf6` (~10:01 UTC, 100% of staging traffic), superseding the Phase 5B version `5c24d00e-dc4e-46cf-a4d4-99b09e97e12a` of 2026-07-20 — so the deployed source tree includes every edge change merged on `master` since July; only modules reachable from the Worker entry point are bundled (§14.0, note below the status table). The bindings and variables Cloudflare reports for the version match the committed `env.staging` configuration. **Two Durable Object bindings and namespaces** entered staging, neither present before: `SEASON_PUBLICATION_SEQUENCER` and `PROVIDER_RATE_LIMITER`. Provisioned, not used: no deployed code path looks either up, and nothing shows either class has been invoked. The provider path stays closed because `PROVIDER_MODE` is `mock` and no live adapter exists — not because of the rate-limiter binding. `ADMIN_TOKEN` remained the only staging secret, confirmed by name only. `SEASON_PUBLICATION_AUTHORITY` and `SEASON_PUBLICATION_CUTOVER_CONTROL` remain absent — no season's admission was closed, no checkpoint was constructed or approved, no seed or activation ran, no smoke test or provider request occurred, and no deployed endpoint (staging or production) was called. Production was not deployed, changed or contacted, and still does not exist as a Worker on the account. Legacy KV pointers remain authoritative in staging. A later PR #20 review-correction commit changes `wrangler.toml` comments and documentation only, needs no redeployment, and leaves `985115b7-…` as the staging record. |
| Phase 9B-6 / G-i | **Both still open.** `snapshotRevision` still has no production caller in any deployed environment, and the resource-level `sourceObservedAt` half of G-i is unimplemented. |

**What the Integration slice added, and its boundary:**

| Item | Status |
|---|---|
| Authority-mode boundary | **Implemented.** `RuntimeConfig.publicationAuthorityMode` (from `SEASON_PUBLICATION_AUTHORITY`; only the exact string `sequencer` opts in, missing/malformed resolves to `legacy`, never throws), a test-only `__SEASON_PUBLICATION_SEQUENCER` port binding and an optional `SEASON_PUBLICATION_SEQUENCER` namespace type for future constructibility. `resolvePublicationAuthority` returns `legacy` whenever the mode is not set; the exact sequencer selection returns `sequencer` with a reachable port and **`sequencer-unavailable`** without one — fail-closed, never a silent return to legacy pointers. `PROVIDER_MODE` is untouched and still admits exactly `mock`/`none`. |
| Ordinary publication | **Implemented behind the gate.** `SequencedPublicationService.publish` runs the exact ADR 0025 D3/D4 lifecycle: version-independent manifest + per-key `snapshotRevision` + `expectedManifestCommitment` before `prepare`; the caller never mints a version; each key's assigned `snapshotObservedAt` is baked into `meta.sourceUpdatedAt`; the `__publication_metadata` sidecar is part of the required write set; `completionAttestation` only after every write succeeds; cache invalidation after `finalize`, preserving the visible purge-failure semantics. Any pre-`finalize` failure cancels and bounded-cleans the candidate and leaves the active release untouched. No legacy `active`/`previous` KV pointer write in the sequencer commit path. |
| Rollback republication | **Implemented behind the gate.** ADR 0025 D8 Model 1: read and validate the target's inventory and every named document, copy the stable normalized `data` verbatim, regenerate volatile fields, resolve the target's own `sourceOrderingInput` (valid sidecar either namespace; absent-on-`pm1-` fails closed; absent-on-legacy uniform-document fallback; malformed/unreadable fail closed) **before** `prepare`, then `prepare` with `operationKind: 'rollback-republication'` and the same `finalize`/cleanup path. Provider-independent; never a direct pointer flip. |
| Public router | **Implemented behind the gate.** ADR 0025 D6: in sequencer-authority mode the router resolves `activeVersion`/`previousVersion` from the per-season sequencer, validates the active inventory before deciding anything about the document, returns the intended not-found for a validly excluded route with no previous lookup, allows one bounded adjacent-version fallback only when the previous inventory also names the document, returns a bounded degraded response for an unreadable active inventory, and fails closed on an unavailable authoritative lookup — never a legacy KV pointer. `uninitialized`/`seeded` seasons keep the legacy path. |
| Binding, provisioning, activation | **Superseded by the staging cutover preparation slice below (2026-09-10).** As of the Integration slice there was no binding at all; the preparation slice adds a *declared* `[exports]` entry and a staging-only binding. **Still no provisioning, deployment, seeding, cutover or activation, and still no `[[migrations]]` block**; legacy pointers remain authoritative in every deployed environment (*superseded in part 2026-09-12: staging provisioning and deployment followed — see the Staging provisioning row of the staging cutover preparation table; seeding, cutover and activation are still none*). |
| Phase 9B-6 / G-i | **Both still open.** `snapshotRevision` still has no production caller (the integrated path that computes one is gated off), and the resource-level `sourceObservedAt` half of G-i is unimplemented. Closing them requires item 3 below. |

**What the Mechanism slice implemented, and what it deliberately did not:**

| Item | Status |
|---|---|
| `SeasonPublicationSequencer` Durable Object class | **Implemented, inert.** Classic `(state)` + `fetch` interface, so it needs no `cloudflare:workers` import and stays loadable in the plain-Node test runner. |
| Durable state representation | **Implemented.** One constant-size per-season authority record (`cutoverState`, `activeVersion`, `previousVersion`, `committedSourceOrderingInput`, `seasonSnapshotObservedAtHighWaterMark`, the last allocated `operationEpoch`, the cutover fingerprint), one current operation record carrying everything `finalize` verifies or commits, at most one constant-size pending-cleanup record (a displaced retired operation's cleanup identity), and **one bounded record per document key** under a committed and a prepared prefix — never one oversized serialized value and never a retired-operation history. Atomicity comes from SQLite-backed `transactionSync` over the synchronous `ctx.storage.kv` API, which is the ADR 0025 D9 capacity obligation satisfied by its first permitted route. |
| `prepare` / `finalize` / `cancel` | **Implemented (instant handling made total 2026-09-08).** `prepare` allocates the epoch, the token and the `pm1-<epoch>-<opaque>` candidate version itself and assigns the two-case per-key timestamps; `finalize(season, operationEpoch, operationToken, completionAttestation)` performs the single atomic `prepared → committed` transition. No Workers KV I/O occurs anywhere in the component. Every clock reading and derived deadline is routed through one bounded conversion helper: an unusable clock reading fails closed as `state-corrupt`, and an assignment floor or deadline that would leave the four-digit RFC 3339 year range fails closed as the distinct `timestamp-space-exhausted` — both with no write and no exception, through both the coordinator and the in-process local port. |
| Cleanup authorization | **Implemented (corrected 2026-09-07; request forms split 2026-09-08).** Authorizes deletion of exactly one named retired identity — from the current `cancelled` operation record, or from a single constant-size **pending-cleanup record** it is moved to when a later `prepare` displaces it — never for an authoritative version. The request comes in two explicit forms: a token-bearing **current-record** form (the only one that can touch a still-current `cancelled` record) and a tokenless **pending-slot** form built straight from the `RetiredCleanupHandle` a displacing `prepare` returns, which is what lets a restarted replacement caller drain the slot without ever seeing the retired token. A second retirement while that one slot is occupied meets `pending-cleanup-required` backpressure; an idempotent `acknowledge-cleanup` transition retires the identity once the external deletion succeeds. No unbounded operation history, and the external best-effort Workers KV deletion is **not** performed here with no atomicity claimed between the two. |
| Cutover transitions | **Implemented, inert.** Atomic complete-seed commit, idempotent retry, fail-closed conflicting seed, fingerprint-bound idempotent activation, and state-specific authority across `uninitialized`/`seeded`/`active`. The migration runner, operator authentication, KV convergence checks and the production cutover are **not** implemented. |
| `__publication_metadata` sidecar | **Storage operations implemented.** Exact key construction, validated four-valued read (*valid* / *absent* / *malformed* / *unreadable*), immutable write refusing a conflicting rewrite, and explicit delete — consistent across the memory and Workers KV adapters. It is **not** in `__inventory`, not a `SnapshotDocumentName`, not in `snapshotRevision`, and not publicly routed. |
| Internal port/client | **Implemented (hardened 2026-09-07; cross-field invariants 2026-09-08).** A `SeasonPublicationSequencerPort` interface plus an in-process adapter and a namespace-backed client. The client fully decodes every transport response — every required and nested field of the selected variant, every array member, bounded reason codes, authority-flag consistency — before acting on it, and additionally rejects a well-typed response that describes a state the protocol cannot produce: an epoch/candidate-version pair that disagree (on the outcome and on every returned cleanup/live-operation handle), an empty or duplicate-bearing assignment set, an assignment set that does not correspond to the request the client sent, a result whose version is not the one the request's epoch owns, and a `seeded`/`active` authority with no active version or fingerprint. Any undecodable, request-incoherent or transport-failure response maps to the method's bounded fail-closed outcome; forward-compatible extra fields are ignored. |
| Binding, registration, caller | **Superseded by the later slices.** As of the Mechanism slice there was no binding, no `[exports]` entry, no named export and no caller. Integration added callers behind a disabled gate; the staging cutover preparation slice adds the named export, the `[exports]` entry, a staging-only binding and the migration runner and admin routes. Still **no `[[migrations]]` block, no production binding, no provisioning and no deployment** (*superseded in part 2026-09-12: staging provisioning and deployment followed — see the Staging provisioning row of the staging cutover preparation table*), and the assertions that hold are in `inertness.test.ts` rather than only stated here. |
| Public surface | **Unchanged.** No public API or OpenAPI field, no snapshot inventory shape change, no routing or cache-behaviour change. |
| Provisioning, deployment, activation | **None** at this slice (*staging provisioning followed on 2026-09-12; nothing is migrated, cut over or activated*). Nothing provisioned, deployed, migrated, cut over or activated; `PROVIDER_MODE` unchanged; no provider contacted. |
| Phase 9B-6 / G-i | **Both still open.** `snapshotRevision` still has no production caller and no `snapshotObservedAt` is computed on any publication path. |

**The design decision the Mechanism slice implements:**

| Item | Status |
|---|---|
| Decision | **Recorded.** One `SeasonPublicationSequencer` Durable Object per season (`idFromName(String(season))`) becomes the sole authority for `activeVersion`/`previousVersion`, per-key `snapshotRevision`/`snapshotObservedAt`, one durable per-season `seasonSnapshotObservedAtHighWaterMark` floor, and publication-operation state, via a `prepare`/`finalize` protocol. The authoritative commit is one atomic Durable Object storage transaction with **no** external Workers KV pointer write inside it. |
| Why | A read-only design-safety pass, folded into ADR 0025's Context, found that layering a state machine on top of the existing two Workers KV pointer writes cannot prove either safety property a correct design needs (no two write-sequences in flight per season; no earlier write landing after a later commit) — Workers KV documents last-write-wins with no cross-instance ordering guarantee and no conditional write. Moving authority to Durable Object storage, which is documented as strongly consistent, closes both, backed by a documented shutdown guarantee that a request still touching a Durable Object's own storage is stopped and errors rather than allowed to land later. |
| Rollback | **Model 1 authorized.** Rollback becomes republication of historical public data as a new immutable version, provider-independent, with per-key timestamps compared against the currently active revision (a withdrawn-and-restored key floored by the season-wide high-water mark, never its own discarded pre-withdrawal value) and committed through the same `prepare`/`finalize` protocol — never a direct pointer flip. No public activation-epoch field. |
| Rollback provenance | **Recorded (ADR 0025 D3, D8).** Each immutable release additionally stores one **internal** record, `snapshot:{season}:{version}:__publication_metadata`, carrying that release's own `sourceOrderingInput`, written as part of the required publication write set. A rollback resolves the target release's ordering input from that record — never from Durable Object state (which holds only the active release's value), never from an operator-supplied timestamp, and never from `meta.sourceUpdatedAt` on a post-cutover document. An **absent** record on a **legacy-format** version permits one bounded fallback (a single uniform `meta.sourceUpdatedAt` across every inventory-named document); an absent record on a **sidecar-required** version, a **malformed** or **unreadable** record, or non-uniform legacy timestamps, reject the target before `prepare` with a bounded internal reason. **No public contract field is added**, `__inventory` keeps its existing array shape, and the record is never publicly routed. |
| Version namespace | **Recorded (ADR 0025 D3, D4).** Every version the sidecar-aware protocol creates — ordinary publication and rollback destination alike — is **allocated by the sequencer inside `prepare`**, never minted by the caller, in a reserved `pm1-<operationEpoch, injectively encoded>-<opaque component>` namespace. A reader can therefore tell from the immutable identifier whether a sidecar was required, and — because the epoch encoding is injective and `operationEpoch` is durable and strictly increasing per season — no version a retired operation owned can ever be allocated again, which is what makes orphan cleanup safe to authorize against a named, retired operation. This is what makes the legacy fallback decidable: a `null` KV read cannot prove absence (propagation lag reads identically — ADR 0010), and uniform `meta.sourceUpdatedAt` cannot prove legacy status either (post-cutover, every key changed in one `prepare` shares a timestamp, and that value is a per-key activation time, not a release-wide ordering input). Today's `releaseVersionFor` output always begins with a digit, so every existing version is legacy-format by construction and none can collide; the prefix is colon-free so `parseVersionFromSnapshotKey` is unaffected; no version-format validator exists to relax; and release identifiers remain internal — **no public API field is added**. |
| Cutover validation scope | **Corrected (ADR 0025 D12).** The selected `activeVersion`'s inventory, documents and provenance are **mandatory** — any failure aborts that season's cutover. The optional `previousVersion` is **best-effort**: its failure never aborts the active-version migration, and an invalid or absent previous version is omitted from the high-water-mark seed and committed as `null` rather than seeded as a known-invalid authoritative rollback target. |
| `snapshotRevision` / D1.9-D1.11 | **Unchanged.** Still no production caller ([ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md)). ADR 0025 names the mechanism that will let D1.10's assignment be computed safely; it does not implement it. |
| Provider state | **Unchanged.** `PROVIDER_MODE` still admits exactly `mock`/`none`; `recordedProvisionalSessionEndBound` is still `null`; no provider was contacted. |
| Cloudflare resources | **None provisioned or activated** at this slice. The Mechanism slice added a Durable Object *class* in code; no binding, `[exports]` entry, migration, namespace or deployment existed, and the runtime could not instantiate the class because it was not a named export of the Worker entry point (*superseded: the 2026-09-10 preparation slice added the export, the `[exports]` entry and a staging-only binding, and the 2026-09-12 staging deployment provisioned the staging namespace; there is still no `[[migrations]]` block, and nothing is seeded or activated*). |

**Separated future work**, each requiring its own explicit authorization
before starting:

1. **Mechanism PR — DONE (2026-09-06; see the table above).** An inert
   `SeasonPublicationSequencer` class, its
   storage state machine, a port/client interface and deterministic tests.
   No production caller. No binding, no provisioning. This PR also owns the
   `SnapshotStorage` read/write/delete operations for the per-version
   `__publication_metadata` record (ADR 0025 D3), consistent across the memory
   and Workers KV implementations — including the absent-versus-unreadable
   distinction D8's classification depends on — plus the Durable Object tests
   listed under ADR 0025 "Testing obligations".
2. **Integration PR — DONE (2026-09-08; see the table above).** Two-phase
   snapshot construction wired into the publisher and rollback paths, and
   public-router authority-lookup wiring, with the sequencer authority mode
   **disabled by default**. No staging activation. This PR delivered the
   publisher-side obligations: every candidate — ordinary and rollback
   destination — is minted by `prepare` in the `pm1-…` sidecar-required
   namespace, the per-version metadata record is written as part of the
   required publication write set, rollback provenance is resolved (valid
   record in either namespace, absent-on-legacy fallback, fail-closed on
   absent-on-`pm1-`, malformed or unreadable) with a bounded rejection reason,
   and cleanup removes the record with its version.
3. **Staging provisioning and cutover** — the Durable Object export/binding
   declared through this repository's supported `exports` mechanism (the
   pattern `ProviderRateLimiter` already uses, not the legacy
   `[[migrations]]` block, which conflicts with it); explicit deployment
   authorization; the one-time per-season migration against an
   operator-approved cutover checkpoint (the mandatory validated
   `activeVersion` and its resolved provenance, the best-effort
   `previousVersion` or `null`, `committedSourceOrderingInput`, per-key
   revision/timestamp state, and the conservatively seeded high-water mark —
   ADR 0025 D12), committed as a durable `seeded` state; resolution of D12's pre-cutover historical-floor
   activation precondition; only then the separate, idempotent `seeded →
   active` transition that switches authority and resumes mutators; bounded
   smoke tests.

   **Staging cutover preparation — DONE (2026-09-10; see the table below).**
   The **repository-side** half only: the export, the staging-only binding,
   the default-off cutover control, the operator runner, its internal routes
   and their tests. **Nothing was deployed, provisioned, seeded, cut over or
   activated.**

   **Staging provisioning — DONE (2026-09-12; see the table below).** One
   `wrangler deploy --env staging` from the operator-recorded source tree at
   the reviewed `master` commit `ea8b68a0f106f36913d386064645b79cf1c10e1b`
   (verified as local `HEAD`, upstream and `origin/master` immediately before
   deploying; Cloudflare records only source `Upload` and does not attest the
   commit) produced the new active version
   `985115b7-abb3-4346-8845-d8ff41c80cf6` on the existing
   `gridview-api-staging` Worker, superseding the Phase 5B version
   `5c24d00e-dc4e-46cf-a4d4-99b09e97e12a` of 2026-07-20. It was a whole Worker
   deployment: its source tree includes every edge change merged on `master`
   since July (only modules reachable from the Worker entry point are
   bundled), and **two** Durable Object bindings and namespaces were
   provisioned there — `SEASON_PUBLICATION_SEQUENCER` and
   `PROVIDER_RATE_LIMITER` — neither looked up by any deployed code path. The
   provider path stays closed because `PROVIDER_MODE` is `mock` and no live
   adapter exists. **Publication authority is still disabled**
   (`SEASON_PUBLICATION_AUTHORITY` absent everywhere) and **admission was
   still open in that deployed version** (`SEASON_PUBLICATION_CUTOVER_CONTROL`
   absent) — no season's legacy publication or rollback was paused, no
   checkpoint was constructed or approved, and no seed, activation, smoke
   test, provider request or endpoint call occurred. Production was not
   deployed, changed, or contacted, and still does not exist as a Worker on
   the account.

   **Admission-closure configuration prepared — DONE, repository only
   (2026-09-12).** The authenticated operator explicitly selected **season
   2026** — never inferred from a KV pointer, a calendar or a provider.
   `services/edge-api/wrangler.toml` now declares, under
   `[env.staging.vars]` only, `SEASON_PUBLICATION_CUTOVER_CONTROL =
   "seed:2026"`. The live staging version above predates this line and does
   not carry it, so season 2026's admission remains **open** in deployed
   staging until a separately authorized `wrangler deploy --env staging`
   uploads it. Preparing the value does not construct a checkpoint, seed the
   sequencer, activate sequencer authority, resume mutation or contact a
   provider; `SEASON_PUBLICATION_AUTHORITY` remains absent everywhere. What
   remains, in order, each separately authorized:

   1. deployment of the prepared `seed:2026` configuration, closing admission
      for season 2026 in live staging;
   2. operator checkpoint construction and approval, as ADR 0025 D12's
      checkpoint-timing rule specifies;
   3. the seed;
   4. the separately authorized activation confirmation and mutation
      resumption;
   5. smoke and latency verification;
   6. any later production decision.

   **Item 1 above is superseded — admission closure — DONE (2026-09-12).**
   A separately authorized `wrangler deploy --env staging` uploaded the
   prepared `seed:2026` configuration from the operator-recorded source
   revision `d3de839a7b297c060e6e4ee7cf1d9974a198be93` (local `HEAD`,
   upstream and `origin/master` verified equal immediately before deploying;
   Cloudflare records only source `Upload` and does not attest the commit),
   replacing staging version `985115b7-abb3-4346-8845-d8ff41c80cf6` with
   `00012c06-6c09-4b2f-b24c-02d6e51ec08d` at 100% of staging traffic. Season
   2026's legacy publication and rollback admission is now closed.
   `SEASON_PUBLICATION_AUTHORITY` remains absent, so publication stays on
   legacy KV pointers; no checkpoint was constructed or approved, no seed or
   activation occurred, `PROVIDER_MODE` remains `mock`, and the
   `GRIDVIEW_DATA`/`PROVIDER_RATE_LIMITER`/`SEASON_PUBLICATION_SEQUENCER`
   bindings, the `ADMIN_TOKEN` secret (by name only), the cron trigger and
   observability configuration were all preserved unchanged. Production was
   not touched, and no application endpoint or smoke test was called. No
   later deployment has replaced this value. What remains, in order, each
   separately authorized:

   1. operator checkpoint construction and approval, as ADR 0025 D12's
      checkpoint-timing rule specifies;
   2. the seed;
   3. the separately authorized activation confirmation and mutation
      resumption;
   4. smoke and latency verification;
   5. any later production decision.

   **Temporary reopening configuration prepared (2026-09-13, repository
   only).** The read-only D12 checkpoint audit found that no retained
   season-2026 version records an exact `__inventory`, so item 1 above cannot
   start, and no existing release may be given a reconstructed inventory.
   The reopening configuration (PR #23) omits
   `SEASON_PUBLICATION_CUTOVER_CONTROL` from `[env.staging.vars]` in
   `services/edge-api/wrangler.toml`, and a reclosure configuration, prepared
   after it and before any reopening deployment, restores exactly
   `seed:2026`; neither is deployed, and live staging (`00012c06-…`) still
   carries `seed:2026` and stays closed. Before item 1, each separately
   authorized: a time-bounded deployment reopening admission; exactly one
   season-2026 publication under the current code; reclosure to `seed:2026`
   by deploying that reclosure configuration immediately afterwards;
   verification of the new version and its inventory; the staging-client
   baseline reset; and a re-run of the checkpoint audit. Routine staging
   deployment is prohibited while the reopening configuration is committed
   without the reclosure.

   **Recovery window executed (2026-09-13).** This supersedes two statements
   above: "neither is deployed" in the preceding paragraph and "No later
   deployment has replaced this value", which were true when written. Under
   separate authorization, which also covered rotating `ADMIN_TOKEN`:
   - Staging version `38b5169a-6e3b-4e44-aed1-89ef74c0995c` (from `master`
     `d50ef2f8daa6e0292274e97a5effe231951cc9fd`) reopened admission.
   - Exactly one manual full synchronization (request
     `995967b7-9b7a-46dc-97dc-d7c18fdb5beb`) published
     `20260913183106443-4f683541` (`applied`, mock provider only) with its
     exact `__inventory`. The pointers moved to it and to
     `20260912031739186-f641607c`.
   - Version `c35f99c0-9e89-4dd7-8fbe-449d295fb567` (from
     `549bb5f3f3ee3963727a816b96fa39752355e9cd`) restored `seed:2026` about
     2 minutes 36 seconds later.

   The repository's `importRelease` accepts the new active release.
   Authority stayed absent, and there was no checkpoint, seed, activation,
   client reset or smoke test. Still before item 1, each separately
   authorized: merge the reclosure configuration; reset the staging app data
   on the emulator and the reference phone, and record durable evidence of
   it; re-run the checkpoint audit. Record:
   [staging runbook, "Recovery window record (2026-09-13)"](../operations/GridView_Staging_Edge_Runbook.md#recovery-window-record-2026-09-13).

   **Client reset narrowed (2026-09-13).** The reclosure configuration is
   merged (PR #24, `ca5142a`). The reference phone is the former DNP-NX9, now
   permanently decommissioned from staging and **not** reset — no erasure is
   claimed. The `gv_phase8c2_verify` emulator with every restorable snapshot,
   and the new reference phone, still need verification or a separate reset
   before the audit re-run. See
   [ADR 0025 D12, "What the client decommissioning record supplies (2026-09-13)"](../adr/0025-season-publication-authority-and-rollback-republication.md#what-the-client-decommissioning-record-supplies-2026-09-13).

   **Client-baseline evidence recorded (2026-09-14).** This supersedes the
   paragraph above, which was true when written.
   - The operator's Honor 400 Pro is the same HONOR DNP-NX9. It was
     reintroduced on 2026-09-14, so its decommissioning record is invalid and
     no different new phone exists.
   - Every restorable disk state of the emulator held no staging package.
   - The phone was migrated through one protected staging installation
     (PR #27), which restored no data and was then removed.
   - The retained unprotected staging APKs were deleted.

   The precondition is recorded through `authorized-client-baseline-reset`,
   with its limitations, in
   [ADR 0025 D12, "What the authorized client-baseline reset supplies (2026-09-14)"](../adr/0025-season-publication-authority-and-rollback-republication.md#what-the-authorized-client-baseline-reset-supplies-2026-09-14).
   No checkpoint, fingerprint, seed or activation occurred. Next, each
   separately authorized: merge that record, then re-run the checkpoint
   audit.

   **Seed authority deployed and season 2026 seeded (2026-09-15).** This
   supersedes the "Next" sentence above and the "What remains" lists earlier
   in this item, which were true when written.
   - The record merged (PR #28), the checkpoint audit re-ran and passed, and
     the operator approved the exact checkpoint.
   - Staging version `cccdcf11-0eb0-44cf-8854-1ceb0eb30e2c` made
     `SEASON_PUBLICATION_AUTHORITY = "sequencer"` live with `seed:2026`.
   - One authenticated seed request committed season 2026 as `seeded` on its
     first attempt. The season is neither authoritative nor active, and no
     activation receipt exists.
   - `services/edge-api/wrangler.toml` now commits `activate:2026`. It is
     not deployed.

   What remains, each separately authorized:
   - a cutover-sensitive deployment of `activate:2026`;
   - the activation confirmation, re-presenting the approved checkpoint
     exactly with `confirmActivation: true`, whose success alone resumes
     season-2026 publication and rollback through the sequencer. Until then,
     `activate:2026` keeps them closed, and an unreadable authority fails
     closed;
   - smoke and latency verification.

   Record:
   [ADR 0025 D12, "What the season-2026 seed supplies (2026-09-15)"](../adr/0025-season-publication-authority-and-rollback-republication.md#what-the-season-2026-seed-supplies-2026-09-15).

   **Activation phase deployed, season 2026 activated and verified
   (2026-09-16).** This supersedes the "What remains" list immediately above,
   which was true when written. Each step ran under its own authorization.
   - Staging version `c297d260-c81b-4110-bdf2-7572e1206af3`, from `master`
     `36b0fd21c31c78a7b213f5c542f4367f8471c1e0`, made `activate:2026` live at
     100% traffic between `2026-09-16T16:02:49.010Z` and `16:03:09.042Z` UTC
     (version created `16:03:01.459Z`), keeping `sequencer` and changing
     nothing else. **It activated nothing** — season 2026 was still seeded,
     non-authoritative and admission-closed immediately afterwards — and **no
     rollback was required**.
   - Exactly one authenticated activation `POST` (request
     `48bc9ea7-87bf-42a6-ae1e-da45e3dbf9fa`, 481-byte body, HTTP `200`,
     `no-store`) committed the `seeded → active` transition under the approved
     fingerprint. `admissionClosed` became `false`, so **the activation alone
     resumed season-2026 publication and rollback, with no third deployment**.
   - The legacy `active:2026` and `previous:2026` pointers are present and
     unchanged but **no longer authoritative**. **No publication or rollback
     was triggered during activation.** `CutoverActivationReceipt` is the HTTP
     response shape only: **no durable receipt object or KV receipt key
     exists**.
   - Post-activation verification passed read-only: **41 smoke checks and exit
     code 0** from one unmodified run (60 requests, 59 public `GET`/`HEAD` and
     one `405`-asserting `POST` that reaches no handler), correct ETag/`HEAD`/
     `304` behaviour, **twelve concurrent `200`s with no `429` or `5xx`**,
     combined **p95 94.7 ms** against a 300 ms target, and **163 local fallback
     tests** across eleven files. Final state was byte-identical to its
     baseline, with 58 retained versions and a KV key set identical by name
     (2328 keys: 2321 snapshot, 7 non-snapshot).
   - **Limitations.** Cron configuration was inferred unchanged, not read. KV
     listing is eventually consistent, and the Wrangler version list is rolling
     and capped. **No live failure was injected**, so fallback behaviour is
     proven by tests. The latency sample is bounded and client-observed,
     demonstrates **no monthly availability**, and is **not** a
     before-and-after comparison. The provisional 60 requests-per-minute figure
     is **not implemented as a Worker per-IP limiter**.
   - **What remains: a separate production-readiness assessment and an explicit
     operator decision.** Production is untouched and unauthorized.

   Record:
   [ADR 0025 D12, "What the season-2026 activation supplies (2026-09-16)"](../adr/0025-season-publication-authority-and-rollback-republication.md#what-the-season-2026-activation-supplies-2026-09-16)
   and
   ["What the post-activation verification supplies (2026-09-16)"](../adr/0025-season-publication-authority-and-rollback-republication.md#what-the-post-activation-verification-supplies-2026-09-16).
4. **Production activation** — a separate future decision, blocked behind
   every Phase 9B exit gate and production-readiness requirement, exactly
   like every other Phase 9B production step above.

### 14.0.12 Phase 9B event identity decision - curated events and the Jolpica locator

Recorded on **2026-09-16** as a dated amendment to
[ADR 0022](../adr/0022-curated-provider-identifier-mappings.md#amendment-2026-09-16-grand-prix-event-identity).
**Documentation only: no code, test, schema, registry, content, configuration or
CI file changed, no provider was contacted, and nothing was deployed.**

It resolves the blocker that stopped the first dormant Jolpica
`season-calendar` slice at `88f3b18`: a Jolpica race object carries no event
identifier, no curated event registry existed, and deriving `eventSlug` from
`raceName` would be slug minting.

| Item | Status |
|---|---|
| **Canonical event identity** | **Decided.** A curator creates each `eventSlug` in a curated GridView event registry; an accepted slug is immutable; `GrandPrix.id` remains `{season}-{eventSlug}`. No adapter derives, normalizes or mints an `eventSlug`, and provider display names, rounds and circuit identifiers are never canonical identities (A1). |
| **Jolpica event locator** | **Decided.** A season-scoped, curated provider locator: the complete tuple `season`, `round`, exact `raceName`, exact `circuitId`. Every component must match; no subset, fuzzy, slugified, case-folded or punctuation-normalized match; an absent, ambiguous or conflicting locator fails closed as a mapping failure. Calendar changes need a reviewed mapping update with evidence; historical aliases may target one slug; one observation never matches two events; two events may share a circuit (A2-A4). |
| Event status | **Decided.** The Jolpica calendar adapter emits `unknown` for `GrandPrix.status` and `Session.status`, never inferred from the clock. Consequence: the `missing-round-classification` completeness gap cannot fire for such a calendar (A6). |
| `hasResults` | **Decided.** A calendar contribution carries a provisional `false`; season assembly owns the final value, `true` only for a selected race classification carrying `final` or `provisional`. Verified against `season-integrity.ts`: without an assembly change, the first classified round would fail `event-has-results`. The required adjustment - derive the flag in assembly before the preflight, relations unchanged - amends ADR 0023 D11's "never rewritten" rule for coordinated assembly and is **not implemented** (A7). *Implemented 2026-09-26 (§14.0.25); the relations are unchanged.* |
| Missing dates or times | **Decided.** Nothing is manufactured and fetch time is never substituted. An absent optional session block stays absent; a present block without a complete instant, or a race without the date and time its race session needs, fails the calendar resource as `invalid-payload`. That is an adapter rule stricter than the contract, which types `Session.startTime` as nullable. The Provider Evaluation §10.4 end-of-day scheduling anchor must not be reused (A8). |
| Dormancy proof | **Decided.** A future adapter may live at `src/providers/jolpica/`; dormancy is proven by composition and dependency boundaries, not file names. `provider-neutrality.test.ts` is **unchanged**; its "no Jolpica file name" assertion must be replaced when adapter implementation begins (A9). |
| Event registry and `event` mapping support | **Implemented as a mechanism on 2026-09-19** (§14.0.13). `event` is in the mapping entity union, the locator is a typed closed composite with an injective length-prefixed key, `CanonicalRegistries` carries events, and JSON Schema plus `validate:content` cover the registry, the mapping and the evidence corpus (A5). Dormant and unbundled. |
| Event mapping dataset | **Created for 2026 on 2026-09-19** (§14.0.14) from separately authorized evidence: 23 identities, 23 mapped locators. |
| Jolpica adapter | **Not implemented and not registered**, for any resource. The calendar resource stays blocked until the registry mechanism and curated mapping data exist. |
| **G1, G5, G9, G-l** | **Open.** No live provider mode, no event-aware scheduling, no persisted provenance or provisional/reconciled state, and mapping dataset coverage - now including event locators - remains incomplete. |
| Provider modes | **Unchanged.** `PROVIDER_MODE` admits exactly `mock` and `none`; staging is `mock`, production is `none`. |

### 14.0.13 Phase 9B event-registry mechanism - implemented, dormant, no dataset

Implemented on **2026-09-19** against the A5 shape recorded in
[ADR 0022's amendment](../adr/0022-curated-provider-identifier-mappings.md#a5---required-implementation-shape).
**Mechanism only: no curated event identity, no event mapping record, no
adapter, no provider request, no configuration change and nothing deployed.**

| Item | Status |
|---|---|
| Curated event registry | **Implemented.** `content/registries/events.development.json` (`kind: event-registry`) owns every immutable `eventSlug`, with its own JSON Schema, closed with `additionalProperties: false`. It stores no provider value and constructs no `GrandPrix.id`. **Committed empty.** |
| `event` mapping entity | **Implemented.** A seventh closed combination - Jolpica, `event`, `eventLocator` - joins the key union. No OpenF1 event combination exists. |
| Jolpica event locator | **Implemented.** A closed composite value `{ round, raceName, circuitId }`; the season is the key's existing qualifier, supplied by the season file, and a record carrying an inner `season` is rejected by the schema and the resolver alike. `round` uses the existing curated 1-40 bound. |
| Key encoding | **Implemented.** The value type is tagged `locator` and the three components are emitted as separate length-prefixed frames, so the tag fixes the frame count and the encoding stays injective across scalar and composite keys. |
| Matching | **Exact only.** No subset, fuzzy, slugified, case-folded, trimmed or punctuation-normalized match, and no fallback to circuit, race name or round. |
| Fail-closed behaviour | **Implemented.** Absent, ambiguous, duplicated, dangling or malformed records fail the **whole** registry (D8); an unknown locator answers `unmapped`; ambiguity never selects the first record. `CanonicalRegistries` carries events, so `target-missing` covers event targets. |
| Bounded signal | **Implemented.** The locator's diagnostic rendering bounds **each** component, so the signal stays bounded (D10) without truncating away the components that identify the event. |
| Validation | **Implemented** inside the single `npm run validate:content`. JSON Schema owns record shape; the semantic pass owns complete-tuple uniqueness, target existence and evidence coverage. Duplicate canonical registry ids are now rejected rather than silently collapsed. |
| Dormancy | **Proven by composition**, not file names (A9). No runtime module outside `src/providers/mappings/` imports the mechanism, `src/index.ts` does not reach it, and `provider-neutrality.test.ts` is **unchanged**. No `src/providers/jolpica/` was added. |
| **Event dataset** | **Not created by this slice**, which committed the registry empty. **Created separately on 2026-09-19** (§14.0.14). |
| **Jolpica adapter** | **Not implemented and not registered.** Every Jolpica resource producing a `GrandPrix` or `Session` stays blocked. |
| `hasResults` derivation (A7) | **Not implemented.** Season assembly and the `event-has-results` relation are unchanged. |
| G-m | **Closed as a mechanism only.** |
| **G1, G5, G9, G-l** | **Open.** |
| Provider modes | **Unchanged.** `PROVIDER_MODE` admits exactly `mock` and `none`; staging is `mock`, production is `none`. |

**Next task: creation and review of the curated event dataset** - the
`eventSlug` identities and the Jolpica locators that target them, from
separately authorized evidence - **not adapter registration.** *Done for 2026
on 2026-09-19 (§14.0.14).*

### 14.0.14 Phase 9B 2026 event dataset - curated, dormant (circuits completed later, §14.0.15)

Curated on **2026-09-19** under ADR 0022 amendment A1-A4. **Content, evidence
and tests only: no adapter, no runtime or configuration change, and nothing
deployed.**

| Item | Status |
|---|---|
| Evidence | **One separately authorized Jolpica `GET`** of `https://api.jolpi.ca/ergast/f1/2026/races/?limit=100` at 2026-09-19T19:38:15Z: HTTP 200, 23 of 23 races, raw-response SHA-256 `87dd8cad5d33eb67f97aa46de7d024715135b9429707de99f8966c498c8e0bed`. Recorded, with its licence and attribution, in [Provider Evaluation §8.8](GridView_Provider_Evaluation.md#88-2026-calendar-observation-and-the-curated-event-dataset-2026-09-19); the raw response is **not** committed. The official Formula 1 2026 calendar, accessed the same day, corroborates each identity. |
| Curated event registry | **23 curator-approved identities**, each created by explicit curator decision, including `barcelona-grand-prix` (round 7), `spanish-grand-prix` (round 14, Madrid), `bahrain-grand-prix` (round 16, held at Sepang) and `sao-paulo-grand-prix` (round 20, which Jolpica names `Brazilian Grand Prix`). No slug was derived from a provider name. |
| Jolpica event mappings | **23**, one per observed locator: exact `round`, `raceName` and `circuitId`, season taken from the 2026 file, no inner `season`, no alias and no normalization. |
| Evidence corpus | All 23 locators recorded as approved identities; none acknowledged. |
| Coverage | **Event-mapping coverage of the observed 2026 calendar is complete.** It is a point-in-time observation: a later calendar change, rename, round shift or venue change fails closed until another reviewed mapping update on new evidence. |
| Proof | `npm run validate:content` (schema, key uniqueness, target existence, two-way evidence coverage) and `test/providers/mappings/event-dataset-2026.test.ts`, which pins the curator table, reconstructs Provider Evaluation §8.8 from the committed content, and proves order independence and exact-only resolution. It runs from a clean checkout without the raw capture. |
| **Circuit coverage** | **Complete at 23 of 23** (2026-09-20, Provider Evaluation §8.8.1). `albert_park` from §8.4, five added on 2026-09-19 whose canonical GridView circuit already existed - `monaco`, `monza`, `silverstone`, `suzuka` and `spa` → `spa-francorchamps` - and 17 canonical identities approved on 2026-09-20, each new registry row carrying only `id` and `name`. No observed 2026 `circuitId` is acknowledged as unmapped. An event mapping still never implies a circuit, so each is its own curated mapping. **Circuit coverage no longer blocks a calendar adapter. Superseded 2026-09-20** (§14.0.16): a **dormant, fixture-tested `season-calendar` port** now consumes this coverage when exercised directly by tests, while the **complete Jolpica adapter stays unimplemented** and no deployed or application path consumes it. **Amended 2026-09-22** (§14.0.17): a dormant, fixture-tested `season-circuits` port consumes the same 23 mappings on the same terms. |
| **Jolpica adapter** | **Not implemented and not registered.** |
| `hasResults` derivation (A7) | **Not implemented.** |
| Provider requests | GridView's application code, the Worker provider client and the rate limiter have made **none**. The only requests on record are the authorized research requests of 2026-08-19 (Provider Evaluation §8.1) and the one calendar-evidence request above. |
| **G-l** | **Open.** Its 2026 event-identity sub-gap closed here; its circuit sub-gap closed on 2026-09-20 (§14.0.15). |
| **G1, G5, G9** | **Open.** |
| Provider modes | **Unchanged.** `PROVIDER_MODE` admits exactly `mock` and `none`; staging is `mock`, production is `none`. |

### 14.0.15 Phase 9B 2026 circuit dataset - curated, dormant, still no adapter

Curated on **2026-09-20** under ADR 0022. **Content, evidence, documentation
and tests only: no adapter, no runtime or configuration change, and nothing
deployed.**

| Item | Status |
|---|---|
| Evidence | **No additional provider request was made.** Every value was read from the single 2026-09-19 response already recorded in §14.0.14 and [Provider Evaluation §8.8](GridView_Provider_Evaluation.md#88-2026-calendar-observation-and-the-curated-event-dataset-2026-09-19), raw-response SHA-256 `87dd8cad5d33eb67f97aa46de7d024715135b9429707de99f8966c498c8e0bed`. The curator decisions are tabulated in §8.8.1; the raw response is **not** committed. |
| Curated circuit registry | **6 → 23 identities.** The 17 new ones are curator-authored: a commercially named venue takes an immutable geographic ID with the branding in the mutable display name (`red_bull_ring` → `spielberg`, `madring` → `madrid`), an official name wins over a colloquial one (`interlagos` → `jose-carlos-pace`, `losail` → `lusail`), and generic circuit words are stripped from the ID. No ID was derived from a provider value. |
| Registry row shape | **Only `id` and `name`.** No locality, country, coordinates, length, corner count, direction, first-Grand-Prix year or lap record was committed: GridView does not own those facts for these venues. |
| Jolpica circuit mappings | **6 → 23**, one per observed `circuitId`, exact and unnormalised, with no inner `season` and no alias. |
| Evidence corpus | **7 → 23 circuit identities**; the existing `hungaroring` identity was reused and updated rather than duplicated. |
| Acknowledgements | **5 → 4.** The `hungaroring` acknowledgement was removed because it is mapped now. The four that remain - `antonelli`, OpenF1 `driver_number` `12`, `Cadillac`, `Racing Bulls` - are **not circuits**. |
| Dataset totals | **53 exact mappings**, **57 approved evidence identities**, **4 acknowledgements**. Event registry, mappings and evidence are unchanged at 23 each. |
| Coverage | **Circuit coverage of the observed 2026 calendar is complete at 23 of 23**, and **no longer blocks a calendar adapter**. Like the event dataset, it is a point-in-time observation: a later calendar or venue change fails closed until another reviewed update. |
| One source change | The normalized contract requires every optional circuit fact to be **present as an explicit `null`**, so identity-only registry rows would otherwise be refused and season assembly would report `resource-unavailable`. `withCircuitMedia` in the mock provider supplies those defaults at the content-loading seam. **The contract, the mapping mechanism and every schema are untouched.** |
| Proof | `npm run validate:content` and `test/providers/mappings/circuit-dataset-2026.test.ts`, which pins both curator tables, reconstructs Provider Evaluation §8.8.1 from the committed content, and rejects a swapped target, a minted identity, a duplicated registry id and a removed one. Registry-duplicate rejection is asserted against the validator in `test/scripts/provider-mapping-rules.test.mjs`. It runs from a clean checkout without the raw capture. |
| **Jolpica adapter** | **Still not implemented and not registered.** A complete mapping dataset is not an adapter, a runtime path or a production capability. |
| `hasResults` derivation (A7) | **Still not implemented.** |
| **G-l** | **Open.** Its 2026 event and circuit sub-gaps are both closed; the four non-circuit acknowledgements above and the unrecorded OpenF1 `circuit_key` keep it open. |
| **G1, G5, G9** | **Open.** No live provider mode has been enabled. |
| Provider modes | **Unchanged.** `PROVIDER_MODE` admits exactly `mock` and `none`; staging is `mock`, production is `none`. |

### 14.0.16 Phase 9B Jolpica season-calendar port - implemented, fixture-tested, dormant

Implemented on **2026-09-20** under ADR 0022 amendment A5-A10 and ADR 0023.
**Code and tests only: no runtime wiring, no configuration change, no provider
request and nothing deployed.**

> **Weekend format, 2026-09-20.** The one field this slice first shipped without
> an accepted rule is now decided: **ADR 0022 amendment A10** records the
> three-way evidence rule and the adapter implements it. Nothing else in this
> section changes, and the resource remains dormant.

| Item | Status |
|---|---|
| What exists | The **Jolpica season-calendar port** at `services/edge-api/src/providers/jolpica/`, implementing the existing `ProviderResourcePort` unchanged. It is honestly named, per A9. |
| Supported resource | **`season-calendar` only.** Every other coordinated resource returns the established `resource-unsupported` not-attempted outcome **before** reserving limiter capacity, constructing a request, invoking transport or counting an attempt. |
| **Not implemented by this slice** | **Participants, event schedules, session classifications and standings.** Participant-resource pagination is a later slice. This is **not a working full Jolpica adapter and not release readiness.** |
| Provider access | **No provider request was made.** Every test drives an injected in-memory transport; the adapter never calls global `fetch`, never builds a second HTTP client and never names an origin. |
| Transport boundary | The existing hardened boundary only (`providers/http/provider-http-client.ts`), which owns origin pinning, `GET`, the identifying `User-Agent`, no cookies/credentials/authorization, limiter reservation, timeout, redirect, content-type and response-size caps. The request is `GET /ergast/f1/{season}/races/?limit=100`, with the season taken from the requested resource rather than a constant. |
| Pagination | **Fails closed.** A complete page within the explicit limit is accepted; metadata indicating more rows exist than were returned fails the resource. Nothing is truncated and no multi-page accounting is invented, because one calendar resource maps to one transport attempt. |
| Identity | Resolved **only** through the curated season-qualified event locator and the independent curated circuit mapping. No slug minting, case folding, trimming, fuzzy matching, alias, provider-ID fallback or silent row drop. An unresolved event or circuit fails the **whole** calendar as `mapping-failure` with bounded diagnostics and no partial payload. |
| Normalization | `GrandPrix.status` and `Session.status` are `unknown` (A6); provisional `hasResults: false` (A7); no manufactured timestamp and no clock read (A8); absent optional blocks emit no session; a present block without a complete instant fails the resource as `invalid-payload`. Canonical identities come from the existing helpers. **Sessions are delivered ordered by their own start instants**, not in a fixed block sequence: `sessions` is an ordered list the client renders without re-sorting, the PRD requires chronological display, and App Flow §7.4 requires supporting changed session orders, so a rescheduled weekend must still arrive in order. Equal instants keep block order, so the canonical serialization stays deterministic. |
| `GrandPrix.format` | **Decided and implemented under ADR 0022 amendment A10** (2026-09-20), which closes the gap this slice originally recorded as unresolved. Three answers, each needing its own positive evidence: either sprint-specific block - `Sprint` or `SprintQualifying` - gives `sprint` independently, because the two are separately optional upstream and the missing counterpart is never inferred; the complete `FirstPractice`/`SecondPractice`/`ThirdPractice`/`Qualifying` signature gives `standard`, and only on the branch reached after sprint evidence has already been ruled out; anything less gives `unknown`. **The absence of sprint blocks alone is never promoted to `standard`.** The format never adds, removes, reorders or synthesizes a session - the ordered `sessions` array stays authoritative and an unusual combination is carried by its actual list - and is never derived from the event name, round, date, clock, another season or an assumed Formula 1 rule. **No enum, contract, runtime or provider-mode change**; `WeekendFormat` already carried `unknown`. |
| Dormancy | **Proven by composition, per A9.** `src/index.ts` cannot reach it, nothing outside its directory imports it, no production composition constructs it, `SynchronizationService` is unchanged, `PROVIDER_MODE` still admits exactly `mock` and `none`, and no binding, variable, route or cron names it. The **dry-run Worker bundle is byte-identical** to the baseline bundle (`a04e6f7764afbd8b3fd580dab07bd5eb413e70dd8c95cc399a39be4a5bad2d97`), and contains none of the adapter's symbols. |
| Structural tests | The A9 replacement was made **in the same change**: the "no Jolpica file name" assertions in `provider-neutrality.test.ts` and `coordination-containment.test.ts` are replaced by transitive-import-closure, importer, construction and configuration assertions. The OpenF1 file-name assertion is untouched. |
| Fixtures | **Repository-owned and synthetic.** The preserved raw provider response is **not** committed and is not read. The 23-row case is a minimal projection rebuilt from `content/seasons/2026/provider-mappings.development.json` at test time. No coordinate, Wikipedia URL, locality or country field appears in any fixture. |
| Mock provider | **Byte-for-byte unchanged.** |
| Coverage | **Calendar identity coverage 23 of 23; circuit identity coverage 23 of 23.** The four non-circuit acknowledgements remain. |
| `hasResults` derivation (A7) | **Still not implemented.** It remains a separate season-assembly task and is deliberately not done here. |
| **G1** | **Open.** No live provider mode was added. |
| **G-l** | **Open overall.** |
| **G5, G9** | **Open.** |
| Provider modes | **Unchanged.** `PROVIDER_MODE` admits exactly `mock` and `none`; staging is `mock`, production is `none`. |

### 14.0.17 Phase 9B Jolpica season-circuits port - implemented, fixture-tested, dormant

Implemented on **2026-09-22** under ADR 0022 D2-D10 and amendment A9, and ADR
0023. **Code and tests only: no runtime wiring, no configuration change, no
provider request and nothing deployed.**

| Item | Status |
|---|---|
| What exists | The **Jolpica season-circuits port** (`JolpicaCircuitsPort`) at `services/edge-api/src/providers/jolpica/`, implementing the existing `ProviderResourcePort` unchanged, beside - not inside - the calendar port. |
| Supported resource | **`season-circuits` only.** Every other coordinated resource, including `season-calendar`, returns `resource-unsupported` before reserving limiter capacity, building a request, invoking transport or counting an attempt. The calendar port is **unchanged** and still refuses `season-circuits`. |
| Provider access | **No provider request was made.** Every test drives an injected in-memory transport. GridView software has never fetched circuit data. |
| Transport boundary | The existing hardened boundary and its Jolpica limiter reservation only. The request is `GET /ergast/f1/{season}/circuits/?limit=100`, with the season taken from the requested resource. |
| Pagination | **Explicit `limit=100`** (the documented cap; Provider Evaluation §8.7 M10). `limit`, `offset` and `total` are strict non-negative integer strings; a JSON number, sign, exponent, padding, whitespace or non-finite value fails. A complete page is required: `offset` 0, the echoed `limit` as requested, and `total` equal to the rows returned and within the limit. One resource is one transport attempt. |
| Envelope | `MRData.CircuitTable` must restate the requested season as a string, and `Circuits` must be an array of objects each carrying a non-empty string `circuitId`. Two rows with one `circuitId` fail the resource. The table's `season` field mirrors the calendar's `RaceTable.season`; it is not separately evidenced for this endpoint in the repository, and its absence fails closed. |
| Identity | Every `circuitId` resolves **only** through the curated season-qualified mapping. No slug minting, case folding, trimming, alias rule or provider-ID fallback. An unresolved row fails the **whole** resource as `mapping-failure` with the bounded mapping signal and no partial payload (ADR 0022 D10). Two distinct provider identities resolving to one canonical circuit fail as `invalid-payload`. |
| Canonical content | Identity, `name` and every descriptive fact come from the curated circuit registry. **The provider's `circuitName`, `url` and `Location` - coordinates, locality and country - are never decoded**, so they can neither reach nor alter the payload. The 17 identity-only rows yield an explicit `null` for all ten descriptive facts, by the same defaults as the mock provider's content seam, pinned by a parity test; the six rows with curated development facts keep them exactly. `media` is `null`, as on the calendar's `GrandPrix`: the only committed circuit media is mock media. |
| M8 (24 circuits for 23 races) | **Still open and unexplained** (Provider Evaluation §8.7). No selection rule was invented: the resource is exactly the provider's rows, each resolved, or nothing. It is not filtered against the calendar and its size is not compared with the number of races. A 24th row without a curated mapping fails the resource; a curated one would be carried. Calendar coverage remains the season preflight's `event-circuit` relation. *Updated 2026-10-07 (§14.0.48):* identified as `jeddah`, a circuit no 2026 round uses, and proposed for curation as `jeddah-corniche`. There are 24 circuit-resource rows and 23 calendar races; the rule above is unchanged. |
| Failures | Transport failures map exactly as the calendar port's do (parity-tested). A rate-limit deferral or unavailable limiter is `not-attempted`, never an attempt. A decode or normalization exception becomes `invalid-payload` and never escapes the port. **Logging is bounded, not provider-free:** an unmapped `circuitId` is reported through the existing mapping signal, whose internal `providerMappingValue` field deliberately carries the bounded exact value (ADR 0022 D10). No raw payload, response body, header, provider error text or descriptive field - `circuitName`, `url`, `Location` - is logged, and decode and contradiction failures log only a closed failure code. |
| Dormancy | **Proven by composition, per A9**, with the existing esbuild-metafile tests under Wrangler's own options, plus a module-by-module check that the circuits modules are buildable from the port yet absent from the Worker entry point's graph. Nothing outside the adapter directory imports or constructs it. The **dry-run Worker bundle is byte-identical** to the baseline at `5037e42` (`a04e6f7764afbd8b3fd580dab07bd5eb413e70dd8c95cc399a39be4a5bad2d97`, recomputed for this change) and contains none of the port's symbols. |
| Mock provider, calendar port | **Unchanged.** |
| Mapping data | **Unchanged**: 23 circuit identities, 23 circuit mappings, zero circuit acknowledgements, 23 event identities and locators. |
| `hasResults` derivation (A7) | **Still not implemented.** |
| **G1** | **Open.** No live provider mode was added; `PROVIDER_MODE` admits exactly `mock` and `none`. |
| **G-l, G5, G9** | **Open.** |

### 14.0.18 Phase 9B season-participation semantics - decided, not implemented

Recorded on **2026-09-23** as
[ADR 0026](../adr/0026-season-participation-semantics-and-derivation.md) (Model
F). **Documentation only: no code, test, schema, content, configuration or CI
file changed, no provider was contacted, no provider evidence was captured and
nothing was deployed.**

| Item | Status |
|---|---|
| Meaning of `season-participants` | **Decided.** An identity inventory plus race participation. It is not a line-up and not general weekend participation (D1). |
| Identity universe | **Decided.** `/{season}/drivers/?limit=100` and `/{season}/constructors/?limit=100` define it. Every row resolves through a curated season-qualified mapping or the whole identity resource fails. No row is dropped. The 31 recorded 2026 driver identities stay identities even if some never race, and an identity without a span never enters the season Drivers collection (D2). |
| Participation source | **Decided.** Only selected, classified Jolpica **race**-result rows create a `DriverSeasonEntry`. The season lists, standings, qualifying, sprint, practice, the calendar, a clock, an expected line-up and unselected or invalid documents never do (D3). |
| Round accounting | **Decided.** Future rounds never close a span. A round left unaccounted at or before the coverage horizon withholds the candidate. The horizon is the later of this run's latest classified round and the authoritative snapshot's, so "future" is never judged from the current run alone. Cancellation counts only through an accepted curated record, which does not exist yet, and is never inferred (D4, D14). *Implemented in part 2026-09-26 (§14.0.24): a calendar round at or before this run's latest classified race round without a classification withholds the season, whatever its calendar status. The authoritative-snapshot half of the horizon (D14) is not implemented.* |
| Span derivation | **Decided.** Spans are rebuilt from scratch from the complete selected set. Same constructor across accounted rounds extends a span; a constructor change or an observed absence closes it at the previous observed round; a return opens a new span. Contradictory or duplicate rows invalidate the candidate (D5). Rebuilding from scratch does not authorize historical truncation (D14) or the removal or reassignment of a published participation fact (D15). A later round in which a driver is absent still closes the span normally. *Implemented 2026-09-26 (§14.0.24) in season assembly.* |
| Null semantics | **Decided.** `endRound: null` means no exit observed yet; it predicts nothing. Domain Model §6.7 is amended, with no schema change (D6). |
| Entry identity | **Decided.** `{season}-{driverId}` when `startRound` is null, and `{season}-{driverId}-{startRound}` when it is non-null, whatever the span's position among the driver's spans (D7). Inserting an earlier span renames no later span; a mid-season-only driver is suffixed; a corrected `startRound` may change that span's ID. It matches the unchanged OpenAPI example `2026-franco-colapinto-7`. The rule is deterministic but **not globally injective**: the base entry of a driver `foo-7` equals the round-7 entry of a driver `foo`, so uniqueness is a separate validation (see below). **Not implemented.** The mock `driver-entries` data still gives a round-1 span `startRound: 1` and is unchanged. *Implemented 2026-09-26 (§14.0.23): `canonicalDriverSeasonEntryId` and the `driver-entry-identity` relation. The mock `2026-jack-doohan` span now has `startRound: null` in content and its two contract fixtures.* |
| Optional fields | **Decided.** `raceNumber` and `shortCode` are `null`; `role` is `race`; constructor branding is `null` unless separately sourced; `driverLineup` is `null` (D8). |
| Pre-season | **Decided.** Zero spans before the first classified race, accepted as a temporary limitation, and only while no authoritative snapshot has yet published a classified round. There is no guessed line-up and no standings fallback (D9, D14). |
| Ownership | **Decided.** Identity normalization emits identities and constructor entries only. The race-results port owns classifications. Season assembly derives spans from the selected rows, amending ADR 0023 D11 by reference. No second result request and no participants schedule are introduced (D11, D13). |
| Validation | **Required, not implemented.** New closed relations in both directions (every selected row in exactly one span; every span supported by a row), an atomic candidate, and last-known-good on failure (D12). Also the classified-coverage guard, the global entry-ID uniqueness check, the participation-fact guard and atomic comparison and publication below (D12 items 10 to 13). *Implemented in part 2026-09-26 (§14.0.23): the two closed relations exist as `result-entry-span` and `driver-entry-support`. Items 10 to 13 remain unimplemented.* *Item 11 implemented 2026-09-26 (§14.0.24); items 10, 12 and 13 remain unimplemented.* |
| Driver-detail current span | **Known defect, not fixed.** `snapshots/generator.ts` takes the first matching entry. It must select the open span, else the latest `startRound`, before any multi-span season is published (D12). *Fixed 2026-09-26 (§14.0.23): `selectCurrentDriverEntry` on the server and `sortBySpanRelevance` in the client.* |
| Split-span season collection | **Contract gap, undecided.** `SeasonDriverSummary` carries no entry `id` or bounds, and the client derives `{season}-{driverId}` for every summary, so two spans of one driver would collide in `replaceDriverSeasonEntries`. A separately decided contract and client change must precede any multi-span season (D12). *Decided and implemented 2026-09-26 (§14.0.23): one `SeasonDriverSummary` per entry with the required `entryId`, `startRound` and `endRound`; the client stores the published id.* |
| Provisional-source participation | **Undecided.** Only Jolpica rows create spans. A selected OpenF1 race classification withholds the candidate, and this must be decided before OpenF1 is unlocked (D3). |
| Classified-coverage non-regression | **Decided (added during review, 2026-09-23), not implemented.** A candidate's classified-round set must contain every classified round of the authoritative snapshot, or the whole update is withheld and the previous snapshot stays live. An empty pre-season Drivers list is allowed only before any classified round was published. Removing published coverage needs a separate accepted decision or a curated recovery operation, never a temporarily incomplete response. Previous state is consulted only as this guard, never as span input. Season assembly has no read of the authoritative snapshot or of durable coverage metadata today; persisted coverage metadata would depend on the open **G9** gap (D14, D12 item 10). |
| Entry-ID global uniqueness | **Decided (added during review, 2026-09-23), not implemented.** Every candidate validates derived entry IDs across the complete `driverEntries` collection. Any collision fails the whole candidate; no entry is dropped, merged or renamed, and resolving one needs an explicit curator and contract decision. The ID syntax and the OpenAPI example are unchanged. The current curated driver IDs do not exercise the case (D7, D12 item 11). *Note 2026-09-26 (§14.0.23): the existing `duplicate-identity` category `driver-season-entry-id` already covers every `driverEntries` id and is now tested against a cross-driver D7 collision. Item 11 stays open until a derived collection exists for it to run on.* *Implemented 2026-09-26 (§14.0.24): the same check now runs over the derived collection, proven by a production-path test and a negative control.* |
| Participation-fact non-regression | **Decided (added during review, 2026-09-23), not implemented.** Round-level coverage alone is not enough: a still-`final` but truncated classification keeps its round present. Every canonical participation fact `(season, round, canonicalDriverId, canonicalConstructorId)` of the authoritative snapshot must exist unchanged in the candidate, or the whole update is rejected and the previous snapshot stays live. A candidate may add facts, but never automatically removes a published driver from a round or replaces that driver's constructor for a published round. Finishing position, status, points and ordering are not frozen. The missing row is never copied into the candidate; previous state is a guard only. A provider response alone never authorizes a destructive historical correction; that needs a separately accepted, reviewed correction mechanism, which is not defined, so such corrections fail closed. A driver's absence from a later round still closes a span normally, because the guard compares each published round with the same round in the candidate. The round-level guard stays required alongside it (D15, D12 item 12). |
| Atomic comparison and publication | **Decided (added during review, 2026-09-23), not implemented.** The coverage and participation-fact checks must run against the same authoritative version the candidate replaces, serialized with publication for the season through the ADR 0025 publication authority or protected by an equivalent compare-and-swap on the authoritative version. If that version changed after the comparison, the candidate is stale and is rejected or rebuilt and rechecked, never published on the earlier comparison, so two overlapping runs cannot let a narrower candidate overwrite a wider one. No such serialization of these checks exists today (D16, D12 item 13). |
| Split-span ID stability | **Decided (revised during review, 2026-09-23).** The start-boundary rule above replaced a draft "first or only span keeps the base ID" rule, which would have renamed a published later span when a correction inserted an earlier one (D7). |
| Client "Full season" inference | **Known defect, not fixed.** `EntityFormatter.participationSpan` and the `isFullSeason` getters treat `startRound == null && endRound == null` as "Full season". Under D6 that value proves only participation from the observed season start with no observed exit. The Flutter client must stop inferring "Full season" from it, using non-predictive wording until completed-season evidence exists, before any ADR 0026-derived span reaches a client (D12). *Fixed 2026-09-26 (§14.0.23): null/null reads "From season start" in en and es; `participationFullSeason` and both `isFullSeason` getters are removed.* |
| `hasResults` derivation (A7) | **Still not implemented.** It remains a separate required assembly change. *Implemented 2026-09-26 (§14.0.25): D12 item 6 is closed.* |
| Provider captures | **Missing.** The season drivers and constructors responses and the per-round race results are not preserved. 29 of 31 driver and 9 of 11 constructor Jolpica identifiers are unrecorded. *Superseded in part 2026-09-23 (§14.0.19): the season constructor list was captured and all 11 constructor identifiers are recorded and mapped. The drivers response was captured too, but its identifiers are not curated yet.* *Superseded again 2026-09-23 (§14.0.20): all 32 driver identifiers are recorded and mapped. The per-round race results are still not preserved.* *Superseded again 2026-09-26 (§14.0.22, Provider Evaluation §8.11): the race results of rounds 1-14 were captured on 2026-09-24 and are preserved privately. Rounds 15-23 had not been run.* |
| Identities and mappings | **Incomplete.** The registries are still `status: mock`. `antonelli` still blocks; OpenF1 `12`, `Cadillac` and `Racing Bulls` are unchanged. *Superseded in part 2026-09-23 (§14.0.19): constructor identities and Jolpica constructor mappings are complete at 11 of 11. `Cadillac` and `Racing Bulls` remain OpenF1 acknowledgements, now with the reason `no-approved-provider-mapping`. Driver identities and mappings remain incomplete.* *Superseded again 2026-09-23 (§14.0.20): driver identities and Jolpica driver mappings are complete at 32 of 32, and `antonelli` no longer blocks. OpenF1 `12` stays acknowledged, now with the reason `no-approved-provider-mapping`. The registries keep `status: mock`.* |
| Drivers and constructors identity port, race-results port, assembly derivation | **Not implemented.** *Superseded in part 2026-09-24 (§14.0.21): the drivers and constructors identity normalization exists as a dormant, fixture-tested `season-participants` port. The race-results port and assembly derivation remain unimplemented.* *Superseded again 2026-09-26 (§14.0.22): the race-results port exists, dormant and unregistered. Assembly derivation remains unimplemented.* *Superseded again 2026-09-26 (§14.0.24): assembly derivation exists on the dormant coordination path.* |
| Request budget | **Reconciliation outstanding.** The Provider Evaluation §11.2 weekly participants line must be counted at the actual owning resources before runtime wiring. No volume has been measured. |
| **G1, G5, G9, G-l** | **Open.** No runtime wiring and no provider activation. `PROVIDER_MODE` admits exactly `mock` and `none`. |

### 14.0.19 Phase 9B 2026 constructor identity dataset - curated, dormant, drivers still pending

Curated on **2026-09-23** under ADR 0022 and ADR 0026. **Content, evidence,
documentation and tests, plus one content-loading seam change. No port, no
runtime composition or configuration change, and nothing deployed.**

| Item | Status |
|---|---|
| Evidence | One separately authorized `GET https://api.jolpi.ca/ergast/f1/2026/constructors/?limit=100` at 2026-09-23T18:33:16Z returned HTTP 200 with 11 of 11 rows, raw-response SHA-256 `bbf4c76a4d5ad9e519e26e73af9641fcee7cd97942185866d5c30f82ab2c988e`. It is recorded in [Provider Evaluation §8.9](GridView_Provider_Evaluation.md#89-2026-constructor-identity-observation-and-the-curated-constructor-dataset-2026-09-23) with Jolpica F1 attribution under CC BY-NC-SA 4.0. The raw response is **not** committed. |
| Curated constructor registry | **6 → 11 identities.** `aston-martin`, `cadillac`, `haas`, `racing-bulls` and `williams` are new, identity-only rows. Their IDs and names are curator-authored, and no provider name, nationality, URL or other optional fact was imported. |
| `sauber` / `audi` | Jolpica `audi` continues the stable `sauber` identity through a curator-authored lineage mapping, and **no `audi` identity exists**. *Amended 2026-09-23 (curator decision; the first wording cited the Domain Model §6.8 season-branding rule):* this is a substantive curated identity transition under the Domain Model §6.3 naming layers. The ID `sauber` is unchanged; the current canonical `name` **and** `shortName` change from `Sauber` to `Audi`; every other property of the row, including its biography, is byte-identical. The exact 2026 entrant name is deferred to the 2026 `ConstructorSeasonEntry.fullName`, and historical season names stay in their season entries. |
| Presentation prerequisite (recorded, not implemented) | Historical and season-scoped presentation must prefer `ConstructorSeasonEntry.fullName` over the current global `Constructor.name` (Domain Model §6.3, §6.8), so `Audi` is never projected onto a season raced under another name. **Current code does not fully meet this, and nothing here changes it.** The Flutter race-result rows name the team from the global constructor name (`ResultsDao`, `constructorNames` built from `ConstructorRow.name`), and the edge season snapshot's constructor summary carries the global `name` beside the entry `fullName` and falls back to the global `shortName` when an entry has none (`src/snapshots/generator.ts`). Driver standings and the constructor profile already prefer the season entry and fall back to the global name only when it is absent. These must be reconciled before any season other than the current one is published with a renamed lineage. |
| `rb` | Maps to the curator-authored `racing-bulls`. `rb` is never an ID. Because it is too short to be a string leak marker, an exact dataset assertion pins it. |
| Jolpica constructor mappings | **2 → 11**, one per observed `constructorId`, exact and unnormalised. There is no alias and no inner `season`. `mclaren` and `mercedes` are byte-identical. |
| Evidence corpus | **2 → 11 Jolpica constructor identities.** Each new one cites Provider Evaluation §8.9 and the response hash. |
| Acknowledgements | **Still 4.** The OpenF1 `Cadillac` and `Racing Bulls` acknowledgements stay unmapped. Their reason changes from `no-canonical-gridview-identity`, which is no longer true, to the new internal content-validation reason `no-approved-provider-mapping`. `antonelli` and OpenF1 `12` are unchanged. |
| Dataset totals | **62 exact mappings**, **66 approved evidence identities**, **4 acknowledgements**. Drivers stay at 8 identities and one Jolpica mapping. Events and circuits stay at 23 / 23. |
| One source change | The normalized contract requires every optional constructor fact to be **present as an explicit `null`**. `withConstructorMedia` in the mock provider now supplies those defaults at the content-loading seam, following the circuit precedent (§14.0.15). `id` and `name` lead, so every pre-existing row's normalized output is unchanged. **The contract, the validator, the public schemas and OpenAPI are untouched.** |
| Proof | `test/providers/mappings/constructor-dataset-2026.test.ts` pins the accepted table, reconstructs Provider Evaluation §8.9 from committed content, and rejects a swapped, removed, normalized or aliased `rb` and any 10-of-11 dataset. `test/providers/constructor-media-defaults.test.ts` pins the seam. Both run from a clean checkout without the raw capture. |
| Coverage | **Constructor identity coverage is complete at 11 of 11.** **Driver identity coverage remains incomplete**, so participant identities as a whole are not complete. |
| Ports | **No drivers, constructors or participants port exists.** The two Jolpica ports (§14.0.16, §14.0.17) remain dormant and unchanged. |
| ADR 0026 | **Implementation prerequisites remain open** (§14.0.18). No functioning `season-participants` resource exists. |
| **G1, G5, G9, G-l** | **Open.** `PROVIDER_MODE` admits exactly `mock` and `none`, and no live provider mode has been enabled. Nothing was deployed and no cutover occurred. |

> **Note 2026-09-23.** The totals, driver counts and acknowledgement rows above
> describe the constructor dataset when it merged. The driver dataset
> (§14.0.20) brought the totals to 93 exact mappings, 96 approved evidence
> identities and three acknowledgements, and the driver registry to 33
> identities with 32 Jolpica mappings. No constructor row changed.

### 14.0.20 Phase 9B 2026 driver identity dataset - curated, dormant, participants port still pending

Curated on **2026-09-23** under ADR 0022 and ADR 0026. **Content, evidence,
documentation and tests, plus one content-loading seam change. No port, no
runtime composition or configuration change, and nothing deployed.**

| Item | Status |
|---|---|
| Evidence | The driver response of the same separately authorized capture as §14.0.19: `GET https://api.jolpi.ca/ergast/f1/2026/drivers/?limit=100` at 2026-09-23T18:33:12Z returned HTTP 200 with 32 of 32 rows, raw-response SHA-256 `2af29a2ae8fe8d3c1f2774d708fa9f8594ff27be69e0b2ce70b1d0513a4f0743`. The curator approved the recommended driver payload of a private decision pack (SHA-256 `faa23a5f9acad648489515a82e8d57f15165762c79d7732c3613a7694764c47b`). Both are recorded in [Provider Evaluation §8.10](GridView_Provider_Evaluation.md#810-2026-driver-identity-observation-and-the-curated-driver-dataset-2026-09-23) with Jolpica F1 attribution under CC BY-NC-SA 4.0. Neither file is committed. |
| Curated driver registry | **8 → 33 identities.** 25 new identity-only rows carry only `id` and `fullName`, including all nine name-only provider rows. IDs and names are curator-authored. Each ID is the ASCII slug of the complete recorded given and family name (`andrea-kimi-antonelli`), and each display name keeps its diacritics (`Nico Hülkenberg`, `Sergio Pérez`). No provider name part, code, number, nationality, date of birth or URL was imported. `jack-doohan` stays canonical with no Jolpica mapping. |
| Pre-existing rows | Byte-identical except that `max-verstappen` and `lando-norris` lost `permanentNumber`. The captured field is a season car number (Norris `1`), not a career permanent number, and the mock values are unsourced; the season number belongs in `DriverSeasonEntry.raceNumber`. No replacement number was added. |
| Jolpica driver mappings | **1 → 32**, one per observed `driverId`, exact and unnormalised. There is no alias and no inner `season`. `norris` is byte-identical. |
| Evidence corpus | **2 → 32 Jolpica driver identities.** Each non-`norris` record cites Provider Evaluation §8.10 and the response hash; the existing `antonelli` record now does too. |
| Acknowledgements | **4 → 3, all OpenF1.** Jolpica `antonelli` is mapped and no longer acknowledged. OpenF1 `driver_number` `12` stays unmapped; its reason changes from `no-canonical-gridview-identity`, which is no longer true, to `no-approved-provider-mapping`. `Cadillac` and `Racing Bulls` are unchanged. |
| Dataset totals | **93 exact mappings**, **96 approved evidence identities**, **3 acknowledgements**. Constructors stay at 11 / 11, events and circuits at 23 / 23. No OpenF1 mapping was added. |
| One source change | The normalized contract requires every optional driver fact to be **present as an explicit `null`**. `withDriverMedia` in the mock provider now supplies those defaults at the content-loading seam, following the constructor and circuit precedents (§14.0.19, §14.0.15). `id` and `fullName` lead, so every pre-existing row keeps its key order. **The contract, the validator, the public schemas and OpenAPI are untouched.** |
| Proof | `test/providers/mappings/driver-dataset-2026.test.ts` pins the accepted 32-row table, the 25 new identity-only rows, the eight pre-existing rows and the three acknowledgements, reconstructs Provider Evaluation §8.10 from committed content, and rejects a removed mapping, an omitted name-only identity, a retargeted `antonelli`, a dropped or parked provider row, a copied provider fact and a removed or mapped OpenF1 `12`. `test/providers/driver-media-defaults.test.ts` pins the seam. Both run from a clean checkout without the raw capture. |
| Coverage | **Jolpica participant identity coverage for 2026 is complete**: 32 of 32 drivers and 11 of 11 constructors. |
| Staging sensitivity | The registries feed the mock provider, so the staging mock snapshot gains 25 driver identities and loses two `permanentNumber` values. A later deploy of a `master` containing this change is **cutover-sensitive**. None was performed or prepared. |
| Ports | **No drivers, constructors or participants port exists.** No participant span is derived, and no result or standing is available. The two Jolpica ports (§14.0.16, §14.0.17) remain dormant and unchanged. |
| ADR 0026 | **Implementation prerequisites remain open** (§14.0.18). No functioning `season-participants` resource exists. |
| **G1, G5, G9, G-l** | **Open.** `PROVIDER_MODE` admits exactly `mock` and `none`, and no live provider mode has been enabled. Nothing was deployed and no cutover occurred. |

> **Note 2026-09-24.** The "Ports" rows of §14.0.19 and this section
> describe the repository when each dataset merged. A dormant
> `season-participants` port now consumes these mappings (§14.0.21). The
> datasets themselves are unchanged.

### 14.0.21 Phase 9B Jolpica season-participants port - implemented, fixture-tested, dormant

Implemented on **2026-09-24** under ADR 0026 D2, D8, D10, D11 and D13, ADR 0022
D2-D10 and amendment A9, and ADR 0023 as amended by
[A1](../adr/0023-multi-source-provider-coordination.md#amendment-a1---ordered-attempts-and-interrupted-executions).
**Code, tests and documentation only: no runtime wiring, no configuration
change, no provider request and nothing deployed.**

| Item | Status |
|---|---|
| What exists | The **Jolpica season-participants port** (`JolpicaParticipantsPort`) at `services/edge-api/src/providers/jolpica/`, beside the calendar and circuits ports. It is the first port that needs two provider requests for one resource. |
| Contract amendment | [ADR 0023 A1](../adr/0023-multi-source-provider-coordination.md#amendment-a1---ordered-attempts-and-interrupted-executions). `candidate`, `failed` and `mapping-failure` carry an ordered, non-empty, unique-reference `attempts` collection. A new closed `interrupted` outcome records one or more successful requests followed by a cancellation, limiter deferral or limiter refusal of the next one. It carries no payload and is never selectable. `not-attempted` still means zero requests. The per-attempt outcome remains the only accounting classification, and the coordinator registers an outcome's attempts all or nothing. The calendar and circuits ports report a one-element collection, and their payloads are unchanged. Internal only: the public API, OpenAPI, normalized DTOs and Flutter are unchanged. |
| Supported resource | **`season-participants` only.** Every other coordinated resource returns `resource-unsupported` before reserving limiter capacity, building a request, invoking transport or counting an attempt. |
| Requests | Exactly two, strictly sequential and fail fast: `GET /ergast/f1/{season}/drivers/?limit=100`, then `GET /ergast/f1/{season}/constructors/?limit=100`, both through the hardened boundary and the Jolpica limiter (pinned origin, identifying `User-Agent`, no redirect, no retry, no cache, no second page). The constructors request is never begun unless the drivers response was decoded and fully resolved. |
| Accounting | A successful resource reports two successful attempts. A second-request transport failure or `429` reports a successful first attempt plus a `failed` or `rate-limited` second attempt. An invalid second response reports two successful attempts. A cancellation or limiter refusal between the requests is `interrupted`, carrying only the first attempt. A refusal before the first request is `not-attempted`. |
| Pagination | Per endpoint: `limit`, `offset` and `total` are strict non-negative integer strings; `offset` 0, the echoed `limit` as requested, and `total` equal to the rows returned and within the limit. A truncated, inconsistent or malformed page fails the whole resource. No row count is assumed: 32 and 11 are the 2026 fixture's values, not rules. |
| Decoding | Only `driverId`, `constructorId` and the pagination envelope, each taken as an own data property. Names, codes, numbers, dates, nationalities, URLs and constructor names are never decoded. |
| Identity | Every identity resolves **only** through the curated season-qualified mappings. An unmapped, wrong-season or wrong-field identity, or a target missing from its registry, fails the whole resource as `mapping-failure`. A duplicate provider identity or two identities resolving to one canonical identity fail it as `invalid-payload`. No row is dropped and no alias or fallback exists. `audi` resolves to `sauber` (current name Audi), `rb` to `racing-bulls` and `antonelli` to `andrea-kimi-antonelli`. |
| Payload | Exactly `drivers` (32 for 2026), `constructors` (11), `driverEntries: []` and `constructorEntries` (11). Names and facts come from the curated registries with explicit `null` defaults, pinned to the mock provider's content seam by a parity test. `media` is `null`. Each constructor entry is `{season}-{constructorId}`, with every seasonal fact and `driverLineup` set to `null` (ADR 0026 D8, D10). The port assigns no driver to a constructor, and it derives no span, role, race number, start round or end round. |
| Proof | `test/providers/jolpica/participants-adapter.test.ts` (130 tests) and `test/providers/coordination/multi-attempt-accounting.test.ts` (42 tests), with the production coordinated-payload validator and the season reference relations. Negative controls covered single-attempt recording, an omitted first attempt, a double-counted final attempt, an interruption reported as not-attempted, empty constructor entries, an emitted driver entry, branded constructor entries, dropped rows, a bypassed mapping, accepted duplicate targets, and an import or construction outside the package. Each made the suite fail and was restored byte for byte. |
| Dormancy | **Proven by composition, per A9.** The esbuild-metafile tests cover the participants modules and the coordination seam module by module, and check construction outside the package. The Wrangler dry-run `index.js` for default, staging and production is **byte-identical** to the `69d3bae` baseline (`b6c85e746502590b4fe9de1196a274ebaa1d27ce81d8866d117ad23eb0981d5e`, all three), and contains none of the port's symbols. |
| Provider access | **None.** Every test uses an in-memory transport. The port has never contacted Jolpica. |
| Mapping data, registries, evidence | **Unchanged**: 93 mappings, 96 evidence identities, three OpenF1 acknowledgements, which remain unresolved. |
| ADR 0026 | **Identity half implemented, dormant.** Participation-span derivation, the race-results port, the new integrity relations, the D14/D15/D16 guards, the split-span contract and client changes, and the other D12 publication prerequisites are **not** implemented (§14.3). No participant can be published through coordination. |
| **G1, G5, G9, G-l** | **Open.** No coordinator registers the port, no weekly schedule exists, `PROVIDER_MODE` admits exactly `mock` and `none`, and staging and production are unchanged. |

### 14.0.22 Phase 9B Jolpica race-results port - implemented, fixture-tested, dormant

Implemented on **2026-09-26** under ADR 0023 as amended by
[A2](../adr/0023-multi-source-provider-coordination.md#amendment-a2---jolpica-race-result-normalization)
(curator decisions C-1 to C-9), ADR 0022 D2-D10 and amendment A9, and ADR 0026
D3 and D11. **Code, tests and documentation only: no runtime wiring, no
configuration change, no provider request and nothing deployed.**

| Item | Status |
|---|---|
| What exists | The **Jolpica race-results port** (`JolpicaResultsPort`) at `services/edge-api/src/providers/jolpica/` (`results-port.ts`, `results-payload.ts`, `results-normalizer.ts`), beside the calendar, circuits and participants ports. |
| Supported resource | **`session-classification` with `sessionType: 'race'` only.** Every other resource, and qualifying, sprint and sprint-qualifying classifications, return `resource-unsupported` before reserving limiter capacity, building a request, invoking transport or counting an attempt. Cancellation is checked before reservation. |
| Request | Exactly one `GET /ergast/f1/{season}/{round}/results/?limit=100` through the hardened boundary and the Jolpica limiter. One attempt, no retry, no second page. |
| Evidence | The private capture of 2026 rounds 1-14 on 2026-09-24 (14 requests, 308 rows, 23 drivers, 11 constructors, all mapped; Provider Evaluation §8.11). Hashes are recorded in ADR 0023 A2.2. No captured response or row is committed. |
| Decoding | Strict integer-string pagination; `offset` 0, `limit` 100, `total` equal to the row count; one race whose season and round restate the request. Only the event locator, the two identities and the contract's classification facts are read, as own data properties. The car number and every descriptive field are ignored. |
| Status table | Closed to the six observed pairs (ADR 0023 A2.4). Anything else, including a disqualification, exclusion, non-qualification or not-classified code, is `invalid-payload` for the whole resource (C-5). |
| Normalization | One `final` `RaceResult` (C-1) per round with all rows in provider order, including DNS and retired rows. A `Lapped` row displayed as `R` stays classified and lapped (C-2). `lapsBehind` is `winnerLaps - laps` for classified lapped rows only (C-3). A classified retirement keeps its position as `dnf` (C-4). The grid slot is positive or `null` (C-6). The fastest-lap time is parsed exactly or `null` (C-7). Every gap and `gapText` is `null` (C-8). Only the winner carries `elapsedTimeMillis`. |
| Failure outcomes | An unmapped event, driver or constructor is `mapping-failure`. A structural, pagination, status, duplicate or cross-row contradiction is `invalid-payload`. An empty race list is `provider-unavailable` over one successful attempt (C-9). Every one reports the single attempt, and no row is ever dropped. |
| Not produced | No participation span, no `DriverSeasonEntry` or `ConstructorSeasonEntry`, and no `hasResults`. ADR 0026 D3-D7 derivation, the A7 correction, D12 items 1-13 and the D14-D16 guards are unimplemented. |
| Proof | `test/providers/jolpica/results-adapter.test.ts` (106 tests) with the production coordinated-payload and race-result validators and the real coordinator's accounting. Negative controls: an admitted unknown status, a lapped time turned into a gap, a dropped DNS row, and a runtime import and construction of the port. Each made its tests fail and was restored byte for byte. The same code was also run privately against the 14 captured responses: every round produced a valid `final` candidate with no validator issue. |
| PR #43 carry-over | One participants-adapter test now covers the client refusing the second (constructors) URL before transport after a successful drivers request: `failed` / `provider-unavailable` with only the first attempt, one reservation and no further request. No production change was needed. |
| Dormancy | **Proven by composition, per A9.** The esbuild-metafile tests cover the results modules one by one, and check that nothing outside the package constructs the port. The Wrangler dry-run `index.js` for default, staging and production is **byte-identical** to the `aa4f162` baseline (`b6c85e746502590b4fe9de1196a274ebaa1d27ce81d8866d117ad23eb0981d5e`, all three) and contains none of the port's symbols. |
| Provider access | **None** during implementation. Every test uses an in-memory transport. |
| Mapping data, registries, evidence | **Unchanged**: 93 mappings, 96 evidence identities, three OpenF1 acknowledgements. |
| ADR 0026 | The race-results half of D11 now exists as a dormant port. The capture answers D3 (non-starters are listed) and makes D12 item 1 a real blocker, because `liam-lawson` has two spans from round 12. Span derivation and every publication prerequisite remain open (§14.3). |
| **G1, G5, G9, G-l** | **Open.** No coordinator registers the port, no schedule exists, `PROVIDER_MODE` admits exactly `mock` and `none`, and staging and production are unchanged. |

### 14.0.23 Phase 9B split driver participation - implemented, D12 items 1 to 5

Implemented on **2026-09-26** under
[ADR 0026](../adr/0026-season-participation-semantics-and-derivation.md) D6,
D7 and D12 items 1 to 5. **Contract, server, client, tests and documentation
only: no span derivation, no provider request, no runtime wiring, no
configuration change and nothing deployed.**

| Item | Status |
|---|---|
| Public contract (item 1) | `SeasonDriverSummary` gains three **required** properties: `entryId` (`GridViewId`, exactly `DriverSeasonEntry.id`), and `startRound` and `endRound` (nullable integers of at least 1, keys always present). The eleven properties are pinned in order. It is an additive v1 change: no new endpoint or version. The OpenAPI schema has a conforming example. |
| Season Drivers collection | `GET /v1/seasons/{season}/drivers` and bootstrap publish **one row per `DriverSeasonEntry`**: identity fields from the stable driver, `entryId`, constructor and bounds from that exact entry. Nothing is grouped, flattened or deduplicated. Drivers keep the first-entry order, and one driver's spans are chronological, a null start first. A driver identity with no entry stays absent. The canonical revision schema includes the three fields. |
| Driver detail (item 2) | `DriverDetail` stays singular. `selectCurrentDriverEntry` picks the unique open span, else the latest effective start, whatever the source order, and throws rather than guess between two open spans or two equal starts (both already refused by `driver-entry-span`). The constructor summary follows the selected span. |
| D7 identity (item 4) | `canonicalDriverSeasonEntryId(season, driverId, startRound)` gives `{season}-{driverId}` or `{season}-{driverId}-{startRound}`. The closed `driver-entry-identity` relation requires exact equality, and `validate:content` applies the same rule, collection-wide id uniqueness and span consistency to curated entries. A cross-driver collision (`foo-7` base versus `foo` round 7) fails the candidate through the existing `duplicate-identity` check; nothing is renamed. |
| Integrity (item 5) | Two new closed relations over the selected, classified **race** classifications. `result-entry-span`: every row lies in exactly one span of its driver, and that span names the row's constructor. `driver-entry-support`: every span is observed, for its driver and constructor, at its opening round (its `startRound`, or the first classified round when null), at its closing round (its `endRound`, or the latest classified round when null) and at every classified race round in between, and is not observed at the classified race round just before or after it (an absence closes a span; the same seat next door would have extended it); a non-null start at the first classified round is refused because D8 spells it null, and a non-null end at the latest classified round is refused because no later round has established the exit, even once the calendar is complete. Rounds with no selected classification are not observations here. Either failure is `inconsistent-references` for the whole candidate. Before the first classified race no span can exist. |
| Fixture correction | `2026-jack-doohan` `startRound` `1` → `null` in `content/seasons/2026/driver-entries.mock.json`, `drivers/detail-missing-optional.json` and `entities/driver-season-entries-alpine.json`, so its existing ID is the D7 one. Of the 87 generated mock documents only `drivers`, `bootstrap` (three added keys per row) and `driver:jack-doohan` (that bound) changed. |
| Client (items 1-3) | `SeasonDriverSummaryDto` reads `entryId` and the bounds; the mapper stores `entryId` verbatim and never rebuilds `{season}-{driverId}`. Every span persists under its own id and a refresh replaces the season set in one transaction. One `sortBySpanRelevance` rule serves the card (with `spanCount`), the profile and the detail. Null/null reads "From season start" / "Desde el inicio de la temporada"; `participationFullSeason` and both `isFullSeason` getters are gone, and `TeamLineupMember` gains `entryId` and a non-predictive `hasObservedBoundary`. Line-up rows are keyed by entry id. No Drift schema change or migration. |
| Proof | Edge: `participation-integrity.test.ts`, `season-driver-summary.test.ts`, the two `test/scripts` suites and the reworked span and identity suites, on an authored split season (Lawson at racing-bulls to round 11 and red-bull from round 12, Tsunoda from round 12, Hadjar to round 11). The generator-derived `drivers/season-drivers-split.json` joins the contract fixtures. Review (Codex, PR #45) found that the first version checked only span boundaries, so one span could bridge a classified round the driver missed; the consolidated fix added the interior and neighbouring-round checks with tests for a bridged absence, a valid return and a split continuous stint. Client: `split_participation_test.dart`, `participation_span_wording_test.dart` and widget tests. The `driver_detail_partial` golden changed only because the longer copy wraps. Five targeted negative controls each made tests fail and were restored byte for byte. |
| Coordination test fixture | `seasonFixture()` keeps only the curated spans its own classification supports (the mock line-up is authored, not derived); the public mock snapshots are unaffected because the mock path does not run the coordinated gate. |
| Dormancy | All four Jolpica ports are unchanged and unregistered; nothing outside `src/providers/jolpica/` imports them. The Wrangler dry-run `index.js` is `dc1298c5b4d4b428294fe214a1477b592f5e0014edab52fb3da006212801d416` for default, staging and production (it changed from `b6c85e74…1d5e` because public runtime code changed) and contains none of the port symbols. `PROVIDER_MODE` admits exactly `mock` and `none`. |
| Still open | Span derivation in season assembly, A7 `hasResults`, D12 items 6 to 13 (D14 coverage, D15 facts, D16 atomicity, item 11 on a derived collection), OpenF1 participation, runtime wiring, scheduling and deployment. A split season still cannot publish through coordination. |
| Deployment note | A client built on this contract requires `entryId` in every driver summary. Snapshots already published by an older Worker lack it, so a season must be republished by the new Worker before such a client is released. |

### 14.0.24 Phase 9B assembly driver-span derivation - implemented, dormant, D12 item 11

Implemented on **2026-09-26** under
[ADR 0026](../adr/0026-season-participation-semantics-and-derivation.md) D3 to
D8, D11 and D12 item 11. **Season assembly, tests and documentation only: no
contract, OpenAPI, Flutter, provider-outcome, port, mapping, configuration or
runtime-wiring change, no new failure category, no provider request and
nothing deployed.**

| Item | Status |
|---|---|
| Ownership (D11) | `deriveDriverSeasonEntries` (`src/providers/coordination/driver-span-derivation.ts`) is pure and owned by season assembly. `assembleSeasonSource` calls it with the calendar rounds and the race classifications it selected, after the existing completed-round check and before the integrity preflight. The participants port still contributes identities, constructor entries and an empty `driverEntries`; the derived entries follow that contribution, so nothing contributed is dropped, merged or renamed, and any non-empty contribution fails the preflight (an entry not observed at its opening round fails `driver-entry-support`; one observed there overlaps the derived span of that observation and fails `driver-entry-span`). |
| Observations (D3) | Only a **race** classification whose status is `final` or `provisional` (`isClassifiedResult`, the set the integrity relations use). Every row counts, including did-not-start rows. Sprint, qualifying, unavailable classifications, identity lists, standings, the calendar status and the clock create nothing. Only canonical driver and constructor ids from the normalized rows are read; no provider payload or identifier is inspected. The Jolpica results port emits `final` only. |
| Round accounting (D4) | A calendar round at or before the latest selected classified race round without a classification of its own is unaccounted, whatever its calendar status, `cancelled` included, because no curated cancellation record exists. Assembly then withholds the season under the existing `missing-round-classification` gap, naming those rounds, and derives nothing. Rounds after the latest classified round are future and close nothing. The authoritative-snapshot half of the coverage horizon (D14) is not implemented. |
| Span rule (D5) | One span per maximal run of consecutive classified rounds in which one driver is observed for one constructor. A constructor change closes the previous span at the last supported round and opens a new one; an absence at a later classified round closes the span; a return opens a new span, even for the same constructor; an absence is never bridged. Two constructors for one driver in one round are not repaired: they yield overlapping spans, which the preflight refuses. |
| Fields (D6-D8) | `startRound` null when the span begins at the first classified round, else its first round; `endRound` null when the span reaches the latest classified round, whatever the calendar says, else its last round. `id` from `canonicalDriverSeasonEntryId` (D7), `role: race`, `raceNumber` and `shortCode` null. A driver with no classified race row gets no entry. Inputs are never mutated. |
| Source restriction (D3) | Only a classification selected from Jolpica creates participation. A classified race selected from any other source (today only a provisional OpenF1 fallback, still locked by production policy) withholds the candidate as `inconsistent-references` with `result-entry-span` before derivation. It is explicit because the preflight alone would accept OpenF1 rows that agree with the Jolpica seats inside their open spans. Added in review (Codex, PR #46). D12 item 7 stays open. |
| Order | By `driverId`, then start round, then `constructorId` (the last only breaks the tie contradictory rows create), in code-unit order, whatever order the rows or classifications arrive in. |
| D12 item 11 | **Implemented.** The existing `duplicate-identity` category `driver-season-entry-id` now runs over the derived collection in the production path, so any duplicate derived entry ID, including a cross-driver D7 collision, withholds the whole candidate. No second mechanism was added. |
| Proof | `driver-span-derivation.test.ts` (27 tests): the pure rules on hand-written classifications, and the production path (real coordinator, assembly, preflight and publisher) on the split season, including an unaccounted round withheld even when `cancelled`, a derived `yuki-tsunoda-12` / `yuki-tsunoda` round-12 collision withheld as `duplicate-identity`, a non-empty contribution withheld, a provisional OpenF1 round withheld, and a candidate passing `validateDriverSeasonEntry`, the preflight and publication. Six negative controls (a flattened constructor change, a bridged absence, a non-null end at the latest round, a span for an identity-only driver, an unsuffixed mid-season ID, an accepted collision), plus one removing the source restriction (the season then assembled), each made tests fail and were restored byte for byte. |
| Coordination test fixtures | The coordination fixtures now contribute an empty `driverEntries`, like the Jolpica participants port, and `seasonFixture()` writes out the spans assembly derives from the mock calendar (its only classified race is its first round, so each span is null/null with a null race number and short code, in driver order). The one invariant test that injected a broken span through the contribution now breaks the classified row the span derives from. The public mock snapshots are unaffected. |
| Private evidence | The preserved 2026 rounds 1-14 race results, the 2026-09-19 calendar and the 2026-09-23 participant lists were hash-verified and served, without a network, through the real `ProviderHttpClient` into the real Jolpica calendar, participants and results ports, then the real coordinator and assembly. The result was exactly **24 spans**: 22 begin at round 1, of which 20 remain open at round 14; `isack-hadjar` at `red-bull` and `liam-lawson` at `racing-bulls` end at round 11; `2026-liam-lawson-12` (`red-bull`) and `2026-yuki-tsunoda-12` (`racing-bulls`) open at round 12. The nine identity-only drivers get none. As published today assembly withholds that season only on `event-has-results`, because A7 is not implemented; with `hasResults` set as A7 would set it, inside the harness only, assembly completes and the full preflight passes. No raw response, path or harness output is committed. |
| Dormancy | Nothing outside `src/providers/coordination/` and `src/providers/jolpica/` imports either package. The Wrangler dry-run `index.js` is `dc1298c5b4d4b428294fe214a1477b592f5e0014edab52fb3da006212801d416` for default, staging and production, byte-identical to the baseline, and contains neither the derivation nor any port symbol. `PROVIDER_MODE` admits exactly `mock` and `none`. |
| Still open | A7 `hasResults`, D12 items 6 to 10, 12 and 13 (including D14 coverage, D15 facts and D16 atomicity), OpenF1 participation, a curated cancellation record, runtime wiring, scheduling and deployment. A split season still cannot publish through coordination. |

### 14.0.25 Phase 9B assembly `hasResults` derivation - implemented, dormant, A7 and D12 item 6

Implemented on **2026-09-26** under
[ADR 0022 amendment A7](../adr/0022-curated-provider-identifier-mappings.md#a7---hasresults-is-owned-by-season-assembly)
and [ADR 0026](../adr/0026-season-participation-semantics-and-derivation.md)
D12 item 6. **Season assembly, tests and documentation only: no contract,
OpenAPI, Flutter, provider-outcome, port, mapping, persistence, configuration
or runtime-wiring change, no new integrity relation or failure category, no
provider request and nothing deployed.**

| Item | Status |
|---|---|
| Rule (A7) | `assembleSeasonSource` sets every assembled event's `hasResults` to exactly `classifiedRounds.has(event.round)`. This happens when it builds the calendar, before the completeness check, the source restriction, span derivation and the preflight. `classifiedRounds` is the set assembly already computed. It holds the rounds of a **selected** `session-classification` resource whose session type is `race` and whose status is `final` or `provisional` (`isClassifiedResult`). |
| Evidence in neither direction | The calendar contribution's value is never read. A selected `unavailable` or `unknown` race document yields `false` and is still published unchanged. None of the following ever makes the flag `true`: sprint, sprint-qualifying, qualifying and practice classifications, a race candidate that was considered but not selected, the calendar status, provider status text, dates or the clock. A `completed` round still requires a classification (ADR 0023 D11): without one it withholds the season, and it never sets the flag. |
| Derived, not repaired | No classification is fabricated, discarded or altered. The calendar contribution and every selected payload stay unmutated. Every other event field, the wholesale event-schedule replacement, the round order, span derivation and classification order are all unchanged. |
| Relations | `event-has-results` and `result-event` are unchanged, and no relation or failure category was added. `event-has-results` now holds by construction for a correct assembly, but still rejects an assembled candidate mutated in either direction, so it keeps catching an assembly defect. `result-event` still proves that the round join is the canonical-event join. ADR 0023 D11's "never rewritten" wording is amended for coordinated assembly by a dated note. |
| Source restriction | Unchanged (§14.0.24). A classified race selected from a source other than Jolpica may give its round a transient `true`. Assembly still withholds the whole season as `inconsistent-references` with `result-entry-span` before any candidate exists, so no non-Jolpica candidate becomes publishable. D12 item 7 stays open. |
| Proof | `event-has-results-derivation.test.ts` has 17 tests on the production path: the real coordinator, `assembleSeasonSource`, preflight and publisher, over the split season. They cover these cases:<br>- A contributed `false` becomes `true` for a selected `final` and for a selected `provisional` Jolpica classification; the provisional season publishes.<br>- A contributed `true` becomes `false` for a selected `unavailable` document, which is kept verbatim, and for an `unknown` one.<br>- Selected qualifying, sprint and sprint-qualifying classifications never set the flag.<br>- An OpenF1 provisional candidate that was attempted but not selected never sets it.<br>- Every event's flag is derived independently.<br>- Every other field, schedule replacement and round order are preserved.<br>- The contribution and the selections are not mutated.<br>- An all-`unknown` calendar derives `true` from its classifications.<br>- A `completed` round without a classification is withheld as `missing-round-classification`.<br>- Every other status derives `false` for an unclassified round.<br>- `event-has-results` rejects the assembled candidate when it is mutated in either direction.<br>- `result-event` withholds a result that names another event.<br>- An OpenF1 classification still withholds the season, and nothing is published. |
| Existing tests | In `season-identity-integrity.test.ts`, four production-path halves expected a disagreeing **contribution** to withhold. A7 makes the contribution evidence in neither direction, so these halves were restated:<br>- Their direct `validateSeasonReferences` assertions are unchanged.<br>- Two now assert the derived flag, and that the relation refuses the assembled candidate once it is mutated back.<br>- The prior-release test now asserts that the derived release publishes.<br>- The bounded-relation logging test now targets `result-event`.<br>The driver-span derivation tests are unchanged and pass. |
| Negative controls | Five mutations were applied one at a time, each recorded by hash and restored byte for byte, and each made tests fail:<br>1. Copying the contribution's value fails the `final`-classification test and eleven others.<br>2. Deriving the flag from any race-result document, `unavailable` included, fails the unavailable test and 55 others.<br>3. Deriving it from calendar status `completed` fails the unknown-status calendar test.<br>4. Counting non-race classifications fails the qualifying, sprint and sprint-qualifying tests.<br>5. Disabling `event-has-results` fails the assembled-candidate mutation test and both relation tests in `season-identity-integrity.test.ts`. |
| Private evidence | The preserved 2026-09-19 calendar, 2026-09-23 participant lists and rounds 1-14 race results were first verified against their hash files, `00-EVIDENCE.md` and the capture manifest. They were then served without a network through the real `ProviderHttpClient` into the real Jolpica calendar, participants and results ports, which answered the real coordinator directly. Circuits were built from the curated rows and standings were left empty, because no response for either is preserved. Every calendar status is `unknown` and every contributed flag `false`. Assembly derives `hasResults: true` for rounds 1-14 and `false` for rounds 15-23. It produces the same 24 spans as §14.0.24 and completes with no normalized-contract issue and an empty preflight, and the real publisher publishes the result to in-memory storage. The harness sets no flag of its own. No raw response, path or harness output is committed. |
| Dormancy | Nothing outside `src/providers/coordination/` and `src/providers/jolpica/` imports either package. The Wrangler dry-run `index.js` is `dc1298c5b4d4b428294fe214a1477b592f5e0014edab52fb3da006212801d416` for default, staging and production, byte-identical to the `ced649f` baseline built from a clean copy. It contains neither the derivation nor any port symbol. `PROVIDER_MODE` admits exactly `mock` and `none`. |
| Still open | D12 items 7 to 10, 12 and 13 (including D14 coverage, D15 facts and D16 atomicity), OpenF1 participation, a curated cancellation record, runtime wiring, scheduling and deployment. A split season still cannot publish through coordination. |

### 14.0.26 Phase 9B publication guard - implemented on the sequenced path, coordination still outstanding

Implemented on **2026-09-27** under
[ADR 0026](../adr/0026-season-participation-semantics-and-derivation.md)
D14-D16 and
[ADR 0025 D4, "Amendment (2026-09-27): the expected-predecessor binding"](../adr/0025-season-publication-authority-and-rollback-republication.md#amendment-2026-09-27-the-expected-predecessor-binding).
Scope: publication, sequencer, tests and documentation only. There is:

- no contract, OpenAPI, Flutter, content, mapping or registry change;
- no provider-port, coordination-bridge or runtime-wiring change;
- no new durable key or migration;
- no provider request and no Cloudflare contact;
- nothing deployed.

| Item | Status |
|---|---|
| Guard derivation | `deriveParticipationGuard` in `src/publication/guard/participation-guard.ts`. Its only inputs are `grand-prix:{round}:results` documents. It yields the sorted classified rounds (race, `final` or `provisional`, rounds 1-100) and the `(round, driverId, constructorId)` facts, sorted by round and then by UTF-8 driver ID. It fails closed on:<br>- a duplicate `(round, driver)`, even with the same constructor;<br>- a repeated document;<br>- an out-of-range or leading-zero round;<br>- a body whose round or season disagrees with its name or operation;<br>- a body that fails the deep `RaceResult` validation;<br>- more than 100 rows.<br>A well-formed unclassified document contributes nothing. `isClassifiedResult` moved to `src/contract/participation.ts`, and season integrity re-exports it. |
| Predecessor | `readPredecessorGuard` (`src/publication/guard/predecessor.ts`) reads the active version's inventory and every results document it names, and recomputes each revision with `snapshotRevision`. It returns one of three outcomes:<br>- **unavailable**: an absent or unreadable inventory or document, never an empty release;<br>- **invalid**: a malformed or empty inventory, a wrong envelope, or an invalid document;<br>- **read**: the guard and the sorted revisions `prepare` binds. |
| D14 and D15 | Every predecessor classified round must be classified in the candidate, else `guard-round-coverage-regression`. Every predecessor fact needs a candidate fact for the same `(round, driver)`, else `guard-participation-fact-removed`. That fact must name the same constructor, else `guard-constructor-replaced`. Added rounds and facts pass. So do changes to position, points, status, order and fastest lap. |
| D16 | `PrepareRequest.expectedPredecessor` is mandatory, and a malformed one is `invalid-expected-predecessor`. Inside `prepare`'s transaction, before epoch allocation or any write:<br>- the active version must match, else `stale-predecessor`;<br>- the committed results rows must equal the supplied revisions exactly, else `predecessor-guard-mismatch`.<br>`prepared` returns `priorVersion`, and the client refuses a missing or different one as `state-corrupt`. `finalize` refuses `predecessor-changed` when `priorVersion` is not the active version. |
| Service | `SequencedPublicationService.runTwoPhase` runs the guard for ordinary publication and rollback-republication alike, before `prepare`. It maps the sequencer reasons to `guard-predecessor-stale` and `guard-predecessor-invalid`. `guard-candidate-invalid` and the three regression reasons are `rejected`; the others are `failed`. `guard-authority-not-sequenced` is declared for the future guarded coordinated entry point, and nothing emits it yet. `sync-service` classifies every guard reason as `failed`, never as a completed no-op. |
| Transport fix | A lost or undecodable `prepare` or `finalize` answer over the Durable Object client is now a client-only `uncertain` outcome, never `state-corrupt`, and a thrown call counts the same.<br>- **`finalize`**: re-driven once with the same epoch and token, with no cleanup while uncertain. A second uncertain answer is followed by exactly one `readAuthority`. If the season is active, authoritative and serving this operation's own `candidateVersion`, the commit is confirmed and completes through the one shared post-commit path, with metadata and cache purge as usual. Any other answer, including an unreadable or malformed one, is `sequencer-authority-unavailable`, with no post-commit work, no cleanup and no further call. There is no polling.<br>- **`prepare`**: `sequencer-authority-unavailable`, never retried and never cleaned up. |
| Logs | One `publication.guard.rejected` warning carries only the season, the operation kind and a closed category. No driver or constructor ID, round list, fact, revision or provider value is logged. |
| Proof | 155 tests were added; the full edge-api suite runs 3,659 tests in 156 files, up from 3,504 in 151:<br>- `test/publication/guard/participation-guard.test.ts` and `predecessor.test.ts`: 46 tests;<br>- `test/publication/sequencer/expected-predecessor.test.ts`: 23 tests;<br>- `test/publication/sequenced/publication-guard.test.ts`: 25 cases, each run over both the in-process sequencer and the Durable Object client with a serialized transport, 50 tests in all;<br>- `test/publication/sequenced/uncertain-finalize.test.ts`: 8 cases for publication and rollback alike, over both transports, 32 tests in all;<br>- `transport-decoding.test.ts`: 4 new `priorVersion` and `uncertain` tests.<br>They cover:<br>- first classification, exact-equivalent, superset and non-guard changes;<br>- round, fact and constructor regressions, for publication and for rollback;<br>- an unreadable, absent, malformed or tampered predecessor;<br>- a stale candidate, overlapping candidates, an in-progress candidate and a displaced operation;<br>- a failed write followed by a retry;<br>- a lost `finalize` with its replay, and a lost or never-sent `prepare`;<br>- a twice-lost `finalize` confirmed by the one authority read, whose result, metadata writes and purge equal a directly observed commit's;<br>- a twice-lost `finalize` failing closed when that read is unavailable, still shows the predecessor, shows another version, or is malformed, with exact counts of `finalize` calls, authority reads, metadata writes, purges and cleanups;<br>- rollback re-anchoring;<br>- bounded logs;<br>- the mock proxy (round 12, five facts). |
| Existing tests | The sequencer tests now pass the mandatory `expectedPredecessor`. Tests that chain commits bind to the current release through a new support helper. `persistence-capacity.test.ts` keeps its expected durable-key set unchanged. The transport tests now expect `uncertain` for lost answers. |
| Negative controls | Each mutation was applied alone, recorded by SHA-256 and restored byte for byte:<br>1. Stripping the `prepare` checks: the finalize invariant still refused the narrow candidate one step later. The race test, which asserts refusal at `prepare`, failed.<br>2. Also binding `priorVersion` to the current version, the pre-D16 protocol: the narrow candidate committed over the wide one in-process. Over the Durable Object client, the `priorVersion` echo check refused it.<br>3. An always-passing comparator: 16 regression and rollback tests failed, and constructor, round and fact regressions committed.<br>4. Skipping the committed-revision comparison: tampered predecessor content passed and the candidate committed.<br>5. Removing only the authority reconciliation: the confirmed-commit tests reported `failed`/`sequencer-authority-unavailable` with the purge `not-required`, and 24 of the 32 uncertain-finalize tests failed. |
| Mock proxy | The current mock generator derives a valid guard: round 12 classified, with five facts. The D14-D16 decision pack said round 1, but the mock's only classified race has been round 12 since the first edge-api commit. An offline comparison against the privately preserved 2026-09-24 capture found all five facts, with the same constructors, in real rounds 1 and 12. No provider was contacted. |
| Bundle | The Wrangler dry-run `index.js` is `40b3debfce6c629321bd2fa01cb3c3418ec349e5690cf9e0497ef9088a40e741` (357,174 bytes) for default, staging and production. The `4ababa0` baseline, built from a clean copy, is `dc1298c5…d416` (321,783 bytes). The bundle adds only the two guard modules, `contract/enums` and the `contract/normalized` validators. No provider port or coordination module is bundled. `PROVIDER_MODE` admits exactly `mock` and `none`. |
| Still open | D12 items 10, 12 and 13, which close when the coordinated bridge publishes only through the guarded sequencer. Also open: item 7 (OpenF1 participation), sequencer genesis (C3), a correction mechanism (C4), runtime wiring and deployment. Deploying this change is cutover-sensitive for staging season 2026 (staging runbook, section 6). |

### 14.0.27 Phase 9B coordinated guarded publication - D12 items 10, 12 and 13 implemented, dormant

Implemented on **2026-09-27** under
[ADR 0023 D11, amended 2026-09-27](../adr/0023-multi-source-provider-coordination.md#d11---publication-stays-exactly-where-it-was)
and [ADR 0026](../adr/0026-season-participation-semantics-and-derivation.md)
D12 items 10, 12 and 13 (D14-D16). It is PR 2 of the accepted D14-D16
publication-guard design; §14.0.26 is PR 1. Scope: coordination, publication,
tests and documentation only. There is:

- no guard-comparator, sequencer state-machine or storage-protocol change;
- no contract, OpenAPI, Flutter, content, mapping, registry or evidence change;
- no new public failure type or API field;
- no runtime wiring, provider registration, `PROVIDER_MODE` change or scheduler;
- no provider request and no Cloudflare contact;
- nothing deployed.

| Item | Status |
|---|---|
| Call graph | Before: `assembleSeasonSource` → preflight → `generateSnapshotSet` → `SnapshotPublisher.publish`, the legacy KV authority, which cannot bind a predecessor.<br>After: `assembleSeasonSource` → preflight → `generateSnapshotSet` → `CoordinatedSeasonPublication` → `SequencedPublicationService.publishGuarded` → D14/D15 comparison → expected-predecessor `prepare` → candidate write → `finalize`. |
| Boundary | `GuardedPublicationCommands` (`src/publication/commands.ts`) has one method, `publishGuarded(set)`. Only `SequencedPublicationService` implements it; `SnapshotPublisher` does not, so the bridge's options cannot hold the legacy authority, which a `@ts-expect-error` test pins. The bridge imports only types from `src/publication/`. |
| No fallback | `publishGuarded` is `publish` without the fallback. They share one private path, `publishToAuthority`, so the comparator, the protocol and the post-commit path are not duplicated.<br>- A season that is not `active` (legacy-only, uninitialized or seeded) is refused as `failed`/`guard-authority-not-sequenced`. The decision comes from the authority read alone, before any write, and is logged as `publication.guard.rejected`.<br>- An unreachable sequencer, or an `active` answer that is not authoritative, stays `failed`/`sequencer-authority-unavailable`.<br>- `publish`, `rollback` and `purgeActiveVersion` keep their fallback, so ordinary mock synchronization and admin publication are unchanged. |
| Outcomes | The existing coordinated model is kept: `published` means publication was reached. A committed release is `published` with `applied`. A D14 or D15 refusal is `published` with `rejected` and its guard reason. A stale predecessor, an unavailable authority and `guard-authority-not-sequenced` are `published` with `failed`. In every refusal the authoritative release keeps serving. The candidate is never mutated or repaired from the predecessor. |
| Logs | The bridge's `provider.coordination.publication` event now carries `failureCategory`, the closed publication reason, when there is one. It is logged at `warn` unless the publication was `applied` or `skipped`. Tests assert that no driver or constructor ID, participation fact, round set, revision, provider reference or payload body reaches a log line. |
| Harness | The coordination `publicationHarness` is now the real `SequencedPublicationService` over the in-process sequencer or the Durable Object client with a serialized in-memory namespace. It is seeded by a legacy publication of the mock baseline (round 12, five facts) and activated. It counts guarded calls and legacy `SnapshotPublisher.publish` calls, and it reads the active version from the sequencer itself. A `seedSource` option seeds a predecessor of another season shape. 13 coordination test files and the coordinated half of `publication-failure-containment.test.ts` moved to it. Two tests that had passed only on `outcome` were found to be D15 rejections against the mock seed; they now seed a matching predecessor and assert `applied`. |
| Proof | 52 tests were added; the full edge-api suite runs 3,711 tests in 158 files, up from 3,659 in 156:<br>- `coordinated-guarded-publication.test.ts`: 17 cases over both transports plus 2, 36 tests;<br>- `coordinated-publication-concurrency.test.ts`: 4 overlap cases over both transports, 8 tests;<br>- `coordination-containment.test.ts`: 4 new dormancy tests;<br>- `provider-neutrality.test.ts`: 4 new graph, bundle and factory tests.<br>They cover:<br>- a complete season committed through the guarded sequencer, with exactly the generated documents, an unaltered candidate, the post-commit metadata and cache path once and no legacy call;<br>- added rounds and facts, a span closed by absence in a later round, a driver added to a new and an existing round, and non-guard changes (position, points, status, order, fastest lap);<br>- D14 through coordination: a missing classified round rejected, the prior release still active and publicly readable, and no predecessor row in the candidate;<br>- D15 through coordination: a removed fact and a replaced constructor rejected;<br>- no fallback: uninitialized and seeded-only seasons, an unreachable sequencer and an `unavailable` answer, each with the legacy publisher usable and never called, and ordinary publication still falling back;<br>- D16: a wider and a narrower coordinated run held at the authority-read/`prepare` boundary. The first valid `prepare` wins, and the other is refused as `operation-in-progress` or `guard-predecessor-stale`. Rerun, the narrower candidate fails D14 against the wider release, and it never replaces it, over both transports;<br>- an OpenF1-selected race still withheld, an OpenF1 candidate that was consulted but not selected not blocking, and a missing classified round still withheld, all before publication. |
| Dormancy | Nothing under `src/` outside the coordination package names `CoordinatedSeasonPublication` or calls `publishGuarded`; only the interface and the service declare it. `guard-authority-not-sequenced` is produced only inside `publishGuarded`. The esbuild Worker graph contains the sequenced service and no coordination module. No runtime module outside the coordination package and the dormant ports imports coordination. The emitted Worker bundle contains none of `CoordinatedSeasonPublication`, `MultiSourceCoordinator`, `assembleSeasonSource`, `deriveDriverSeasonEntries` or the four Jolpica port classes. The same scan finds `SequencedPublicationService`, `SnapshotPublisher` and `publishGuarded`, which proves it can see a bundled symbol. The provider factory names neither Jolpica nor coordination. |
| Private evidence | With `fetch` replaced by a throwing stub, every preserved capture was hash-verified against its sidecar before use: the 2026-09-19 calendar (`87dd8cad…0bed`), the 2026-09-23 drivers and constructors lists, and the 2026-09-24 rounds 1-14 results. The real calendar, circuits, participants and results ports ran through the real `ProviderHttpClient` and a file-serving transport. No `/circuits/` response is preserved, so the circuits port was served the distinct `circuitId`s of the preserved calendar response in the endpoint's envelope, the only field it reads. The real coordinator, assembly, bridge and guarded service then published into in-memory storage and a local sequencer seeded with the mock baseline, over both transports. Results:<br>- calendar rounds 1-23 and results for rounds 1-14;<br>- `hasResults` true for rounds 1-14 and false for rounds 15-23;<br>- the same 24 spans as §14.0.24 and §14.0.25 (span-list SHA-256 prefix `5134bcf3`). Lawson and Tsunoda open new spans at round 12, Hadjar's and Lawson's earlier spans end at round 11, and the nine identity-only drivers get none;<br>- the five mock predecessor facts present in the candidate, D14 and D15 contained, `prepare` bound to the seed version and its five results revisions and `prepared`;<br>- the candidate `applied` and active only in the sequencer, with the legacy pointer unchanged;<br>- no normalized-contract or integrity issue, and zero network attempts.<br>No evidence, snapshot or harness output was committed. |
| Negative controls | Each mutation was applied alone, recorded by SHA-256 and restored byte for byte:<br>1. Re-enabling the legacy fallback in `publishGuarded`: 5 of 36 end-to-end tests failed, covering no-fallback over both transports and the ordinary-versus-guarded reason test.<br>2. Typing the bridge on `SnapshotPublisher` and calling `publish`: 30 tests failed across the end-to-end and containment suites, including the type-boundary test, and `tsc` failed.<br>3. Rebinding `expectedPredecessor` to whatever is active at `prepare`, in the concurrency test's port double: all 8 overlap tests failed. With the wider run first and the narrower one preparing after that commit, the narrower candidate committed over the wider release.<br>4. Disabling only the D14 comparison: the D14 tests failed, but the missing-round candidate was still refused, as `guard-participation-fact-removed`, because dropping a classified round also drops its facts. With D14 and D15 both disabled it was `applied`.<br>5. Disabling the D15 comparison: the removed-fact and replaced-constructor candidates were `applied`, and their 4 tests failed. |
| Bundle | The Wrangler dry-run `index.js` is `3761cc0c8776c5341371164b72628ef3e6907a4aaa43fb04b074f151e600ad3b` (358,009 bytes) for default, staging and production. The `268ced9` baseline, built from a clean copy, is `40b3debf…e741` (357,174 bytes), as §14.0.26 recorded. The only difference is the bundled `publishGuarded` method and the extracted `publishToAuthority`. No coordination module or Jolpica port is bundled. |
| Still open | Runtime and provider wiring; scheduler activation; any `PROVIDER_MODE` change; OpenF1 participation (D12 item 7, still enforced); the correction or break-glass mechanism (C4); sequencer genesis (C3), production sequencer provisioning and production cutover; and deployment. No live provider publication has occurred. |

### 14.0.28 Phase 9B Jolpica standings port - implemented, fixture-tested, dormant

Implemented on **2026-09-27** under ADR 0023 as amended by
[A3](../adr/0023-multi-source-provider-coordination.md#amendment-a3---jolpica-standings-normalization)
(curator decisions S-1 to S-13), ADR 0022 D2-D10 and amendment A9, and ADR 0026
D1. It is PR-A of the runtime activation slicing: season assembly requires both
standings resources, so without this port no coordinated season could ever
complete. **Code, tests and documentation only: no runtime wiring, no
configuration change, no provider request and nothing deployed.**

| Item | Status |
|---|---|
| What exists | The **Jolpica standings port** (`JolpicaStandingsPort`) at `services/edge-api/src/providers/jolpica/` (`standings-port.ts`, `standings-payload.ts`, `standings-normalizer.ts`), beside the calendar, circuits, participants and results ports. |
| Supported resources | **`driver-standings` and `constructor-standings` only**, in one port. Every other resource returns `resource-unsupported` before reserving limiter capacity, building a request, invoking transport or counting an attempt. Cancellation is checked before reservation. |
| Request | Exactly one request per call: `GET /ergast/f1/{season}/driverstandings/?limit=100` or `GET /ergast/f1/{season}/constructorstandings/?limit=100`, through the hardened boundary and the Jolpica limiter. One attempt, no retry, no second page. The season comes from the requested resource. |
| Evidence | The private capture of both 2026 tables on 2026-09-27 (2 requests, 23 driver and 11 constructor rows, bound to round 15, all identities mapped; Provider Evaluation §8.12). Hashes are recorded in ADR 0023 A3.2. No captured response or row is committed. |
| Decoding | Strict integer-string pagination; `offset` 0, `limit` 100, `total` equal to the row count; the table's and the list's season restate the request; both rounds are strict positive integers and agree, then are dropped (S-2). Only the identities, `position`, `positionText`, `points` and `wins` are read, as own data properties. |
| Normalization | Rows in provider order. A driver row listing exactly one constructor carries its canonical ID; one listing several carries `null` (S-3), and every listed constructor must still resolve. Points are kept as supplied (S-4) and parsed losslessly (S-6). Positions are unique and strictly increasing, not necessarily contiguous (S-5). `podiums` is `null` (S-7). `provisional` is `false` as curator policy, not provider evidence (S-8). |
| Empty table | Accepted only as no standings list, a complete page and `total "0"` (S-9). **Unobserved shape.** |
| Failure outcomes | An unmapped driver or constructor is `mapping-failure`. A structural, pagination, season, round, position, points, wins or duplicate defect is `invalid-payload` with a bounded code. Every one reports the single attempt, and no row is ever dropped (S-10, S-11). |
| Proof | `test/providers/jolpica/standings-adapter.test.ts` (118 tests) over synthetic fixtures, with the production coordinated-payload and standing validators and the real coordinator's accounting. It covers both kinds, a two- and three-constructor row, planted finality and podium fields, fractional, unsafe and digit-losing points, every position, round, pagination and identity defect, duplicate provider IDs, canonical targets and positions, unmapped identities, unsupported resources, limiter and transport outcomes, and hostile accessors, proxies and registries. |
| Negative controls | Each mutation was applied alone, recorded by SHA-256 and restored byte for byte:<br>1. Publishing the last listed constructor for a multi-team row: 3 tests failed, and the private evidence run failed on `liam-lawson`.<br>2. Removing the duplicate-driver check: the duplicate-row test failed.<br>3. Skipping a malformed row instead of failing: 48 tests failed.<br>4. Importing the port from `src/index.ts`: 8 dormancy tests failed. |
| Private evidence | With `fetch` replaced by a throwing stub, both preserved responses were hash-verified against the manifest and their sidecars, then served through the real `ProviderHttpClient` and port. Results: 23 driver and 11 constructor standings, each passing the production validators; `liam-lawson` at P9 with 59 points and `constructorId: null`, the only null; provider `audi` resolved to `sauber` for the constructor row and both of its drivers; no round in either payload; zero network attempts. In-memory edits of the same bodies were refused as expected: a missing row, a duplicated row, a duplicated driver, an unmapped second team, an empty constructor list, a table/list round disagreement and a `"-"` position. With one of Lawson's two teams removed, his row resolved to that team, so the null comes from the two-team rule. Nothing from this run was committed. |
| Dormancy | **Proven by composition, per A9.** The esbuild-metafile tests cover the standings modules one by one; the emitted Worker bundle contains neither `JolpicaStandingsPort` nor its decoder or normalizer; nothing outside the package constructs the port. The Wrangler dry-run `index.js` is **byte-identical** to the `eb1e159` baseline (`3761cc0c8776c5341371164b72628ef3e6907a4aaa43fb04b074f151e600ad3`, 358,009 bytes) for default, staging and production. |
| Provider access | **None** during implementation. Every test uses an in-memory transport. |
| Mapping data, registries, evidence | **Unchanged**. |
| **Open activation questions** | **Round coherence** (A3.5 item 1): standings bound to round N could be published beside classifications selected through round M. Unresolved; not claimed solved. **Empty replacement** (A3.5 item 2): nothing yet prevents an empty table from replacing a published non-empty one. **Attribution** (S-13): required before any public release. A table that loses its last row with `total` lowered to match cannot be detected by any port. |
| **G1, G5, G9, G-l** | **Open.** No dispatching port, coordinated provider mode, scheduler, ledger or runtime exists; no coordinator registers the port; `PROVIDER_MODE` admits exactly `mock` and `none`; staging and production are unchanged. |

### 14.0.29 Phase 9B coordinated runtime composition - reachable, fail-closed, dormant

Implemented on **2026-09-27** as PR-B of the runtime activation slicing, under
owner decisions O-1, O-8 and O-11 and ADR 0023 D14 (status note of the same
date). The composition is **reachable from the Worker entry point but not
enabled**. **No committed configuration change, no provider request, no
Cloudflare contact and nothing deployed.** Admitting a provider mode does not
activate it.

| Item | Status |
|---|---|
| Mode admission (O-1) | `PROVIDER_MODE` admits `mock`, `none` and `coordinated`. `coordinated` is admitted in staging and production only. In development, and for any unknown value, the existing bounded `ConfigurationError` applies: HTTP 500 "not correctly configured", with no value echoed in the response or the log. `wrangler.toml` is unchanged: staging `mock`, production `none`, cron `17 3 * * *`. `resolveProvider` builds the mock only for `mock`. |
| Dispatching port | `JolpicaResourcePort` (`src/providers/jolpica/resource-port.ts`) is the single registration for source `jolpica`. It routes as follows. `season-calendar`, `season-circuits` and `season-participants` go to their own ports. A race `session-classification` goes to the results port. Both standings kinds go to the standings port. `event-schedule` and every non-race classification return `resource-unsupported` before any port, reservation or transport. A routed port of another source is refused at construction. |
| Pacer (O-11) | `PacedReservationClient` (`src/providers/http/reservation-pacer.ts`) enforces one second by default (never under 260 ms; ADR 0021 A2, 2026-11-03) between its own reservations before asking the limiter, and after a provider `429` answers the rest of its run locally as `deferred` (`provider-hold`), and serializes concurrent callers. Each reservation asks the limiter exactly once. A deferral is returned as final: no re-ask, no wait for `retryAt`, no retry. A throwing or `unavailable` limiter still fails closed in the HTTP client. |
| Composition | `composeCoordinatedRuntime` (`src/sync/coordinated/composition.ts`) first checks four dependencies, in a fixed order. Each missing one is reported: `limiter-unbound`, `authority-not-sequencer`, `purge-origin-missing` and `ledger-unbound`. Only when all four are present does it build, per run: one pacer over the one limiter client; one hardened `ProviderHttpClient` with an explicit transport, shared by all five ports; the dispatcher; one `MultiSourceCoordinator` at concurrency 1, with no OpenF1 port and no provisional bound; and the D11 bridge over the guarded sequenced publication. It adds no D14-D16 logic and gives the bridge no legacy fallback. |
| Guarded publication | `buildPublicationCommands` in `src/index.ts` now returns `{ commands, guarded }`. `guarded` is the concrete `SequencedPublicationService` whenever the authority is a reachable sequencer, in the `seed:` and `activate:` phases alike, with no cast. It is `null` under every other authority. Its guarded entry point still refuses any season that is not sequencer-`active`. |
| Entry points (O-8) | In `coordinated` mode, the scheduled handler and `POST /internal/admin/sync/full` call `runCoordinatedSync` (`src/sync/coordinated/run.ts`). The scheduled run is due-only and advances due times. The manual run is a forced publication run that never advances scheduled due times. `sync/resource` and `rebuild/home` answer 409 `SYNC_MODE_UNSUPPORTED`. `SynchronizationService` is never used there, and the mock provider is never constructed. In `mock` and `none`, the single mode check keeps both entry points on `SynchronizationService` exactly as before, and the composition is never reached. |
| Fail-closed behaviour | The G9 ledger is an unbound interface (`ledger-port.ts`: no implementation, binding or test hook). *(Superseded in part on 2026-09-27 by §14.0.30. The storage implementation now exists as an exported class, with no registration and no binding. The resolver still answers `null`, so the rest of this row holds.)* So every coordinated run, scheduled or manual, ends as `coordinated-runtime-unavailable` with `ledger-unbound` among its reasons. No pacer, client, transport, port or coordinator is constructed, and there are zero provider requests, reservations and KV writes. Admin gets 503 with the closed reason list; the scheduled handler writes one `sync.coordinated.withheld` warn line. A missing `PUBLIC_BASE_URL` is a bounded reason in this path, not a Worker-wide error. Public reads and the other admin routes stay available. Handing the run a synthetic ledger composes the runtime, and it still stops at `not-planned` with zero requests, because no planner exists. |
| `/v1/status` (D-2) | The active version is now read through the publication authority, as the public router reads it. A sequencer-`active` season reads the sequencer's `activeVersion`. `uninitialized` and `seeded` seasons, and the legacy authority, read the legacy pointer as before. An unreachable or `unavailable` authority yields `snapshotAgeSeconds: null` and a distinct ETag identity, never the legacy pointer, and the endpoint still answers 200. `lastSuccessfulSyncAt` is unchanged. |
| Logger (D-1) | `SENSITIVE_KEYS` entries are now lower case (`admintoken`, `providerkey`, `apikey`), so they match the lower-cased key. Two bounded log fields were added: `coordinationMissingDependencies` and `syncTrigger`. |
| Proof | New tests: `test/config/provider-mode-admission.test.ts` (the admission table, the bounded failure, no committed selection); `test/providers/reservation-pacer.test.ts` (spacing, serialization, final deferral, a 29-request plan never defers against the real reservation coordinator while an unpaced burst does); `test/providers/jolpica/resource-port.test.ts` (every route, every refusal); `test/sync/coordinated/composition.test.ts` (gating table, shared client and pacer identity, one Jolpica port and no OpenF1, bridge binding, a full plan with one paced reservation per request to `api.jolpi.ca` only, deferral, default transport); `test/sync/coordinated/run.test.ts`; `test/sync/coordinated-runtime.test.ts` (inertness across the scheduled handler, every admin route and public reads in `mock` and `none`; selected-mode fail-closed with zero limiter, transport and global `fetch` calls; the guarded binding in both phases); `test/routes/status-authority.test.ts`; `test/logging/logger-redaction.test.ts`. The dormancy tests are rewritten from absent-lists to an **exact runtime import allow-list**: `src/sync/coordinated/composition.ts` is the only module outside the two packages that imports either, through each package index. |
| Negative controls | Decision pack §12 controls 1, 3, 4, 6 and 7. Each was applied alone, recorded by SHA-256 and restored byte for byte:<br>1. Mode check always true: 7 runtime tests failed.<br>3. Client over the raw limiter: 2 composition tests failed.<br>4. Client over the runtime `fetch`, ignoring the injected transport: 3 composition tests failed.<br>6. The general command surface handed to the runtime: 2 guarded-binding tests failed at runtime, and `tsc` refused it without a cast.<br>7. An OpenF1 port registered, or a provisional bound passed: the one-port test failed in each case. |
| Bundle | The Wrangler dry-run `index.js` is `d71ac763b8d5163435492e5875fe845c24b23b2a7fdc4c27a575944618fc0b78` (602,008 bytes) for default, staging and production. The `f2f7b79` baseline, built from a clean copy, is `3761cc0c…ad3b` (358,009 bytes). The growth is expected, because the composition is now reachable. Roughly: the Jolpica package 74 KB, the coordination package 65 KB, curated content JSON 70 KB, the mapping registry 15 KB, and the coordinated runtime and pacer a few KB. Only the committed `mock` and `none` paths run, and they make no provider request. |
| Provider and Cloudflare access | **None.** Every test uses in-memory transports, limiters and sequencers. |
| **Still open** | **G5** (event-aware planner) and **G9** (reconciliation ledger, lease, observation and outcome commits, publishability). **Round coherence** and protection against an **empty standings table replacing a non-empty one** (A3.5). **Attribution** (O-9, PR-D). The **no-change gate** (O-12). Activation decisions **O-3 to O-16**. Provisioning of any ledger namespace, the staging mode change, the cron change and every deployment. |

### 14.0.30 Phase 9B reconciliation ledger storage foundation (C1) - dormant

> **Superseded in part 2026-10-21 (§14.0.61, ADR 0028 D5):** the check-index and consecutive-confirmation bounds are 0-25, not 0-17; schema version 1 is refined in place (no ledger exists in any environment).

Implemented on **2026-09-27** as PR-C1 of the runtime activation slicing, under
owner decision **O-6**. O-6 approves one global SQLite-backed
`ReconciliationLedger` Durable Object, intended to be addressed by the stable
name `reconciliation` when it is eventually bound. Its transactional storage
must support the global backlog limit and per-season leases. **O-6 approves no
binding, migration, provisioning or deployment**, and this change makes none.
It is the storage and protocol a later G9 implementation needs, and nothing
more. **G9 and G5 are not complete.**

| Item | Status |
|---|---|
| Record model | `src/sync/coordinated/ledger/model.ts`, schema version 1. Five closed record kinds: `classification:{season}:{round}` (the race classification resource, with the §10.4.1 fields of decision-pack §6.4), `season:{season}` (refresh state for the five season-level resources and `publicationDueAt`), `backlog:{season}:{round}` (at most one operator-review entry per classification resource, naming its staged revision), `published:{season}` (the release the published-revision cache came from) and `lease:{season}`. Each value is a bounded identifier, a canonical UTC instant (`toISOString` spelling), a bounded safe integer, a closed state or a `sha256:` revision hash. No record can hold a provider response, a normalized payload, a name, a URL, a header or a credential. The records have no source field; the ledger is source-neutral. Fields that depend on open decisions, namely `lastOrderingInput` (O-13) and `lastPublication` (O-12), are **not** modelled. They are refused as unknown keys and would arrive with a schema-version bump. *(Refined in place on 2026-09-27 by §14.0.31, before any record was stored: `contentRevision` on classification records and `calendarAnchors` on season records.)* |
| Validation | `records.ts` (stored values and requests) and `wire-decoders.ts` (the object's answers). Every decoder is closed. It requires exactly the model's keys, and it refuses an unknown key, a wrong schema version, a non-canonical instant, a non-hash revision, an out-of-bound counter or round (rounds 1-100, check index 0-17, confirmations 0-17, unstable sightings 0-3), unsorted or duplicate markers, and a candidate revision without its first-seen instant, or the reverse. Stored state is decoded on every read. A stored value that fails, or that sits under a key it does not belong to, is `state-corrupt` and is never acted on. |
| Leases and fencing | `acquireLease(season)` grants a lease when no valid lease is held. It hands out the next fencing token, and the fence only ever grows: a released lease keeps its fence, so a fence is never issued twice. The lease lasts `LEASE_TTL_MS`, 10 minutes, on the object's own clock. The acquisition answers the season's state in the same transaction. Every write, and every release, presents `{season, fence}`. A token that is released or never issued is refused as `lease-not-held`. A token older than the current fence is refused as `lease-superseded`. An expired token is refused as `lease-expired`, including for a release: an expired lease already admits the next acquisition, and its snapshot state stays `expired`. Refused tokens can commit neither an observation write nor a published-revision reconciliation, and cannot release. A fence at `Number.MAX_SAFE_INTEGER` is refused as `fence-exhausted`. Seasons never share a lease. |
| Conditional updates | `commit` carries an optional season-record write, up to 100 classification writes, and backlog insertions and removals. Each record write names the storage version it read, and `0` means "must not exist". A stale version is refused as `version-conflict`, so no caller can overwrite a newer record. The checks run in a fixed order: lease, versions, the published-revision rule, the revision history, then the backlog. The first failure refuses the whole request. A refusal is raised inside the storage transaction, so every write the operation had made is discarded: **a failed transaction changes no record**. A storage exception mid-commit also rolls everything back. It surfaces as `unavailable` in process, and as `uncertain` through the Durable Object client, whose answer may have been lost after the commit. |
| Backlog capacity | `BACKLOG_CAPACITY = 60`, global across seasons. It counts **classification resources**, one entry at most each (ADR 0020 §4). A competing correction is held on the record's own slot, never as a second entry, so one resource cannot take more than one slot. The count is taken inside the commit's own transaction. An insertion that would exceed it is refused as `backlog-capacity-exceeded`, together with every other write in the same request. There is no eviction and no age-based deletion. Capacity is released only by an explicit removal of an existing entry, which is fenced by that season's lease. A second entry for a resource that has one is refused as `backlog-duplicate`, whatever revision it names. Within one request, two backlog changes for the same resource are refused as `duplicate-record`. A removal must name the entry's own revision, otherwise it is `backlog-entry-missing`. Entries for a round with no classification record are refused as `backlog-orphan`. Storage holding more than 60 entries is `state-corrupt`. Who inserts and who disposes is not implemented. |
| Revision history | `SUPERSEDED_REVISION_CAPACITY = 16` per classification resource. The history is append-only: the stored list must survive as the new list's prefix. An insertion beyond 16 is refused as `revision-history-capacity`. A FIFO eviction, a reorder, a drop or a replacement is refused as `revision-history-rewrite`. A revision is therefore never forgotten and then applied again (ADR 0020 D2.2). While a revision is in the history, the candidate, staged and competing slots may not hold it: `superseded-revision-reapplied`. |
| Published-revision cache | `publishedRevision` is a cache of the authoritative release, and the ledger is never a second publication authority. An ordinary commit can neither set nor change it, even on a first write: `published-revision-not-reconciled`. Only `reconcilePublishedRevisions({lease, activeVersion, revisions})` writes it. Every classification record of the season takes the release's revision for its round, or `null` when the release does not classify that round. The call never refuses the authority's value, including a revision the ledger has superseded, as after a rollback. It records `{activeVersion, reconciledAt}` under `published:{season}` and reports the classified rounds the ledger holds no record for, rather than inventing them. Reading the authoritative release is the later caller's job. |
| Durable Object and client | `ReconciliationLedger` (`durable-object.ts`) uses the classic `fetch` interface and the closed commands `read-season`, `acquire-lease`, `release-lease`, `commit` and `reconcile-published`. It runs over `transactionSync` and `storage.kv` through the existing SQLite host adapter, with no `blockConcurrencyWhile`. A storage failure answers `{error: 'ledger-unavailable'}` with status 500, and the raw error never crosses. `DurableObjectReconciliationLedger` always addresses `idFromName('reconciliation')`. It decodes every answer as strictly as storage, and it treats a snapshot of another season, or one carrying a value outside the model, as undecodable. For reads, acquisitions and releases that means `unavailable`; for commits and reconciliations, `uncertain`. `LocalReconciliationLedger` drives the store in process. |
| Seam | `ReconciliationLedgerPort` in `ledger-port.ts` now declares the five storage operations. Both implementations satisfy it. `resolveReconciliationLedger()` still answers `null`. It reads no binding and no test hook, and none exists: `Env` has no ledger field. The composition's `ledger-unbound` gate is unchanged. *(Superseded in part on 2026-10-06 by §14.0.43: the resolver reads an optional `RECONCILIATION_LEDGER` `Env` field, which no environment binds.)* |
| Export, not registration | `src/index.ts` exports `ReconciliationLedger` by name. **No `wrangler.toml` change.** Wrangler uploads a Durable Object class's lifecycle only from a declared `[exports.<Class>]` entry, or from a migration (`resolveDoLifecyclePayload` in Wrangler 4.112). This change declares neither, and no binding, so the export provisions nothing. The staging dry-run lists only the two existing Durable Object bindings, and the generated `wrangler types` declarations name no ledger binding in any environment. **What eventual binding requires, and none of it is done or approved here:** a top-level `[exports.ReconciliationLedger]` entry with `type = "durable-object"` and `storage = "sqlite"`. That entry alone would create the class at the next deployment, even with no binding. It also requires a per-environment `[[env.<name>.durable_objects.bindings]]` entry, a `RECONCILIATION_LEDGER` `Env` field and a resolver that reads it. Every one of those is a separately authorized, cutover-sensitive deployment change (staging runbook §6). *(Superseded in part on 2026-10-06 by §14.0.43: the `Env` field and the resolver now exist, authorized as code only. The `[exports]` entry and the bindings stay open, each a separately authorized, cutover-sensitive change.)* *(Superseded in part on 2026-10-07 by §14.0.44: the class is registered in a staging-only `exports` table, not a top-level entry, and the binding is declared for staging only. Both are committed, not deployed.)* |
| Unchanged behaviour | Staging stays `mock`, production `none`, the cron stays `17 3 * * *`, and no committed environment selects `coordinated`. The five Jolpica ports and the PR-B composition are unchanged. The scheduled handler and `POST /internal/admin/sync/full` still stop at `ledger-unbound`, with zero limiter reservations, zero transport and global `fetch` calls, and zero publication writes (no `prepare`, `finalize` or storage write). That holds even when the environment carries a ledger-shaped namespace under `RECONCILIATION_LEDGER` or `__RECONCILIATION_LEDGER`, which nothing reads. `mock` and `none` never reach the composition. |
| Proof | New tests under `test/sync/coordinated/ledger/`, 120 in total. `schema.test.ts`: closed records, out-of-bound values, capacity, request duplicates and bounds, corrupt stored state, and storage unchanged byte for byte on every refusal. `lease.test.ts`: acquisition, contention, expiry at the millisecond, a refused release after expiry, stale, released and never-issued tokens for commits, reconciliations and releases, fence exhaustion, a corrupt lease, and restart. `commit.test.ts`: create and advance, stale versions, lost updates, all-or-nothing on a late conflict, a mid-commit storage failure, an invalid clock, the history rules, the published-revision rule, restart, and the stored key set. `backlog.test.ts`: the cross-season cap, a crossing batch, no eviction, no ageing, removal, one entry per resource whatever the revision, duplicate, missing, wrong-revision and orphan entries, and over-capacity corruption. `reconciliation.test.ts`: authority-follows, including after a rollback, unrecorded rounds, and malformed releases. `durable-object.test.ts`: the global name, the whole protocol, an object restart over the same storage, malformed calls, the storage-failure answer, and the client's fail-closed mapping. `dormancy.test.ts`: the export exists, and no declaration, environment field, hook or outside construction does. `test/sync/coordinated-runtime.test.ts` gains the entry-point assertion above. `composition.test.ts` and `run.test.ts` now compose over a real in-memory ledger instead of a brand-only value, and the run test asserts that composing takes no lease and writes nothing. |
| Negative controls | Each was applied alone to `store.ts` (base SHA-256 `ebe0a0ca274cbdd56b333d3ff610137697f61b2e0e4e3bcc37d91d3833a6ae3d`), recorded, and restored byte for byte:<br>1. **Lease fencing removed** (the two fence comparisons in `tokenMismatch`), SHA-256 `48acf34f…8b1c`: 3 tests failed. These were the stale holder after a newer fence, the never-issued token, and the Durable Object restart's stale-token commit.<br>2. **Backlog enforcement removed** (the capacity check), `90171612…4d8b`: 3 tests failed. These were the sixty-first cross-season insertion, the crossing batch, and no-eviction.<br>3. **Version check removed**, `e49ed241…233a`: 3 tests failed. These were the stale-version and create-over-existing table, the lost-update test, and all-or-nothing on a late conflict. |
| Bundle | The Wrangler dry-run `index.js` is `73ad3163acc1f9e49add0d72ef4d3d7e0c5a233032f40232d9b1b54a2e2e6c81` (634,830 bytes) for default, staging and production. The `03b19d2` baseline, built from a clean copy, is `d71ac763…0b78` (602,008 bytes), as §14.0.29 recorded. The 32,822-byte growth is the exported class and the modules it reaches: the store, the decoders and the client. |
| Review correction | Codex raised two P2 findings on PR #52, and both were valid. First, the backlog was keyed by revision, which let one resource take several slots. It is now one entry per `(season, round)`. Second, an expired token could still release its lease. Release now runs the same fence and expiry check as every write. The negative controls and the bundle above were re-measured after the correction. |
| Provider and Cloudflare access | **None.** No provider or Cloudflare contact, no namespace, no credential read and no device. Every test uses in-memory hosts, namespaces and clocks. |
| **Still open** | **G9 reconciliation**: the §10.4.1 observation transitions and D2.1-D2.9, corroboration, settling, the typed events and monitoring, the operator disposition path, and the observation and outcome orchestration of decision-pack §6.6. **G5 planning**: the due-work planner. **Owner decisions O-3, O-4, O-5, O-7, O-9 and O-12 to O-16**, including the no-change publication gate (O-12) and ordering input (O-13). **Round coherence** and **empty-standings replacement** (ADR 0023 A3.5), and **attribution**. Also open: any binding, migration, provisioning or deployment of the ledger, and the staging mode and cron changes. Those belong to PR-C2 and later, separately authorized steps. *(Superseded in part on 2026-09-27 by §14.0.31: the §10.4.1 transitions, corroboration, settling, the typed events and the due-work planner now exist as dormant pure policy, under O-3, O-4, O-5(a) and O-7. The rest of this row stays open.)* |

### 14.0.31 Phase 9B reconciliation policy and due-work planner (C2) - implemented, not connected

> **Superseded in part 2026-10-21 (§14.0.61, ADR 0028 D5):** the race cadence below (+5/+9/+15/+24 h, 17 slots, `anchor + 5 h` eligibility, settling from slot 4, ceiling slot 17) is replaced. The first check is the first tick at or after race start + 1 h 30 min; hourly through + 10 h 30 min while no result is accepted or a change is pending; then + 15 h, + 24 h and days 2-14 (25 slots, settling from slot 12, ceiling slot 25). An accepted result takes slots 5, 9 and 11-25. The rest of this record stands.

Implemented on **2026-09-27** as PR-C2 of the runtime activation slicing. It
builds on the C1 ledger (§14.0.30) and runs under owner decisions **O-3, O-4,
O-5(a)** and **O-7 as a planning target only**. It holds the §10.4.1 state
machine and the G5 due-work planner as **pure, deterministic functions**. The
clock is always an explicit input. Nothing connects them to the Worker: they
are not imported by any runtime module, the ledger is still unbound, and every
coordinated run still stops at `ledger-unbound`. **G5 and G9 are not
complete.** The ADR 0020 C2 note maps the work to D2.1-D2.9 and I1-I5.

| Item | Status |
|---|---|
| Owner decisions | **O-3**: a publication run rereads every round with an accepted classification, plus every check due now. There is no carry-over. The cost against the three-request model is in Provider Evaluation §11.1: a race check is `6 + k + d` requests, 22 at `k = 15`, up to 92 on a dense day and at most 29 per run for 23 rounds. **O-4**: race classifications carry D2.1 and the §10.4.1 machine; the five season-level resources are refresh resources, idempotent with overwrite events and no settling. **O-5(a)**: any pending, staged, locked, superseded or unaccepted selected round withholds the whole season candidate, with no substitution. A persistently rejected correction may therefore keep the season frozen until a separate correction mechanism exists. **O-7**: hourly at minute 17 is the eventual cadence. The committed `17 3 * * *` is unchanged, and the planner does not depend on the cron. |
| Package | `src/sync/coordinated/policy/`. `cadence.ts` holds the slots (+5/+9/+15/+24 h, then days 2-14, slot 17 at `anchor + 14 d`), missed-slot collapse, `anchor + 5 h` eligibility, the Jolpica anchor (`date-time`, or `date-eod` at 23:59:59 UTC) and the refresh intervals. `classification.ts` holds the §10.4.1 transitions. `refresh.ts` holds the season-level transitions. `publishability.ts` holds the O-5(a) decision. `planner.ts` holds G5. `observations.ts` turns one run's outcomes into one C1 `LedgerCommitRequest`, plus the decision. `events.ts` holds the closed event set. Imports are limited to `../ledger/model` and the package's own modules. No clock, network, Cloudflare, environment, publication or provider module is reached; a source-scan test pins this. |
| Transitions | Evaluated in the §10.4.1 order: backlog hold, then T0, T5, T1, then the unsettled (T2-T4) or settled (T8-T10) branch. A **cadence** check consumes a slot and is the only check that confirms, corroborates or settles an unsettled record. A **reread** is the O-3 read of an accepted round with no slot due. On a settled record it is the slow path (T8, T9 staged, T10); on an unsettled one it changes no review state. A **manual** check (O-8) may make a first write with zero confirmations, and nothing else on the review axis. The settling predicate needs three confirmations from slot 4 with nothing pending. The ceiling at slot 17 settles on deadline and stages any pending revision, flagged uncorroborated. A round never reconciled by then is abandoned and flagged. A failed check changes no review field, and still consumes its slot. A deferred check records only `limiterDeferralUntil`. A cancelled check changes nothing. A staged or locked record is never transitioned. |
| Refresh resources | The calendar every 6 h. Circuits and participants every 7 d, and their due time makes a publication run. Standings daily from the first race to the final race's ceiling, weekly otherwise. A changed revision in an observation run sets `publicationDueAt`, so the next tick publishes. A scheduled publication run clears it. A manual run moves no due time. A calendar observation replaces `calendarAnchors`. |
| Planner | `planRun({now, snapshot, trigger})` answers `nothing-due` (`no-work` or `limiter-deferred`, with zero requests), `observation`, or `publication`. With no observed calendar, it answers a bootstrap calendar observation: at once for a manual run, and for a scheduled run once the calendar's due time has come, so a failed bootstrap waits its six hours. An observation run requests only the due calendar and standings and never publishes. A publication run requests the five season-level resources (six requests) plus one race classification per selected round. The rounds are every accepted round (reread) and every round with a slot due (one collapsed current check, with no catch-up burst). No round is ever planned before `anchor + 5 h`. A manual run selects every eligible round, consumes no slot, ignores the recorded deferral (the limiter still decides) and cannot name a round. The planned resources are structurally coordinator resources, and a test checks each with `isCoordinatedResource`. |
| Events | 26 closed categories: `classification.*` and `refresh.*`. Nine map to the §10.4.1 event names; the table is in `events.ts`. An event carries only its category. `countPolicyEvents` gives bounded log fields. D2.7 (`overwrite`) and D2.8 (`staged-correction`) are distinct. |
| Schema refinement | Schema version 1 was refined in place, because no record was ever stored anywhere. `ClassificationRecord.contentRevision` is the accepted revision, kept apart from the authority cache `publishedRevision`. `SeasonRecord.calendarAnchors` is `null`, or up to 100 `{round, anchor, anchorKind}` entries with strictly ascending rounds. The decoders refuse extra keys, disorder, duplicates and provider date strings. The store now also refuses a superseded `contentRevision` (`superseded-revision-reapplied`). *(This refines the §14.0.30 record-model row.)* |
| Implementation choices | These are not owner decisions: (1) only cadence checks are reconciliation checks on an unsettled record; (2) every publication-run reread of a settled record is a slow-path check, which subsumes the weekly sweep; (3) T5 also discards a pending revision; (4) the ceiling is a time rule, firing at slot 17 whatever that check returned but never on a deferred or cancelled one; (5) a manual first result for an abandoned round settles on deadline at once; (6) at backlog capacity, or with a full revision history, the revision stays pending and is retried at the next read; (7) any unexpired classification deferral withholds scheduled planning, and a deferred season-level request records nothing; (8) a round's record anchor governs once recorded; (9) where the backlog has room for fewer corrections than a run stages, rounds take it in ascending order. |
| Proof | 113 new tests in `test/sync/coordinated/policy/`, and 9 new ledger schema and store cases. `cadence.test.ts` covers offsets, collapse, eligibility and anchors. `transitions.test.ts` covers the state-machine table T0-T10 and T6, deferral, cancellation, the predicate, the ceiling, abandonment, backlog capacity, history capacity, backlog hold, manual limits and D2.4. `planner.test.ts` covers bootstrap, no-work ticks, observation and publication runs, dense offsets, collapse, daily termination, full backfill of 16 of 23 rounds, future-round exclusion, limiter deferral, manual force and determinism over frozen inputs. `invariants.test.ts` shows I1-I5 individually over the real store on hourly ticks, plus failure non-transition end to end. `observations.test.ts` covers failure and cancellation withholding the season, the backlog cap at 59 and 60 across seasons, stale revisions under backfill, the observation-to-publication handoff, full backfill from an empty ledger, a manual run moving no due time, and closed events. `dormancy.test.ts` checks that nothing imports the policy and that it reaches no global. Suite: 4,163 tests in 180 files, all passing. |
| Negative controls | Each was applied alone, run against the policy tests, and restored byte for byte (SHA-256 checked). Base `classification.ts` `11de068f…b2fd`; base `planner.ts` `6a064447…ba3c` (after the review correction).<br>1. **Corroboration removed**: T2 applies at the first sighting, `9e207477…6896`. 8 tests failed: T2, the four unsettled I1 cases, the T5 run break, the ceiling staging and the pending revision surviving a failure.<br>2. **Settled correction applied instead of staged**: T9 calls the T3 apply, `37b5c695…e4b6`. 5 tests failed: T9, backlog capacity (twice through the store, once pure) and I4.<br>3. **A failed check resets the confirmation count**: `c2e6d204…992d`. 2 tests failed: the T6 table and the end-to-end settlement after a failure.<br>4. **Future-round eligibility removed** from the planner: `dbca9a93…2069`. 2 tests failed: the `+5 h` boundary and manual force. |
| Bundle | The Wrangler dry-run `index.js` is `029b48b19bc6352f4d177745c8630c38970fb4e5ddf97422d5905bda017ef29a` (635,916 bytes) for default, staging and production. The `78ca7d9` baseline is `73ad3163…6c81` (634,830 bytes), as §14.0.30 recorded, re-measured here. The 1,086-byte growth is only the refined decoders and the store check; a diff of the two bundles shows nothing else. **No policy or planner code is in the bundle.** The staging dry-run lists the same two Durable Object bindings. |
| Unchanged behaviour | `wrangler.toml`, bindings, provider modes (staging `mock`, production `none`), the cron (`17 3 * * *`), OpenAPI, Flutter and content are unchanged. `resolveReconciliationLedger()` answers `null`. Scheduled and manual coordinated runs stop at `ledger-unbound`, with zero provider requests and zero publication writes. |
| Review correction | Codex raised one P2 finding on PR #53, and it was valid. A scheduled bootstrap ignored the six-hour calendar due time that a failed bootstrap records, so an hourly cron would have asked again on every tick during an outage. A scheduled bootstrap now answers `nothing-due` until that due time; a manual run is still immediate. Two new tests cover it, a planner case and an hourly failing-bootstrap simulation that makes 4 requests in 24 ticks. Both fail with the guard removed (`d592bb20…31f6`). The bundle is unchanged, because the policy is not bundled. |
| Provider and Cloudflare access | **None.** No provider or Cloudflare contact, no credential and no device. Every test uses in-memory hosts, synthetic clocks and scripted outcomes. |
| **Still open** | These are prerequisites for any provider-backed run: the runtime observation and outcome orchestration (decision pack §6.6), including re-setting `publicationDueAt` after a transient publication failure; the **no-change publication gate** (O-12); the **ordering input** (O-13) and source ordering; **round coherence** and **empty-standings replacement** (ADR 0023 A3.5); **attribution**; operator verification, T12 disposition and the capacity alert; publication of `sourceObservedAt`; owner decisions **O-9 and O-12 to O-16**; and every binding, migration, provisioning, cron and staging-mode change. *(Superseded in part on 2026-09-28 by §14.0.34: the observation half of the §6.6 orchestration now exists, injected and not connected. The outcome half, publication and every other item here stay open.)* |

### 14.0.32 Phase 9B minimum Jolpica attribution surfaces - implemented, source dormant

Implemented on **2026-09-28** as PR-D of the runtime activation slicing
([ADR 0019](../adr/0019-formula-one-provider-legal-gate.md) decision 5;
Provider Evaluation §7.6.2 and §7.6.4). It prepares the **minimum** attribution
surfaces that owner decision **O-9** refers to. It does not take O-9.

| Item | Status |
|---|---|
| Attribution record | `content/attribution/data-sources.json` (`kind: data-source-attribution`), schema `content/schemas/data-source-attribution.schema.json`. One entry: **Jolpica F1**, with links to the project, its `TERMS.md` and CC BY-NC-SA 4.0, the full licence title, status **`dormant`**, Jolpica's own warranty-disclaimer notice, and explicit `null` copyright notice and creator designation. OpenF1 is not listed, because no OpenF1 adapter exists. Explanatory copy is localized in the app; the source's own values are shown as published. |
| Version | `version: "data-sources-v1"` identifies the exact content of `sources`: every entry, every field, in order, key order ignored. `npm run validate:content` checks it against the append-only `ISSUED_ATTRIBUTION_VERSIONS` digest table (`services/edge-api/scripts/lib/attribution-rules.mjs`). Changed content under an issued version, an unissued version and a duplicated licensor all fail. It is the value intended for a later `SeasonSnapshotMetadata.attributionVersion`; **nothing publishes it yet**, and the mock provider's `attributionVersion` (`'1'`) is unrelated. |
| App | The Acknowledgements screen gains a **Data sources** section between *Data* and *Images*, rendered from the bundled record (`pubspec.yaml` bundles the file itself). Per source: the name; the status (dormant: *"Not connected yet. GridView does not currently retrieve data from this source automatically."*); the modification notice; the licence notice; a non-endorsement notice; any supplied notice; and rows opening the project, the terms and the licence through the existing https allow-list. The existing unofficial notice stays at the top. The record is parsed strictly, and an unreadable record shows *"Data source details could not be loaded."*, never "no sources". English and Spanish copy. |
| API documentation | OpenAPI `info.description` gains **Data sources and licensing**: the Jolpica F1 credit, links, licence and modification notice; no exclusive ownership claimed and no restriction beyond the licence; the current dormant state; GridView's own code and this document kept apart from the data notice; service controls kept apart from the licence; the unofficial notice; and the attribution version. "GridView-owned snapshots" became "snapshots, assembled and published by GridView", and `info.license` changed from `Proprietary` to a per-material pointer. **No response schema changed, and no per-record provenance was added.** `docs/api/README.md` and `redocly.yaml` explain the choice. |
| Tests | Flutter: the provider-name ban in `settings_widget_test.dart` became four attribution tests (dormant rendering and the absence of any served-data claim; exact links opened; active status and supplied notices; the unreadable-record state), `data_source_attribution_test.dart` covers the shipped record and strict parsing, and the semantics order now includes the section. Edge: `test/scripts/attribution-rules.test.mjs` covers the version rule, and `test/contract/api-licensing-notice.test.ts` checks the OpenAPI notice against the record and refuses blanket ownership wording. The OpenAPI provider-neutrality check now applies to everything except the `info.description` notice, which ADR 0019 requires to name the source. Media tests scroll to the credits, which now follow the new section. |
| Goldens | The new section pushes the media credits below the fold, which made `settings_acknowledgements_empty` and `settings_acknowledgements_populated` render identically. Both now scroll to the credit state they are named for, as `acknowledgements_with_credits` does, and the new `settings_acknowledgements_sources` covers the section as the screen opens. All four were rendered on Linux by the canonical-goldens workflow, not on Windows. |
| Provider and Cloudflare access | **None.** Jolpica's `TERMS.md` (last updated 27 August 2025, unchanged) and the CC BY-NC-SA 4.0 deed were read as documentation. No Jolpica API request, no Cloudflare contact, no deployment. `wrangler.toml`, provider modes (staging `mock`, production `none`), the cron (`17 3 * * *`) and `resolveReconciliationLedger()` (`null`) are unchanged. |
| Limits | This prepares the minimum surfaces. It is **not** a legal conclusion about commercial use (monetisation still reopens ADR 0019), it does **not** complete the Provider Evaluation §15.3 licence-compliance sweep or the production licensing review, and it does **not** authorize staging activation. |
| **Still open** | **O-9**: whether these surfaces are sufficient before the first staging provider run needs an explicit owner decision, and moving Jolpica to `active` belongs to that activation step. **Round coherence** and **empty-standings replacement** (ADR 0023 A3.5; since decided and implemented dormant, with a staging predecessor precondition, §14.0.33), the no-change gate (O-12), ordering input (O-13), the runtime orchestration, O-12 to O-16, and every binding, provisioning, cron and staging-mode change. OpenF1 attribution is added with any OpenF1 adapter. |

### 14.0.33 Phase 9B standings round coherence - implemented, dormant

Implemented on **2026-09-28** under
[ADR 0023 amendment A3.5](../adr/0023-multi-source-provider-coordination.md).
It closes the round-coherence question the standings port left open
(§14.0.28). The empty-replacement question is answered by that rule together
with the existing D14 guard, under a condition that a separate staging gate
must verify.

| Item | Status |
|---|---|
| Rule | A candidate season may include driver and constructor standings only when **both** tables describe the latest selected, classified race round: the latest round with a selected `final` or `provisional` race classification, always a Jolpica one (any other is already withheld as `result-entry-span`). With such a round, both tables must have rows and be bound to exactly it. With none, both must be empty with no stated round. Anything else withholds the whole candidate as the new assembly gap **`standings-round-incoherent`** (no missing resources, no relations): a table ahead or behind, two tables that disagree, rows with no round, an empty table after a race, or rows or a stated round before any race. Nothing is dropped, trimmed, substituted or partially published. The check runs after the missing-classification, non-Jolpica and span-derivation checks and before the reference preflight. |
| Deliberate delay | Standings that already reflect a sprint or a later race are withheld until the matching race classification is selected, then publish unchanged. No lag is tolerated: tolerance would break the empty-replacement argument below. |
| Internal round | `JolpicaStandingsPort` now returns the round it validates (S-2) instead of dropping it. The `driver-standings` and `constructor-standings` coordinated payloads carry `round: number \| null` (`CoordinatedStandingsRound`). For rows it is the list round; for the S-9 empty answer it is the table's round as stated, or `null` when absent. The payload contract admits `null` or a positive safe integer. `assembleSeasonSource` reads it and publishes the standings without it. **`DriverStanding`, `ConstructorStanding`, snapshots, OpenAPI and Flutter are unchanged**, and no public round is derived. |
| Pre-season shape | **Unobserved.** The only preserved standings capture is bound to round 15 (§8.12), and no preserved capture of any resource contains an empty table. The decoder keeps the unverified S-9 shape (the table round absent, or a strict positive integer). Assembly admits pre-season tables only when both are empty and state no round, so a real pre-season response that states a round would be withheld until round 1's race is classified. That fails closed and needs evidence and an owner decision to change. |
| Empty replacement | No independent predecessor-standings guard. A coherent candidate with empty standings has no classified race round, so D14 refuses it as `guard-round-coverage-regression` against any predecessor with a classified round. This holds **only when the authoritative predecessor is itself coherent**: its standings non-empty exactly when it has a classified race round. A predecessor with standings but no classified round, such as a seeded or mock-derived release, would let an empty candidate pass D14 vacuously. |
| Staging precondition | **Required before any staging activation; not implemented here.** A separate read-only operational gate must verify the active release's classified race rounds and both standings tables. Both tables must be present, and non-empty exactly when a classified round exists. The release carries no standings round, so the gate cannot recover the round a published table was bound to. If the gate fails or cannot read the release, activation stops for an owner decision. An unknown predecessor is never treated as empty. *(Since 2026-09-29: implemented, read-only and never run, §14.0.36.)* |
| Tests | New `test/providers/coordination/standings-round-coherence.test.ts` (31 tests) runs the real coordinator and assembly. It covers equal rounds; each table ahead and behind; both tables off by the same amount; disagreement across the horizon; rows with no round; empty tables after a race; pre-season empty tables; pre-season rows or stated rounds; withheld standings publishing once the matching race arrives; and the multi-constructor `constructorId: null` row carried unchanged. Over both sequencer transports it also checks two cases, each leaving the active release intact: an incoherent candidate never reaches `publishGuarded`, and a coherent pre-season candidate is refused by D14. The adapter suite (118) now checks that the round is carried, including an absent round carried as `null`. `payload-contract.test.ts` gains 9 tests for the round's contract rule, and seven existing fixtures gained the internal round. |
| Negative controls | Each was a one-line mutation, run against the new and adapter suites and then restored. All were caught. Failing tests per control: guard removed 26; driver half removed 12; round ignored once a race is classified 17; one round of lag tolerated 3; constructor table unchecked 6; stated pre-season round tolerated 2; empty table after a race tolerated 4; port dropping the round 1. |
| Unchanged | The Jolpica decoder's acceptance rules, the normalizer and the Lawson two-constructor rule (S-3); D14-D16; bindings, provider modes (staging `mock`, production `none`), the cron, attribution status (`dormant`), runtime orchestration and deployment configuration. |
| Bundle | Coordination is bundled but dormant (§14.0.29), so the Wrangler dry-run `index.js` changes from `029b48b1…f29a` (635,916 B) at `46f7bdc` to `4f732126…db9f` (637,277 B), identical for default, staging and production. |
| Provider and Cloudflare access | **None.** No Jolpica request and no operational endpoint call. |
| **Still open** | The staging predecessor gate above, **O-9**, the runtime orchestration, O-12 to O-16, and every binding, provisioning, cron and staging-mode change. Runtime activation is **not** authorized. A table that loses its last row with `total` lowered to match is still undetectable (A3.5). |

### 14.0.34 Phase 9B coordinated observation orchestration (C3) - implemented, injected, not connected

Implemented on **2026-09-28** as PR-C3 of the runtime activation slicing. It is
the **observation half** of decision pack §6.6 (steps 1 to 5), built on the C1
ledger (§14.0.30) and the C2 policy and planner (§14.0.31). It makes no owner
decision, and **it does not publish**. **G5 and G9 are not complete.** The
ADR 0020 C3 note records the design and the boundary.

| Item | Status |
|---|---|
| Package | `src/sync/coordinated/observation/`. `observe.ts` holds the run (`observeCoordinatedSeason`). `published.ts` reads the authority and its release's classification revisions. `outcomes.ts` maps a coordination run onto C2 outcomes. `revisions.ts` holds the revision and anchor rules. Nothing outside the package imports it, and `runCoordinatedSync` is unchanged. |
| One run | The run is composed through the existing gate. It then acquires the fenced season lease; a held lease answers `run-in-progress` with no authority read and no request. It reads the sequencer authority and proceeds only if the season is active and authoritative. It recomputes the active release's `grand-prix:{round}:results` revisions by the D14-D16 predecessor read and reconciles them into `publishedRevision`. Then `planRun` decides, and nothing due sends nothing. The run makes one `coordinate()` call through the composition's single routing port, hardened client, pacer and limiter, then `recordRunObservations`, then one conditional commit under the lease. The lease is released on every path after acquisition. |
| Revisions | Classification: `snapshotRevision` of the would-be `grand-prix:{round}:results` document at the generator's schema version 1, pinned equal to the revisions of a generated set and of the active release. Refresh resources: SHA-256 over `gv-observation/1` and the canonical JSON of the whole normalized payload. Keys are sorted by UTF-8 bytes, arrays keep their order, and non-JSON values are refused. Calendar anchors: each race session's UTC start, with a distinct round per event within the season. |
| Failure accounting | Selected candidate: `observed`. A request that was sent and failed (upstream error, timeout, `429`, invalid payload, unresolved identity): `failed`. It records the attempt and consumes a cadence slot, and it never accepts a revision or resets a confirmation (T6). A limiter deferral, including one that interrupts the participants pair: `deferred`. It records only `limiterDeferralUntil` and consumes no slot. A cancelled request, an unavailable limiter or a request never reached: `not-attempted`, recording nothing. |
| Fail closed | Each of these commits no observation and publishes nothing, and the lease is released: a lease expired before coordination (zero requests) or during the run (`lease-expired`, `lease-superseded`); an authority that throws, is unavailable or is not authoritative; an unreadable or invalid release; a refused reconciliation; a rejected plan, a violated invariant, an adapter error, a malformed answer or a missing resource; a selected payload that cannot be hashed or anchored; a refused, unavailable or uncertain commit. The next clean run repeats exactly the failed run's requests. |
| Events and logs | One `sync.coordinated.observation` line per run. It carries the closed status and stage, the failure category, the ledger's rejection reason, the provider request count, the plan kind and `reconciliationEvents`, a count per fixed policy event category. `LogEvent` gained four optional fields. No revision, round, instant, provider identity, URL or payload is logged; a test scans the serialized lines. |
| C2 transitions exercised through real requests (injected tests) | Calendar bootstrap; refresh first observation, unchanged, deferred and not attempted; the publication-run clearing of `publicationDueAt`; T0 (first write), T1 (confirmation), T2 (pending), T3 (corroborated overwrite), the settling predicate at `+24h`, T4 (pending replaced), T5 (superseded rejected), T6 (failed check), T8 (a late sighting on a settled round), T9 (staged correction and backlog insertion), an O-3 reread of an unsettled round applying nothing, a manual run moving no due time and counting no confirmation (O-8), limiter deferral and the `limiter-deferred` nothing-due tick, cancellation, and missed-slot collapse. The 14-day ceiling, abandonment, backlog capacity, history capacity and T10 are covered by the C2 policy tests only. |
| Tests | 71 new tests in `test/sync/coordinated/observation/`, run with a local transport over the synthetic Jolpica envelopes, a scripted limiter, the real C1 store, the real composition and the real local sequencer. A fresh ledger client is used per run, so every run restarts from committed state. The files: `observe.test.ts` (16 cases pinning the exact requests, reservations and changed record fields), `fail-closed.test.ts` (16), `defects.test.ts` (7, altering only the real coordinator's report), `outcomes.test.ts` (20, the mapping table), `revisions.test.ts` (8) and `dormancy.test.ts` (4). `fetch` is stubbed to fail in each run file, and `publishGuarded` is a spy that is never called. Full suite: 4,291 tests in 189 files (`npm test`), with typecheck, lint and `npm run validate` passing. The local format check flags only six untouched `.mjs` files that are CRLF in this working copy and LF in the index (the known `.gitattributes` gap for `*.mjs`). |
| Dormancy tests | The policy dormancy test now resolves every relative import (`test/sync/coordinated/source-graph.ts`). Its earlier regex could not see an import spelled `'../policy'`. Only the three observation modules import the policy, and nothing imports the observation package. The coordination-containment allow-list and the bundler-backed provider-neutrality edge list each name the observation modules as dormant consumers. A new Worker-graph assertion shows that neither `policy/` nor `observation/` is in the bundle graph. |
| Negative controls | Each was applied alone, run against the 71 observation tests and restored byte for byte (SHA-256 of the working-copy bytes). **Lease bypass**, a lease-held answer falling back to an unleased season read (`observe.ts` `97377109…6494` → `c4682011…d12a`, after the review correction): 3 failed. **Deferral counted as a check**, mapped to `failed` (`outcomes.ts` `786adf37…988f` → `8a721b15…a60c`): 4 failed. **Uncorroborated correction accepted**, T2 applying at the first sighting; this is C2's control 1 (`classification.ts` `11de068f…b2fd` → `9e207477…6896`): 5 failed. |
| Review correction | Codex raised one P2 on PR #56, and it was valid. The observation instant was taken at planning, before any request. So `lastAttemptedAt`, `lastSuccessfulObservationAt`, `sourceObservedAt`, `candidateFirstSeenAt` and each refresh `nextDueAt` predated the responses they describe, by the paced run's duration. Now `planRun` keeps the planning instant, and the policy receives an observation instant taken after `coordinate()` returns. Cadence slots come from the plan, so they are unaffected. Eight pinned cases now assert `at + (reservations - 1) × 260 ms`, and all eight fail with the capture moved back before coordination (`observe.ts` `97377109…6494` → `ddbfc893…7c81`). The bundle is unchanged. |
| Bundle | The Wrangler dry-run `index.js` is `4f732126…db9f` (637,277 B) for default, staging and production: byte-identical to §14.0.33. **No observation or policy code is bundled.** The staging dry-run lists the same two Durable Object bindings, `PROVIDER_MODE "mock"` and the same variables. |
| Unchanged | `wrangler.toml` and every binding, variable and `[exports]` entry. Provider modes (staging `mock`, production `none`), the cron (`17 3 * * *`), `resolveReconciliationLedger()` (`null`), `runCoordinatedSync` behaviour (`ledger-unbound`, or `not-planned` with a synthetic ledger), OpenAPI, Flutter and content. |
| Provider and Cloudflare access | **None.** No Jolpica request, no Cloudflare contact, no deployment and no provisioning. |
| **Not in this slice** | These belong to the next slice: calling `publishGuarded` or creating a release; acting on the publishability decision (computed by C2 and discarded here); the **O-12** no-change gate; the **O-13** ordering input; **O-14** publication metadata; the **publication outcome commit** (§6.6 step 9). The outcome commit must also set `publicationDueAt` again whenever a candidate is not applied, because the C2 step-5 rule clears it on every scheduled publication run, including a cancelled or withheld one. Runtime activation also remains: connecting `runCoordinatedSync`, the ledger `[exports]` entry, binding and resolver, `coordinated` mode, the hourly cron, O-9, O-15, O-16 and the A3.5 staging predecessor gate. G5 and G9 are therefore **not complete**. The planner and the §10.4.1 machine run only in injected tests. *(Superseded in part on 2026-09-29 by §14.0.35: every item before "Runtime activation" is now implemented, injected and not connected.)* |

### 14.0.35 Phase 9B coordinated publication outcome (C4) - implemented, injected, not connected

Implemented on **2026-09-29** as PR-C4 of the runtime activation slicing. It
is the **publication half** of decision pack §6.6 (steps 6 to 9), completing
the injected orchestration §14.0.34 began. It applies owner decisions **O-12,
O-13 and O-14** as the PR-C4 instruction states them, and makes no other owner
decision. **G5 and G9 are not complete.** The ADR 0020 C4 note records the
design, the next-due table and the boundary.

| Item | Status |
|---|---|
| Package | New `src/sync/coordinated/outcome/`: `publish.ts` (steps 6-9 under the lease), `decisions.ts` (the pure next-due decision and outcome record), `digest.ts` (O-12), `ordering.ts` (O-13), `metadata.ts` (O-14) and `recovery.ts` (an unfinished publication). `observation/observe.ts` runs recovery before planning. It marks a publication run's observation commit `publishing`, and hands the plan to `publishUnderLease` before it releases the lease. Only `observe.ts` imports the package, and nothing imports `observation/`. |
| Bridge | `CoordinatedSeasonPublication` gains `prepareCandidate` (assembly and generation, once) and `publishCandidate` (one `publishGuarded`, refusing a candidate already handed over or prepared elsewhere). `publish` is exactly the two in sequence, so its behaviour is unchanged. Assembly, generation, the D14-D16 guard and the sequencer protocol are not duplicated. |
| O-12 | Digest: SHA-256 over `gv-candidate/1` and the sorted `(documentName, snapshotRevision)` pairs of `buildPublicationPlan`, the revisions `prepare` receives. The skip requires digest equality **and** a fresh `readAuthority`, taken after the candidate exists, serving `lastPublication.activeVersion`. An unconfirmed authority never skips. The planner makes a publication due when the reconciled active version differs from `lastPublication.activeVersion` (`releaseDrifted`), except for a `blocked` season, so a writer that raced the no-change decision is found at the next tick. |
| O-13 | `sourceOrderingInput = max(observation instant, lastOrderingInput + 1 ms)`, reserved with the digest in one fenced commit before `publishGuarded`. The store refuses a season write that does not strictly increase `lastOrderingInput` (`ordering-input-regression`). Per-key `sourceUpdatedAt` stays the sequencer's `snapshotObservedAt`. |
| O-14 | New curated `season-metadata` record `content/seasons/2026/season-metadata.development.json`, with a schema and a `validate:content` location and uniqueness check: `datasetVersion` `2026.09.29.1` becomes `contentVersion`, and the curated `seasonLabel` is used. `attributionVersion` is `data-sources-v1` from the attribution record, and `mediaVersion` is `null`. A malformed or missing record blocks the season as `metadata-unavailable`. Both values are curator-owned; the curator confirmed them on 2026-09-29 (below). |
| Outcome commit | Applied: `lastPublication` holds the committed version and the digest. Unchanged: `confirmedAt` only. Cancelled, transient and assembly-gap endings: `publicationDueAt` = now + 1 h. Withheld only as pending, unaccepted or superseded: the earliest selected round's next cadence check, at least now + 1 h. Staged or review-locked, D14/D15, invalid candidate or predecessor, contract validation, `inconsistent-references`, generation failure, missing metadata: `blocked`, with no due time and a closed reason. `sequencer-authority-unavailable`: the reservation is kept for recovery. A retry or cadence ending never clears an earlier block; only a completion or a new block does. A manual run moves no due time (O-8). A failed or uncertain reservation or outcome commit fails the run at stage `intent` or `outcome`, and carries what was published. |
| Recovery | Before planning, a `publishing` slot is resolved against the reconciled authority. With no reservation, the publication is due. With one, the release is recorded as published when the active release's sidecar carries the reserved ordering input; otherwise the publication is due. An unreadable sidecar fails the run at `recovery` with zero requests. Nothing is replayed. |
| Ledger schema | v1 refined in place (no instance was ever bound; no migration). `SeasonRecord` gains `lastOrderingInput`, `lastPublication` and `publicationDisposition`, with strict decoders on both sides of the Durable Object wire. `publishedRevision` is still written only by reconciliation. `ledgerRejectionReasons` gains `ordering-input-regression`. `LogEvent` gains `publicationOutcome`, `publicationNextDue` and `publicationReason`; a blocked, refused or unknown outcome warns. |
| End-to-end tests | `test/sync/coordinated/outcome/publish.test.ts`: 18 cases (17 before the review correction) over **both** the in-process sequencer and ledger and their Durable Object clients (36 tests). The cases are: an applied release; an identical rerun; changed content, including an uncorroborated change held for its cadence check; a rollback republished despite an equal digest; a writer racing the no-change decision, found at the next tick; two overlapping runs; a staged correction held with no hourly retry; D14 and D15 refusals held; cancellation retried; an uncertain finalize resolved without a second publication; a finalize that never arrived, republished; a failed and an uncertain outcome commit; a crash after publication and before the outcome commit; a failed reservation; and O-13 with the clock moved backwards. Each pins the provider requests, `publishGuarded` calls, committed releases, the ledger calls including the one lease release, and the durable due decision. |
| Other tests | `outcome/units.test.ts` (35: digest, ordering and the store refusal, metadata, the complete next-due table over `publicationReasons`, the outcome record, drift, recovery). `outcome/dormancy.test.ts` (3). `providers/coordination/coordinated-candidate.test.ts` (3). The ledger schema tests replace two "not modelled yet" refusals with nine field refusals and one acceptance case. The C3 harness now publishes through the real guarded service, and its fixture standings follow the classified rounds. C3 observation tests over the mock baseline now see every candidate D14-refused and blocked, and their assertions say so. The dormancy, containment and neutrality allow-lists name the new package. Full suite: 4,373 tests in 193 files before the review correction (`npm test`), with typecheck, lint and `npm run validate` passing. The local format check flags only the six known CRLF `.mjs` files. |
| Negative controls | Each was applied alone to the working copy, run against the outcome and observation suites, and restored byte for byte (SHA-256). **Lease released before publication** (`observe.ts` `c3b45beb…ddba` → `963113f6…39a3`): 69 of 142 failed, including the overlapping-run case. **Skip on digest alone** (`publish.ts` `7692fcf8…2b96` → `fc95e3ad…2b49`): 6 failed (the rollback, raced-drift and O-13 cases). **Non-applied due time dropped** (`decisions.ts` `69eebc47…24a0` → `156ce77c…a4c9`): 6 failed (cancellation, cadence and the unit table). |
| Review correction | Codex raised one P2 on PR #57, and it was valid. A manual run that was cancelled, or failed transiently, over an already `blocked` season cleared the block. A manual run moves no due time, so the season was left with neither a due time nor an operator hold. Now a `retry` or `cadence` ending keeps an earlier block, and a scheduled one also sets its due time. New cases: a cancelled manual retry over a D14 block, on both transports, plus a unit case. All three fail with the old rule restored (`decisions.ts` `5b2cf14f…f455` → `85e7c8fc…`). The bundle is unchanged. Full suite: 4,376 tests. |
| Bundle | The Wrangler dry-run `index.js` changes from `4f732126…db9f` (637,277 B), rebuilt from a clean archive of `3acb102`, to `869e7505…0ea7` (642,529 B), identical for default, staging and production. The +5,252 B are all in four modules that were already bundled and dormant: the bridge (+1,611), the ledger model (+1,029), its decoders (+2,123) and its store (+489). The module count is unchanged at 125. **No `policy/`, `observation/` or `outcome/` code, and no curated JSON, is bundled.** The dry-run binding reports are identical to the base in all three environments. |
| Unchanged | `wrangler.toml` and every binding, variable and `[exports]` entry. Provider modes (staging `mock`, production `none`), the cron (`17 3 * * *`), `resolveReconciliationLedger()` (`null`), `runCoordinatedSync` behaviour and imports, OpenAPI and Flutter. |
| Provider and Cloudflare access | **None.** No Jolpica request, no Cloudflare contact, no deployment and no provisioning. |
| Curator confirmation (O-14) | **Confirmed 2026-09-29.** The curator approved both values of `content/seasons/2026/season-metadata.development.json` exactly as committed: `datasetVersion` `2026.09.29.1` and `seasonLabel` `2026 FIA Formula One World Championship`. `2026.09.29.1` is the initial curated 2026 dataset version; any later change to the curated 2026 identities or provider mappings requires a new dataset version. The label is display metadata and does not imply FIA endorsement. The record, code, tests, schema, runtime configuration and the attribution record are unchanged by the confirmation. *Reissue proposed 2026-10-07 (§14.0.48):* the off-calendar circuit `jeddah` adds a curated 2026 identity and mapping, so `datasetVersion` becomes `2026.10.07.1`, pending curator confirmation with the identity. The label is unchanged. |
| **Still open** | The operator disposition path (clearing a `blocked` season, disposing of a staged correction, T12); the backlog-capacity and blocked-season alerts; the read-only A3.5 staging predecessor gate (*since 2026-09-29 implemented and never run, §14.0.36; running it stays open*); O-9, O-15 and O-16; `sourceObservedAt` publication as obligation 1 frames it, with its clamp event (the O-13 clamp raises none); and runtime activation: connecting `runCoordinatedSync`, the ledger `[exports]` entry, binding and resolver, `coordinated` mode and the hourly cron. *(Superseded in part on 2026-09-30 by §14.0.37: the storage and policy half of the operator disposition path - the hold, durable blocks and the T12 transition - now exists, dormant, and O-15 and O-16 are answered. The operator routes, the alerts and the rest stay open.)* |

### 14.0.36 Phase 9B A3.5 staging predecessor gate - implemented, read-only, never run

Implemented on **2026-09-29** under
[ADR 0023 amendment A3.5](../adr/0023-multi-source-provider-coordination.md)
item 2. That item lets an empty standings candidate replace only a
predecessor with no classified race round (D14). That equals "never replaces
non-empty standings" **only** when the authoritative predecessor is itself
coherent. Staging's active season-2026 release was not produced by
coordinated assembly, so this read-only gate must pass before any staging
activation. This slice prepares the gate and does not run it.

| Item | Status |
|---|---|
| Check | New `src/publication/guard/standings-predecessor.ts`, `checkStandingsPredecessor(authority, storage, season)`. (1) The resolved `PublicationAuthority` must be `sequencer`. `legacy` is refused as `authority-not-sequenced` before anything is read, so the legacy `active:{season}` pointer is never consulted. (2) `readAuthority` must answer `active` **and** authoritative. (3) The active version's inventory must name both `standings:drivers` and `standings:constructors`, once each. (4) Classified race rounds come from `readPredecessorGuard`, the read D14 uses, so a round counts exactly when D14 counts it: a `race` result that is `final` or `provisional`. (5) Each table must carry a valid envelope for its name, be a list of at most 100 rows, pass `validateDriverStanding` or `validateConstructorStanding` on every row, name only this season, and list no driver or constructor twice. (6) The rule below. (7) `readAuthority` again, **before any verdict**: the same version must still be active, or the answer is `authority-changed` (`authority-unavailable` if the re-read fails), whatever (5) and (6) found. |
| Rule | Both tables empty or both non-empty, and non-empty **exactly when** at least one race round is classified. |
| Result | `coherent` with the season, `activeVersion`, `classifiedRace` (`present`/`absent`) and `standings` (`non-empty`/`empty`). Otherwise `refused` with the season and one closed reason: `authority-not-sequenced`, `authority-unavailable`, `authority-not-active`, `release-unavailable`, `release-invalid`, `standings-missing`, `standings-invalid`, `standings-tables-disagree`, `standings-without-classified-round`, `classified-round-without-standings` or `authority-changed`. A null or failed read is `release-unavailable`, never an empty table. No row, identity, count or document content is returned. |
| Surface | New admin route `GET /internal/admin/publication/standings-predecessor?season=YYYY` (`src/admin/standings-predecessor-route.ts`). It is dispatched before the admin router's `meta:current-season` fallback, sits behind `ADMIN_TOKEN`, answers `Cache-Control: no-store` and is not in OpenAPI. `200` coherent, `409` refused, `400` for a missing or malformed season, `405` for any method but `GET`. One log line: `operation` `publication.standings-predecessor` with `season` and `releaseVersion` (info) or `failureCategory` (warn). `AdminContext` gains the already-resolved `authority`, and `predecessor.ts` exports its envelope check. Nothing else changes. |
| Limit | A published standings table carries **no round**. The gate therefore **cannot prove which round a table describes**: a non-empty table bound to another round, beside a classified race round, passes. It establishes the emptiness correspondence A3.5 item 2 depends on, and nothing more. A pass describes one version at one moment and does not keep a later release coherent. It does not observe Jolpica's real pre-season response, and it cannot detect a table that lost its last row with `total` lowered to match. |
| Tests | New `test/publication/guard/standings-predecessor.test.ts` (58, 79 after the review correction). Over hand-built releases and a scripted authority it covers: a coherent release; a provisional-only classification; an empty pre-season release, with and without results documents; both directions of mismatch; one empty table in each of four positions; each table or both unnamed; each document named but absent, or failing to read; an absent or failing inventory; eleven malformed-table cases, a malformed results document, a duplicated standings name and a malformed inventory; legacy and unreachable authorities (nothing read); a failed read and `unavailable`, `uninitialized`, `seeded` and non-authoritative answers (only `readAuthority` called); and the authority changing, losing authority or failing between the two reads. Every result is checked to carry only the bounded keys and no identity, and a storage proxy proves that only the version's inventory and documents were read. Over a **real sequencer on both transports**, seeded from the mock baseline as staging was: the mock-style predecessor (round 12 classified, both tables non-empty) is coherent, nothing is written and the authority is unchanged; an empty pre-season predecessor is coherent; the mock standings over no classified round, and the mock classification with emptied standings, are refused; `seeded` and `none` cutovers are refused although the legacy pointer names a release. New `test/admin/standings-predecessor-route.test.ts` (9) drives `worker.fetch`: authentication, a coherent `200` with no writes, an incoherent `409` whose answer and log carry no identity, the legacy and unbound-sequencer refusals, `405`, and three malformed seasons (`400`). Full suite: 4,443 tests in 195 files (`npm test`), with typecheck, lint and `npm run validate` passing. The local format check flags only the six known CRLF `.mjs` files. |
| Negative controls | Each was a one-line mutation of `standings-predecessor.ts` as committed in `45d8686` (`6604f1ab…` before and after, SHA-256; a later comment-only commit changed neither behaviour nor the bundle), run against both new suites and restored from a backup. **Coherence check removed** (the disagreement and both mismatch refusals deleted): 11 of 67 failed. Individually: disagreement check removed 5; standings without a classified round admitted 3; a classified round without standings admitted 3; constructor table ignored 5; confirmation re-read ignored 1; row contract skipped 4; row season unchecked 2; duplicate rows admitted 2; a non-authoritative `active` answer accepted 2. |
| Review correction | Codex raised one P2 on PR #58, and it was valid. Release-specific refusals (incoherent, malformed, missing or unreadable) returned before the second `readAuthority`, so a release superseded mid-check could be reported as defective, and the runbook stops activation on such a `409`. Now `inspectRelease` computes the release outcome and every outcome, refusal or pass, goes through the confirmation read. New cases: seven defective releases, each reported as its own reason with two authority reads while the release stays active, as `authority-changed` once another version is active, and as `authority-unavailable` once the authority cannot answer (21 tests). All 21 fail with the old rule restored (`standings-predecessor.ts` `7cc05106…` → `1ebbae2f…`). With the coherence refusals removed from the corrected code, 14 of 88 fail. The runbook now lets the operator re-run the gate once after `authority-changed`. Full suite: 4,464 tests in 195 files. |
| Bundle | The Wrangler dry-run `index.js` changes from `869e7505…0ea7` (642,529 B) at `b4a0db3` to `0eb79a46…e47f` (649,129 B), and after the review correction to `a473a777…725b` (649,568 B), identical for default, staging and production. The +7,039 B are the gate and its route. |
| Unchanged | `wrangler.toml`, every binding, variable, `[exports]` entry and secret; provider modes (staging `mock`, production `none`); the cron (`17 3 * * *`); `resolveReconciliationLedger()` (`null`); attribution status; `runCoordinatedSync`, the guarded bridge, D14-D16, the sequencer protocol and every publication and rollback path; OpenAPI and Flutter. |
| Provider and Cloudflare access | **None.** No Jolpica request, no staging request, no Cloudflare contact and no deployment. |
| Not run | Staging runs version `c297d260-…` from `36b0fd2`, which does not contain the gate. Running it needs a separately authorized staging deploy of a commit that does. That deploy also carries the publication guard and the coordinated runtime composition, so it is cutover-sensitive (staging runbook). The expected answer for staging's mock-derived release is `coherent`, `present`, `non-empty`, because the mock generator's output passes in the tests above. The live release has **not** been inspected. |
| **Still open** | Running the gate on staging, and an owner decision if it refuses; O-9, O-15 and O-16; the operator disposition path and alerts; and runtime activation (ledger binding and resolver, `coordinated` mode, the hourly cron). *(Superseded in part on 2026-09-30 by §14.0.37: O-15 and O-16 are answered, and the operator disposition path's storage and policy half exists, dormant.)* |

### 14.0.37 Phase 9B operator holds, durable blocks and the T12 storage transition (E1) - implemented, dormant

Implemented on **2026-09-30**. This is PR-E1 of the operator disposition
decision pack (2026-09-29, private, read-only), under the curator's answers
to OD-1 to OD-8. Those answers, the verbatim definitions of **O-15** and
**O-16**, and the answers to both are recorded in
[ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md),
"E1". The O-16 answer is also recorded in
[ADR 0025](../adr/0025-season-publication-authority-and-rollback-republication.md)'s
status notes. **No activation step is complete or authorized.**

| Item | Status |
|---|---|
| Baseline | Clean `master` = `origin/master` = `383d8aa`. The ledger was re-verified as never bound or used in any environment. No `wrangler.toml` revision ever declared it, the resolver has always answered `null`, and staging's only deployed version (`c297d260-…`, from `36b0fd2`) predates the ledger class (`a67278f`). Schema v1 was therefore refined in place. That stops being admissible at activation step 3. |
| Owner decisions applied | **OD-1**: daily review for staging, verified delivery before production. No alerting code is added. **OD-2**: the auth method (`shared-admin-token`) and a UUID v4 operation ID, never the token, and identifying no individual. **OD-3**: hold before coordinated rollback, D14/D15 still enforced. **OD-4**: keep-published rejects the exact staged revision permanently. **OD-5**: durable blocks instead of hourly loops. **OD-6**: D2.2 absolute. **OD-7**: later verification shows counts, canonical driver IDs and changed field names, never values (E3). **OD-8**: warn at 48 of 60, and at capacity. |
| Record model | `SeasonRecord` gains `operatorHold`, `durableBlock` (`classification-superseded` or `backlog-capacity-exceeded`) and `lastOperatorAction`. `ClassificationRecord` gains `lastDisposition`. All values are closed and bounded, and no free text is stored. The request decoders moved to `ledger/requests.ts`, which keeps `records.ts` under 800 lines. |
| Store operations | **`operate`**: `hold`, `release-hold` or `clear-block`. **`dispose`**: T12, as `accept-staged`, `accept-competing` or `retain-published`. Each is fenced by the season lease and conditional on the inspected versions. `dispose` is also conditional on the exact accepted, staged and competing revisions. Each is idempotent by operation ID: a resend answers `already-applied`, and a reused ID is `operation-id-reused`. Both are exposed through the port, the in-process client and the Durable Object client (commands `operate` and `dispose`, where a lost answer is `uncertain`). Both are reached by no route. |
| Commit invariants | A commit now refuses the following. Clearing or changing a staged or competing correction, writing a disposition, or any backlog removal: `staged-correction-immutable`. A backlog entry without its newly staged slot, or the reverse: `backlog-staged-mismatch`. Setting, changing or clearing a hold or the last operator action, or changing or clearing a durable block: `operator-state-immutable`. A publication reservation through a hold or durable block: `publication-stopped`. |
| Publication paths | A stop is never erased by a run, a crash or recovery. While one is in force, a due publication or drift plans nothing, a manual run sends nothing (`publication-stopped`, even before the first calendar), and cadence checks and weekly refreshes observe but end `withheld` (`operator-hold` or `durable-block`) with next-due `stopped`, before any candidate is prepared. The observation commit writes no `publishing` mark. `release-hold` and `clear-block` make publication due now. T12 lifts a transient staged or review-locked block, with publication due now, only at the season's last round waiting for review. It never lifts a hold or a durable block. |
| OD-5 | A settled round whose reread returns a superseded revision, or a run that could not stage a correction because the backlog was full, ends `durably-blocked`, recording `durableBlock` and clearing the due time. Only `clear-block` clears it. |
| OD-3 | `sync/coordinated/operator/rollbackUnderHold` takes the lease, refuses `not-held` (and `run-in-progress`, `ledger-unavailable`, `lease-expired`) before the rollback is reached, then calls the existing rollback once. The D14/D15 guard applies unchanged. It is dormant: `POST /internal/admin/rollback` is unchanged. |
| OD-8 | `BACKLOG_WARNING_THRESHOLD = 48` and `backlogAttention(count)`. Nothing emits it yet. |
| Tests | 112 new tests. Store (49): schema, operator actions, replay, fencing, restart, commit invariants, T12. Durable Object client (3). Planner (14). Outcome rules (9). Operator package dormancy and OD-8 (4). The pairing invariant (1). End to end over both transports (32): held cadence and weekly runs, a refused manual run, release, a crash and restart under a hold, recovery of a crash-committed release under a hold, an operator kept out by a run's lease, the hold-gated rollback including a D14 refusal, both durable blocks stopping the hourly loop, and a failed outcome commit recorded by the next run. Existing backlog fixtures now stage before entering the backlog. Full suite: 4,576 tests in 200 files, with typecheck and lint passing. The local format check flags only the known CRLF `.mjs` files. |
| Negative controls | Mutations of `f8f6ede`, each restored from a hash-verified backup. Publication-half stop check removed: 6 failed. Store `publication-stopped` removed: 2. All three stop layers removed: 21. Staged immutability removed from `commit`: 5. `commit` may remove a backlog entry: 3. OD-5 durable block never raised: 8. |
| Review correction | Codex raised one P2 on PR #59, and it was valid. A manual run on a season held before its first observation still sent the calendar bootstrap request, because the stop check came after the missing-calendar branch. The manual stop check now comes first. Four new tests fail with the old order (`planner.ts` `e21ce622…` restored to `0326f556…`). A scheduled bootstrap still observes. Full suite: 4,578 tests in 200 files. The bundle is unchanged. |
| Bundle | The Wrangler dry-run `index.js` changes from `a473a777…725b` (649,568 B) to `e5b6a16f…cbcf` (664,968 B), identical for default, staging and production, with unchanged binding reports. All +15,400 B are in the exported ledger package. |
| Unchanged | `wrangler.toml`, every binding, variable, `[exports]` entry and secret; provider modes (staging `mock`, production `none`); the cron (`17 3 * * *`); `resolveReconciliationLedger()` (`null`); `runCoordinatedSync`; every admin route; D8, D14-D16 and the sequencer protocol; OpenAPI and Flutter. |
| Provider and Cloudflare access | **None.** No Jolpica request, no staging or operational endpoint, no Cloudflare contact, no deployment. The A3.5 gate was not run. |
| **Still open** | **PR-E2**: the inspect, hold, release, clear-block and dispose routes; wiring `rollbackUnderHold` into the rollback route; the attention line with the OD-8 levels; the staging daily-review procedure (OD-1); runbook and route-table entries. **PR-E3**: operator verification (OD-7). **PR-G**: the production genesis design (O-16). Verified production alert delivery (OD-1). **O-9**. Running the A3.5 gate. Every activation step, of which E1 must precede step 3. *(Superseded in part on 2026-10-05 by §14.0.38: the PR-E2 routes, the rollback wiring, the attention line, the staging daily-review procedure and the route tables now exist. Production alert delivery and the rest stay open.)* |

### 14.0.38 Phase 9B operator routes and attention line (E2) - implemented, not deployed

Implemented on **2026-10-05**. This is PR-E2 of the operator disposition
decision pack, under the OD-1 to OD-8 answers recorded in
[ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md),
"E1". The design, its departures from the pack and the negative controls are
in the same ADR, "E2". **No activation step is complete or authorized.**

| Item | Status |
|---|---|
| Baseline | Clean `master` = `origin/master` = `056ef88` (PR #59 merge). The resolver answered `null`; staging `mock`, production `none`; cron `17 3 * * *`; no ledger binding. |
| Routes | `GET /internal/admin/reconciliation?season=YYYY` (read-only, no lease), `POST .../hold`, `.../release-hold`, `.../clear-block` and `.../disposition` (`src/admin/reconciliation-routes.ts`, `-requests.ts`, `-view.ts`). Fixed check order: authentication, method, complete strict request, `coordinated` mode and a resolved ledger, then the ledger. Answers carry a closed `status` and only ledger-held values; the audit line carries the operation ID and `shared-admin-token`, never the token or a revision. |
| Operator package | `operateUnderLease` and `disposeUnderLease` (`operator/actions.ts`) take the lease, make one `operate` or `dispose` call, and release the lease on every path. `releaseSeasonLease` is shared with `rollbackUnderHold`. |
| Rollback | `POST /internal/admin/rollback` in `coordinated` mode calls `rollbackUnderHold`: `409` `publication-not-held` without a hold, the existing rollback and answer with one. With no ledger it is refused as `ledger-unbound`, because the hold cannot be verified. `mock` and `none` unchanged. |
| Attention | After every scheduled `observeCoordinatedSeason` run with a ledger bound, including a refused composition, one `readSeason` and, while a condition holds, one `reconciliation.attention` line (`warn`; `error` at 60/60). Conditions: `operator-hold`, `durable-block`, `backlog-warning` (≥ 48), `backlog-full` (60). A manual run writes none. The scheduled handler does not call the orchestration, so no deployed Worker writes it. |
| Runbook | Section 6 "Reconciliation operator routes and attention line": route table, answer table, the coordinated rollback and T12 procedures, and the OD-1 staging daily review. Section 11 notes the coordinated rollback. **It does not claim alert delivery.** |
| Tests | 133 new tests; 4,711 in 204 files. Route tests through the Worker entry point over in-process and Durable Object ledgers (the resolver's answer injected by `vi.mock`), a real-resolver file proving `ledger-unbound` with zero provider, sequencer, storage and purge activity, the coordinated rollback over the real sequencer, and the attention line at 47/48/59/60 slots. E1/C4 tests that pin a scheduled run's ledger calls now end with the attention read. |
| Negative controls | 8 one-line mutations, each restored from a hash-verified backup; failures 2 / 5 / 2 / 4 / 14 / 4 / 2 / 8, and 3 with both review corrections reverted (ADR 0020 "E2"). |
| Bundle | `e5b6a16f…cbcf` (664,968 B) → `79575c4d…452a` (685,799 B), identical for default, staging and production, binding reports unchanged. +20,831 B for the routes and the operator package. |
| Unchanged | `wrangler.toml`, every binding, variable, `[exports]` entry and secret; provider modes; the cron; `resolveReconciliationLedger()` (`null`); `runCoordinatedSync`; the policy, observation planning and outcome code; D8, D14-D16 and the sequencer protocol; OpenAPI and Flutter. |
| Provider and Cloudflare access | **None.** No Jolpica request, no staging request, no Cloudflare contact, no deployment, no real admin credential. The A3.5 gate was not run. |
| **Still open** | Connecting the orchestration to the scheduled handler, the ledger `[exports]` entry, binding and resolver, and every other activation step. Verified production alert delivery (OD-1). PR-E3 (OD-7). PR-G (O-16). O-9. Running the A3.5 gate. *(Superseded in part on 2026-10-05 by §14.0.39: PR-E3 is implemented, dormant.)* |

### 14.0.39 Phase 9B operator verification (E3) - implemented, not deployed, never run

> **Superseded in part 2026-10-21 (ADR 0028 D5):** the eligibility check below is the planner's current rule, `anchor` + 1 h 30 min, not `anchor + 5h`.

Implemented on **2026-10-05**. This is PR-E3 of the operator disposition
decision pack: T11-T11c, with the OD-7 content. The owner answered the E3
decision request (V-1 to V-5) the same day. The design, the answers, the
implementation choices and the negative controls are in
[ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md),
"E3". **No activation step is complete or authorized, and no verification
has been run.**

| Item | Status |
|---|---|
| Baseline | Clean `master` = `origin/master` = `086ed06` (PR #60 merge), with no open PRs. The resolver answered `null`; staging was `mock` and production `none`; the cron was `17 3 * * *`; there was no ledger binding. |
| Route | `POST /internal/admin/reconciliation/verification` with `{season, round, operationId, expectedStagedRevision}`. The fixed order is: authentication, method, strict body, `coordinated` mode and a resolved ledger, then the coordinated composition gate. Under the season lease it checks the replay, the staged target and backlog entry, the review lock (T11d), `anchor + 5h` and the lease. Then it makes one request (`operator/verification.ts`). |
| Provider request | One classification request through the composed runtime's coordinator, port, hardened client, pacer and global limiter: `requestClassification` in `composition.ts`, still the only provider importer. The results port makes one attempt, with no retry and no second page. There is no separate manual reserve. |
| Ledger | Schema v1 refined in place a fourth time: `ClassificationRecord.verifications`, at most 32 per round and never evicted. Every operation ID in the season stays recognized, and a full history refuses further verification. There is a new store operation, `verify`, on the in-process and Durable Object transports. It covers T5, T11, T11b and T11c, and T6 records only the attempt. A deferral sets only `limiterDeferralUntil`. `commit` can no longer create or change a competing correction, change a staged record's candidate, or write `lastVerification`. |
| OD-7 | The base is `published`: the active release's `grand-prix:{round}:results`, read after the lease is released. The answer gives `publishedIsAccepted`, counts, sorted canonical driver IDs, and changed `RaceResult` and `RaceResultEntry` field names. Otherwise it gives a closed `unavailable` reason. The comparison is never logged, stored, cached or repeated. |
| Never | Disposes, accepts or rejects a correction; publishes; clears a hold or block; writes the season record, the backlog, Workers KV, the sequencer or a cache; changes `contentRevision`, `publishedRevision` or the history. |
| Audit | One `warn` `reconciliation.verification` line: closed outcome, transition, match, comparison status, request count, operation ID and `shared-admin-token`. No revision, driver ID, field name or count. Inspection shows `lastVerification`. |
| Runbook | Section 6, "Operator verification": request, answers, procedure and limits. It is not authorized against Jolpica. |
| Tests | 104 new tests; 4,815 in 207 files. Store `verify` over both transports (49), comparison (14), and the Worker route over both ledger and sequencer transports on a staged correction reached through the real state machine (34). The rest are commit invariants and the real-resolver proof. |
| Negative controls | 12 mutations, each restored from a backup. Failures: 4 / 2 / 4 / 4 / 10 / 2 / 4 / 1 / 2 / 2 / 6 / 6 (ADR 0020 "E3"). |
| Bundle | `79575c4d…452a` (685,799 B) → `7a1a992d…e061a` (718,392 B), identical for default, staging and production, with binding reports unchanged. |
| Review correction | One valid Codex P1 at `9f906d9`: one-slot replay memory let an older operation ID's resend count as a second sighting. It was replaced by the bounded, season-searched verification history. 12 control failures with the old or a one-round search (ADR 0020 "E3"). |
| Unchanged | `wrangler.toml`, every binding, variable, `[exports]` entry and secret; provider modes; the cron; the scheduled handler; `runCoordinatedSync`; `resolveReconciliationLedger()` (`null`); D8, D14-D16 and the sequencer protocol; OpenAPI and Flutter. |
| Provider and Cloudflare access | **None.** No Jolpica request, no staging or operational request, no deployment, no real admin credential. The A3.5 gate was not run. |
| **Still open** | Running any verification (provider contact, authorized each time). Connecting the orchestration to the scheduled handler, the ledger `[exports]` entry, binding and resolver, and every other activation step. Verified production alert delivery (OD-1). PR-G (O-16). O-9. Running the A3.5 gate. *(The full-history dead end noted in ADR 0020 "E3" has an explicit recovery since 2026-10-06: §14.0.40.)* |

### 14.0.40 Phase 9B verification generation rotation (E4) - implemented, not deployed, never run

Implemented on **2026-10-06**. This is PR-E4: the explicit recovery path for a
full E3 verification history. The owner answered R-1 to R-7 of the private
verification-history recovery decision pack. The answers, the narrowed
replay contract, the check order, the implementation choices and the
negative controls are in
[ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md),
"E4". **No activation step is complete or authorized, and no verification or
rotation has been run.**

**Acceptance criteria**, each met by the tests and controls below:

1. A request formed against a generation other than the round's is refused
   before any limiter reservation or provider request, and again inside the
   `verify` transaction. It writes nothing.
2. Within the current generation, a resent verification answers
   `already-applied` with no request.
3. Rotation applies only under the season's fenced lease, with an operator
   hold, a full 32-entry history, no competing correction, and the record
   version, generation and archived history digest the operator named. Every
   other case is refused and writes nothing.
4. Rotation writes only that round's history (cleared), generation (+1),
   receipt and version, in one transaction. Staged, candidate and competing
   slots, revisions, the superseded history, attempt accounting, the backlog
   and Workers KV are kept.
5. The same rotation resent after a lost answer never rotates again. An older
   rotation resent after a later one is refused.
6. A generation that cannot be raised is refused.
7. Answers return a receipt, never the cleared entries. Logs carry no
   provider payload, revision, digest or cleared operation ID.
8. The resolver stays `null`. No binding, mode, cron, scheduled handler or
   deployment configuration changes.

| Item | Status |
|---|---|
| Baseline | Clean `master` = `origin/master` = `81e91d2` (PR #61 merge). No `wrangler.toml` revision has ever declared `ReconciliationLedger`. The resolver answered `null`; staging was `mock` and production `none`. Schema v1 is therefore refined in place a fifth time. |
| Ledger | `ClassificationRecord.verificationGeneration` (a safe integer, starting at 0) and `lastVerificationReset` (a closed receipt, `null` exactly at generation 0). `verify` checks the generation before replay. A new store operation, `rotateVerifications`, runs on both transports. `commit` refuses any change to either field. |
| Routes | `GET /internal/admin/reconciliation/verification-history?season=&round=` (read-only; the only answer carrying the digest). `POST /internal/admin/reconciliation/verification-rotation` with `{season, round, operationId, expected: {recordVersion, verificationGeneration, historyDigest}, historyArchived: true}`. The verification body gains `expectedVerificationGeneration`. |
| Runbook | Section 6, "Verification-history rotation": settle `outcome-unknown` verifications, hold, read and archive the history privately, rotate with a new UUID, record the receipt, verify only with the new generation. |
| Tests | 49 new tests; 4,864 in 209 files. Store over both transports (31), and the Worker route over both transports on the real state machine (18). The real-resolver proof covers both routes. |
| Negative controls | 15 mutations, each restored from a backup. Failures: 18 / 2 / 4 / 2 / 4 / 4 / 4 / 4 / 4 / 6 / 6 / 2 / 4 / 2 / 2 (ADR 0020 "E4"). |
| Bundle | `7a1a992d…e061a` (718,392 B) → `d8022e63…42e6` (736,707 B), identical for default, staging and production, with binding reports unchanged. |
| Unchanged | `wrangler.toml`, every binding, variable, `[exports]` entry and secret; provider modes; the cron; the scheduled handler; `resolveReconciliationLedger()` (`null`); OpenAPI and Flutter. |
| Provider and Cloudflare access | **None.** No Jolpica request, no staging or operational request, no deployment. |
| **Still open** | Running any verification or rotation (each needs its own authorization). Connecting the orchestration, the ledger `[exports]` entry, binding and resolver, and every other activation step. Verified production alert delivery (OD-1). PR-G (O-16). O-9. Running the A3.5 gate. *(Superseded in part on 2026-10-06 by §14.0.41: the orchestration is connected to the Worker's entry points, wired and unbound. Everything else here stays open.)* |

### 14.0.41 Phase 9B coordinated entry points - wired, unbound, not active

Implemented on **2026-10-06**. This slice connects the C3/C4 orchestration to
the Worker's scheduled handler and `POST /internal/admin/sync/full` in
`coordinated` mode. The design, the three states (implemented, **wired and
unbound**, active), the choices made in implementation and the negative
controls are in
[ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md),
"Entry points". **No activation step is complete or authorized, and G5 and
G9 are not complete.**

**Acceptance criteria**, each met by the tests and controls below:

1. Both entry points reach the one orchestration through
   `runCoordinatedSync`, with the sequencer and storage the Worker resolved.
   Neither reaches `SynchronizationService` or the legacy publisher in
   `coordinated` mode.
2. The scheduled and manual triggers keep the O-8 differences:
   - due-only versus forced publication;
   - advancing versus unchanged due times;
   - cadence versus out-of-cadence confirmation accounting;
   - deferral honoured versus asked anyway;
   - the attention line on scheduled runs only.
3. The no-change gate, ordering input, curated metadata, hold and
   durable-block stops and the bounded attention signal behave through the
   entry points as they do in the injected orchestration.
4. With the resolver returning `null`, a manual run is refused before any
   lease, limiter reservation, provider request or publication write, and
   answers `503` with the closed reasons. A scheduled run writes its bounded
   `sync.coordinated.withheld` line. Nothing is composed.
5. Clients and ports are constructed only after every dependency is present.
6. `mock` and `none` make exactly the calls, and give exactly the answers,
   they gave at `192e83d`, in every environment and mode combination.
7. The resolver stays `null`. No binding, `[exports]` entry, mode value, cron,
   admin verification or rotation route changes.

| Item | Status |
|---|---|
| Baseline | Clean `master` = `origin/master` = `192e83d` (PR #62 merge), no open PR. The resolver answered `null`, staging was `mock`, production `none`, the cron `17 3 * * *`, and no ledger binding existed. |
| Entry | `runCoordinatedSync(request, {…runtime dependencies, sequencer, storage})`: a gate (`missingCoordinatedDependencies`, plus a missing sequencer), then exactly one `observeCoordinatedSeason` call. A refused scheduled run with a ledger bound still reads it for the attention line. |
| Worker | `index.ts` passes the sequencer (`authority.port` under a sequencer authority, else `null`) and storage. Two test-only hooks: `__PACER_SLEEP` and `__COORDINATED_RUN_SIGNAL`. No deployed Worker supplies a cancellation signal, because no decision defines a run budget. |
| Answers | Unchanged router rule: `503` for a refusal before the orchestration, `200` with the closed outcome (`observed`, `nothing-due`, `run-in-progress`, `failed`) otherwise, each carrying the run kind. |
| Allow-list | `coordinationFor` is read through the composition, and the orchestration imports only types from the coordination package, so the composition stays the only Worker module importing either provider package by value. |
| Tests | 44 new; 4,908 in 212 files. Worker-level over both transports (`test/sync/coordinated/entry-points/`), the gate and delegation (`run.test.ts`), the baseline trace (`test/sync/baseline/`), and dormancy tests rewritten to the wired-but-unbound graph. |
| Negative controls | 8 mutations, each restored from a backup. Failures: 9 / 12 / 11 / 43 / 37 / 29 / 4 / 2 (ADR 0020 "Entry points"). |
| Bundle | `d8022e63…42e6` (736,707 B) → `e866e387…c4cb` (804,240 B), identical for default, staging and production. Binding reports are unchanged. +67,533 B: the policy, observation and outcome modules and the two O-14 records, now reachable. |
| Unchanged | `wrangler.toml`, every binding, variable, `[exports]` entry and secret; provider modes; the cron; `resolveReconciliationLedger()` (`null`); the admin verification and rotation routes; OpenAPI and Flutter. |
| Provider and Cloudflare access | **None.** No Jolpica request, no staging or operational request, no deployment. Wrangler ran only as `--dry-run`. |
| **Still open** | The ledger `[exports]` entry, binding and a resolver that reads it. Selecting `coordinated` in staging, and every deployment (activation steps 2 and 3). The hourly cron (O-7, step 6). O-9 and O-10. Running the A3.5 gate. The first provider-backed run (step 4, O-15). Verified production alert delivery (OD-1). PR-G (O-16). An owner decision on a run budget, if one is wanted. *(Superseded in part on 2026-10-06 by §14.0.42: the run budget is decided and implemented, and O-10 is recorded as two activation checks. Everything else here stays open.)* |

### 14.0.42 Phase 9B coordinated run budget - implemented, wired, unbound, not active

Implemented on **2026-10-06**, under owner decisions RB-1 to RB-8 on the
private O-10 run-budget decision pack, with RB-4 modified and RB-7 recorded
as two activation checks. The design, the dated RB-4 amendment to the C2/C3
accounting, the choices made in implementation and the negative controls are
in [ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md),
"Run budget". **No activation step is complete or authorized, and O-10, G5
and G9 are not complete.**

**Acceptance criteria**, each met by the tests and controls below:

1. One budget for both triggers. It starts at lease acquisition and aborts
   the provider phase 240 s later. A run past that deadline before
   coordination reserves and sends nothing.
2. The intent gate, immediately before the reservation commit, requires
   elapsed time ≤ 300 s and ≥ 300 s left on the lease. A refusal withholds
   the publication as `run-budget-exhausted` and makes the existing `retry`
   decision: scheduled +1 h, and no due time moved by a manual run.
3. Nothing after the intent commit is cancelled. A stall there goes to the
   existing recovery, which publishes no second release.
4. A request aborted in flight counts as sent, but is a cancelled
   observation for the ledger. So is a late response. Neither is a completed
   or failed cadence check, corroborates, settles or reaches the 14-day
   ceiling.
5. Manual HTTP status unchanged. A run that reads no client signal, so a
   disconnect is never a cooperative cancellation (a platform stop after one
   is a hard stop the existing recovery covers).
   Holds, durable blocks, lease fencing, no-change handling and
   uncertain-publication recovery unchanged.
6. Nothing changes in `wrangler.toml`, bindings, provider modes, the cron or
   any deployment. The resolver stays `null`.

| Item | Status |
|---|---|
| Baseline | Clean `master` = `origin/master` = `01d7c03` (PR #63 merge), no open PR. The resolver answered `null`, staging was `mock`, production `none`, the cron `17 3 * * *`, and no ledger binding existed. |
| Budget | `src/sync/coordinated/run-budget.ts`: `COORDINATION_DEADLINE_MS = 240_000`, `INTENT_DEADLINE_MS = 300_000`, `PUBLICATION_LEASE_RESERVE_MS = 300_000`. `startRunBudget` is called in `observe.ts` right after the lease. Its timer aborts the run's signal, which is handed only to the coordinator, and it is disarmed as soon as coordination returns. `enterCoordination` aborts a run already past the deadline. |
| Intent gate | `outcome/publish.ts` `publishReserved`: after the existing expired-lease check and before the reservation commit. A refusal settles `withheld` / `run-budget-exhausted` (`decisions.ts`) with `retry`. |
| RB-4 | `providers/coordination/late-answers.ts` `recordLateAnswers` wraps the Jolpica routing port in the composition, unchanged in what it answers. `observation/outcomes.ts` maps every resource answered after the abort to `not-attempted`. The coordinator's contributions and accounting are unchanged. |
| Worker | One more test-only hook, `__RUN_BUDGET_TIMER`, read after the gate. `__COORDINATED_RUN_SIGNAL` is linked into the budget's signal. No request signal reaches the run (RB-8). |
| Answers | Unchanged router rule: `503` only before the orchestration. A budget cancellation and an intent-gate refusal both answer `200` with the closed outcome. |
| Tests | 49 new; 4,957 in 215 files. Worker-level over both transports (`test/sync/coordinated/entry-points/budget.test.ts`, 36), with the deadline fired from the harness clock through `__RUN_BUDGET_TIMER`; unit tests for the constants, gate boundaries, timer and late-answer pass-through. Existing entry-point, orchestration and baseline-trace tests unchanged; dormancy allow-lists name `run-budget.ts`. |
| Negative controls | 13 mutations, each restored from a backup. Failures: 23 / 6 / 4 / 4 / 14 / 6 / 2 / 4 / 9 / 10 / 10 / 11 / 4 (ADR 0020 "Run budget"). |
| Bundle | `e866e387…c4cb` (804,240 B) → `9feebe7e…4625` (807,475 B), identical for default, staging and production. Binding reports are unchanged. +3,235 B: the budget module, the late-answer pass-through and the gate. |
| Unchanged | `wrangler.toml`, every binding, variable, `[exports]` entry and secret; provider modes; the cron; `resolveReconciliationLedger()` (`null`); the sequenced service; OpenAPI and Flutter. |
| Provider and Cloudflare access | **None.** No Jolpica request, no Cloudflare account inspection, no staging or operational request, no deployment, no ledger binding, no A3.5 gate run. Wrangler ran only as `--dry-run`. |
| **RB-7 activation checks** | (1) Verify **Workers Paid** before enabling the coordinated environment (step 3). (2) Measure real CPU on the first separately authorized staging runs (step 4), per run type, before enabling the hourly cron (step 6). Neither is done. |
| **Still open** | The two RB-7 checks (O-10). The ledger `[exports]` entry, binding and resolver. Selecting `coordinated`, and every deployment. The hourly cron (O-7). O-9. Running the A3.5 gate. The first provider-backed run (O-15). Verified production alert delivery (OD-1). PR-G (O-16). The decision pack's residual observations: the expired-lease overlap duplicate, untimed DO and KV calls, and the purge batch. *(Superseded in part on 2026-10-06 by §14.0.43: a resolver that reads an optional `RECONCILIATION_LEDGER` binding exists. The `[exports]` entry and binding, and everything else here, stay open.)* |

### 14.0.43 Phase 9B reconciliation ledger resolver - preparatory, unbound, not active

Implemented on **2026-10-06** as preparatory work. The design, the choices
made in implementation and the negative controls are in
[ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md),
"Ledger resolver". **No activation step is complete or authorized:
activation step 1 stays open, and O-10, G5 and G9 are not complete.**

**Acceptance criteria**, each met by the tests and controls below:

1. The hard-coded `null` resolver is replaced by one that reads an optional
   `RECONCILIATION_LEDGER` Durable Object binding and fails closed. The
   `Env` field follows the `PROVIDER_RATE_LIMITER` and
   `SEASON_PUBLICATION_SEQUENCER` conventions, and the client is constructed
   only inside the ledger package.
2. No Wrangler export, binding, migration, provider mode, cron or deployment
   configuration is added. With the committed environments unchanged, the
   resolver answers `null`. Both coordinated entry points stop at
   `ledger-unbound` before a lease, limiter reservation, provider request or
   publication write.
3. Through the real Worker entry points, three cases are covered: a missing
   binding, an injected usable binding, and an injected binding that cannot
   give a usable ledger client. That last case covers both a value that is
   not a namespace and a namespace whose lookup or answer fails.
4. `mock` and `none` keep their behaviour.

| Item | Status |
|---|---|
| Baseline | Clean `master` = `origin/master` = `cf21bf5` (PR #64 merge), no open PR. The resolver answered a hard-coded `null`, staging was `mock`, production `none`, the cron `17 3 * * *`, and no ledger binding existed. |
| Resolver | `src/sync/coordinated/ledger-port.ts` `resolveReconciliationLedger(env)` → `ledger/durable-object.ts` `ledgerClientFor(binding)`. Only a value with `idFromName` and `get` functions gets a `DurableObjectReconciliationLedger`; anything else answers `null`. Resolving calls neither function. A namespace that later fails gives the client's existing bounded `unavailable`, so the run stops at its lease (`failed` / `lease` / `ledger-unavailable`). |
| Worker | `src/config/environment.ts` gains `RECONCILIATION_LEDGER?: DurableObjectNamespace`. `src/index.ts` passes `env` at both call sites: the operator routes and the coordinated run dependencies. No test hook was added. The resolver reads no provider mode. |
| Tests | 32 new; 4,989 in 217 files. The new `test/sync/coordinated/entry-points/binding.test.ts` (17) uses the real resolver, the real entry points and a namespace double that dispatches to a real `ReconciliationLedger` object. The new `test/sync/coordinated/ledger/resolver.test.ts` has 14. The dormancy test and `coordinated-runtime.test.ts` were updated for the new `Env` field. Existing `vi.mock` entry-point tests are unchanged. |
| Negative controls | 6 mutations, each restored from a backup. Failures: 11 / 14 / 1 / 8 / 5 / 1 (ADR 0020 "Ledger resolver"). |
| Bundle | `9feebe7e…4625` (807,475 B) → `052590b6…728d` (818,039 B), identical for default, staging and production. Binding reports are unchanged, and `wrangler types` generates no ledger field. +10,564 B: the Durable Object client and wire decoders, which were tree-shaken until something constructed the client. |
| Unchanged | `wrangler.toml`, every binding, variable, `[exports]` entry, migration and secret; provider modes; the cron; the orchestration, policy and store; the router answers; OpenAPI and Flutter. |
| Provider and Cloudflare access | **None.** No Jolpica request, no Cloudflare account inspection, no credential read, no staging or operational request, no provisioning or deployment. Wrangler ran only as `--dry-run` and `wrangler types`. |
| **Still open** | Activation step 1. The ledger `[exports]` entry and per-environment binding, each separately authorized and cutover-sensitive (staging runbook §6). Selecting `coordinated`, and every deployment. The two RB-7 checks (O-10). The hourly cron (O-7). O-9. Running the A3.5 gate. The first provider-backed run (O-15). Verified production alert delivery (OD-1). PR-G (O-16). |

### 14.0.44 Phase 9B staging reconciliation-ledger binding - committed, not deployed

> **Superseded 2026-10-07 by §14.0.45:** the declaration below was removed
> the same day, before any deployment, and Stage B is parked under the
> no-cost requirement.

Committed on **2026-10-07** as configuration only. The design and its
reasons are in
[ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md),
"Staging ledger binding". **Committed is not deployed**: no staging Worker
carries the binding and no ledger namespace exists. **No activation step is
complete or authorized: activation step 1 stays open, and O-10, G5 and G9
are not complete.**

**Acceptance criteria**, each met by the tests and checks below:

1. The `ReconciliationLedger` class declaration and the `RECONCILIATION_LEDGER`
   binding are committed for staging, following the existing SQLite `exports`
   and per-environment binding conventions. No migration is used.
2. Development and production gain neither the class nor the binding, and
   the resolver still fails closed there.
3. Staging stays `PROVIDER_MODE = "mock"`, production `"none"`, and the cron
   is unchanged. No committed environment selects `coordinated`.
4. Under the committed `mock` and `none` variables, a bound namespace gets no
   lookup. There is no ledger storage call, no provider request and no
   coordinated publication.
5. Nothing deploys it. The repository has no deploy workflow, and CI runs no
   Cloudflare operation.

| Item | Status |
|---|---|
| Baseline | Clean `master` = `origin/master` = `3228725` (PR #65 merge), no open PR. The resolver read an optional binding that no environment declared. Staging was `mock`, production `none`, the cron `17 3 * * *`. Workflows: `pull_request.yml` (Flutter, golden freshness, edge typecheck/lint/format/test/validate/media dry-run, gitleaks) and `render-canonical-goldens.yml` (manual). Neither deploys or holds a Cloudflare credential. |
| Wrangler requirement | Wrangler 4.112 needs no migration. The repository uses `exports`, which Wrangler treats as mutually exclusive with migrations. Nothing forces a production resource: `exports` is inheritable, so an environment's own table replaces the top-level one. A top-level `[exports.ReconciliationLedger]`, the form §14.0.30 sketched, would have entered production's resolved configuration, as `SeasonPublicationSequencer` already has. It was not used. |
| Configuration | `[env.staging.exports.ProviderRateLimiter]`, `[env.staging.exports.SeasonPublicationSequencer]` (both restated exactly) and `[env.staging.exports.ReconciliationLedger]`, each `type = "durable-object"`, `storage = "sqlite"`. `[[env.staging.durable_objects.bindings]]` `RECONCILIATION_LEDGER` → `ReconciliationLedger`. Header comment corrected. |
| Resolved configuration (`unstable_readConfig`) | Development and production byte-identical to `3228725`. Staging differs only by the `ReconciliationLedger` export and the `RECONCILIATION_LEDGER` binding. Vars, KV, cron and `migrations: []` unchanged. |
| Dry-runs | `wrangler deploy --dry-run` for staging, production and the top level, each exit 0. Staging lists `PROVIDER_RATE_LIMITER`, `SEASON_PUBLICATION_SEQUENCER`, `RECONCILIATION_LEDGER`, `GRIDVIEW_DATA` and the five unchanged vars. Production lists only `PROVIDER_RATE_LIMITER` with `ENVIRONMENT` and `PROVIDER_MODE = "none"`. Bundle `052590b6…728d` (818,039 B) in all three, unchanged from §14.0.43. `wrangler types` now emits `RECONCILIATION_LEDGER` for staging only. |
| Tests | 7 new in `test/config/staging-ledger-binding.test.ts`: Wrangler's own resolution per environment, plus the committed staging (`mock`) and production (`none`) variables with a counting namespace bound, through the scheduled handler, `sync/full` and all eight reconciliation routes. The dormancy test now pins the staging-only declaration. 4,996 in 218 files. |
| Negative controls | 5 mutations, each restored from a backup. Failures: staging omits a restated registration 3; top-level registration instead 3; binding removed 2; operator routes skip the mode check 2; staging leaves `mock` 3. |
| Comments | Code comments and test titles that said no committed environment declares the binding now describe it as declared for staging only, and point to `GridView_Environments.md` for live state. No code changed. |
| Unchanged | Every source behaviour, the resolver, the orchestration, the router answers, provider modes, the cron, attribution, publication, OpenAPI and Flutter. |
| Provider and Cloudflare access | **None.** No Jolpica request, no Cloudflare account access, no credential read, no deployment, no A3.5 gate run. Wrangler ran only as `--dry-run`, `wrangler types` and the local configuration reader. |
| **Still open** | Deploying the binding: a separately authorized, cutover-sensitive staging deployment, preceded by RB-7 check 1 (Workers Paid). Activation step 1. Selecting `coordinated`. The second RB-7 check (O-10). The hourly cron (O-7). O-9. Running the A3.5 gate. The first provider-backed run (O-15). Verified production alert delivery (OD-1). PR-G (O-16). |

### 14.0.45 Phase 9B staging reconciliation-ledger binding - removed before deployment; Stage B parked

Removed on **2026-10-07**, the day §14.0.44 committed it, before any
deployment. The owner's no-cost requirement authorizes no Workers Paid plan
and no other paid service, and the account is on Workers Free. The ledger
serves only `coordinated` mode, which RB-7 check 1 puts behind Workers Paid.
Deploying the binding (Stage B) is therefore **parked**, and so is the
coordinated runtime. The dormant ledger implementation, its class export and
the fail-closed resolver (§14.0.43) stay. **No activation step is complete or
authorized: activation step 1 stays open, and O-10, G5 and G9 are not
complete.**

| Item | Status |
|---|---|
| Baseline | Clean `master` = `origin/master` = `3a9c0f3` (PR #66 merge), no open PR. Live staging was version `cc8d9a54-e2ed-4475-8696-d2e5ec66b275` (Stage A, 2026-10-07, operator-recorded source `3228725`) at 100%. |
| Never created (read-only, 2026-10-07) | `wrangler versions view` of all ten staging versions: none has a `RECONCILIATION_LEDGER` binding. The three July versions bind no Durable Object, and the other seven bind only `PROVIDER_RATE_LIMITER` and `SEASON_PUBLICATION_SEQUENCER`. The live version lists `ReconciliationLedger` only as a named handler, the class exported as code, which provisions nothing. The account's Durable Object namespace list holds exactly two, both for `gridview-api-staging`: `ProviderRateLimiter` and `SeasonPublicationSequencer`. |
| Configuration | `wrangler.toml` is byte-identical to `3228725`: staging's own `exports` table and the `RECONCILIATION_LEDGER` binding are gone, and the header comment is back to describing two provisioned staging bindings. |
| Resolved configuration (`unstable_readConfig`) | Staging is identical to `3228725` (Stage A) and differs from `3a9c0f3`. Development and production are identical across `3228725`, `3a9c0f3` and this change. Staging: the two top-level `exports` entries, the two DO bindings, `migrations: []`, `mock`, cron `17 3 * * *`. |
| Dry-runs | `wrangler deploy --dry-run` for staging, production and the top level, each exit 0. Staging lists `PROVIDER_RATE_LIMITER`, `SEASON_PUBLICATION_SEQUENCER`, `GRIDVIEW_DATA` and the five unchanged vars. Bundle `052590b6…728d` (818,039 B) in all three, byte-identical to the bundle Stage A deployed. |
| Source | Every `src` file is byte-identical to `3228725`. Only §14.0.44's comments had changed there, and they again say no committed environment declares the binding. |
| Tests | Test files other than the one below are back to their `3228725` content. `test/config/staging-ledger-binding.test.ts` became `test/config/ledger-binding-absent.test.ts` (7). It pins staging's resolved `exports` and bindings to the Stage A pair, rules out a staging `exports` table, keeps development and production unchanged, and checks that the resolver answers `null` for every environment's declared bindings. The bound-namespace test of the committed `mock` and `none` variables is kept. Suite: 4,996 tests in 218 files, the same count as §14.0.44. |
| Negative controls | 3 mutations of `wrangler.toml`, each restored and re-checked byte-identical to `3228725`. Failures: the §14.0.44 file back 4; a staging ledger binding alone 3; a staging `exports` table restating only the two top-level entries 1. |
| Unchanged | Every source behaviour, the resolver, the orchestration, the router answers, provider modes, the cron, attribution, publication, OpenAPI and Flutter. |
| Provider and Cloudflare access | **Read-only Cloudflare only.** `wrangler deployments status`, `wrangler versions list` and `wrangler versions view` for staging, and two `GET`s: the account list and its Durable Object namespaces. No deployment, no trigger change, no Jolpica request, no sync, no A3.5 gate run. |
| **Still open** | Stage B: a new owner decision on cost first, then a separately authorized, cutover-sensitive staging deployment. Activation step 1. Selecting `coordinated`. The RB-7 checks: check 1 was answered Workers Free, and check 2 has not been done. The hourly cron (O-7). O-9. Running the A3.5 gate. The first provider-backed run (O-15). Verified production alert delivery (OD-1). PR-G (O-16). |

### 14.0.46 Phase 9B offline season-batch generator - dormant, offline

> **Renamed 2026-10-21 (ADR 0028 D5):** the capture eligibility rule below is now `isBatchCaptureEligible`, still five hours; the runtime's `isEligible` moved to + 1 h 30 min and no longer governs batches.

Implemented on **2026-10-07** as PR-1 of the private decision pack "Real
Jolpica data in a test APK at zero cost" (2026-10-07). The pack is at
`1d31872`. It recommends a curated batch over Workers Free invocations or a
scheduled runner. This change implements only the offline generator.

**Not authorized by this change:**
- a real provider capture;
- a capture tool;
- a guarded ingest route;
- a staging publication;
- a test-APK build;
- any change to the decision pack's other items (DP-2 to DP-10).

| Item | Status |
|---|---|
| Baseline | `master` = `origin/master` = `1d31872` (PR #67 merge). Live staging is Stage A `cc8d9a54-…` (source `3228725`), untouched. |
| Tool | `services/edge-api/scripts/season-batch/` (`capture.ts`, `replay.ts`, `generate.ts`, `canonical-json.ts`, `entry.ts`, `cli.mjs`, `cli-guards.mjs`, `README.md`). Run with `npm run season-batch:generate -- --capture <dir> --out <dir>`. The CLI bundles `entry.ts` with the pinned esbuild into a private temporary module. |
| Input | One capture directory **outside the repository**: `capture.json` (`gridview-jolpica-capture` v1: season, `observedAt`, `classificationRounds`, and per response the URL, status, content type, file, size and SHA-256), plus exactly the body files it names. |
| Pipeline (reused, unchanged) | Replay transport → `ProviderHttpClient` (host allow-list, content-type, 2 MiB cap) → the five Jolpica ports (normalization, curated mappings, ADR 0024 deep payload validation) → `MultiSourceCoordinator` (one port, concurrency 1), with the runtime planner's resource order → `curatedSeasonMetadata` (O-14) → `assembleSeasonSource` (completeness, ADR 0026 spans and A7, A3.5 standings coherence, referential integrity) → `generateSnapshotSet` → `runtimeSnapshotValidator` → `deriveParticipationGuard` (D14/D15). The runtime eligibility rule (`calendarAnchorsOf` + `isEligible`, anchor + 5 h) must give exactly the declared rounds. |
| Output | `artifact.json` (`gridview-season-batch` v1: `release`, the assembled `source` and every snapshot document) and `manifest.json` (`use: review-only`, `review.status: unreviewed`, generator commit and tree state, response and capture digests, artifact SHA-256, per-document SHA-256, counts, Jolpica attribution record). Canonical JSON, LF, byte-deterministic. Provenance is in the manifest only. |
| Fail closed | 20 closed reasons (`seasonBatchFailures`). The first problem refuses the whole capture, and nothing is written. Detail values come only from existing closed vocabularies. |
| Offline by construction | The replay is the only transport and never calls `fetch`. The CLI disables `fetch` before loading the generator. No `src` file imports the tool, and its source reads no environment variable or credential. Capture and output paths inside the repository are refused after symlink, junction and short-name resolution. Both output files are written, or neither. `capture.json` (1 MiB) and every body (its declared `byteLength`, itself capped at the client's 2 MiB) are read once each, into a buffer of the bound plus one byte on one open handle. There is no stat-then-read. An oversized file is refused (`capture-manifest-oversized`, `capture-body-oversized`) without being read in full, and nothing is written. This is the fix for the Codex P2 on PR #68. |
| Differs from a Worker publication | The release label is `<observedAt>-batch`, not `<clock>-coordinated`. `generatedAt` and `sourceUpdatedAt` are both `observedAt`, not the clock and the monotonic `nextOrderingInput`. So document `meta` differs. A future ingest would regenerate from `source`. The plan is the publication plan of a manual run: every eligible round, no cadence slots. |
| Not applied | The ledger-based multi-check acceptance (§10.4.1: settling confirmations, staged corrections) needs history a single capture lacks. Human review of the manifest stands in for it. The D14-D16 guard still applies at any future publication. |
| Worker | Unchanged: no route, `wrangler.toml`, binding, provider mode, cron, OpenAPI or Flutter change. `wrangler deploy --dry-run` for staging and production: bundle `052590b6…728d` (818,039 B), byte-identical to Stage A, with no season-batch code. |
| Tests | `test/season-batch/` (86): 31 generator tests over the existing synthetic Jolpica envelopes, built from committed curated content only; 4 dormancy tests; 19 unit tests (replay accounting, capture decoding, the curated-metadata gate, canonical JSON); 23 CLI tests (arguments, tree state, physical paths through a junction, end-to-end spawns into temporary directories, and oversized or non-regular capture files); 9 bounded-read tests, including one that wraps the real file handle and shows that no read requests or allocates more than the bound plus one byte from a 3 MiB file. Full suite: 5,082 tests in 223 files (+86 tests and +5 files over `1d31872`, which had 4,996 in 218). |
| Negative controls | 9 mutations, each restored byte-identical. Failures: eligibility check removed 4; digest check removed 1; unrequested-recording check removed 1; non-200 check removed 1; a `fetch` call injected 13; `physicalPath` replaced by lexical `resolve` 2; bounded-read oversize check removed 5; whole-file allocation in place of the bound 1; `capture.json` bound raised to 4 MiB 1. During that mutation, the end-to-end link test wrote the synthetic fixture artifact through the junction into an untracked `services/edge-api/.season-batch-out/`. That shows what the guard prevents. The output was removed and never staged. |
| Defensive checks with no fixture path | `coordination-not-completed`, `calendar-unanchored`, `generation-failed`, `snapshot-validation-failed`, `participation-guard-invalid`, `document-set-invalid` and `artifact-not-canonical` cannot be reached through the real ports from valid fixtures: an upstream check refuses first. They stay as fail-closed backstops. Each is a closed `seasonBatchFailures` member, and none can yield an artifact. |
| Provider and Cloudflare access | None. No Jolpica request, no Cloudflare call, no credential read, no private capture or generated data committed. The dry-runs need no authentication. |
| **Still open** | Every other pack item: DP-2 (ingest format), DP-3 (capture authorization, and a capture tool), DP-4 (ingest deployment), DP-5 to DP-10, O-9, the test-APK path, the Stage A soak. |

### 14.0.47 Test-only frozen-data APK path - offline, never run on real data

Implemented on **2026-10-07**, after PR #68 merged as `a6c6dcf`. It is the
smallest test-APK path of PR #68's "Assessment 1": no staging publication,
no ingest, no Worker change. **Not authorized by this change:** a real
provider capture, a real-data APK build or any distribution of one.

| Item | Status |
|---|---|
| Baseline | `master` = `origin/master` = `a6c6dcf`. Live staging untouched. |
| Converter | `npm run season-batch:fixtures` (`scripts/season-batch/fixtures.ts`, `fixtures-cli.mjs`, `fixtures-guards.mjs`). Input: a batch directory holding exactly `artifact.json` and `manifest.json`, and the SHA-256 of the manifest the owner reviewed. It refuses a different manifest, a non-canonical or unknown-shaped one, one generated from a dirty tree, a capture digest that does not match its responses, an artifact or document that does not match its digest, documents that do not regenerate exactly from the artifact's own `source` through `generateSnapshotSet`, a missing required document, an unmappable name, and a Jolpica attribution that differs from the bundled record. 17 closed reasons. Output, outside the repository and all-or-nothing: one envelope per fixture name of PR #68's mapping table, exactly the Worker's public `{ data, meta: { ...meta, requestId } }` with a fixed `requestId`, each validated against the OpenAPI contract, plus `frozen-dataset.json` (origin, capture instant, credited sources, batch hashes, every file's size and SHA-256). No `status.json`: the Worker computes `/v1/status`. |
| Origin | `--origin provider-capture` or `synthetic`, declared, never inferred. A synthetic batch credits no source and the app keeps calling it sample data. |
| Build procedure | `npm run season-batch:frozen-apk` (`frozen-apk.mjs`). It verifies the fixture directory against its descriptor, then re-declares the batch, the reviewed manifest SHA-256 and the origin, reconverts the batch through the converter CLI into a private temporary directory, and requires the fixture directory to be exactly that conversion, byte for byte. It refuses an export whose root carries its own `flutter` launcher. It then exports the committed tree with `git archive` into a new directory outside the repository, replaces only the export's `assets/dev_fixtures/`, runs `test/frozen_data/bundled_fixtures_test.dart` there, and builds `flutter build apk --debug --flavor staging` with `APP_ENV=staging` and `DATA_SOURCE=fixture`. The APK and a build record go to `--out`. It refuses on Windows a work path over 80 characters, which breaks the 260-character limit inside Gradle. The production flavor, release signing, `pubspec.yaml`, Gradle and the normal build are unchanged. |
| App | `fixtureDataIdentityProvider` reads the descriptor only when the build serves fixtures. A provider capture: banner "Frozen test data captured <date> — not live, no updates", Settings data source "Frozen test data captured <date>", and Jolpica credited as "a fixed snapshot of data from this source, captured <date>. It receives no updates." with the existing licence, modification and non-endorsement notices. No descriptor or a synthetic one: unchanged "Sample data". An unreadable descriptor: "Test data of unverified origin". `content/attribution/data-sources.json` is unchanged and Jolpica stayed `dormant` for every normal build (until `data-sources-v2`, §14.0.52). |
| Repository guard | `test/season-batch/tracked-data.test.ts` fails if `git ls-files` (index included) holds a capture, batch, descriptor, build record, converted envelope (`requestId` `frozen-…`), Jolpica response body (`"MRData"`), APK or AAB, or any `assets/dev_fixtures/` file other than the three committed samples. |
| Runbook | [`GridView_Frozen_Test_APK_Runbook.md`](../operations/GridView_Frozen_Test_APK_Runbook.md): the exact capture, generation, review, conversion, build and install commands. **Such an APK shows a fixed snapshot and receives no live updates.** |
| Tests | Edge API: 82 new (34 converter, 37 CLI, build procedure and guards, 11 repository guard); `test/season-batch/` 168 (86 before); full suite 5,164 in 226 files (5,082 in 223 before). Flutter: 31 new in `test/frozen_data/` (descriptor and identity 18, bundled fixtures 2, labels and attribution 11); full suite 2,043. |
| End-to-end (synthetic) | Synthetic capture → generator (102 documents) → converter (104 fixtures + descriptor, origin `synthetic`) → full build from an export of `216bd04`: the bundled-fixture test passed against all 104 converted files inside the export, and `com.sejuma.gridview.staging` `1.2.1-staging` debug APK was built (172,111,026 B, SHA-256 `93338c1f…36aa`). After the review fixes it was rebuilt through the reconversion-bound arguments into a byte-identical APK. The APKs and the exports were deleted. |
| Negative controls | Mutations, each restored byte-identical. Converter: manifest digest check removed 3 failures; document digest check removed 1; source regeneration removed 1; dirty-tree check removed 1; synthetic batch credited to Jolpica 3. Build: reconversion comparison disabled 3; the `isInside` fix reverted 1. App: descriptor read outside fixture builds 1; frozen credit not applied 1. Repository guard: a converted `calendar-2026.json` and `frozen-dataset.json` staged into `assets/dev_fixtures/` failed it with five violations, and it passed again once they were unstaged. A batch generated from a dirty tree was refused as `manifest-tree-dirty`. |
| Review | A local review pass found no critical issue. Fixed: the build trusted a self-attested descriptor (now bound by reconversion); `isInside` treated a child named `..x` as outside the repository (a PR #68 guard, now whole-segment); a `flutter` launcher at the export root could shadow the real one; the repository guard scanned only `.json` (now also `.jsonl`, `.ndjson`, `.txt`). **Residual:** the origin is the operator's declaration and cannot be checked from the data, because the generator accepts only Jolpica URLs. A real capture declared `synthetic` would be labelled sample data with the `dormant` status line, though Jolpica F1, its licence and notices stay on the card. |
| Worker | Unchanged: no `src`, route, `wrangler.toml`, binding, cron, provider mode or OpenAPI change. Dry-run bundle for staging and production `052590b6…`, 818,039 B, unchanged. |
| Provider and Cloudflare access | None. No Jolpica request, no Cloudflare call, no credential, no deployment. |
| **Still open** | A separately authorized real capture and the owner's local build and install (runbook steps 2-7). DP-2 to DP-10, O-9 (the normal app's `data-sources-v2`), any sharing of a real-data APK. |

### 14.0.48 Phase 9B off-calendar 2026 circuit `jeddah` - curator-approved, dormant

Prepared on **2026-10-07** from `master` `889043e` (PR #69). **Content,
evidence, documentation and tests only. No `src` change, nothing deployed,
no provider or Cloudflare request.** The canonical identity and the dataset
version are **proposed for curator review**; the PR stays unmerged until the
curator decides. *Curator decision 2026-10-08:* all three values were
approved exactly as proposed.

| Item | Status |
|---|---|
| Trigger | The first owner-authorised frozen-APK capture (runbook step 2; 22 `GET`s on 2026-10-07, all HTTP 200) could not be generated. `season-batch:generate` refused it as `assembly-withheld` / `resource-unavailable`: `/2026/circuits/` returned 24 rows, and the 24th, `jeddah`, had no curated mapping, so the whole `season-circuits` resource failed (ADR 0022 D10). |
| Evidence | [Provider Evaluation §8.13](GridView_Provider_Evaluation.md): the circuit-resource response (`Date` 2026-10-07T22:41:15Z, SHA-256 `ece55e51…8a08`), re-verified offline together with every other body of the private capture. **24 circuit-resource rows, 23 calendar races**: 23 rows are the calendar circuits curated in §14.0.15, and `jeddah` (Jeddah Corniche Circuit, Saudi Arabia) is used by no 2026 round. This identifies gap M8. The raw capture stays private. |
| Proposed identity | Circuit registry **23 → 24**: `jeddah-corniche`, display name "Jeddah Corniche Circuit", `id` and `name` only. The ID names the venue rather than the city (as `marina-bay`, `las-vegas-strip`), so a later Saudi venue cannot collide with it. It duplicates no identity in any curated registry, and no provider value became an ID. |
| Mapping and evidence | One exact Jolpica mapping `jeddah` → `jeddah-corniche` for season 2026, and one evidence identity citing §8.13. Totals: **94** exact mappings, **97** approved evidence identities, three acknowledgements (all OpenF1, unchanged). |
| No race invented | No event identity, locator, round, driver or constructor entry, or override exists for it. The calendar, the 23 event identities and the 23 event mappings are unchanged. |
| Rule unchanged | ADR 0022 D10 stands: every circuit-resource row resolves or the whole resource fails, and no row is dropped. No calendar filter or row count was added; the port and assembly code are unchanged. |
| Dataset version (O-14) | `datasetVersion` `2026.09.29.1` → **`2026.10.07.1`**, because curated 2026 identities and mappings changed. Proposed with the identity, pending curator confirmation. The label is unchanged. *Confirmed 2026-10-08.* |
| Tests | Pinned: the circuit dataset (`circuit-dataset-2026.test.ts`, now three passes, reconstructing §8.13's table, checking that no event, entry or override names the identity, and checking the new version), the circuits port (24 resource rows against 23 calendar races, the real 24 rows resolve), the constructor, driver and validator totals, and O-14. **Rejection path unchanged and tested:** the real 24 rows without the `jeddah` mapping fail the whole resource with exactly one bounded `jeddah` signal; a 25th unmapped row fails it; the generator withholds a season whose circuit resource has an extra unmapped row; a registry without the mapping leaves `jeddah` unresolved. |
| Mock output | The mock provider publishes every registry circuit, so the mock snapshot gains one document, `circuit:jeddah-corniche` (storage writes 97 → 98 per sync). `test/sync/baseline/whole-season-trace.json` was re-recorded by `wholeSeasonTrace()`. Only the storage counts and hashes and the cache-purge response body (its URL list) changed; every other response, status and log line is identical. The deployed Stage A staging Worker is unaffected until a separately authorized redeploy. |
| Worker bundle | Dry-run `052590b6…728d` (818,039 B) → `c7bac3d4…b169` (818,886 B), identical for default, staging and production. The +847 B are the registry row, the mapping record and the dataset version: curated JSON only. |
| Replay of the private capture | Offline, from a clean tree at `3e71344` (this change's first commit). The 22 preserved response bodies were re-verified against `capture.json` (SHA-256 `279de9dd…dcd97`), and `season-batch:generate` then **succeeded** where `889043e` had refused the same capture: 116 documents (including `circuit:jeddah-corniche` with `grandPrix: null`), 23 calendar rounds, classified rounds 1-16, 24 circuits, 32 drivers, 11 constructors, 23 + 11 standings rows, 352 participation facts, `contentVersion` `2026.10.07.1`. Manifest SHA-256 `47d296b3…a2df` (24,793 B), artifact `0475a739…e371` (645,788 B), `generator.treeClean` `true`, 22 responses all HTTP 200 on `api.jolpi.ca/ergast/f1/2026/`, attribution Jolpica F1 / CC BY-NC-SA 4.0. A second run was byte-identical. Spot checks against the raw responses agree: round 12 (Norris, Antonelli, Russell), round 16 (Verstappen, Antonelli, Hamilton), and the round-16 leaders (Antonelli 320, Mercedes 556). The batch is review-only, stays outside the repository, and was not converted. It must be regenerated from the merged `master` before use. |
| Curator decision | **Approved 2026-10-08**, exactly as proposed: the circuit identity `jeddah-corniche`, the display name "Jeddah Corniche Circuit" and `datasetVersion` `2026.10.07.1`. |
| **Still open** | Merge; regenerating the batch from the merged `master`; the owner's review, conversion, build and install (runbook steps 4-7). |

### 14.0.49 Jolpica calendar chronology on Home and Calendar - fix, no contract change

Prepared on **2026-10-12** from `master` `79b13dd` (PR #70). **Generator,
client rule, tests and documentation. No contract, OpenAPI, enum, Drift
schema, `wrangler.toml` or provider change; nothing deployed; no Jolpica,
Cloudflare or staging request; no fixture conversion, APK build or phone
change.** Decision: [ADR 0022 A11](../adr/0022-curated-provider-identifier-mappings.md).

| Item | Status |
|---|---|
| Trigger | The `79b13dd` frozen APK (§14.0.48 follow-up) showed "Next Grand Prix: Australian GP R1" and "No upcoming events" on Home, with no latest result, while Calendar highlighted nothing. The generated Home had `featuredEvent` round 1, `upcomingEvents` 1-3, `latestCompletedEvent` `null` and `Season.currentRound` 1. |
| Cause | Server: Home and `currentRound` took "the first event that is not `completed`", and every Jolpica status is `unknown` (A6). Client: Calendar's relevant event, Home's upcoming list and the latest finished event were chosen from weekend dates only, and Jolpica publishes none (A8). |
| Rule | One rule in `services/edge-api/src/snapshots/season-chronology.ts` (generation instant) and `lib/features/shared/domain/relevant_event.dart` (device clock). Settled = `completed` or `hasResults`, never rewriting the status. Authoritative statuses keep their old rule. An `unknown` event is placed by its race session's UTC start, else published dates, else its round after the last settled or past round. |
| Home focus | `HomeDashboardDao` keeps the snapshot focus unless it is `unknown`, unsettled and its own stored race start has passed (`hasFeaturedEventLapsed`); then the Calendar's relevant event, else the latest result. A settled focus is post-race ("Latest Grand Prix"). |
| Published floor | The device stores race times only for the Home focus and opened Grand Prix screens, so Home, `CalendarDao.nextEvent` and the Calendar state never place an undated `unknown` round before the stored `Season.currentRound`, which the generator computes from every race time. Without it, a snapshot generated after a race started but before its classification would have Calendar mark that round next while Home featured the following one (review finding, fixed in the second commit). |
| Labels | The latest-result card keeps the event's own "Status unknown" chip. With no classification cached it now says "Classified result available — open the Grand Prix to view it" (es: "Hay un resultado clasificado: abre el Gran Premio para verlo") for an event with `hasResults`, and "Result unavailable" only for one without. Nothing is labelled "Completed" on elapsed time. |
| Mock output | Unchanged: the full suite, including `test/sync/baseline/whole-season-trace.json`, passes without re-recording. |
| Tests | Edge API: `test/snapshots/season-chronology.test.ts` (13: capture instant, pre-season, weekend in progress, race started without a result, aging, missing times, dated `unknown`, no future races, nothing determinable, authoritative statuses, `in_progress`, authoritative season end, generated Home/season/calendar/bootstrap). Flutter: `test/domain/unknown_status_chronology_test.dart` (18), two temporal-phase cases, four `HomeDashboardDao` cases (Home and `CalendarDao.nextEvent` agree at the capture instant, after aging, with a published `currentRound` past an unclassified round, and when the final round lapses), one Calendar-state case and three latest-result widget cases. Third commit: two server ordering cases and two client latest-result cases. Totals: Edge API 5,189, Flutter 2,071, all passing; `flutter analyze`, `dart format`, `tsc`, ESLint clean. |
| Worker bundle | Dry-run `c7bac3d4…b169` (818,886 B) → `ab309eff…4010` (822,782 B) at `635436c`, identical for default, staging and production (`7ffc87bf…6c3a`, 821,464 B, at the first commit; `d1018140…120f`, 822,244 B, at `3c81e83`). |
| Replay of the private capture | Offline, from a clean tree at `b730ad6` (this change's first commit), no provider request. `season-batch:generate` over the 2026-10-07 capture: 116 documents, classified rounds 1-16, `treeClean` `true`, manifest `7725e79a…e0c8`, artifact `8c519b8b…9714`. Against the `79b13dd` batch only `home`, `season` and `bootstrap` differ; the artifact `source` and the `calendar` document are identical. Home: `featuredEvent` round 17 Singapore with its race session `2026-10-11T12:00:00Z`, `latestCompletedEvent` round 16 (`hasResults` `true`, status `unknown`), `upcomingEvents` 17-19, `currentRound` 17. Every calendar status is still `unknown` and every date still `null`. The same documents and the batch's season row (`currentRound` 17), written through the Flutter DTO mappers and Drift DAOs in a throwaway test (not committed), re-run after the second commit with the same output: at the capture instant and on 2026-10-10 Home features 17 (snapshot focus, "Next Grand Prix"), latest 16, upcoming 18-20, and `CalendarDao.nextEvent` is 17; on 2026-10-12 both move to 18 with latest 16 and round 17 neither completed nor latest. The batch stays private in `~/.gridview/frozen/2026-10-07/batch-b730ad6/` and was not converted. |
| Review | A read-only code review of the first commit found no constraint violation. Fixed: the Home/Calendar divergence on a fresh snapshot (published floor above) and two ADR wording points (the generator keeps authoritative cancelled events; `hasResults` on a non-`completed` authoritative event now settles it). Kept as designed and documented in A11: Home moves to the following round from a race's start until its classification (no grace period is manufactured). Noted, not changed: an invalid generation instant throws (every caller passes a valid ISO instant), and the client's date-window "in progress" rule can still win for an `unknown` source that publishes dates, which Jolpica does not. |
| Codex review | Two P2s on `c14065e`, both fixed in `3c81e83`: the generator now orders `ahead` like the client (start date, the race date standing in, when both events have one, else round), so a rescheduled round is next on both sides, and `latestSettled` orders by end date like the client; on the client a classified result now counts as finished under any status, so an authoritative non-`completed` event with `hasResults` is never in no bucket. Replayed again from a clean tree at `3c81e83`: manifest `d095159b…f066`, artifact byte-identical to the `b730ad6` batch (`8c519b8b…9714`), and the Flutter replay output unchanged. Private in `batch-3c81e83/`. |
| Cross-layer cases | Owner review of `ea5413a`. (1) A round rescheduled after later rounds: the generator ordered upcoming events by date while the client's upcoming list kept round order, so with published dates Home listed the rescheduled round before an earlier race and its first upcoming entry could differ from the Calendar's next. (2) An event with `hasResults` while its authoritative status still read `in_progress`: the generator settled it, but the Calendar highlighted it as live and Home's phase called it a race weekend. Both reproduced against the shared cases before the fix (Home upcoming `[17, 19, 20]` instead of `[19, 17, 20]`; Calendar next 17 instead of 18). Fixed by one repeated selection for the next event and the upcoming list on both layers (`orderByStart` / `_earliest`), and by letting a result outrank `in_progress` in `resolveRelevantEvent` and the Home phase, with the status left as published. New: `test/fixtures/chronology/cross_layer_cases.json` (four cases: dated reschedule, Jolpica-shaped reschedule with and without the round's Grand Prix opened, result while `in_progress`), read by `services/edge-api/test/snapshots/cross-layer-chronology.test.ts` (generator: featured, `currentRound`, latest, upcoming) and `test/database/cross_layer_chronology_test.dart` (phone: Home focus, Home upcoming, `CalendarDao.nextEvent`, Calendar relevance, latest, unchanged statuses), plus unit cases on both sides. Residual, documented in A11: a Jolpica-shaped rescheduled round whose race time is not stored is kept off the phone's upcoming list. Replayed from a clean tree at `635436c`: manifest `a9120eb7…51ef`, artifact byte-identical (`8c519b8b…9714`), Flutter replay output unchanged; private in `batch-635436c/`. Totals at `635436c`: Edge API 5,196 and Flutter 2,082. Locally, the four `frozen build: prepare-only export` tests in `test/season-batch/fixtures-cli.test.mjs` exceeded vitest's 5 s default (each runs `git archive` of the repository, about 3.1 s on this machine at both `ea5413a` and `635436c`); all 37 in that file pass with `--testTimeout=60000`, and CI runs them unmodified. |
| Residual | The calendar document carries no race times, so on the device an undated round is placed by its position. An aging snapshot therefore keeps calling round 18 next after its real date (the 2026-12-31 replay still shows 18), unless its Grand Prix screen was opened. The frozen banner states that the data does not update. Carrying race times in the calendar summary would need a contract and Drift change and was not made. |
| **Still open** | Review and merge; then, if wanted, a batch regenerated from the merged `master`, the owner's review, conversion, build and install (runbook steps 3-7). The installed `79b13dd` APK keeps the old behaviour. |

### 14.0.50 Frozen-APK UI findings - Flutter only, no data or contract change

Prepared on **2026-10-12** from `master` `f2be701` (PR #71). **Flutter
presentation, tests and documentation. No contract, OpenAPI, Drift schema,
fixture, registry, Edge API or Android change. Nothing was deployed, no APK
was rebuilt or installed, and there was no Jolpica, staging or phone
request.** Trigger: the 2026-10-12 install of the `f2be701` frozen APK on the
reference phone (runbook §7).

| Item | Status |
|---|---|
| Data and updates | The explanation under the card promised that new information downloads on start and refresh. That is false for every `DATA_SOURCE=fixture` build. Only `DATA_SOURCE=remote` keeps `settingsDataOfflineExplanation` unchanged. A fixture build (fixture mode, or fixture data served) shows `settingsDataFrozenExplanation` (en and es) when its descriptor is a `provider-capture` (`FrozenCaptureData`), with the capture date and a statement that nothing updates. Every other fixture build shows `settingsDataBundledExplanation` (en and es), which says the bundled data does not download updates and never calls it captured. That covers the committed sample fixtures, synthetic batches, data of unverified origin, data not yet identified, and production refusing fixture mode. |
| Environment badge | The DEV/STAGING badge floated at the top centre over the app bar and covered titles (Grand Prix detail, Acknowledgements, Spanish "Clasificaciones"). It also had no `Material` ancestor, so its text rendered with the yellow debug underline. `EnvironmentBadgeOverlay` now gives the badge its own strip in non-production builds. The strip takes the top safe area and the app bar's colour and system overlay style, and the app lays out below it with the top padding removed. In production it returns the app unchanged. |
| Team colours and driver codes | Traced to the data, not the app. A frozen batch takes colours and codes only from the curated registries (ADR 0022 D5, ADR 0026 D2 and D8). These give colours to 6 of the 11 constructors and codes to 7 of the 2026 drivers, and the app shows exactly those. Standings rows have no code slot, by design. Nothing was changed or invented. The gap and its curation decision are recorded in the runbook §7. |
| Tests | `test/app/environment_badge_layout_test.dart` (93 cases). Seven screens × 320×568 and 360×640 × en and es × 1.0, 1.3 and 2.0 text scale, with a 24 px status-bar inset. Each case checks that the badge stays clear of the status bar, that every app bar starts below the badge at exactly toolbar height, and that no app-bar text overlaps the badge. Also: a DEV case, the strip ignoring taps, and the production layout. Against the old overlay the staging cases fail. Nine Data and updates explanation cases in `test/frozen_data/frozen_label_test.dart`: frozen en/es, sample, synthetic, unverified, bundled es, production in fixture mode, and remote en/es with the mode pinned. The five bundled cases fail against the first wording. `pumpApp` gained an optional `dataSourceMode` override. None of the three Data and updates goldens changed: `settings_data` is a remote build and the other two are frozen. Four new goldens rendered on Linux by `render-canonical-goldens.yml`: `settings_data_frozen_en`, `settings_data_frozen_es`, `settings_acknowledgements_staging_badge` (320×640, 200%) and `grand_prix_detail_staging_badge_es` (320×568, 130%). The test host's `environmentBadge` flag defaults to off, so every existing golden is unchanged. |
| **Still open** | Review and merge. A frozen APK built from the merged `master` would show the fixes. The installed `f2be701` APK keeps the old behaviour. Curated team colours and driver codes need an owner decision. |

### 14.0.51 Phase 9B guarded staging season-batch ingest - disabled, never run

> **Renamed 2026-10-21 (ADR 0028 D5):** batch verification's completeness rule is `isBatchCaptureEligible` (five hours, unchanged), no longer the runtime's `isEligible`.

> **Dated note (2026-10-13).** "Disabled" records this change. Committed
> staging enables the route since §14.0.53. No deployed Worker contains it,
> and it has never run.

Implemented on **2026-10-12** from `master` `4c60f87` (PR #72) as PR-2 of the
private decision pack "Real Jolpica data in a test APK at zero cost"
(2026-10-07). **Edge API, offline tooling, tests and documentation. No
`wrangler.toml`, provider mode, cron, binding, attribution status, OpenAPI,
Flutter or deployment change. No Jolpica, Cloudflare, staging or phone
request.**

**Contract choices the pack left open, decided by the owner on 2026-10-12
before implementation:**
1. *Retry binding.* The sequencer admits an equal ordering input, so a retry
   after an unreported commit would have minted a duplicate release (pack
   §6). The submission therefore names the active release it was reviewed
   against (`expectedActiveVersion`, required). Any other active release
   refuses it before anything is read or written, and the D14/D15 guard and
   the `prepare` CAS bind to that version.
2. *Attribution gate.* The ingest refuses while the bundled record credits
   the batch's source as anything but `active` (DP-7), so it cannot publish
   real data until a separate change activates `data-sources` (O-9).

| Item | Status |
|---|---|
| Route | `POST /internal/admin/season/ingest` (`src/admin/season-ingest-route.ts`), behind `ADMIN_TOKEN`, not in OpenAPI. `200` applied; `409` admission refusal or a publication that did not commit; `422` verification refusal; `400` not a submission or another season; `413` over 2 MiB (declared or streamed, never read past). `Cache-Control: no-store`. |
| Admission (`src/ingest/service.ts`) | Before the body is read: `ingest-disabled` (`SEASON_BATCH_INGEST` unset - every committed environment at this change; committed staging sets `2026` since §14.0.53, and every deployed Worker still lacks the route), `ingest-misconfigured`, `environment-not-permitted` (not staging; production never), `provider-mode-coordinated`, `authority-not-sequenced`, `attribution-not-active` (the committed record was `dormant` at this change; `active` since `data-sources-v2`, §14.0.52). |
| Body (`src/ingest/submission.ts`) | `gridview-season-batch-submission` v1: season, `expectedActiveVersion`, `reviewedManifestSha256`, and the manifest and artifact as JSON values. Their digests are taken over canonical JSON, byte-identical to the generator's files. Exact keys. |
| Verification (`src/ingest/batch-verification.ts`, `source-validation.ts`) | 17 closed reasons. The manifest hashes to the reviewed SHA-256, comes from a clean tree, and its capture digest is its responses' (all HTTP 200, all `api.jolpi.ca/ergast/f1/{season}/`); the artifact has the size and SHA-256 the manifest names; instants and labels agree; release metadata equals this Worker's curated metadata (O-14) and attribution credit; the observation is not in the future; the source has exactly its members, every entity passes its ADR 0024 deep validator and belongs to the season, and `validateSeasonReferences` passes; the capture declares exactly the rounds eligible at its instant (`calendarAnchorsOf` + `isEligible`) and the guard classifies exactly those; every document matches its reviewed digest **and** equals, byte for byte, what this Worker's generator makes of the source at the batch's instant and version; the summary counts describe the batch. |
| Publication | The submitted documents are never published. `generateSnapshotSet(source, now, batchVersion)` (ordering input = capture instant) goes to `publishGuarded(set, { expectedActiveVersion })` only: runtime validation, D14/D15, `prepare` CAS, candidate write, `finalize`, one re-drive and one authority read on an uncertain finalize, as for any guarded publication. No legacy path. |
| `publishGuarded` | New optional `GuardedPublicationOptions.expectedActiveVersion`; a mismatch is `rejected` / `guard-predecessor-stale` from the authority read alone. Coordinated publication passes none and is unchanged. |
| Outputs | Responses: closed reasons, status, versions, the operator's own digests, counts and round numbers; no purged URL list. One `season-batch.ingest` log line per request with closed fields only. Tests assert that no provider identifier or Jolpica URL reaches either. |
| Offline builder | `npm run season-batch:submission` (`scripts/season-batch/submission*.{ts,mjs}`): verifies the reviewed manifest, runs `verifySeasonBatch` locally, writes the body (`wx`) outside the repository, and reports `attributionStatus`. Sends nothing. `canonical-json.ts` moved to `src/ingest/`, and the format identifiers to `src/ingest/batch-format.ts`; the generator and converter import them, unchanged in behaviour. |
| Tests | 70 new: `test/ingest/` 57 (24 over both sequencer transports: applied, no provider data in responses or logs, retry after commit refused, stale authority with no `prepare`, lost finalize answer recovered then retry refused, answer and confirmation both lost then retry refused with no duplicate, failed candidate write cleaned then retry publishes once, two conflicting submissions commit one, D14 refusal against the mock round-12 seed, `older-source-updated-at`, a non-active season never reaching legacy, verification refusal writing nothing; 19 verification cases; 8 admission cases through the real Worker with the committed record, each refusing without reading the body; 6 Worker cases with the record mocked `active`), and 13 for the builder. Dormancy allow-lists extended, each pinning the one pure module the ingest reads: `season-integrity.ts` (references), `outcome/metadata.ts`, `observation/revisions.ts` (anchors), `policy/cadence.ts` (eligibility), and `publishGuarded`'s second caller. Full suite 5,265 passing; the only failure is the pre-existing local 5 s timeout of `frozen build: prepare-only export` (§14.0.49), identical on `4c60f87`. |
| Negative control | With the `expectedActiveVersion` check disabled, the 8 retry and stale tests fail (both transports); restored. |
| CPU (local, real R16 batch, 116 documents) | Body 395,583 B. Verification 87-139 ms (canonical serialization of the 650 KB artifact and its documents dominates), generation and validation about 5 ms, the existing publication plan 55-85 ms: about **150-233 ms** against Free's nominal 10 ms. A native-`JSON.stringify` canonicalizer was byte-identical but no faster. The Worker figure is unmeasured; the runbook gives the `exceededCpu` recovery. |
| Worker bundle | Dry-run `ab309eff…4010` (822,782 B) → `9c9d6bc4…81b5` (852,637 B), identical for default, staging and production. |
| Runbook | Staging runbook §6 "Guarded season-batch ingest": preconditions, procedure, response table, retry rule, CPU and KV budget. |
| **Still open** | DP-7/O-9 attribution activation (since committed, §14.0.52); the staging configuration (`SEASON_BATCH_INGEST`, DP-6) (since committed, §14.0.53) and its deployment (DP-4, still open); an authorized capture (DP-3); the first submission and its CPU measurement; the DP-9 ADR 0021/0023 amendment for operator-run batches. |

### 14.0.52 Phase 9B Jolpica attribution for operator-run batches (O-9, DP-7, DP-9) - committed, not deployed

Prepared on **2026-10-13** from `master` `d529a87` (PR #73) as PR-3 of the
private decision pack "Real Jolpica data in a test APK at zero cost"
(2026-10-07), with the DP-9 ADR amendments. **Content, Flutter copy, OpenAPI
notice, tests and documentation. No `wrangler.toml`, `SEASON_BATCH_INGEST`,
provider mode, cron, binding or deployment change. No Jolpica, Cloudflare,
staging or phone request.**

**The finding that shapes it.** The guarded ingest admits a batch only while
the Worker's bundled record calls Jolpica `active` (§14.0.51, owner decision
2). A Worker that can accept the first batch therefore bundles `active` before
any batch exists, and keeps serving the mock dataset until one commits. The
previous `active` wording, "GridView retrieves data from this source.", would
be false in that window, false for every production build (production never
ingests), and implies automatic retrieval. So `active` is defined, and worded,
to be true before and after the first batch.

| Item | Status |
|---|---|
| Record | `content/attribution/data-sources.json` `data-sources-v2`: Jolpica `dormant` → `active`, nothing else. Digest `f01bb6fb…7afa` appended to `ISSUED_ATTRIBUTION_VERSIONS`; `data-sources-v1` stays issued with its digest. |
| Meaning of `active` | Data from the source may reach GridView only through operator-run, reviewed batches; no Worker retrieves it automatically. Schema description and `content/README.md` updated. Automatic retrieval would be a new decision and a new value. |
| App credit (EN) | "GridView does not retrieve data from this source automatically. Any data from it that GridView shows was captured, reviewed and published by GridView's operator, by hand and in batches, so it changes only when a new batch is published and can lag behind the source." |
| App credit (ES) | "GridView no obtiene datos de esta fuente de forma automática. Los datos de esta fuente que GridView pueda mostrar los ha capturado, revisado y publicado manualmente el operador de GridView, por lotes, así que solo cambian cuando se publica un lote nuevo y pueden ir con retraso respecto a la fuente." |
| Frozen and sample builds | The frozen-capture line still overrides the record's in a frozen build. A sample-data build now shows the batch-only line, which claims no data is shown. |
| API notice | `info.description`: "How Jolpica F1 data reaches GridView" (no Worker retrieves it; operator-run batches to staging only; production none; lag) and "Which responses carry it": a release carries Jolpica-derived data only when its `/v1/content/manifest` `attributionVersion` is the record's version (`data-sources-v2` or later); the mock dataset's `1` carries none. |
| ADRs | [ADR 0021 A1](../adr/0021-hardened-provider-boundary-and-durable-object-rate-limiter.md#amendment-a1---the-operator-run-jolpica-capture): the operator-run capture, D2 rule by rule (code-enforced at replay vs procedure), sequential ≥1 s pacing, mutual exclusion with `coordinated`. [ADR 0023 A4](../adr/0023-multi-source-provider-coordination.md#amendment-a4---operator-run-season-batches): coordination runs offline only; the ingest is staging-only and guarded-only; attribution and the pre-first-batch rule. |
| Runbooks | Frozen Test APK runbook step 2: `curl` gains `--proto =https --max-redirs 0 --max-time 10 --max-filesize 2097152` and `Accept: application/json`, stops on any status but 200 (`--fail` alone let a 3xx through to generation), and states the no-capture-while-coordinated rule. Staging runbook §6: admission table, preconditions, the deployment-to-first-batch window, and an `attributionVersion` check after a submission. |
| Tests | Edge: the notice states each source's status as recorded, names the per-release signal, never says GridView retrieves data, and fails if any committed environment selects `coordinated` while a source is `active`; v2 is issued and differs from v1 in the status alone; the attribution gate refuses dormant, missing and duplicated credits and admits the committed record; a fully configured staging Worker passes admission and only then reads the body; tests that pinned `data-sources-v1` or `not-active` now pin v2 / `active`. Flutter: the shipped record is v2 `active`; the EN and ES credits render from it; both locale strings avoid live/automatic claims; a dormant record still renders the dormant line; the frozen and sample-data builds; golden `settings_acknowledgements_sources` regenerated (only that golden changed). |
| Worker bundle | The record is bundled. Dry-run `1838b857…e59d` (852,725 B) → `59075753…0c5d` (852,724 B), identical for staging and production; the two bundles differ only in the record's version and status. Nothing deployed: staging Stage A `cc8d9a54` still bundles `data-sources-v1`, `dormant`, and refuses any batch. |
| Owner decision | 2026-10-13: option (a) accepted. `active` means Jolpica data is eligible for publication through operator-captured, reviewed batches only. It does not mean automatic Worker retrieval, nor that the currently served release contains Jolpica data. The app wording stays conditional, and the release manifest's `attributionVersion` identifies what was actually published. Not taken: (b) an app line keyed on the served `attributionVersion`; (c) an ingest that admits a non-`active` record. |
| Current-state docs | `GridView_Environments.md` separates the committed record (`data-sources-v2`, `active`), the record bundled in the deployed Worker (staging Stage A: `data-sources-v1`, `dormant`) and the served release (mock, `attributionVersion` `1`). Present-tense `dormant` claims elsewhere were dated. |
| **Still open** | The staging configuration (`SEASON_BATCH_INGEST`, DP-6) (since committed, §14.0.53) and its deployment (DP-4, still open); an authorized capture (DP-3); the first submission and its CPU measurement; DP-10. A real capture converted as `synthetic` would still be labelled sample data (§14.0.47 residual), now with the batch-only line. |

### 14.0.53 Phase 9B staging season-batch ingest configuration (PR-4, DP-6(b)) - committed, not deployed

Prepared on **2026-10-13** from `master` `3642420` (PR #74) as PR-4 of the
private decision pack "Real Jolpica data in a test APK at zero cost"
(2026-10-07). **Configuration, tests and documentation only. No source
change: the staging dry-run bundle is `59075753…0c5d` (852,724 B), identical
to §14.0.52's. No deployment, no batch, no Jolpica, Cloudflare or staging
request.**

| Item | Status |
|---|---|
| Committed `env.staging` | `SEASON_BATCH_INGEST = "2026"`: the only accepted value, a four-digit season with curated season metadata; anything else is `ingest-misconfigured`. `PROVIDER_MODE = "none"` (was `mock`; DP-6(b)). `[env.staging.triggers] crons = []` (was `["17 3 * * *"]`). `ENVIRONMENT`, `PUBLIC_BASE_URL`, `activate:2026`, `sequencer`, KV, both Durable Object bindings, `exports`, secrets and observability are unchanged. |
| Development and production | Unchanged: development `ENVIRONMENT` only; production `ENVIRONMENT` and `PROVIDER_MODE = "none"`; neither sets `SEASON_BATCH_INGEST` or declares a trigger. No environment declares `RECONCILIATION_LEDGER`. |
| Deployed staging | **Unchanged:** Stage A `cc8d9a54-…` (source `3228725`), `PROVIDER_MODE = mock`, cron `17 3 * * *`, no ingest route, `data-sources-v1` `dormant`. It keeps publishing the mock release nightly and refuses any batch. Committed and deployed differ in `PROVIDER_MODE` and the cron, so the deployment is cutover-sensitive (staging runbook §6). |
| Why no cron | Under `none` a scheduled run builds no provider. It could only record `sync.failed` `provider-unavailable` and rewrite the season's failure state every night, because jobs fall due by their last success, which never advances. |
| Why `crons = []`, not an absent key | Wrangler 4.112 replaces a Worker's schedules on deploy only when `crons` is set: `[]` removes the live schedule, while an absent key keeps it. Schedules are script settings outside versions, so `wrangler rollback` to `cc8d9a54-…` restores code and variables but not `17 3 * * *`. Restoring it is a separate `wrangler triggers deploy` (runbook §3, §6 deploy check 4). |
| Proof | `test/config/staging-season-batch-ingest.test.ts` (16 tests), over `unstable_readConfig` and the real entry points. Staging resolves to the variables above and `triggers: { crons: [] }`; development and production have no trigger and unchanged variables. Under the staging variables, a scheduled invocation, `sync/full`, `sync/resource` and `rebuild/home` build no mock provider, publish nothing and write only the sync-state key; the same run under `mock` does publish. Production refuses a valid authenticated ingest before reading it (`ingest-disabled`; `environment-not-permitted` with the flag forced). Staging ingest needs `ADMIN_TOKEN` (`401`, body unread), publishes only through `publishGuarded` bound to `expectedActiveVersion`, refuses a resend as `guard-predecessor-stale`, refuses without a sequencer, and refuses a rollback to the replaced release as `guard-round-coverage-regression`. Six existing files had their `mock` and cron pins moved deliberately. |
| Runbook | §2 and §5 committed-versus-live rows; §3 cron removal and the trigger-restoration rule; §6 "Guarded season-batch ingest": the committed-configuration proof, eight deploy checks, what `none` and no schedule change, the CPU effect on Workers Free, and "No way back to the mock release"; §7, §11, §13. |
| **Still open** | The deployment (DP-4, cutover-sensitive), an authorized capture (DP-3), the first submission and its CPU measurement, written DP-5 acceptance, DP-10. |

### 14.0.54 Consistent stale notices for expired remote data - Flutter only, no data or contract change

Prepared on **2026-10-14** from `master` `6ce0ed6` (PR #75). **Flutter
presentation, tests and documentation. No contract, OpenAPI, Drift schema,
fixture, Edge API or Android change. Nothing was deployed, no batch was
published, no APK was rebuilt or installed, and there was no Jolpica, staging,
adb or phone request.** Trigger: the 2026-10-14 install of the remote staging
APK `2a11d9fc…9e0d` on the reference phone.

| Item | Status |
|---|---|
| Observation | Once the served `staleAfter` (16:34:54Z, generatedAt + 15 min, never renewed because staging has no cron) had passed, the Grand Prix screen showed "pueden estar desactualizados" twice, and Home, Calendar and Standings showed nothing. |
| Cause | A first launch ends with the bootstrap (§11.6). Home, the calendar and both standings tables therefore have no record of their own (ADR 0014), and their freshness was *unknown*, which never shows a notice. The Grand Prix detail (its snapshot's `staleAfter`) and its result document (its own record) are fetched on demand. Each was expired and each raised its own notice. |
| Fix (remote builds only) | `presentedFreshness` presents a resource's own record when it has one. Otherwise, when a same-season accepted bootstrap materialized it, the bootstrap record's own freshness is presented. This is read-only, borrows no update time and never extends `staleAfter`. The Grand Prix screen shows one top notice for stale detail or stale classifications, and the result section keeps only its refresh-failure notice. Gated by `remoteFreshnessNoticesProvider` (`DATA_SOURCE=remote` and no fixture data). Synchronization §3.1. |
| Unchanged | Frozen and sample-fixture builds (their fixtures carry an expired `staleAfter` too), notice wording, `staleAfter` handling, refresh scheduling, Explore (no stale notice in any build), entity detail. |
| Tests | `test/screens/expired_freshness_notice_test.dart` (24) reproduces the phone with a pinned clock past `staleAfter`. Against `6ce0ed6` the ten remote cases fail: Home, Calendar and both standings tables showed no notice, and the Grand Prix screen showed two, in en and es. Also covered: classifications alone expired, a result refresh failure, a cached Home result never taking the bootstrap freshness, fixture builds and a remote-mode build serving mock data unchanged, and remote before `staleAfter`. `test/domain/presented_freshness_test.dart` (7) covers the rule's edges. |
| **Still open** | Review and merge. The installed `6ce0ed6` APK keeps the old behaviour until a remote APK is rebuilt from the merged `master`, which needs a separate decision. |

### 14.0.55 Republished identical content keeps its new freshness - Flutter only, no data or contract change

Prepared on **2026-10-14** from `master` `900e1c5` (PR #76). This is the first
Flutter step of the batch-freshness proposal. **It changes Flutter sync and
presentation, tests and documentation only. No contract, OpenAPI, Drift schema,
fixture, Edge API or Android change. Nothing was deployed, and no APK was built
or installed. There was no Jolpica, staging, adb or phone request.**

| Item | Status |
|---|---|
| Defect | Every release republishes every resource, and the ETag includes the publication version, so identical content comes back as a `200`. Rule 3 skipped it whole and kept the previous release's `generatedAt` / `staleAfter`. A resource whose content did not change therefore kept an expired expiry after a new release. The Grand Prix detail read its freshness from its `snapshots` row, which a skip never rewrites. |
| Fix | ADR 0005 2026-10-14 amendment: on rule 3, a strictly later `generatedAt` replaces `generatedAt`, `staleAfter` and `serverStale` in `resource_sync_metadata` only (`ResourceSync`). No domain row or stream changes, `sourceUpdatedAt` / `contentVersion` stay, and an equal or earlier `generatedAt` or a `304` changes nothing. The Grand Prix detail now presents its own record (`computeGrandPrixState(metadata:)`), as results and Calendar do. Synchronization §2, §10.4, §12.8; ADR 0014 wording. |
| Tests | `test/data/sync/resource_sync_test.dart` adds 5 cases: a later publication, the same publication, an older cached copy, a 304, and rule 4 unchanged. `test/application/grand_prix_controller_test.dart` adds a real-database case: identical detail from a later publication leaves every domain row and table stream untouched, moves the record, and flips the screen from stale to fresh. `test/application/grand_prix_detail_state_test.dart` now reads from the record. In `test/screens/grand_prix_widget_test.dart`, the stale-detail case now expires the detail's record (the harness defaults every record to fresh), not the cached view. Against `900e1c5`, the later-publication case and the real-database case fail. Full suite: 2,230 passed; `flutter analyze` clean. |
| Release convergence (added 2026-10-14) | The edge contract is defined in PR #78 (§14.0.56; ADR 0025 D4, amendment of 2026-10-14), merged on 2026-10-18 as `74be1c8`. It is **not deployed**. A core record whose `generatedAt` is earlier than the stored manifest record's is due at the next startup or resume (`isBehindManifestRelease`, Synchronization §11.7). The check is limited to the current season, and to at most once per key per run through `SyncPlanInput.attemptedKeys`, with no timer. |
| Convergence tests | `test/sync/release_convergence_test.dart` (4, real database, scripted releases with a long core `staleAfter` so only the new rule can make a resource due) reproduces three cases. In each, the manifest returns a new release while a core route returns an old `304` or `200`. The resource is then retried on the next launch while the manifest answers `304`, on resume once per run while the cache stays old, and after a bootstrap-only first launch. `test/sync/sync_planner_test.dart` adds 8 edge cases: same or later release, missing instants, another season, the per-run guard, an expired resource under the guard, the manifest itself, and no recorded success. With the rule disabled, the three reproductions and the planner case fail. |
| Season boundary (Codex P2, 2026-10-18) | The manifest's record was unscoped, so after a season transition it could still hold the outgoing season's instant. That instant can be later than every new-season release, which made every new-season core resource due once per run until the manifest refreshed. Fix: an accepted manifest `200` records the locally resolved current season in its scope column (`ContentRepositoryImpl`, `currentSeason`), and the rule compares only against a manifest accepted under the current season. A second Codex P2 on `0e4fbfd` showed that a 2026 manifest with an older `sourceUpdatedAt` would be rejected as older first. `ResourceSync` therefore decides a record marked `orderedWithinSeason` (only the manifest) as a first record when the accepted season differs from the stored one. It then applies with its own instants, and a rejection never re-scopes a stored record (ADR 0005 season boundary; Synchronization §10.4, §11.7). No Drift schema, contract or edge change. Tests: `release_convergence_test.dart` plants a 2025 manifest whose instant and source time are later and whose content differs. It shows no core retry, then the 2026 manifest accepted with its own earlier values. Also `sync_planner_test.dart` +2 and `resource_sync_test.dart` +6. With the rule or the season ordering reverted, the new reproduction and its unit cases fail. A client whose season lookup lags the server remains bounded to one retry per resource per run. |
| **Not in this step** | A manifest probe cadence other than the manifest's own `staleAfter` (proposal BF-3), the wording change, and the edge batch-horizon expiry. **Do not install a build with this rule until PR #78 is live on staging.** Against today's staging, each release is already stamped with one instant, and the per-run bound keeps a contract break to one request per resource per run. |

### 14.0.56 Snapshot `generatedAt` is the logical publication instant - Edge API and contract, not deployed

Prepared on **2026-10-14** from `master` `900e1c5`. **Edge API, OpenAPI
description, ADRs and tests. No Flutter, Drift, fixture, wrangler or Android
change. Nothing was deployed, no batch was submitted, no APK was built, and
there was no Jolpica, staging, adb or phone request.** §14.0.55 is the Flutter
PR #77, whose manifest check (release convergence) relies on this contract.

| Item | Status |
|---|---|
| Contract | `SnapshotMeta.generatedAt` is the release's publication instant: identical on every document of one release, the content manifest and every embedded Home `freshness.generatedAt` (Home's and the bootstrap's copy) included, and strictly later for each later release of a sequenced season, rollback included. `BaseMeta` (`/v1/status`) keeps the response time. |
| Rule | `max(clock reading, active release's latest instant + 1 ms)` at millisecond precision, derived after the guard and before `prepare` (ADR 0025 D4, amendment of 2026-10-14). The clock reading is the candidate's own generation reading for ordinary publication and the caller's clock for rollback. `staleAfter` keeps each document's interval from the derived instant. |
| Durable state | None added. The active release is the floor; a failed candidate moves nothing. |
| Refusals | `publication-instant-unavailable`, `-invalid` and `-exhausted`, all `failed` before `prepare`. Each log line names one closed `publicationInstantCause`; the runbook gives the action for each. The coordinated outcome retries all three, which leaves the retry gap described in ADR 0025 (no automatic path runs today). |
| Review | A Codex P2 is fixed: the bootstrap's copy of Home freshness is now stamped, checked and read too. |
| Cost | Measured offline against the 117-document batch release: +118 KV reads per publication, no writes. Ordinary publication goes from 260 to 378 operations and rollback from 376 to 494, of 1,000 per invocation. The step costs about 3.6 ms elapsed and 4.0 ms CPU, about 2% of the path. KV latency was not measured. |
| Unchanged | `sourceUpdatedAt`, `contentVersion`, the revision, ETag inputs, the `staleAfter` and rollback expiry policies, and the legacy pointer authority, which is not covered. |
| Tests | `publication-instant-rule.test.ts` (unit) and `publication-instant.test.ts` (both transports). With the step disabled, 24 of the integration cases and both guarded-ingest cases fail. |
| Merged | PR #78, 2026-10-18, merge commit `74be1c8` (head `af16e5f`). Merging is not a deployment. The last recorded staging deployment (2026-10-13, version `3b3b8273-…`) was built from `6ce0ed6`, which does not stamp the instant. |
| **Still open** | A separate staging deployment decision, then merging PR #77, whose manifest check and retry are implemented against this contract. |

### 14.0.57 Freshness of manually published batches - Edge API, Flutter and contract description, not deployed

Prepared on **2026-10-19** from `master` `0cfa312`. **Edge API, Flutter sync,
OpenAPI descriptions, ADRs, docs, one l10n wording change and tests. No Drift
schema, wire shape, fixture, `wrangler.toml` or Android change. Nothing was deployed, no
batch was captured or published, no APK was built or installed, and there was
no Jolpica, staging, adb or phone request.**

| Item | Status |
|---|---|
| Defect | Staging publishes season batches by hand (`PROVIDER_MODE=none`, no cron), yet every document expired 15 minutes after its publication. Unchanged data was then called stale for the life of the batch, and every core resource was refetched on every startup and resume. |
| Edge rule | ADR 0005, amendment of 2026-10-19. A Worker with `PROVIDER_MODE=none` stamps the `calendar-horizon` policy at the publication-instant step (ADR 0025 D4): every document but the manifest gets the earliest sprint or race start of an event the release does not settle, read from its own `grand-prix:<round>` documents. A season with every event settled or cancelled gets `9999-12-31T23:59:59.999Z`, the last instant the contract can spell (no contract change). The fixed 15 minutes apply when the horizon is not later than the instant or cannot be derived. The manifest keeps one hour. Ordinary publication and rollback get the same absolute horizon. `mock` and `coordinated` are unchanged. |
| Client rule | A successful content-manifest answer is followed, in the same run, by one re-plan that refreshes every core resource now due and not yet attempted (`AppSyncCoordinator._followRelease`, Synchronization §11.7). A new batch is adopted by the run that discovers it. The due rule, the freshness rule and every notice are unchanged; §3.2 documents what each timestamp and notice means. |
| Check cadence | Within the horizon only the manifest is checked: never in the first hour after a publication, then on every startup and resume, because a `304` does not extend it. There is no timer. |
| Edge tests | `freshness-horizon.test.ts` (18): the horizon (sprint before race, cancelled sprint, settled by result, untimed race, malformed event, all settled, results documents ignored), the mode mapping, the stamp (horizon, past horizon, no horizon, no measured interval carried forward, untouched documents, year range), and through the service and the public router an ordinary publication and two rollbacks. `guarded-ingest.test.ts` +1 per transport: a batch published after a race it does not classify keeps 15 minutes. Full suite 5,377 passed before the OpenAPI edit. |
| App tests | `release_convergence_test.dart`: the "retried on resume" case now asserts adoption in the same run; four new cases cover a first launch days after the publication, a resume with a manifest `304`, an offline launch, and the horizon passing with no new batch followed by a new batch. |
| Caption | "Updated {time}" / "Actualizado {time}" became "Last successful check: {time}" / "Comprobado: {time}" (review round 1): it shows `lastSuccessAt`, the last successful check. (Superseded 2026-12-01: the visible caption, its strings and `freshness_label_wording_test.dart` were removed; `lastSuccessAt` itself is unchanged.) The Spanish is kept to one line: "Última comprobación correcta: {time}" wrapped and overflowed the Standings header at 200% text on a 320 dp screen (`environment_badge_layout_test.dart`). |
| **Deployment order** | Corrected in review round 1. Deploying the Worker changes nothing served: the active release keeps its 15-minute `staleAfter` and its ETags until the next stamping (`freshness-policy-deployment.test.ts`, through the Worker entry point). The first release stamped afterwards, an ordinary publication or a rollback, carries the horizon. A build with PR #77's release convergence and this change must be installed before that publication. The `900e1c5` APK on DNP-NX9 lacks the convergence and would not check core resources until the horizon. |
| Owner decisions (2026-10-19) | Accepted for the current staging setup: selection by `PROVIDER_MODE=none`; sprint and race only; an untimed or malformed unsettled event disables the horizon; a failed background manifest check is silent within the horizon; no foreground timer. **Constraint:** a release stamped under this policy must not be rolled back after `PROVIDER_MODE` leaves `none`. The interval policy would carry a horizon-length interval forward, or refuse a season-complete release as `year-range`. Resolve this before any provider-mode switch. |

### 14.0.58 Home's cached latest result follows a new release - Flutter only, no data or contract change

Prepared on **2026-10-19** from `master` `d351118`. **Flutter sync, tests and
documentation only. No contract, Drift schema, fixture, Edge API or Android
change. Nothing was deployed, no batch was captured or published, and there was
no phone request.**

| Item | Status |
|---|---|
| Defect | Found on the reference phone after staging adopted `pm1-…1d` (2026-10-19). The resume adopted the release for every core resource, but Home kept its stale notice. The notice includes the cached latest race result (`grand-prix-results:2026:17`), which only opening its Grand Prix refreshed, and which still carried `…1c`'s 15-minute expiry. |
| Fix | After every stage and the release follow-up, the coordinator's last step (`AppSyncCoordinator._followHomeLatestResult`) reads the stored dashboard and refreshes the race result Home shows when `SyncPlanner.isLatestResultBehindRelease` holds. That means it is cached with a recorded success, in the current season, not attempted in this run, and its record is behind the stored manifest's release. It is not refreshed through its own expiry, a manual refresh does not force it, and the step does not run after a failed bootstrap. The dashboard is read through `HomeRepository.cachedLatestRaceResult` (request-free). Synchronization §11.7, §11.8. |
| Tests | `test/sync/home_latest_result_convergence_test.dart` (7, real database; the two P2 cases are described below). It uses the phone's instants (`…1c` at 2026-10-14T16:19:54.572Z with a 15-minute expiry, `…1d` at 2026-10-19T18:43:32.476Z until 2026-10-25T20:00:00.000Z) and a Jolpica-shaped calendar. Cases: the adopting run refreshes the result through the metadata-only rule and Home clears its notice, with no Grand Prix request; a failed request keeps the cached result and the notice, then is retried once per run; a cache serving the old result costs one request per run; a never-loaded result stays on demand; a current result is not requested again by a later run, a manual refresh or its own expiry. `sync_planner_test.dart` +6. Against `d351118`, four of the five phone reproductions fail; the never-loaded case passes on both. Full suite: 2,273 passed; `flutter analyze` clean. The release-scripting helpers moved to `test/support/release_server.dart`, which now also scripts results, and `callsOf` counts results and Grand Prix requests. |
| Review (Codex P2, 2026-10-19) | The first version identified the result while planning, before the run refreshed Calendar. With a current manifest and a Calendar behind it, that Calendar refresh could move Home to another cached result behind the release. Nothing re-planned, because the manifest was not fetched in that run, so Home ended the run stale. The check moved to the run's last step, as above. Two database cases reproduce it: R12 and R13 are both cached, and the Calendar refresh moves Home from R12 to R13. In the same run R13 is refreshed and the notice clears; if that request fails, the cached R13 and the notice stay and R12 is not requested again. Against `b49117c` both cases fail and the five phone cases pass. The planner tests now cover the pure check (6 cases). |

### 14.0.59 Production genesis (O-16) - Edge API only, not deployed

Prepared on **2026-10-20** from `master` `6aefcbf`. **Edge API, tests and
documentation only. No contract, OpenAPI, Flutter or configuration change.
Nothing was provisioned or deployed, no batch was captured or published, and
there was no Cloudflare, Jolpica or phone request.**

| Item | Status |
|---|---|
| Decision | O-16 (2026-09-30) approved a separate genesis design for a season with no earlier release. It is now [ADR 0025](../adr/0025-season-publication-authority-and-rollback-republication.md) D12, "Amendment (2026-10-20): production genesis (O-16)". |
| Mechanism | **Sequencer.** A fourth `cutoverState`, `genesis`: authoritative, with no version, baseline or floor. `commitGenesis` writes it only where the object holds no state, and the `genesis1:` fingerprint prefix is reserved for it. **Operator act.** `POST /internal/admin/publication/cutover/genesis` runs under a `genesis:<season>` control in production or staging. It requires the literal `confirmGenesis: true` and no legacy pointer, and reconciles a lost answer with one read. **First publication.** `prepare` admits the empty predecessor `{ activeVersion: null, guardDocuments: [] }`, and the first commit makes the season `active` with no previous version. |
| Read and rollback rules | Public reads of a `genesis` season answer `503 SNAPSHOT_NOT_READY`, with no legacy read. Rollback is refused in `genesis`, and after the first release until a second one exists. |
| Ingest | The guarded ingest admits production only under `genesis:<season>`. `expectedActiveVersion` may be an explicit `null` (builder flag `--first-release`). |
| Staging | Unchanged: `activate:2026`, seeded season. |
| Tests | `test/publication/sequencer/genesis.test.ts` (30), `test/publication/cutover/genesis.test.ts` (26) and `test/publication/sequenced/genesis-publication.test.ts` (13), plus control, builder, ingest and transport cases. The full edge suite has 242 files and 5,453 tests. |
| Free plan | Genesis costs about 0.1-0.4 ms CPU locally. A submission costs 93-251 ms locally and 362 ms on staging (2026-10-19), against the Free plan's 10 ms. The measurements and the reliable paths are recorded in `docs/release/production-release-plan.md` (PR #83). |
| Still open | Production configuration (binding, `[exports]` entry, authority, `genesis:<season>` control, ingest flag), provisioning, deployment, the genesis request, the first batch, and the Free-plan path for submissions. Each needs the owner's decision or authorization. |

### 14.0.60 Production Worker configuration (W1) - configuration and tests only, not deployed

Prepared on **2026-10-21** from `master` `527444b`. **`wrangler.toml`, tests and
documentation only. No source, contract, OpenAPI or Flutter change. Nothing
was purchased, provisioned or deployed, and there was no Cloudflare request.**

| Item | Status |
|---|---|
| Decision | Submission path **A, Workers Paid**, chosen by the owner on 2026-10-20 (`docs/release/submission-path-decision.md`, PR #83). It selects the path only; buying the plan is a separate owner step. |
| Configuration | `[env.production]`: `workers_dev`, no preview URLs, `PROVIDER_MODE = "none"`, `PUBLIC_BASE_URL`, `sequencer`, `genesis:2026`, `SEASON_BATCH_INGEST = "2026"`, both Durable Object bindings on the shared SQLite `exports`, required `ADMIN_TOKEN`, `crons = []`, and persisted Workers Logs off (D-L fail-safe). |
| Deliberately absent | The `GRIDVIEW_DATA` KV binding. Wrangler 4.112 provisions a namespace on deploy for a binding without an `id`, and no production namespace exists. W2 commits the real id. Until then the Worker answers `500` and a first deploy refuses for the missing secret. |
| Tests | New `test/config/production-worker-config.test.ts` (15) reads the configuration through `unstable_readConfig` and drives the real Worker: no cron, fail-closed without KV, no season served before genesis or before the first batch, seed and activation refused, no provider built. The tests that pinned production as inert are reframed, not deleted: `inertness.test.ts`, `wrangler-config.test.ts`, `staging-season-batch-ingest.test.ts`, `ledger-binding-absent.test.ts`. Staging's resolved configuration is asserted unchanged. |
| Still open | W2 (KV namespace, `ADMIN_TOKEN`, the KV id PR), the Workers Paid purchase (before D3), D-L, W3 deployment, D1-D3. Each needs the owner's authorization. |
| Since (2026-10-22) | Workers Paid bought 2026-10-21 (AU-1). D-L's engineering side resolved by ADR 0028 D8 (PR #86): persisted logs on, invocation logs off. W2 step 1 created `gridview-snapshots-production` (`d76328b37da343db92d927142c072593`) on 2026-10-22, and the W2 PR binds it. Still open: `ADMIN_TOKEN`, W3, D2. |

### 14.0.61 Automatic end-to-end updates (ADR 0028) - code, tests and documentation, not activated

Prepared on **2026-10-21**, stacked on PR #85. The owner made automatic
updates a release requirement. **Nothing is activated:** no environment
selects `coordinated`, binds the ledger or has a schedule; nothing was
purchased, provisioned or deployed; no provider was contacted. Live staging
was re-read read-only (staging runbook §2).

| Item | Status |
|---|---|
| Genesis | Coordinated runs accept a `genesis` season: no reconciliation, the lease snapshot, a `publishing` slot resolved as not published, the empty predecessor from the authority. Production needs no capture or submission. |
| Freshness | `coordinated` stamps `calendar-horizon`; only `mock` keeps the interval. The none↔coordinated rollback constraint is gone. |
| Heartbeat | A healthy scheduled run writes `SyncState.lastCompletedAt` (`/v1/status.lastSuccessfulSyncAt`). Manual, failed, cancelled, all-checks-failed, held and blocked runs do not. A run that sent requests and observed nothing marks `lastFailedAt`; idle (nothing-due) runs do not beat until an observation succeeds again (Codex P2 on PR #86; negative control: 2 failing). |
| Production logs (D-L) | Persisted, invocation logs off; no public `request.completed`; `request.failed` without request ID; `X-Request-ID` only as an opaque token; refused internal paths as `/internal/*`. The whole-season baseline is compared as amended by D8 (`asAmendedByAdr0028`), the recording untouched. |
| Alerts | `scripts/monitor/automation-monitor.mjs` (public GETs; heartbeat > 3 h, result > 12 h after race start) and `.github/workflows/automation-monitor.yml`, manual-only. |
| Controlled source | `src/providers/controlled/source.ts`: KV-backed, time-aware Jolpica transport, admitted only in a coordinated staging Worker (`CONTROLLED_PROVIDER_SOURCE = "kv"`), for the isolated demonstration Worker. |
| Race-result polling (ADR 0028 D5, owner instruction of the same day) | `policy/cadence.ts`: the first check at the first tick at or after race start + 90 min; ten hourly checks through + 10 h 30 min while no result is accepted or a change is pending; then + 15 h, + 24 h and days 2-14 (25 slots, was 17). An accepted result takes only slots 5, 9 and 11-25 (`slotSetFor`, `isConfirmationSlot`); the planner and the state machine's `nextDueAt` follow the record's slot set. Ledger bounds 17 → 25, schema v1 refined in place (no ledger exists anywhere). The batch capture rule keeps five hours under its own name (`isBatchCaptureEligible`), so committed batches reconvert unchanged. I1-I5 restated on the new slots. |
| Product scope (ADR 0028 D12) | The first Google Play release shows the full weekend schedule and publishes and displays race results only; free practice, qualifying, sprint qualifying and sprint results are a future product update (PRD §9.3, §25). |
| Gate AU-3 | `test/e2e/automatic-updates/`: `gate.test.ts` (16, in CI: the + 90 min start, on-time, long, delayed and last-window results, late publication and back-off, a never-published result, an incomplete page, a short self-consistent result, pre- and post-settlement corrections, outage, lost commit, genesis, budget with a missing result), `controlled-source.test.ts` (23, with the asynchronous demonstration phase by phase), `app-gate.test.ts` with the Flutter data layer over HTTP (`test/e2e/automatic_update_app_gate_test.dart`, opt-in), `controlled-source-export.test.ts` (opt-in). |
| Negative controls | Interval policy back: 2 failing; genesis refused: 9; no heartbeat: 8; production success line kept: 3; free-text request ID adopted: 6; all-failed run beats: 2; app gate without the correction: fails. Polling: planner ignoring the slot set (hourly for accepted results): 8; a pending change not re-entering hourly checks: 11; first check back at + 5 h: 35 (policy, observation and gate suites). Each restored byte for byte (SHA-256 checked). |
| Review | Code-reviewer pass: no CRITICAL/HIGH. Two MEDIUM (beat on an all-failed run; unauthenticated internal path text in production logs) and three LOW fixed in the follow-up commit "fix: address review findings on the automatic path". |
| Still open | AU-1 to AU-8 (`docs/release/automatic-updates.md` §7), each separately authorized. AU-D1 and AU-D5 were accepted by the owner for 2.0.0 on 2026-10-21, with their limitations (ADR 0028 D13), AU-D2 and AU-D3 on 2026-10-23 (PR #82), and AU-D4 (GitHub e-mail) on 2026-11-05. |

### 14.0.62 Staging automatic updates (AU-4) and the `automatic` attribution status - configuration, wording and tests, not deployed

Prepared on **2026-11-03** from `master` `c1bbaa2` (PR #97). **Nothing was
deployed, scheduled or dispatched, and no provider or Cloudflare resource was
contacted.** Live staging is still `453af4fb-…` (`none`).

| Item | Status |
|---|---|
| Owner decision | 2026-11-03: describe GridView's automatic retrieval of Jolpica data accurately while retaining the source attribution, **superseding the batches-only wording of 2026-10-13** (§14.0.52). Not a legal clearance beyond the evidence already recorded (Provider Evaluation v1.20). |
| Record | `data-sources-v3`: Jolpica `active` → `automatic`, nothing else. Digest `45579bfa…cb72` appended; v1 and v2 stay issued. Schema enum gains `automatic`. |
| App credit (EN) | "GridView's service can check this source automatically, on an hourly schedule, and publishes its data only after the data passes GridView's checks. While that automatic checking is switched off, GridView's operator can publish reviewed batches of it instead. Either way, data from it can lag behind the source, and a published result can later be corrected." |
| App credit (ES) | "El servicio de GridView puede consultar esta fuente automáticamente, de forma programada cada hora, y solo publica sus datos después de que superen las comprobaciones de GridView. Mientras esa consulta automática está desactivada, el operador de GridView puede publicar en su lugar lotes revisados de estos datos. En ambos casos, los datos de esta fuente pueden ir con retraso respecto a ella, y un resultado publicado puede corregirse más tarde." |
| API notice | "How Jolpica F1 data reaches GridView": a Worker requests it where automatic updates are enabled (hourly schedule, bounded `GET`s through one paced client within the published rate limits, published only through verification and the guard), an operator-run batch elsewhere; neither path is live; a published result can be corrected. The stale "Production accepts no batch" sentence is gone. |
| Ingest | Admits `active` and `automatic` (both cover a batch), so a fallback to `none` is admitted again. A batch generated under `data-sources-v2` is refused by a v3 Worker as `curated-metadata-mismatch` (corrected 2026-11-03 at review: the curated-metadata check of the release's attribution version runs before the credit check). |
| Staging configuration | `PROVIDER_MODE = "coordinated"`, staging `exports` restating `ProviderRateLimiter` and `SeasonPublicationSequencer` plus `ReconciliationLedger`, the `RECONCILIATION_LEDGER` binding, `crons = []`. Production and `env.e2e` resolve unchanged. |
| Tests | `ledger-binding-absent.test.ts` → `ledger-binding.test.ts`; new `staging-automatic-updates.test.ts`; the staging pins in `staging-season-batch-ingest`, `wrangler-config`, `production-worker-config`, `provider-mode-admission`, `inertness`, `dormancy` and `not-attempted-accounting` reframed to allow staging and the demonstration Worker only (`withoutAutomatic`); the licence-notice test now requires a source to be `automatic` exactly when an environment other than the demonstration Worker selects `coordinated` against the network, and production to stay `none`. Flutter: the shipped record is v3 `automatic`, both locale strings, every status parses, golden `settings_acknowledgements_sources` regenerated. |
| Rehearsal | Opt-in `test/e2e/automatic-updates/staging-first-run-rehearsal.test.ts` over the 2026-10-19 capture behind `…1d`: run 1 sends 1 request and publishes nothing; run 2 sends 23 and publishes a release whose only content change is `attributionVersion` v2 → v3. At today's instant, with rounds 18-19 answered as unpublished, run 2 sends 25 and is withheld (`classification-unavailable`); with both answered by results synthesized from the capture, it publishes one v3 release adding `grand-prix:18:results` and `grand-prix:19:results`. The real classifications stay untested until step 2. Forward fallback pinned in `staging-season-batch-ingest.test.ts`: `none` with the ledger bound publishes a current batch, never calls the ledger, and refuses a `data-sources-v2` batch as `curated-metadata-mismatch`. |
| Rollback | The first deploy creates the ledger class: `wrangler rollback` can never again reach `453af4fb-…` or earlier (`docs/release/automatic-updates.md` §8.3). |
| **Still open** | AU-4 steps 1-3, each separately authorized; a staging APK with the new wording and its installation; AU-5 (the monitor schedule, drafted separately). |

## 14.1 Objective

Replace the mock backend provider with production data sources used in
compliance with their published public licence.

**Not "legally cleared".** GridView holds no Formula 1 competition-data or
trademark clearance and does not claim any. It relies on each project's
published CC BY-NC-SA 4.0 licence, whose limits are recorded in
[GridView_Provider_Evaluation.md](GridView_Provider_Evaluation.md) §7.3.4 and
whose residual risk is accepted in §14.

## 14.2 Licence-compliance gate

> This section was previously the **legal gate** and was written around obtaining
> approval from a commercial provider. Under
> [ADR 0019](../adr/0019-formula-one-provider-legal-gate.md) it is a
> **compliance gate**: the permission is the public licence each source
> publishes, and what must be established is that GridView's use stays inside it.
> **No provider reply, approval or waiting period is required or awaited**, and
> none has been sought. The one case that does require contacting a provider is
> monetisation, which must reopen the decision **before** implementation.

Before implementation is enabled in production, verify each of the following.
Every item is checkable inside this repository against
[GridView_Provider_Evaluation.md](GridView_Provider_Evaluation.md); none depends
on a third party responding.

- **Record the licence each source publishes**, with its source URL and access
  date. For OpenF1 and Jolpica that is CC BY-NC-SA 4.0 (Evaluation §7.1, §7.2).
- **Confirm the intended use is inside the licence.** For v1 that use is free
  and unmonetised (C1-C3), following
  [ADR 0018](../adr/0018-advertising-not-retained-for-v1.md), which satisfies
  the NonCommercial term. Separately establish that any future monetisation
  would leave that scope and must reopen the provider decision first. The
  original wording of this line ("Confirm ad-supported use") predates ADR 0018
  and the zero-monetisation constraint, and is reinterpreted rather than
  deleted.
- **Verify caching and retention are inside the grant** — Evaluation §7.5
  acts 2, 3 and 7.
- **Verify redistribution through GridView's own public API is inside the
  grant** — Evaluation §7.5 acts 8-10, classified as Sharing and potentially
  adapting licensed database material.
- **Verify attribution is implemented**, in both the application and the public
  API documentation, per source, including the modification notice and the
  unofficial-status notice — Evaluation §7.6.2.
- **Verify the ShareAlike strategy is documented and honoured** for adapted
  data, the normalized database material and any publicly redistributed derived
  dataset — Evaluation §7.6.3.
- **Verify no additional downstream restrictions** are imposed by GridView's own
  terms or API documentation, keeping operational rate limiting visibly distinct
  from the data licence — Evaluation §7.6.4.
- **Verify the excluded-material list is respected** — no logos, photographs,
  audio, broadcasts, protected artwork, official branding or live telemetry, and
  no claim of official status — Evaluation §7.6.5.
- **Verify provider-imposed operational limits are honoured** — OpenF1's live
  window and Jolpica's rate limits and mandatory `User-Agent`.
- **Record the compliance decision in project documentation**, as ADR 0019 and
  the evaluation do. **What is recorded is a licence-compliance decision, not a
  provider approval and not legal clearance.**

If a use cannot be shown to sit inside the licence, change the use or select
another source rather than bypassing the requirement.

## 14.3 Adapter tasks

> **Two adapters, not one, and one of them is locked. Neither exists yet.**
> Build a **Jolpica** adapter (selected and unlocked) and an **OpenF1** adapter
> (selected but locked, §14.0.2) behind a coordinator, since the single-call provider interface cannot
> express two sources with different roles. The OpenF1 adapter may be built and
> tested against fixtures but **must not contact the live service** until an end
> bound is recorded.

- ~~Specify the post-reconciliation cadence and settling predicate.~~
  **Already specified** in
  [GridView_Provider_Evaluation.md](GridView_Provider_Evaluation.md) §10.4.1
  under [ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md)
  §3-§4: the five invariants are binding, and the state machine, the bounded
  cadence and the fixed-budget slow sweep resolve the I3/I4 tension. The Phase
  9B task is now to **implement it as specified** and record the implementation
  against I1-I5 individually, verified at exit (§14.8).
- ~~Implement the reconciliation coordinator.~~ **Done in Phase 9B-4**
  (§14.0.8, [ADR 0023](../adr/0023-multi-source-provider-coordination.md)) as a
  **dormant coordination mechanism**: independent per-source ports, typed
  per-resource requests and outcomes, source role and capability policy above
  the adapters, deterministic role-based selection, exact accounting and a
  guarded at-most-once bridge to the unchanged publisher. Real reconciliation
  additionally needs both adapters and **G9**.
- ~~Implement the curated **event registry** and the `event` mapping entity
  with its complete-tuple Jolpica locator, schemas and `validate:content`
  coverage.~~ **Done as a mechanism on 2026-09-19** (§14.0.13,
  [ADR 0022 amendment](../adr/0022-curated-provider-identifier-mappings.md#amendment-2026-09-16-grand-prix-event-identity)
  A1-A5), dormant and unbundled. ~~Still outstanding: curate the event
  identities and event mappings themselves from separately authorized
  evidence.~~ **Done for 2026 on 2026-09-19** (§14.0.14): 23 identities and
  23 mapped locators. A later calendar change needs another reviewed update.
- ~~Curate **circuit coverage** for the 2026 calendar.~~ **Done on 2026-09-20**
  (Provider Evaluation §8.8.1): all 23 observed Jolpica circuit identifiers are
  curated and mapped, so no Jolpica resource that produces a `GrandPrix` or
  `Session` is blocked on circuit coverage any more. **Only the dormant,
  fixture-tested `season-calendar` port** (2026-09-20, §14.0.16) and, since
  2026-09-22, the equally dormant **`season-circuits` port** (§14.0.17)
  consume it, and only when exercised directly by tests; the **complete Jolpica adapter
  remains unimplemented** and no deployed or application path consumes it.
  Since 2026-09-24 the equally dormant **`season-participants` port**
  (§14.0.21) consumes the driver and constructor mappings on the same terms.
  Since 2026-09-26 the equally dormant **race-results port** (§14.0.22)
  consumes the event, driver and constructor mappings on the same terms.
  Since 2026-09-27 the equally dormant **standings port** (§14.0.28)
  consumes the driver and constructor mappings on the same terms.
- ~~Derive `hasResults` in season assembly from selected, classified race
  results before the preflight, leaving `event-has-results` unchanged (A7).~~
  **Done 2026-09-26** in dormant season assembly (§14.0.25).
- Implement [ADR 0026](../adr/0026-season-participation-semantics-and-derivation.md)
  (§14.0.18). Each item below is outstanding:
  - ~~capture the season drivers and constructors responses and the per-round
    race results under separate authorization~~ **done**: the season lists on
    2026-09-23 (§14.0.19, §14.0.20) and rounds 1-14 on 2026-09-24
    (§14.0.22); later rounds need later captures;
  - ~~curate the identities and mappings~~ **done 2026-09-23** (§14.0.19,
    §14.0.20);
  - ~~build the drivers and constructors identity normalization with explicit
    `limit=100`~~ **done 2026-09-24 as a dormant, unregistered port**
    (§14.0.21); ~~build the race-results port~~ **done 2026-09-26 as a
    dormant, unregistered port** (§14.0.22);
  - derive participation spans in season assembly from the selected
    classifications; *(done 2026-09-26, §14.0.24)*
  - add the two new closed integrity relations; *(done 2026-09-26,
    §14.0.23)*
  - add the classified-round coverage guard and the participation-fact
    non-regression guard, each with a read of the authoritative snapshot or
    of equivalent durable metadata (D14, D15; possibly G9); *(mechanism done
    2026-09-27 on the sequenced path, §14.0.26, reading the active release
    itself, so G9 is not needed; used by coordination since 2026-09-27,
    §14.0.27)*
  - bind both guards to the authoritative version the candidate replaces,
    through the ADR 0025 publication authority or an equivalent
    compare-and-swap, rejecting or rebuilding a stale candidate (D16);
    *(mechanism done 2026-09-27, §14.0.26: a stale candidate is rejected and
    the next run rebuilds; used by coordination since 2026-09-27, §14.0.27)*
  - publish coordinated seasons only through the guarded sequencer, retyping
    the coordinated bridge away from the legacy `SnapshotPublisher`; this
    closes D12 items 10, 12 and 13; *(done 2026-09-27, §14.0.27; dormant)*
  - fix driver detail to select the current span; *(done 2026-09-26,
    §14.0.23)*
  - decide and implement the season-collection contract change for split
    spans; *(done 2026-09-26, §14.0.23)*
  - remove the Flutter client's null/null-to-"Full season" inference, with
    tests; *(done 2026-09-26, §14.0.23)*
  - implement the D7 start-boundary entry-ID rule deterministically; *(done
    2026-09-26, §14.0.23)*
  - decide provisional-source (OpenF1) participation before OpenF1 is
    unlocked;
  - reconcile the weekly participants request budget.
- Implement the **Jolpica** adapter against the coordination port, emitting
  `unknown` calendar statuses and never manufacturing a timestamp (A6, A8). In
  the same change, replace the "no Jolpica file name" assertion in
  `provider-neutrality.test.ts` with composition and dependency dormancy
  assertions (A9). **The season-calendar resource is done** (2026-09-20,
  §14.0.16): implemented, fixture-tested and dormant, with the A9 replacement
  made in the same change. **The season-circuits resource is done**
  (2026-09-22, §14.0.17): implemented, fixture-tested and dormant, inside the
  existing A9 boundary. **Participants, event schedules, classifications
  and standings are not implemented**, so this is not a working full adapter.
- Implement the **OpenF1** adapter, fixture-tested only, behind the
  bound-or-skip gate.
- ~~Add runtime response validation.~~ **Done in Phase 9B-5** (§14.0.9,
  [ADR 0024](../adr/0024-deep-normalized-contract-validation.md)): an
  authoritative per-field validator for every entity a coordinated payload
  carries, enforced at the coordination boundary on the detached snapshot, with
  a closed unknown-property rule, bounded redacted issues and hostile-value
  containment. A real adapter is still responsible for **normalizing** its own
  source correctly; this is what **verifies** the result.
- ~~Add the **curated provider-ID mapping registry** — mandatory, because 4 of 11
  constructor names differ between the two sources
  ([GridView_Provider_Evaluation.md](GridView_Provider_Evaluation.md) §8.5).~~
  **Done in Phase 9B-3** (§14.0.7,
  [ADR 0022](../adr/0022-curated-provider-identifier-mappings.md)): season-qualified,
  exactly matched, fail-closed, structurally and semantically validated. It is
  **dormant** until an adapter consumes it, and it seeds only identifiers already
  recorded in §8.
- Add the **curated maximum-session-duration bound** that unlocks the OpenF1
  path, with an official source and access date. **Until this exists every
  provisional fetch is skipped.**
- Normalize dates and time zones.
- Normalize standings and points.
- Normalize race/session states, including deriving sprint from OpenF1
  `session_name` because `session_type` conflates it with race.
- Handle pagination — Jolpica defaults to 30 and caps at 100. The 31-driver
  season result is silently truncated without an explicit `limit`; the 23-race
  calendar is not, but passing `limit` explicitly on season-scoped queries costs
  nothing and survives a calendar growing past 30.
- ~~Capture quota headers.~~ **Neither source publishes any**
  (Evaluation §8.6); model quota locally per source instead.
- ~~Add an **explicit per-provider rate limiter**.~~ **Done in Phase 9B-2**
  ([ADR 0021](../adr/0021-hardened-provider-boundary-and-durable-object-rate-limiter.md)):
  a Durable Object with one identity per real source performing exact
  sliding-window reservations across every published window. Nothing is paced
  yet: the only ports that reserve through it are the dormant, fixture-tested
  `season-calendar`, `season-circuits` and `season-participants` ports and
  the race-results port (§14.0.16, §14.0.17, §14.0.21, §14.0.22), which do
  so only when exercised directly by tests against an injected transport, and
  no deployed or application path reaches them.
- Implement provider-specific error mapping.
- ~~Add response-size and timeout controls, a fixed-hostname outbound helper,
  and Jolpica's mandatory identifying `User-Agent`.~~ **Done in Phase 9B-2**:
  a 2 MiB streamed body cap, a 10-second whole-operation timeout, pinned
  origins and path prefixes, no followed redirects, JSON-only content types,
  no automatic retry, and the identifying `User-Agent` as a reviewed constant.
  Every future adapter must route through this boundary.
- **Implement the `sourceUpdatedAt` decision** (Evaluation §10.7.1,
  [ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md) §1).
  Neither source publishes an update timestamp, so the published value is
  `snapshotObservedAt` — the first observation of the currently published
  normalized **snapshot revision**, persisted with it in the publication
  transaction, assigned strictly monotonically per snapshot key, never advanced
  by an identical revision, and never GridView's fetch time. The per-resource
  `sourceObservedAt` is **internal** reconciliation state and is never published.
  Both are **coordinator/publication** state, not adapter state, because deriving
  them needs the previously stored revision.

## 14.4 Data validation tasks

Validate against the current season:

- Event count.
- Round order.
- Session schedules.
- Sprint weekends.
- Active driver list.
- Team line-ups.
- Circuit mappings.
- Driver standings.
- Constructor standings.
- Completed race result.
- Future race without result.
- Mid-season substitutions if present.

## 14.5 Refresh-policy tasks

The policy is specified in
[GridView_Provider_Evaluation.md](GridView_Provider_Evaluation.md) §10 and §11;
these are the implementation tasks.

- Add a **production cron trigger** — none exists today; only staging has one.
- Implement the **event-aware schedule**, replacing the fixed-interval
  scheduler. Not doing so would cost roughly 415 requests a day year-round
  against a modelled figure of about 356 a month — itself a lower bound for the
  Jolpica path until the §10.4.1 settling design is fixed.
- Implement the **bound-or-skip live-window guard** for OpenF1, anchored on the
  actual session end, with the detect-and-re-anchor backstop.
- Implement the **Jolpica start-anchored cadence** — +5/+9/+15/+24 hours from
  the scheduled session start, then daily — and the six-hourly calendar poll
  that both meets the §25 freshness target and drives every session trigger.
- Implement result finalization to the **specified** state machine
  ([GridView_Provider_Evaluation.md](GridView_Provider_Evaluation.md) §10.4.1),
  including the bounded cadence, the 14-day ceiling, the fixed-budget weekly
  post-settlement sweep and both operational events. Corroboration and the
  superseded-revision ledger **reduce** the chance of a stale read rolling data
  back; they do not prevent it. An older payload GridView never stored passes
  both while the record is unsettled (§10.9.1). The strategy chosen under
  **E5a** is *accept the residual risk with monitoring*
  ([ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md)
  §2), so build the mitigations and the monitoring, and **do not certify a
  guarantee that strategy does not deliver**.
- Reserve capacity for manual recovery and configure alerts on **locally
  modelled** counters, since neither source returns quota headers.
- Verify provider calls remain independent of public request volume.

## 14.6 Production snapshot tasks

- Generate staging snapshot from **Jolpica** — the only unlocked source.
- Compare with trusted public references manually.
- Resolve mappings and overrides.
- Generate production snapshot.
- Verify the public API.
- Verify Flutter synchronization.
- Preserve mock provider for automated tests.

## 14.7 Deliverables

- Jolpica adapter, plus a fixture-tested OpenF1 adapter behind its gate.
- Reconciliation coordinator with provenance and provisional/reconciled state.
- ~~Curated provider-ID mapping registry.~~ **Mechanism delivered in Phase
  9B-3** (§14.0.7,
  [ADR 0022](../adr/0022-curated-provider-identifier-mappings.md)), dormant
  until an adapter consumes it. **The mapping dataset remains incomplete and
  is still outstanding work under gap G-l**: 95 exact mappings are curated -
  48 driver and constructor mappings, including all 11 season-2026 Jolpica
  constructor mappings (§14.0.19, Provider Evaluation §8.9) and all 33
  season-2026 Jolpica driver mappings (§14.0.20, Provider Evaluation §8.10,
  plus `rafael_camara` reviewed in staging catalog R1, U11 Addendum O),
  the 24 season-2026 circuit mappings (the 23 calendar circuits plus the
  off-calendar `jeddah`, §14.0.48, Provider Evaluation §8.13) and the 23
  season-2026 event locators (§14.0.14, Provider Evaluation §8.8 and §8.8.1) - and three approved identities are explicitly acknowledged as
  unmapped, so any identity outside that set still blocks its resource. The
  **circuit portion of G-l is complete at 24 of 24** 2026 circuit-resource
  rows (the 23 calendar circuits plus the off-calendar `jeddah`),
  which **no longer blocks a calendar adapter**. The **dormant, fixture-tested
  `season-calendar` port** (§14.0.16) consumes the curated event and circuit
  mappings, and the equally dormant **`season-circuits` port** (§14.0.17) the
  circuit mappings, and the equally dormant **`season-participants` port**
  (§14.0.21) the driver and constructor mappings, and the equally dormant
  **race-results port** (§14.0.22) the event, driver and constructor
  mappings, **only when exercised
  directly by tests**; the **complete Jolpica adapter is still unimplemented**,
  and no deployed or application path consumes the registry.
- Locally modelled quota monitoring (Phase 9B-1) and a per-provider rate
  limiter (Phase 9B-2, [ADR 0021](../adr/0021-hardened-provider-boundary-and-durable-object-rate-limiter.md)).
- Attribution surface in the app and in the public API documentation, held as
  per-source data rather than hard-coded strings.
- Documented ShareAlike strategy for the normalized output.
- Validated current-season snapshots.
- ~~Legal approval record.~~ **A licence-compliance record instead**
  ([ADR 0019](../adr/0019-formula-one-provider-legal-gate.md)). No provider
  approval exists or is sought.

## 14.8 Exit criteria

- All v1 resources are supplied reliably.
- No provider DTO leaks into the public contract.
- Provider failure preserves the previous snapshot.
- **Reconciled-write behaviour matches the strategy chosen under E5a, and the
  guarantee claimed is the one that strategy actually delivers.** If E5a accepts
  the residual risk (§10.9.1), the criterion is that the mitigations and the
  monitoring are in place and the residual rollback hole is documented — not
  that it cannot occur, which would be false. If E5a requires review for every
  reconciled overwrite, the criterion is that none reaches publication without
  it. A blanket "no stale or superseded payload can replace a newer one" was the
  withdrawn absolute assurance and must not reappear.
- Quota usage fits the published free limits, measured against locally modelled
  counters.
- **Licence obligations are implemented and verifiable** — non-commercial
  operation, per-source attribution in both surfaces, the ShareAlike strategy,
  no additional downstream restrictions, and the excluded-material list
  (Evaluation §7.6).
- **No GridView request reaches OpenF1 outside its gate**, and the gate is
  either unlocked by a recorded bound or skipping every session.
- `sourceUpdatedAt` carries `snapshotObservedAt` per
  [ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md) §1:
  bound to the snapshot revision, assigned strictly monotonically per snapshot
  key at millisecond precision, never advanced by an identical revision, never
  GridView's fetch time, and surviving a restart. A snapshot that changed only
  by a removal or a membership change is published rather than rejected. No
  surface describes it as the upstream modification time or claims provider
  ordering from it.
- The implementation **matches** the settling design in §10.4.1, satisfies all
  five invariants, and is recorded against I1-I5 individually.
- The reconciled-overwrite and staged-review events exist and respect the
  bounded, non-personal field discipline (ADR 0020 D2.7-D2.9).

---

## 15. Phase 10 - Hardening, legacy migration and release candidate

## 15.1 Objective

Prepare a production-quality update and verify installation over the existing GridView app.

## 15.2 Legacy preference migration

Preserve where valid:

- Language.
- Theme.
- Consent state when legally reusable.

Discard:

- Legacy Hive API cache.
- Legacy image paths.
- Legacy synchronization timestamps.
- Unsupported preferences.
- Provider-specific data.

### Migration tasks

- Detect legacy keys.
- Validate values.
- Map values to the new preference model.
- Mark migration complete.
- Make migration idempotent.
- Remove obsolete cache after successful startup.
- Test corrupted and unknown legacy data.

**Status (2026-10-19):** implemented per
[ADR 0027](../adr/0027-legacy-preference-migration-and-storage-removal.md) and
[`GridView_Legacy_Migration.md`](GridView_Legacy_Migration.md). Language
(`en`/`es`) and theme are migrated; the legacy app stored **no consent state**,
so none is migrated; the Hive cache is deleted unread after migration and first
frame. Covered by unit/widget tests only — the §15.3 matrix through Google Play
is still open.

## 15.3 Upgrade test matrix

Test installation over the legacy version with:

- Empty legacy cache.
- Populated legacy cache.
- Dark theme.
- Alternate language.
- No network.
- Slow network.
- Corrupted cache.
- Older supported Android version.
- Current Android version.

Verify:

- Package identity.
- Signature.
- Preferences.
- Database initialization.
- First useful screen.
- No crash caused by old Hive files.
- Successful future launches.

## 15.4 Performance tasks

Measure in profile/release mode:

- Cold startup.
- Warm startup.
- Cached Home rendering.
- Database opening.
- Bootstrap synchronization.
- Calendar scrolling.
- Standings scrolling.
- Driver/team image lists.
- Detail-screen transitions.
- Memory after repeated navigation.
- App size.

Optimize only using measured bottlenecks.

## 15.5 Reliability tasks

- Test provider outage.
- Test KV outage behavior.
- Test stale snapshot.
- Test partial API data.
- Test image CDN failure.
- Test Firebase unavailable.
- Test advertisement unavailable.
- Test repeated manual refresh.
- Test application resume after long background period.

## 15.6 Security tasks

- Run secret scan.
- Review production configuration.
- Verify cleartext traffic disabled.
- Verify no provider keys in APK.
- Verify non-production endpoints are absent from production build.
- Review Android permissions.
- Review SDK data collection.
- Review Worker administrative routes.
- Review public rate limits.
- Review logs for sensitive content.

## 15.7 Store tasks

- Update privacy policy.
- Update Data Safety declaration.
- Update app description and screenshots.
- Review independent/non-official branding.
- Review asset licenses.
- Prepare release notes.
- Confirm target SDK.
- Confirm `versionCode`.
- Build signed AAB.
- Store obfuscation symbols if enabled.

## 15.8 Release-candidate gate

The release candidate must pass:

- Formatting and static analysis.
- Unit tests.
- Widget tests.
- Database tests.
- Backend tests.
- Contract tests.
- Integration tests.
- Golden tests selected for release.
- Migration tests.
- Production AAB build.
- Internal Play installation.
- Performance targets.
- Security review.
- Privacy review.
- Provider legal gate.

## 15.9 Deliverables

- Signed release candidate.
- Migration report.
- Performance report.
- Security/privacy checklist.
- Store-listing assets.
- Release notes.

## 15.10 Exit criteria

- The reconstructed build installs over the current public app.
- No release-blocking crash or ANR is known.
- Core journeys work online and offline.
- Production API and media are stable.
- Google Play requirements are satisfied.
- Rollback and emergency-response procedures exist.

---

## 16. Phase 11 - Google Play release

## 16.1 Objective

Publish GridView as an update to the existing application with controlled risk.

## 16.2 Release sequence

1. Upload to internal testing.
2. Install from Google Play on representative devices.
3. Validate Play-delivered signing and bundle splits.
4. Promote to closed testing.
5. Monitor Crashlytics, ANRs and backend health.
6. Start staged production rollout.
7. Expand rollout after each observation window.
8. Complete rollout.

Suggested rollout percentages:

- 5%.
- 20%.
- 50%.
- 100%.

Given the very small active-user population, the rollout may be accelerated after initial stability is confirmed, but the internal and closed-track checks should still be performed.

> **2.0.0 (owner decision, 2026-10-20).** Steps 4–5, the closed track and its
> monitoring, are replaced for 2.0.0 by **one controlled, Play-delivered
> upgrade of the final candidate** from internal testing. The staged
> production rollout that follows is gated on the §16.3 signals and starts at
> **20 %**, not 5 %. Play is not expected to require closed testing for this
> account, which has had production access since 2025; the owner confirms
> this when creating the production release (R5). No risk that only a closed
> track would test was identified. Retiring the old Alpha artefact is a
> separate step. See `docs/release/production-release-plan.md` §7, §8 and
> §5.1.

## 16.3 Monitoring during rollout

Monitor:

- Crash-free users.
- ANRs.
- Startup traces.
- API error rate.
- Snapshot age.
- Image failures.
- Migration failures.
- Provider quota.
- Ad initialization issues.
- Store reviews.

## 16.4 Stop conditions

Pause rollout for:

- Reproducible startup crash.
- Signing/update incompatibility.
- Widespread migration failure.
- Corrupted local database.
- API contract mismatch.
- Excessive ANR rate.
- Significant privacy/configuration error.
- Provider/legal issue.
- Severe data inaccuracy.

## 16.5 Corrective release

A rollback through Google Play requires a new build with a higher `versionCode`.

Prepare corrective-release capability by:

- Keeping the release branch.
- Keeping previous source tags.
- Maintaining server backward compatibility during the short rollout window.
- Using feature flags only for non-core modules.
- Preserving previous backend snapshot versions.

---

## 17. Phase 12 - Legacy retirement

## 17.1 Objective

Remove the old infrastructure shortly after the reconstructed release is confirmed stable.

Long-term support for users remaining on the old version is not required.

## 17.2 Tasks

- Confirm the reconstructed app is stable.
- Confirm no rollback to the old backend is expected.
- Export any final legacy records worth retaining.
- Shut down the Railway Spring Boot service.
- Close or delete the MySQL database.
- Revoke Railway and database credentials.
- Remove DNS references if any.
- Archive the backend repository.
- Preserve the legacy source tag.
- Update documentation to identify the edge API as the only active backend.
- Remove obsolete monitoring and billing.
- Confirm no recurring Railway charges remain.

## 17.3 Deliverables

- Legacy shutdown record.
- Archived backend repository.
- Revoked credentials.
- Updated architecture documentation.
- Final cost review.

## 17.4 Exit criteria

- The production app uses only the edge backend.
- Railway and MySQL are no longer running.
- No legacy secret remains active.
- The old backend incurs no continuing cost.

---

## 18. Workstream dependencies

| Workstream | Depends on |
|---|---|
| Design system | UI/UX document |
| App shell | App Flow and route decisions |
| API contract | PRD, App Flow and TRD |
| Mock fixtures | API contract |
| Drift schema | Domain model and API contract |
| Vertical slice | App shell, fixtures and initial Drift schema |
| Backend staging | API contract and mock provider |
| Feature screens | Design system, repositories and local queries |
| Production provider | Legal gate and provider adapter |
| Media publication | Rights metadata and R2 pipeline |
| Release candidate | All core features and production integration |
| Google Play release | Migration, signing, target SDK and QA |
| Legacy retirement | Confirmed reconstructed-release stability |

---

## 19. Recommended implementation order by pull request

The implementation should use small, reviewable pull requests.

Suggested sequence:

1. Security and Git cleanup.
2. Repository structure and README.
3. Flutter SDK and Android baseline.
4. Development/staging/production flavors.
5. CI quality gates.
6. Worker project baseline.
7. Domain glossary and OpenAPI v1.
8. JSON fixtures and validation.
9. Theme tokens and typography.
10. Shared design-system components.
11. `go_router` shell.
12. Initial Drift schema.
13. API client and typed errors.
14. Next-Grand-Prix vertical slice.
15. Worker snapshot storage and status.
16. Worker mock synchronization.
17. Calendar repository and UI.
18. Grand Prix detail.
19. Standings data and UI.
20. Driver data and UI.
21. Constructor data and UI.
22. Circuit data and UI.
23. Home composition.
24. Media pipeline and remote-image component.
25. English/Spanish localization.
26. Settings.
27. Firebase observability.
28. Advertising and consent.
29. Production data-source adapters — Jolpica selected and unlocked, OpenF1 selected but locked (§14.0.2). Neither is built.
30. Legacy preference migration.
31. Performance and accessibility hardening.
32. Release candidate.
33. Play internal/closed release.
34. Production rollout.
35. Legacy backend shutdown.

Large pull requests containing an entire feature plus unrelated infrastructure should be avoided.

---

## 20. Branching and release strategy

## 20.1 Branches

Recommended model:

- `main`: always releasable or close to releasable.
- Short-lived feature branches.
- Optional temporary `release/*` branch for final release hardening.
- No long-lived frontend/backend development branches.

## 20.2 Pull requests

Every pull request should include:

- Clear purpose.
- Linked issue.
- Testing performed.
- Screenshots for visual changes.
- Migration impact.
- API-contract impact.
- Accessibility impact where relevant.
- Follow-up work explicitly listed.

## 20.3 Commit style

Use clear English commit messages.

Suggested categories:

```text
feat
fix
refactor
test
docs
build
ci
chore
```

## 20.4 Tags

Use tags for:

- Legacy reference.
- Release candidates.
- Production releases.

Example:

```text
legacy-mobile-v1.2.1
legacy-backend-final
v2.0.0-rc.1
v2.0.0
```

The final reconstructed application version does not have to be `2.0.0`, but a major-version increment is appropriate for a complete rebuild.

---

## 21. Issue and backlog structure

Recommended issue hierarchy:

```text
Epic
  -> Feature
      -> Technical task
      -> Test task
      -> Documentation task
```

Suggested epics:

- Security and legacy cleanup.
- Project foundation.
- API contract.
- Design system.
- Offline data.
- Backend snapshots.
- Calendar and Grand Prix.
- Standings.
- Drivers.
- Teams.
- Circuits.
- Home.
- Media and legal assets.
- Localization and settings.
- Observability and ads.
- Provider integration.
- Migration and release.

Each issue should include:

- Scope.
- Non-scope.
- Acceptance criteria.
- Dependencies.
- Test expectations.
- Documentation impact.

---

## 22. Definition of Ready

A task is ready for implementation when:

- Product behavior is understood.
- Required design exists or the task is intentionally non-visual.
- API/data requirements are known.
- Dependencies are available.
- Acceptance criteria are testable.
- Legal approval exists for any required external **asset**. For **provider
  use**, the equivalent is licence compliance demonstrated against the published
  licence (§14.2) — there is no provider approval to obtain, and claiming one
  would be false.
- Unknowns that could invalidate the work have been resolved.

---

## 23. Definition of Done

A task is complete when:

- Code is implemented.
- Code follows architecture and style rules.
- Tests cover relevant behavior.
- Static analysis passes.
- No new secret or sensitive data is introduced.
- Loading, error and empty states are handled.
- Accessibility is considered.
- Localization is included.
- Documentation is updated.
- CI passes.
- The feature works in a release-like build.
- The acceptance criteria are demonstrated.

A feature is not complete merely because its successful online path renders.

---

## 24. Release-blocking requirements

The reconstructed release must not ship if any of the following remain unresolved:

- Production provider rights are unclear.
- Provider key is present in the mobile app.
- Exposed legacy credentials remain active.
- App update signing is unverified.
- `com.sejuma.gridview` is changed.
- Migration over the current app fails.
- Cold startup is blocked by network or ads.
- Core screens cannot render cached data.
- Database migration tests fail.
- API contract is unstable.
- Crash reporting is not operational.
- Privacy/Data Safety declarations are inaccurate.
- Critical images or fonts lack permitted use.
- Target SDK does not meet Play requirements.
- A release-blocking crash or ANR is known.

---

## 25. Optional scope decisions to close early

These decisions should be made before their affected phase begins:

### Light theme

Recommendation:

- Retain theme architecture for light mode.
- Ship dark mode first if light mode threatens schedule or visual quality.

Decision deadline:

- Before Phase 3 component completion.

### Explore search

Recommendation:

- Include only if local search is simple and design space permits it.
- Do not add remote search.

Decision deadline:

- Before Phase 7 Explore implementation.

### Race results

Recommendation:

- Include race classification because it is part of the approved PRD.
- Do not expand into qualifying, lap-by-lap or telemetry in v1.

Decision deadline:

- Before final provider contract approval.

### Advertising

**Closed — decision: not retained for v1.** See
[ADR 0018](../adr/0018-advertising-not-retained-for-v1.md).

Recommendation (as written):

- Retain only if revenue or continuity justifies SDK and consent complexity.
- Do not allow advertising to delay core reconstruction.

Decision deadline:

- Before Phase 8 production integration. **This deadline passed with no approval
  to integrate advertising**, which under this section is a decision not to
  retain it. The PRD (§17) makes advertising optional ("may remain"), so no
  product change was required to close it this way. Reintroducing advertising
  requires a new reviewed phase, not an amendment here.

### Light historical season support

Recommendation:

- Keep season-aware architecture.
- Do not expose historical browsing in the first release.

Decision deadline:

- Already considered out of scope unless negligible.

---

## 26. Risk register

| Risk | Impact | Mitigation |
|---|---|---|
| Provider use falls outside the public licence — for example through monetisation, missing attribution or a ShareAlike breach | Release blocked; licence breach | Treat the §14.0.1 constraints and the licence obligations as binding requirements; final licence-compliance sweep before release |
| A provider or rights holder objects to GridView's use | Affected source must stop | Independent adapters, runtime switches to disable either source, last-known-good snapshots, immediate reassessment |
| Residual Formula 1 competition-data and trademark rights are not held by anyone in the chain | Unresolved third-party-rights exposure | Accepted residual risk; no protected media, no official-affiliation language, conservative volumes, annual licence review |
| External provider lacks required fields | Feature gaps | Curated content and provider-independent contract |
| Architecture becomes overcomplicated | Slow delivery | Validate one vertical slice and simplify early |
| Legacy signing is unavailable | Cannot update existing app | Verify in Phase 0 |
| Legacy local data crashes new app | Failed update | Idempotent migration and upgrade tests |
| Remote images hurt performance | Slow scrolling and memory pressure | Variants, caching and profiling |
| Team/driver mappings change mid-season | Incorrect content | Stable IDs and curated mappings |
| A season-list driver or constructor identity has no curated mapping, including one who never races (ADR 0026 D2) | The participants identity resource fails closed as `mapping-failure`; last-known-good stays published | Curate every `/drivers/` and `/constructors/` row from preserved evidence before enabling a season (§14.0.18) |
| A race classification is missing for a round before the latest classified round, or a round is cancelled with no curated record (ADR 0026 D4) | The participants candidate is withheld; last-known-good stays published | Complete round accounting; an accepted curated cancellation record, which does not exist yet |
| A later run cannot select an already published classified round, because a provider response is temporarily incomplete (ADR 0026 D14) | Without a guard, rebuilt spans would be truncated or an empty roster republished; with it, the whole update is withheld and last-known-good stays published | The D14 classified-coverage guard, which needs a read of the authoritative snapshot or durable coverage metadata (possibly G9); intentional removal only by a separate decision or curated recovery; not implemented |
| A provider returns a still-`final` but truncated classification for an already published round, or reassigns a driver's constructor in it (ADR 0026 D15) | The round-coverage guard passes because the round is still present; without a row-level guard, rebuilt spans would drop or reassign a published driver. With it, the whole update is rejected and last-known-good stays published | The D15 participation-fact guard, alongside the D14 guard; genuine destructive corrections only through a separately accepted, reviewed correction mechanism, which does not exist, so they fail closed; not implemented |
| Two same-season runs overlap and both compare against the same authoritative snapshot (ADR 0026 D16) | Without atomicity, both pass and the narrower candidate can overwrite the wider one; with it, the later commit sees a changed authoritative version and its candidate is stale | Serialize comparison and publication through the ADR 0025 publication authority, or compare-and-swap on the authoritative version; reject or rebuild and recheck a stale candidate; not implemented |
| Two drivers derive the same season-entry ID, e.g. the base entry of `foo-7` and the round-7 entry of `foo` (ADR 0026 D7) | The whole participants candidate is rejected; last-known-good stays published. No entry is dropped, merged or renamed | Cross-collection entry-ID uniqueness validation before publication (D12 item 11, not implemented); a curator and contract decision for any real collision. Not exercised by the current curated driver IDs *2026-09-26: `duplicate-identity` rejects it and is tested against this case (§14.0.23).* *2026-09-26: item 11 implemented; the check runs over the derived collection (§14.0.24).* |
| ADR 0026-derived spans reach the current Flutter client, which renders `startRound == null && endRound == null` as "Full season" (ADR 0026 D6, D12) | An in-progress season predicts that a driver stays with the constructor to the season end | Remove the null/null-to-"Full season" inference and use non-predictive wording before any derived span is published; a mandatory D12 prerequisite, not implemented *Mitigated 2026-09-26: null/null reads "From season start" (§14.0.23).* |
| A calendar change, sponsor rename, round shift or circuit change breaks a curated Jolpica event locator | The season calendar fails closed until a reviewed mapping update lands; last-known-good stays published | Complete-tuple locators, explicit alias records with evidence, the bounded `provider_mapping_unresolved` signal (§14.0.12) |
| Jolpica's season circuits include a row with no curated mapping - Provider Evaluation §8.4 recorded 24 circuits for 23 races (§8.7 M8, unexplained) | The dormant `season-circuits` resource fails closed as `mapping-failure` once enabled; last-known-good stays published | No calendar filter and no assumed row count; resolve the extra identity through a reviewed mapping on separately authorized evidence before enabling the resource (§14.0.17). *2026-10-07:* the 2026 extra row is `jeddah`, recorded on authorized evidence and proposed for curation (§14.0.48); any other unmapped row still fails the resource |
| Jolpica-sourced event and session status is `unknown` | Weaker completeness: a race that was in fact completed, but whose classification was never planned or was selected as the `unavailable` absence document, publishes with `hasResults: false` instead of withholding the season; no status label is shown | Date-based client relevance rules; stronger status only from a separately selected resource or G5/G9 (§14.0.12) |
| A present Jolpica session lacks a usable start time | The whole calendar resource fails as `invalid-payload`; last-known-good stays published | No manufactured timestamps; evidence review before enabling a season (§14.0.12) |
| Flutter dependency changes | Build instability | Pin SDK and dependencies |
| Worker/KV eventual consistency causes mixed data | Inconsistent snapshots | Versioned atomic publication |
| Provider quota is exhausted | Stale data | Scheduled snapshots, alerts and quota reserve |
| Scope expands during rebuild | Delayed release | Enforce PRD out-of-scope list |
| Ads degrade startup | Poor UX | Deferred initialization or removal |
| Media rights are uncertain | Legal risk | Rights metadata as publication gate |
| Release target SDK changes | Store rejection | Verify during Phase 10 |
| Small user base reduces testing feedback | Hidden production issues | Internal/closed tests and automated coverage |

---

## 27. Documentation deliverables

The repository should contain:

```text
docs/
├── product/
│   ├── GridView_PRD.md
│   └── GridView_App_Flow.md
├── technical/
│   ├── GridView_TRD.md
│   ├── GridView_Backend_Scheme.md
│   └── GridView_Implementation_Plan.md
├── adr/
├── api/
│   └── gridview-api-v1.yaml
├── testing/
├── release/
└── operations/
```

Additional documents to create during implementation:

- Local development guide.
- Environment configuration guide.
- API contract.
- Database schema and migration guide.
- ~~Data-provider mapping guide.~~ **Created in Phase 9B-3**:
  [`../operations/GridView_Provider_Mapping_Guide.md`](../operations/GridView_Provider_Mapping_Guide.md).
- Media-rights register.
- Analytics tracking plan.
- Test strategy.
- Release checklist.
- Incident runbook.
- Legacy shutdown record.

---

## 28. Suggested first implementation cycle

The first cycle should produce visible and technically meaningful progress.

### Cycle scope

- Secure repository.
- Establish new monorepo structure.
- Pin Flutter.
- Set up CI.
- Create OpenAPI draft.
- Create current-season mock fixtures.
- Implement dark theme tokens.
- Implement four-branch app shell.
- Create initial Drift schema.
- Complete the next-Grand-Prix vertical slice.

### Cycle outcome

At the end of the first cycle:

- The app launches into the new visual shell.
- Home can display a next Grand Prix from local Drift data.
- A mock API refresh can update it.
- The same content remains visible offline.
- Grand Prix detail navigation works.
- Automated tests cover the flow.
- The architecture is ready for review before broader implementation.

This cycle is more valuable than separately completing either the entire backend skeleton or every static screen.

---

## 29. Project completion criteria

The GridView reconstruction is complete when:

### Product

- All PRD v1 features are available.
- The app clearly supports casual and habitual followers.
- The current season can be followed from Home, Calendar and Standings.
- Drivers, Teams and Circuits are fully connected.

### Design

- The dark-first design system is consistent.
- Core screens match the approved UI/UX direction.
- Loading, empty, error and offline states are designed.
- Accessibility baseline is met.

### Mobile

- The app is offline-first after initial synchronization.
- All dynamic content is stored through Drift.
- Riverpod and `go_router` architecture is established.
- Remote images are optimized and cached.
- English and Spanish are supported.
- Production errors are observable.

### Backend

- Cloudflare Worker serves API v1.
- KV snapshots are versioned and rollback-capable.
- Provider calls happen only during controlled synchronization.
- R2 serves approved media.
- Provider quota and synchronization are monitored.

### Security and legal

- No production secret is in source control or the APK.
- Provider use is **compliant with the published licence** and the compliance
  sweep in §14.0.4 has passed. There is no provider approval to obtain.
- Media rights are recorded.
- Privacy and Data Safety declarations are accurate.

### Release

- The app updates over the existing published version.
- The signed AAB is accepted by Google Play.
- Internal and closed tests pass.
- Production rollout completes.
- Railway, Spring Boot and MySQL are retired.

---

## 30. Implementation summary

The reconstruction should proceed in this order:

```text
Secure the legacy project
    -> establish the monorepo and CI
    -> define the API contract and fixtures
    -> build the design system and navigation shell
    -> prove one offline-first vertical slice
    -> complete the edge backend and local database
    -> implement core features
    -> add media, localization, settings and observability
    -> integrate the adopted licence-compliant sources
    -> harden and test the update path
    -> publish through Google Play
    -> retire the legacy backend
```

The central implementation rule is:

> Do not build every layer independently. Complete and validate one vertical slice, then extend the proven pattern across the product.

This approach minimizes late architectural surprises and ensures that GridView becomes a coherent, maintainable application rather than another collection of disconnected components.

## 31. Identity management U0 approval and U1-U11 gates

Date: 2026-11-13. **U0 architectural decisions accepted and documented; U1-U11
pending separate authorization.** This supplements section 14 and sections
22-24, without closing unrelated provider, legal, automatic-update or release
gates. U0 is a documentation decision, not a feature completion under section 23.

The product owner approved PO-1 through PO-8 from the
[Identity Management Design](GridView_Identity_Management_Design.md).
[ADR 0029](../adr/0029-persistent-identity-discovery-and-reviewed-runtime-catalog.md),
[ADR 0030](../adr/0030-provider-driver-inventory-and-required-identity-closure.md) and
[ADR 0031](../adr/0031-identity-review-authority-and-catalog-cutover.md) are the accepted decisions.
Their PO traceability table covers all eight approvals. Original ADR reasoning
remains, with precise dated amendments. Existing application behavior is unchanged.

### 31.1 Ordered units and acceptance boundaries

The twelve units below retain design section 13's sequence and detailed
acceptance/test matrix. Dependency completion does not itself authorize a unit.

| Unit | Scope and acceptance boundary                                                                                                                                    | Status                                 |
| ---- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------- |
| U0   | Architectural authority, evidence/retention, inventory, authentication, versions/batches, history and operational gates recorded; documentation validation only. | Accepted/documented; no implementation |
| U1   | Pure bounded evidence model, exact key enumeration and safe extraction from decoder-accepted resources; inert collector, no persistence/integration.             | Pending separate approval              |
| U2   | Atomic durable candidates/evidence, bounded retention, caught shadow persistence; actual local SQLite restart/capacity tests and exact request/outcome parity.   | Pending separate approval              |
| U3   | Complete catalog snapshot, reviewed seed import/export and shared validation; exact canonical/key/profile/evidence/base/version parity.                          | Pending separate approval              |
| U4   | Immutable review/proposal/version/activation state machine; CAS/idempotency/audit and append-only history, no publication authority.                             | Pending separate approval              |
| U5   | Individual reader/reviewer/activator workflow and administrative CLI; server-derived actor, separate approval/activation, no shared-token mutations.             | Pending separate approval              |
| U6   | Whole-run pinned identity context in all entry points; bundled default, runtime failure before any provider request, no silent fallback.                         | Pending separate approval              |
| U7   | Private catalog-aware batch v2, explicit local exports and restricted legacy v1 admission; unchanged public schema and guarded ingest.                           | Pending separate approval              |
| U8   | Local seed comparison, environment isolation, restart/export/restore and cutover rehearsal; reviewable staging preparation, no implicit provisioning/deploy.     | Pending separate approval              |
| U9   | Closed optional-driver inventory accounting; strict constructor behavior and actual request counting, disabled until U10 and activation gate.                    | Pending separate approval              |
| U10  | Required verified driver-profile closure plus complete guarded season publication; positive inventory-only and negative required-identity/D14-D16 cases.         | Pending separate approval              |
| U11  | Separately authorized staging rollout and production-readiness evidence, verified recovery and ownership; production untouched.                                  | Pending separate staging authorization |

Thus U1-U2 cover safe discovery/persistent candidates; U3-U8 cover the verified
runtime catalog, review, migration and compatibility; U9-U10 cover the narrow
inventory separation; U11 is rollout/readiness only. There is no unit for
resource-scoped publication or destructive historical identity repair.

### 31.2 Definition of Ready and operational gates

PO policy decisions are resolved; named people and credentials are not supplied.
The design's U0 named-owner acceptance item is recorded as an open operational
gate, as expressly directed by the owner, rather than invented assignments.
Before provisioning or staging activation, record named reviewer and backup,
activator and backup, recovery/export custodian and backup recovery
responsibilities, and the authorized rollout operator. ADR 0031 D6 is the
accountability record; all assignments remain unassigned.

Before deployment, validate the accepted initial capacity limits locally.
Before runtime cutover, verify recovery exports and isolated restore, complete
seed parity and compatibility, controlled compare runs and failure cases,
hold/drain active operations and retain a runtime-compatible recovery build.
Optional-driver mode needs a separate U9/U10 gate. Production deployment always
requires separate authorization, including after successful U11.

Accepted architecture creates no credential, endpoint, namespace or schema.
Do not use this roadmap or the existing automatic-update requirement as
permission for Cloudflare/Webdock operations, live provider calls, synchronization,
publication or staging/production deployment.

### 31.3 Recommended next authorization: U1 only

Scope: design section 13 U1 and section 12 T1-T4. Introduce only pure
IdentityObservation/Evidence/Candidate types, deterministic typed key/hash
helpers, allowlisted Jolpica extraction and a bounded inert collector under the
proposed discovery modules, with focused offline tests. Consume existing
decoder/key contracts unchanged; no production-port wiring or storage client.

Acceptance criteria for a future separately authorized U1:

1. Extract only from successful strict decodes at the exact supported inventory,
   result, standings, calendar and circuit seams. Malformed, truncated,
   duplicate and wrong-season responses yield no eligible evidence.
2. Enumerate all unknown decoded keys, including beyond diagnostic log caps;
   preserve exact season/provider/entity/field/value types and scope. Known
   identities produce no unresolved candidate; invalid-key/registry/profile
   faults do not masquerade as new-person candidates.
3. Sanitize optional claims without invoking accessors, coercing keys, retaining
   raw bodies/headers or emitting private evidence into public types/logs.
   Apply ADR 0029 bounds, deterministic projection hashes, honest provenance
   and explicit synthetic tagging; a projection hash is never a body hash.
4. Prove unchanged decoder/normalizer behavior with controlled tests for
   known/unknown identities, hostile properties, oversized optional fields and
   rejected pagination. Inert modules have no network/storage imports or
   production integration, hence no changed provider request path.
5. Preserve canonical IDs, all acknowledgements, dataset `2026.10.07.1`,
   public contracts and November investigation. Add no mapping or runtime
   catalog activation, and perform no deployment or live operation.

U2 persistence and shadow integration are outside U1. Stop after U1 acceptance
if that unit is later authorized; no unit is auto-approved by this recommendation.

### 31.4 November investigation and U0 preservation

The prior [November investigation](../operations/2026-11-12-jolpica-mapping-investigation.md)
and technical design are preserved. The four Jolpica keys `rafael_camara`,
`gabriele_mini`, `freddie_slater` and `nikola_tsolov` remain unresolved;
no canonical ID/mapping is created and none of the seven acknowledgements is
removed. Dataset version stays `2026.10.07.1`.

The earlier G-l phrase "seven approved identities" describes acknowledgement
accounting only; it does not approve canonical identities or provider mappings.
The four November keys still lack sufficient reviewed identity evidence.

The synthetic regression establishes a possible failure pattern, not the
complete root cause of the November staging incident or a guarantee that the
inventory exception would publish that run. Existing investigation edits in
content and tests belong to the prior work, not U0. U0 changes documentation
only, with no commits, pushes, merges or operations.
