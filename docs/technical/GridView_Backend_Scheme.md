> **U0 approval, 2026-11-13:** PO-1 through PO-8 are accepted as architecture only.
> See [the dated U0 amendment](#u0-amendment---2026-11-13) for current authority and gates.
> Earlier text is preserved as historical context; U1-U11 and deployments remain
> pending separate authorization. No runtime behavior changed in U0.

# GridView - Backend Scheme

## Document information

- Product: GridView
- Document type: Backend Scheme
- Version: 0.1
- Status: Draft
- Platform: Cloudflare developer platform
- Runtime language: TypeScript
- Related documents:
  - `GridView_PRD.md`
  - `GridView_App_Flow.md`
  - [Implemented design system](GridView_Design_System.md)
  - `GridView_TRD.md`
- Product phase: Complete reconstruction of the existing application
- Document date: 2026-07-17

---

## 1. Purpose

This document defines the proposed backend and data-delivery architecture for the reconstructed GridView application.

The backend exists to provide a stable, secure and efficient boundary between the Flutter application and external Formula 1 data sources.

It must:

- Protect external provider credentials.
- Normalize provider-specific data.
- Serve a stable GridView API contract.
- Cache read-heavy data efficiently.
- Avoid runtime web scraping.
- Support offline-first behavior in the mobile client.
- Deliver optimized, legally approved media.
- Minimize infrastructure cost and operational complexity.
- Allow the external data provider to be replaced without rewriting the Flutter application.

This is not a traditional transactional backend. GridView v1 has no user accounts, user-generated content or payment workflows. The system is primarily a read-only data aggregation and delivery layer.

---

## 2. Executive decision

The recommended production architecture is:

- **Cloudflare Workers** for the GridView API.
- **TypeScript** for backend implementation.
- **Workers KV** for normalized, read-heavy JSON snapshots and synchronization metadata.
- **Cloudflare R2** for licensed images and generated media variants.
- **Cloudflare Cron Triggers** for provider synchronization.
- **Cloudflare cache** for HTTP response caching.
- **GitHub Actions** for testing and deployment.
- **API-Sports Formula 1 API** as the leading technical provider candidate.
- **Version-controlled curated JSON content** for profile information not safely or reliably supplied by the provider.
- **No production scraper**.
- **No MySQL database**.
- **No always-running Spring Boot server**.

API-Sports is only a technical candidate. Production use remains blocked until the intended use and any required data-publication rights are confirmed.

> **Superseded premise and superseded candidate (2026-08-19).**
>
> **Premise.** The original wording of this paragraph said "the intended
> **ad-supported** use". GridView v1 carries no advertising
> ([ADR 0018](../adr/0018-advertising-not-retained-for-v1.md)) and, under the
> Phase 9 product constraints, **no monetisation of any kind**. The gate is
> unchanged, but it is now assessed against a free, unmonetised, publicly
> distributed application that redistributes normalized data through GridView's
> own public API. The same correction applies to every "ad-supported" phrasing
> in §3.1 and §7.3 below.
>
> **Candidate.** The bullet naming API-Sports as the leading technical provider
> candidate is **superseded**. Under a zero provider budget, the adopted
> direction is a **dual-source, zero-cost, post-session model** — OpenF1 for
> provisional post-session data and Jolpica for complete and reconciled data —
> operating under the **public CC BY-NC-SA 4.0 licence** each project publishes.
> API-Sports remains unselected and unverified. See
> [GridView_Provider_Evaluation.md](GridView_Provider_Evaluation.md) and
> [ADR 0019](../adr/0019-formula-one-provider-legal-gate.md).
>
> **No provider has approved, endorsed or reviewed GridView, and none has been
> asked.** The licence is the permission for uses inside its scope; it is not a
> provider approval, not legal advice, and not Formula 1 rights clearance.

---

## 3. Legal and licensing gate

Provider selection is both a technical and legal decision.

### 3.1 Current provider findings

> **Status of this section (2026-08-19).** The findings below were written
> without source URLs or access dates and are **superseded as evidence** by
> [GridView_Provider_Evaluation.md](GridView_Provider_Evaluation.md), which
> records every claim with an official URL, a page title and an access date, and
> which maps each act GridView performs to the licence provision that permits it
> and each obligation to the provision that imposes it. That document also
> evaluated a fourth candidate, Sportmonks
> — since **rejected for v1 on budget grounds only**, under a zero provider
> budget — and records the resulting decision in
> [ADR 0019](../adr/0019-formula-one-provider-legal-gate.md). Where this section
> and the evaluation differ, **the evaluation is authoritative.** The comparison
> tables are deliberately not duplicated here.
>
> The adopted direction is a **dual-source, zero-cost, post-session model**:
> OpenF1 for provisional post-session data and Jolpica for complete and
> reconciled data. Both publish their data under **CC BY-NC-SA 4.0**, and
> GridView relies on that public licence rather than on a per-project reply.
> §3.2 below is therefore reframed: its items are now satisfied by licence
> compliance rather than by correspondence, as mapped in
> [GridView_Provider_Evaluation.md](GridView_Provider_Evaluation.md) §4.1 and
> §7.6. **No inquiry has been sent and none is awaited.**

#### API-Sports

> **Unverified (2026-08-19).** Every official API-Sports source returned HTTP
> 403 to every retrieval method available during the Phase 9A pass, so none of
> the statements in this subsection could be confirmed against a current
> official page. They carry no source URL and no access date and must be treated
> as **unverified legacy assertions, not findings**, until someone reads the
> terms and pricing in an ordinary browser. See
> [GridView_Provider_Evaluation.md](GridView_Provider_Evaluation.md) §6.2.

API-Sports provides Formula 1 endpoints, API-key authentication and paid request quotas suitable for a small application.

However, its terms state that:

- It permits customers to build applications and websites using its service.
- Direct resale of its data is prohibited.
- It does not itself grant publication rights for sports competition data.
- Users are responsible for obtaining any rights required by leagues, federations, organizers or other rights holders.
- Images and logos may require separate authorization.

Therefore, subscribing to API-Sports alone must not be treated as complete legal clearance.

#### OpenF1

OpenF1 is technically strong for telemetry, sessions and recent historical data.

Its published access conditions describe:

- Free historical access for personal use.
- Paid live access for personal use.
- Non-commercial and fan-engagement orientation.
- Commercial or other use cases requiring direct discussion.

OpenF1 is not approved as the default production provider without written permission.

> **Superseded (2026-08-19).** The sentence above is superseded. OpenF1's own
> site identifies its data as licensed **CC BY-NC-SA 4.0**, and GridView relies
> on that published licence rather than on a written reply. The operative
> conditions are therefore **NonCommercial**, **Attribution** and **ShareAlike**,
> each of which GridView must satisfy — see
> [GridView_Provider_Evaluation.md](GridView_Provider_Evaluation.md) §7.1 for
> OpenF1's recorded position, §7.1.1 for the "Personal use" wording tension and
> GridView's interpretation of it, and §7.6 for the binding obligations. **No
> provider approval exists, and none is required for uses inside the licence's
> scope.**

#### Jolpica F1

Jolpica provides Ergast-compatible endpoints for schedules, results, drivers, constructors, circuits and standings.

Its published terms state:

- Free use is non-commercial.
- The data is licensed under CC BY-NC-SA 4.0.
- Commercial use requires contacting the project.
- Availability and correctness are not guaranteed.

Jolpica may be useful for prototyping or as a development fixture source, but not for a production release without explicit commercial permission.

> **Superseded in part (2026-08-19).** The sentence above holds only for
> **commercial** use. Jolpica's terms make the API "freely available for
> non-commercial use" under CC BY-NC-SA 4.0, and GridView's use is unmonetised,
> so the commercial-permission route is not triggered today — it becomes
> mandatory the moment monetisation is contemplated.
>
> **Verified (2026-08-19).** Confirmed verbatim against Jolpica's own
> `TERMS.md` (last updated 27 August 2025) and rate-limit guide: non-commercial
> use only, CC BY-NC-SA 4.0, commercial usage via `admin@jolpi.ca`, 4 requests
> per second burst and 500 per hour sustained unauthenticated, a mandatory
> identifying `User-Agent`, no guarantee of uptime, availability or correctness,
> and published limits expected to **decrease**. Jolpica is also the **strongest
> verified technical fit** for GridView's v1 resource set. See
> [GridView_Provider_Evaluation.md](GridView_Provider_Evaluation.md) §7.2, §8.4.

### 3.2 Hard release requirement

> **Reframed (2026-08-19).** These items were written as things to *obtain from a
> provider*. Under the public-licence model they are things to *establish and
> comply with*, and every one is now mapped to a licence provision or a binding
> obligation in
> [GridView_Provider_Evaluation.md](GridView_Provider_Evaluation.md) §4.1, §7.5
> and §7.6. **None of them requires a provider reply**, and no waiting period
> applies. The one case in which contacting a provider becomes mandatory is
> monetisation, which must reopen the decision **before** implementation.

Before the production integration is approved, GridView must establish each of
the following **internally**. None requires a provider response, and none may be
satisfied by one, because the permission relied on is the published licence:

- **The intended use is inside the licence** — mapped act by act in
  [GridView_Provider_Evaluation.md](GridView_Provider_Evaluation.md) §7.5.
- **Monetisation is absent**, which is what places the use inside the
  NonCommercial term (§7.6.1). Any future monetisation reopens the decision
  before implementation, and *that* is the one case requiring a provider.
- **Attribution is implemented** per source, in the app and in the public API
  documentation, including the conditional §3(a)(1)(A) duties and the §3(a)(3)
  removal obligation (§7.6.2).
- **Caching and retention are inside the grant** (§7.5 acts 2, 3 and 7).
- **Redistribution through GridView's own API is inside the grant** (§7.5 acts
  8-10), with the residual uncertainty recorded rather than resolved.
- **Images and logos are excluded** and nothing protected is imported (§7.6.5).
- **No additional downstream restrictions** are imposed by GridView's own terms
  (§7.6.4).

The original wording of this list — "written confirmation", "clarification of",
"confirmation of" — presumed a provider counterparty and is **superseded** by
[ADR 0019](../adr/0019-formula-one-provider-legal-gate.md). Retaining it as an
operative gate would recreate the provider-response requirement that ADR
withdrew.

### 3.3 Development before legal approval

Development may proceed using:

- Mock JSON fixtures.
- Manually curated test data.
- Provider sandbox/free access where its terms permit development and evaluation.
- A provider adapter that is not enabled in the production environment.

The provider-agnostic API contract should be completed before legal approval so development is not blocked.

---

## 4. Architecture overview

```mermaid
flowchart LR
    APP[Flutter Android app]

    subgraph CF[Cloudflare]
        API[GridView API Worker]
        EDGE[HTTP edge cache]
        KV[(Workers KV snapshots)]
        R2[(R2 media storage)]
        CRON[Cron Trigger]
        ADMIN[Protected admin sync route]
    end

    PROVIDER[Formula 1 data provider]
    CONTENT[Version-controlled curated content]
    CI[GitHub Actions]
    MON[Cloudflare logs and alerts]

    APP -->|HTTPS GET| EDGE
    EDGE --> API
    API --> KV
    APP -->|Media HTTPS| R2

    CRON --> API
    ADMIN --> API
    API --> PROVIDER
    API --> CONTENT
    API --> KV

    CI -->|Deploy Worker| API
    CI -->|Publish content| KV
    CI -->|Upload media variants| R2
    API --> MON
```

---

## 5. Architectural principles

### 5.1 Read-optimized

The public API must serve normalized snapshots rather than query and transform the provider for every mobile request.

### 5.2 Provider isolation

Only a provider adapter may understand its own source's field names, identifiers and response structures. With two sources adopted, each adapter knows only its own; reconciling them is a coordinator concern above both, and neither adapter knows the other exists.

### 5.3 Precomputed public responses

Common collections should be generated during synchronization and stored as complete response documents.

### 5.4 Stale data is preferable to no data

A temporary provider failure must not remove the last valid snapshot.

### 5.5 No secret in the app

Provider keys and administrative credentials remain server-side.

### 5.6 Minimal infrastructure

Do not introduce a database, queue, container or microservice unless the existing Worker/KV/R2 design cannot satisfy a verified requirement.

### 5.7 Legal media only

An image URL being available through a provider does not establish permission to redistribute it.

---

## 6. Component responsibilities

## 6.1 Flutter application

The app is responsible for:

- Requesting GridView API resources.
- Persisting normalized data in Drift.
- Rendering cached data immediately.
- Performing client-side filtering and sorting where appropriate.
- Displaying update timestamps and stale-state information.
- Caching media on the device.
- Never exposing or using the provider API key.

The app is not responsible for:

- Provider normalization.
- Provider quota management.
- Provider failover.
- Server refresh scheduling.
- Image transformation.
- Scraping.

---

## 6.2 GridView API Worker

The Worker is responsible for:

- Routing public API requests.
- Validating path and query parameters.
- Reading normalized snapshots.
- Adding HTTP cache headers.
- Supporting `ETag` and conditional requests.
- Returning stable response and error envelopes.
- Running scheduled synchronization.
- Calling the provider through a dedicated adapter.
- Merging provider and curated content.
- Validating generated snapshots.
- Preserving the last valid snapshot after failures.
- Exposing a protected manual synchronization operation.
- Recording structured logs and provider quota information.

---

## 6.3 Workers KV

KV stores read-heavy and infrequently written values.

Recommended namespaces:

```text
GRIDVIEW_DATA_DEV
GRIDVIEW_DATA_STAGING
GRIDVIEW_DATA_PRODUCTION
```

Stored content includes:

- Current-season pointer.
- Season calendar snapshots.
- Grand Prix detail snapshots.
- Driver list and detail snapshots.
- Team list and detail snapshots.
- Circuit list and detail snapshots.
- Driver standings.
- Constructor standings.
- Home snapshot.
- Synchronization state.
- Provider quota state.
- Content-manifest version.
- API schema version.

KV is suitable because the workload is:

- Highly read-heavy.
- Small in total data volume.
- Infrequently updated.
- Tolerant of eventual propagation over a short period.

It must not be used for:

- User transactions.
- Counters requiring strict consistency.
- Rapid writes to the same key.
- Relational queries.
- Authentication sessions.

---

## 6.4 Cloudflare R2

R2 stores only approved media and generated variants.

It may contain:

- Driver portraits.
- Team imagery.
- Circuit images.
- Circuit-layout graphics.
- GridView-owned decorative content.
- Attribution metadata manifests.
- Placeholder resources.
- Original source masters in a private prefix if legally permitted.

R2 must not become an unreviewed mirror of provider or Formula 1 website images.

---

## 6.5 Curated content repository

Content not supplied reliably by the provider will be stored in the monorepo.

Recommended structure:

```text
content/
├── schemas/
│   ├── driver-profile.schema.json
│   ├── constructor-profile.schema.json
│   ├── circuit-profile.schema.json
│   └── media-asset.schema.json
├── global/
│   ├── drivers.json
│   ├── constructors.json
│   └── circuits.json
└── seasons/
    └── 2026/
        ├── driver-entries.json
        ├── constructor-entries.json
        ├── overrides.json
        └── media.json
```

Curated content may contain:

- Biographical information.
- Corrected display names.
- GridView stable IDs.
- Team colors.
- Country codes.
- Profile descriptions.
- Image references.
- Attribution.
- Provider-ID mappings.
- Manual corrections.

All curated content changes require:

- Schema validation.
- Code review.
- Source or provenance note where relevant.
- Preview/staging validation.

---

## 7. Provider strategy

## 7.1 Recommended provider abstraction

The Worker must depend on an interface similar to:

```ts
interface FormulaOneProvider {
  getSeasonCalendar(season: number): Promise<ProviderCalendar>;
  getDrivers(season: number): Promise<ProviderDriver[]>;
  getConstructors(season: number): Promise<ProviderConstructor[]>;
  getDriverStandings(season: number): Promise<ProviderDriverStanding[]>;
  getConstructorStandings(
    season: number,
  ): Promise<ProviderConstructorStanding[]>;
  getRaceResults(
    season: number,
    round: number,
  ): Promise<ProviderRaceResult | null>;
  getProviderStatus(): Promise<ProviderStatus>;
}
```

Implementations may include:

```text
JolpicaProvider          # selected, unlocked - NOT BUILT
OpenF1Provider           # selected, LOCKED, NOT BUILT (ADR 0019)
MockFormulaOneProvider   # retained permanently for automated tests
FutureLicensedProvider   # only if a paid provider is ever reconsidered

# ApiSportsProvider - superseded by ADR 0019; API-Sports is unselected.
```

The public API must never return provider DTOs directly.

---

## 7.2 API-Sports candidate

> **Unverified (2026-08-19).** None of the technical properties or limitations
> listed below could be confirmed against a current official API-Sports page
> during the Phase 9A pass; every official host returned HTTP 403. They carry no
> source URL and no access date. The Phase 9A evaluation therefore neither
> endorses nor withdraws this preference — it marks it unverified pending
> someone reading the documentation in an ordinary browser. Of the candidates
> whose capabilities *could* be verified, Jolpica is the strongest technical
> fit. See [GridView_Provider_Evaluation.md](GridView_Provider_Evaluation.md)
> §6.2, §7.3 and §15.

> **Superseded (2026-08-19).** The sentence below is superseded. Under a zero
> provider budget the adopted adapters are **OpenF1** and **Jolpica**, not
> API-Sports, and they operate under those projects' published CC BY-NC-SA 4.0
> licence. Adapter implementation is Phase 9B and is gated on the objective
> entry criteria in
> [GridView_Provider_Evaluation.md](GridView_Provider_Evaluation.md) §15.2 — not
> on any provider reply. See
> [ADR 0019](../adr/0019-formula-one-provider-legal-gate.md).

The first real adapter should target API-Sports after the legal gate is passed.

Reasons for technical preference:

- It has a dedicated Formula 1 product.
- It exposes authenticated GET endpoints.
- It offers circuits, drivers, teams, races and rankings-related data.
- It exposes daily and per-minute quota headers.
- Paid plans provide enough calls for a cache-first small app.
- It has a low entry price compared with enterprise sports feeds.

Known limitations:

- Data rights remain the user's responsibility.
- Media rights are not included automatically.
- Data availability and update timing are not guaranteed.
- Some response fields or old imagery may require manual correction.
- A commercial-grade SLA is not assumed.
- Provider IDs must not become GridView public IDs.

---

## 7.3 Alternative providers

> **Roles reversed (2026-08-19).** This section was written when API-Sports was
> the intended provider and OpenF1 and Jolpica were alternatives. Under a zero
> provider budget, **OpenF1 and Jolpica are the adopted sources** and API-Sports
> is unselected. The "not selected" reasoning below is retained for the record
> and is corrected in place beneath each heading. Use rests on each project's
> published CC BY-NC-SA 4.0 licence and on the mandatory obligations in
> [GridView_Provider_Evaluation.md](GridView_Provider_Evaluation.md) §7.6. See
> also §6 and §15 there.

### OpenF1

Best suited for:

- Future telemetry.
- Detailed session data.
- Live track information.
- Post-2023 race-weekend analysis.

Not selected for v1 core because:

- GridView does not need telemetry.
- Championship endpoints are marked beta.
- Published access is personal/non-commercial by default.
- It would increase data volume and complexity.

> **Corrected (2026-08-19). LOCKED — do not enable against the live service.**
>
> OpenF1 is the **specified but not unlocked** provisional post-session source,
> for `sessions`, `meetings`, `drivers`, `session_result`,
> `championship_drivers` and `championship_teams` only — no telemetry, no live
> data, no media.
>
> **No GridView request may reach OpenF1 today.** Its data is free only outside
> a live window that closes 30 minutes after a session *actually* ends, and a
> delayed session moves that boundary. GridView may fetch only from a justified
> upper bound on the actual end, and **no usable bound is recorded**, so every
> session is skipped, **Jolpica is the source for all data including session
> schedules** — once its adapter exists; none does yet —
> and the 30-60 minute freshness objective is **not met by any implemented
> mechanism**. There is no baseline poll, metadata refresh or health check
> outside that gate either. The adapter may be built and tested against
> fixtures; it must not contact the live service until a bound is recorded with
> an official source and access date. See
> [GridView_Provider_Evaluation.md](GridView_Provider_Evaluation.md) §10.2 and
> `GridView_Implementation_Plan.md` §14.0.2. The first two bullets above still hold: telemetry is not used,
> and both championship endpoints are **confirmed beta** and documented as
> available for race sessions only. The third bullet is superseded: the data is
> published under CC BY-NC-SA 4.0, whose operative restriction is
> **NonCommercial**, which GridView satisfies by shipping unmonetised. The
> wording tension between the "Personal use" tier label and the FAQ's
> "non-commercial fan engagement" is recorded in
> [GridView_Provider_Evaluation.md](GridView_Provider_Evaluation.md) §7.1.1
> together with GridView's interpretation and that interpretation's limits. The
> fourth bullet no longer applies at the narrow endpoint set used. Free access
> begins only **30 minutes after a session ends**, which caps the freshness
> objective — and, because that is 30 minutes after the *actual* end and no
> bound on it is recorded, currently prevents the objective from being met at
> all.

### Jolpica

Best suited for:

- Development fixtures.
- Historical schedule and result prototypes.
- Ergast-compatible exploration.

Not selected for production by default because:

- Terms are non-commercial.
- It is volunteer-run.
- Uptime and correctness are not guaranteed.
- Commercial use needs separate approval.

> **Corrected (2026-08-19).** Jolpica is now the **complete and reconciled
> source** — season metadata, calendar, participants, circuits, historical depth
> back to 1950, and final results and standings. All four bullets above remain
> true and are accepted as known risks rather than as exclusions: the
> non-commercial terms are precisely why a zero-monetisation product can rely on
> them, and the volunteer operation and absence of any uptime or correctness
> guarantee are mitigated architecturally rather than contractually. The
> "commercial use needs separate approval" bullet is not triggered today and
> becomes **mandatory** the moment monetisation is contemplated — its terms
> direct commercial usage to `admin@jolpi.ca`. Jolpica also publishes free
> database dumps on a 14-day delay, which is a genuine recovery path. Its
> published rate limits are stated to be heading **downward**.

### Enterprise licensed feed

Potential future option when:

- The user base justifies higher cost.
- Contractual rights and SLA are required.
- Live data becomes a core product feature.

The provider adapter prevents this migration from changing the mobile API.

---

## 8. Stable GridView identifiers

The backend must issue its own stable identifiers.

Examples:

```text
driver:max-verstappen
constructor:ferrari
circuit:spa-francorchamps
grand-prix:2026:belgian
```

Recommended JSON forms:

```json
{
  "id": "max-verstappen",
  "providerIds": {
    "apiSports": 25
  }
}
```

### 8.1 Rules

- Public IDs must be lowercase and URL-safe.
- Public IDs must not change after spelling or branding updates.
- Provider identifiers remain internal or diagnostic.
- A mapping file must resolve provider IDs to GridView IDs.
- Unknown provider entities must fail synchronization validation instead of silently creating unstable IDs.
- Mid-season additions require an explicit curated mapping.

> **The mechanism is implemented in Phase 9B-3**
> ([ADR 0022](../adr/0022-curated-provider-identifier-mappings.md)), which
> closes gap **G8** / **G-e**. **The mapping dataset is a different question
> and is not complete**: only identifiers already recorded in Provider
> Evaluation §8 are curated, so live-provider coverage is incomplete and is
> tracked separately as **G-l**. Any identity without a curated mapping blocks
> the affected resource. The curated registry lives in
> version-controlled content (`content/schemas/provider-mappings.schema.json`
> and `content/seasons/<year>/provider-mappings.development.json`), and the
> immutable resolver lives in
> `services/edge-api/src/providers/mappings/`.
>
> A mapping is keyed on **season, source, entity kind, exact provider field and
> exact provider value** together, matched by exact typed equality. Every
> mapping is season-qualified — required for OpenF1, whose `driver_number` is
> reassigned between seasons (Provider Evaluation §8.7 M2). No normalization,
> slug minting or similarity matching exists anywhere in resolution, because
> joining constructors by name matched only 7 of 11 (§8.5). Several explicit
> aliases may target one GridView ID; each alias is its own curated record.
>
> Validation is structural (JSON Schema 2020-12) **and** semantic
> (composite-key uniqueness, target existence in the matching curated registry,
> and coverage of the approved evidence corpus), both inside
> `npm run validate:content`. One invalid record blocks the whole resolver: no
> partial index is ever exposed, and there is no last-entry-wins behaviour.
>
> An unresolved identity produces one bounded structured event
> (`failureCategory: provider_mapping_unresolved`) carrying source, season,
> entity kind, provider field, a closed failure reason and the bounded exact
> value in an internal diagnostic field only. It never becomes a guessed ID, an
> empty result or a dropped row.
>
> The registry is **dormant**: no deployed or application path consumes it
> (only the dormant, fixture-tested Jolpica ports do, in tests), `PROVIDER_MODE` still
> admits exactly `mock` and `none`, and the mock provider emits GridView-owned
> identities so `mock` is not a valid mapping source at all. There is no admin
> mutation endpoint and no KV, Durable Object or database store — an operator
> changes the registry through a reviewed repository change
> ([operations guide](../operations/GridView_Provider_Mapping_Guide.md)).
>
> **Grand Prix event identity is decided, not implemented (2026-09-16).** The
> [ADR 0022 amendment](../adr/0022-curated-provider-identifier-mappings.md#amendment-2026-09-16-grand-prix-event-identity)
> adds a curated GridView event registry that owns an immutable, curator-created
> `eventSlug`, and a new `event` mapping entity keyed, for Jolpica, on a
> season-scoped **provider locator**: the complete tuple of `season`, `round`,
> exact `raceName` and exact `circuitId`. Every component must match exactly;
> no subset, fuzzy or normalized match exists, and an absent, ambiguous or
> conflicting locator fails the calendar resource closed.
>
> **The mechanism was implemented on 2026-09-19** — the event registry, the
> `event` entity, their schemas and `validate:content` coverage — and is
> dormant and unbundled. **The 2026 event mapping data was curated the same
> day**: 23 curator-approved identities and 23 mapped Jolpica locators,
> recorded in Provider Evaluation §8.8. All 23 observed circuit identifiers are
> curated and mapped (§8.8.1): `albert_park` from §8.4, five curated on
> 2026-09-19 and 17 canonical identities approved on 2026-09-20. **No Jolpica
> adapter exists**, so the Jolpica calendar resource remains unimplemented -
> but it is no longer blocked on circuit coverage.

---

## 9. Source-of-truth model

Different fields may come from different sources.

| Data category | Primary source | Secondary/override source |
|---|---|---|
| Season calendar | Licensed provider | Curated correction |
| Session schedule | Licensed provider | Curated correction |
| Standings | Licensed provider | None except emergency correction |
| Race results | Licensed provider | None except emergency correction |
| Driver identity | Curated GridView registry | Provider mapping |
| Driver season team | Provider | Curated override |
| Team identity | Curated GridView registry | Provider mapping |
| Circuit identity | Curated GridView registry | Provider mapping |
| Grand Prix event identity (`eventSlug`) | Curated GridView event registry (mechanism implemented 2026-09-19; 23 curated 2026 identities) | Provider locator mapping |
| Biography/profile facts | Curated content or permitted provider data | Manual correction |
| Team colors | Curated seasonal content | Provider as fallback |
| Media | Licensed GridView media library | Local placeholder |
| Update timestamps | GridView synchronization | Provider timestamp |

> **Driver season team, clarified 2026-09-23** by
> [ADR 0026](../adr/0026-season-participation-semantics-and-derivation.md).
> "Provider" means the provider's **selected race classifications**, and
> nothing else. Season assembly derives every `DriverSeasonEntry` from the
> exact classification rows it selected for publication, while the season
> drivers and constructors endpoints supply identities only. Standings,
> qualifying, sprint and announced line-ups never establish a team. The
> "curated override" column names no existing mechanism: no season-entry
> override schema exists (`overrides.schema.json` covers identity fields only),
> and curated pre-season participation would need its own future decision. None
> of this is implemented.
>
> **Note 2026-09-26.** Season assembly now derives every `DriverSeasonEntry`
> this way on the dormant coordination path (Implementation Plan §14.0.24).
> No coordinated season has been published, and the override remark above is
> unchanged.

### 9.1 Precedence

Recommended precedence:

```text
Validated curated override
    > validated normalized provider value
    > previous valid snapshot
    > null
```

A missing value must not become a guessed value.

---

## 10. Public API design

Base path:

```text
https://api.<gridview-domain>/v1
```

Only `GET` and `HEAD` are public in v1.

---

## 10.1 Health and metadata

### `GET /v1/status`

Returns:

- API availability.
- API contract version.
- Current season.
- Last successful synchronization.
- Snapshot age.
- Provider status category without exposing credentials.
- Optional maintenance state.

This endpoint must not call the provider synchronously.

---

## 10.2 Bootstrap

### `GET /v1/bootstrap?season=current`

Purpose:

- Support first useful mobile synchronization.
- Reduce mobile round trips.
- Provide only compact, high-value collections.

Suggested payload:

- Current season metadata.
- Calendar summaries.
- Driver summaries.
- Constructor summaries.
- Circuit summaries.
- Current standings.
- Home snapshot.
- Media manifest version.

Do not include:

- Full biographies.
- Full race results for every round.
- Large media payloads.
- Provider-specific fields.

---

## 10.3 Home

### `GET /v1/home?season=current`

Returns a precomputed Home view model:

- Current or next event.
- Current or next session.
- Latest completed event.
- Driver championship leader.
- Constructor championship leader.
- Upcoming-event summaries.
- Data freshness metadata.

This endpoint is derived from other normalized snapshots.

---

## 10.4 Seasons

### `GET /v1/seasons/current`

Returns the current active GridView season.

### `GET /v1/seasons/{season}`

Returns season metadata.

Historical season browsing is not a v1 UI requirement, but season-aware routes prevent future redesign.

---

## 10.5 Calendar and Grand Prix

### `GET /v1/seasons/{season}/calendar`

Returns ordered event summaries.

### `GET /v1/seasons/{season}/grand-prix/{round}`

Returns:

- Grand Prix identity.
- Circuit summary.
- Event status.
- Sessions.
- Local event timezone metadata.
- Race-result availability.
- Related media.

### `GET /v1/seasons/{season}/grand-prix/{round}/results`

Returns race results when available.

An unavailable future result should return a meaningful absence status, not fabricated empty standings.

---

## 10.6 Standings

### `GET /v1/seasons/{season}/standings/drivers`

### `GET /v1/seasons/{season}/standings/constructors`

Returns:

- Ordered entries.
- Position.
- Points.
- Wins when available.
- Related stable IDs.
- Last source update.
- Provisional/final state if supplied reliably.

---

## 10.7 Drivers

### `GET /v1/seasons/{season}/drivers`

Returns season-specific driver summaries: one `SeasonDriverSummary` per
`DriverSeasonEntry`, not one per driver (ADR 0026 D12 item 1, since
2026-09-26). Each row carries the stable identity fields of its driver and,
from that exact entry, the required `entryId`, `constructorId`, `raceNumber`,
`role`, `startRound` and `endRound` (both bound keys always present, nullable).
A driver with a mid-season split appears once per span; nothing is grouped,
flattened or deduplicated. Rows keep the season's driver order (first entry)
and one driver's spans are chronological, a null `startRound` first. A driver
identity with no entry is absent. The constructor is never taken from a
standing.

### `GET /v1/drivers/{driverId}?season={season}`

Returns:

- Stable driver identity.
- Biography.
- Current-season entry: the open span (`endRound` null), otherwise the span
  with the latest effective start (a null `startRound` is the season start).
  The constructor summary is that span's constructor. Overlapping or
  ambiguous spans are refused before publication.
- Constructor summary.
- Standing summary.
- Available statistics.
- Media variants.
- Attribution where required.

---

## 10.8 Constructors

### `GET /v1/seasons/{season}/constructors`

### `GET /v1/constructors/{constructorId}?season={season}`

Returns:

- Stable constructor identity.
- Seasonal branding.
- Current driver line-up.
- Standing summary.
- Team profile.
- Media variants.

---

## 10.9 Circuits

### `GET /v1/seasons/{season}/circuits`

### `GET /v1/circuits/{circuitId}?season={season}`

Returns:

- Circuit identity.
- Location.
- Physical facts.
- Current-season Grand Prix association.
- Circuit media.
- Optional historical fact.

---

## 10.10 Content manifest

### `GET /v1/content/manifest`

Returns:

- Content version.
- Media version.
- Supported seasons.
- Legal attribution version.
- Minimum compatible API schema.

The app may use this to determine whether long-lived profile content requires refresh.

---

## 10.11 Season media catalog (contract only)

### `GET /v1/seasons/{season}/media`

Defined in the OpenAPI contract by ADR 0032 (M3); **not yet served** (M4).
Returns one season's `MediaAsset`s and their contextual associations: driver
portraits per driver and constructor, constructor cars and logos, and Grand Prix
layouts per round, with a derived `catalogVersion` (`null` only for a season with
no curated catalog). A `404 RESOURCE_NOT_AVAILABLE` means the active release
carries no media document and is never a withdrawal.

---

## 11. Response envelope

Success response:

```json
{
  "data": {},
  "meta": {
    "apiVersion": "1",
    "schemaVersion": 1,
    "season": 2026,
    "generatedAt": "2026-07-17T18:00:00Z",
    "sourceUpdatedAt": "2026-07-17T17:55:00Z",
    "staleAfter": "2026-07-17T18:15:00Z",
    "contentVersion": "2026.07.17.1",
    "requestId": "01J..."
  }
}
```

Collection response:

```json
{
  "data": [],
  "meta": {
    "apiVersion": "1",
    "schemaVersion": 1,
    "season": 2026,
    "generatedAt": "2026-07-17T18:00:00Z",
    "sourceUpdatedAt": "2026-07-17T17:55:00Z",
    "staleAfter": "2026-07-17T18:15:00Z",
    "contentVersion": "2026.07.17.1",
    "requestId": "01J..."
  }
}
```

---

## 12. Error contract

Recommended error response:

```json
{
  "error": {
    "code": "RESOURCE_NOT_AVAILABLE",
    "message": "The requested resource is not available.",
    "retryable": false,
    "requestId": "01J..."
  }
}
```

Error codes:

```text
INVALID_PARAMETER
SEASON_NOT_FOUND
RESOURCE_NOT_FOUND
RESOURCE_NOT_AVAILABLE
SNAPSHOT_NOT_READY
UPSTREAM_UNAVAILABLE
UPSTREAM_RATE_LIMITED
MAINTENANCE
INTERNAL_ERROR
```

### 12.1 Rules

- Public error messages must be generic and safe.
- Provider error bodies must not be returned.
- Stack traces must not be returned.
- `requestId` must allow server-log correlation.
- Appropriate HTTP status codes must be used.
- A stale valid snapshot should normally be returned instead of `UPSTREAM_UNAVAILABLE`.

---

## 13. Snapshot key design

Recommended KV key structure:

```text
meta:current-season
meta:content-version
meta:last-successful-sync
meta:provider-status

season:2026:metadata
season:2026:calendar
season:2026:home
season:2026:drivers
season:2026:constructors
season:2026:circuits
season:2026:standings:drivers
season:2026:standings:constructors

season:2026:grand-prix:01
season:2026:grand-prix:01:results

driver:max-verstappen:profile
driver:max-verstappen:season:2026

constructor:ferrari:profile
constructor:ferrari:season:2026

circuit:monza:profile
circuit:monza:season:2026

sync:season:2026:calendar
sync:season:2026:standings
sync:season:2026:profiles
```

### 13.1 Versioned publication

To avoid mixed snapshots during updates:

1. Generate all documents using a new release version.
2. Validate all documents.
3. Write versioned keys.
4. Record the version's exact document inventory.
5. Verify completeness against that inventory.
6. Update a small active-version pointer last. This is the commit point.
7. Public reads resolve through the active version.
8. Record the outgoing version as the rollback target, after the commit.

Example:

```text
snapshot:2026:20260717T180000Z:calendar
snapshot:2026:20260717T180000Z:standings:drivers
snapshot:2026:20260717T180000Z:__inventory
active:2026 -> 20260717T180000Z
previous:2026 -> 20260717T060000Z
```

This avoids exposing half-updated data if synchronization fails midway.

Completeness, rollback eligibility and cache invalidation are all decided over
the exact inventory, never reconstructed from the collection documents: the
collections are derived from the calendar and the season entry lists while the
detail documents are generated from the registries, so a version legitimately
carries documents no collection names. Writing the active pointer as the commit
point, and the previous pointer only after it, is what keeps a failed
publication from destroying the recovery path. Full detail is in
[GridView_Backend_Publication.md](GridView_Backend_Publication.md).

---

## 14. Synchronization architecture

The public API must not call the provider for every user request.

Synchronization occurs through:

- Scheduled jobs.
- Protected manual jobs.
- Optional stale-while-revalidate triggers only if implemented safely later.

### 14.1 Scheduled handler

A Cron Trigger invokes the Worker's scheduled handler.

The handler:

1. Loads the current calendar snapshot.
2. Determines the current season state.
3. Selects due synchronization jobs.
4. Calls only required provider endpoints.
5. Normalizes and validates results.
6. Merges curated overrides.
7. Generates derived snapshots.
8. Publishes a complete version.
9. Increments and persists the **locally modelled** per-source request
   counters. Neither adopted source returns quota headers
   ([GridView_Provider_Evaluation.md](GridView_Provider_Evaluation.md) §8.6), so
   there are none to record; limits are tracked against each project's published
   figures instead.
10. Logs success or failure.

> **The multi-source coordination seam exists as of Phase 9B-4**
> ([ADR 0023](../adr/0023-multi-source-provider-coordination.md)), which closes
> gap **G4**. Steps 4 to 8 are no longer expressible as one whole-season
> provider call. A coordinator above the adapters executes an explicit plan of
> **individual logical resources**, drives one **independent port per source**,
> and returns typed per-resource outcomes with complete partial-success and
> partial-failure semantics. Jolpica is the `reconciled` source and OpenF1 the
> `provisional` one; selection consults the declared source role and the typed
> resource identity and nothing else, so provisional data can never overwrite
> reconciled data.
>
> **It is dormant.** No port is registered anywhere; the
> mock provider still serves the synchronization path unchanged, and
> `PROVIDER_MODE` still admits exactly `mock` and `none`. The coordinator never
> publishes and never writes an active pointer: publication stays all-or-nothing
> through the existing publisher (§13.1), and a partial coordination run is
> withheld with a bounded reason rather than replacing a complete active
> release.
>
> **Ports and attempts (2026-09-24).** Three dormant, fixture-tested Jolpica
> ports implement the port contract - `season-calendar`, `season-circuits`
> and `season-participants` - and **none is registered** or reachable from
> the Worker entry point. Since
> [ADR 0023 amendment A1](../adr/0023-multi-source-provider-coordination.md#amendment-a1---ordered-attempts-and-interrupted-executions)
> an outcome reports **every** provider request of its execution as an
> ordered, non-empty `attempts` collection, so the two-request participants
> resource is counted exactly. An execution stopped between two requests
> by cancellation or the limiter is a closed, never-selectable
> `interrupted` outcome carrying only the requests it made. `not-attempted`
> still means that nothing was sent. No runtime wiring exists.
>
> **Race classification (2026-09-26).** A fourth dormant, fixture-tested
> Jolpica port answers the race `session-classification` with one request
> per round, under the curator decisions of
> [ADR 0023 amendment A2](../adr/0023-multi-source-provider-coordination.md#amendment-a2---jolpica-race-result-normalization).
> It returns one normalized `RaceResult` and no participation span. Like the
> other three, it is **not registered** and is unreachable from the Worker
> entry point.
>
> **Standings (2026-09-27).** A fifth dormant, fixture-tested Jolpica port
> answers `driver-standings` and `constructor-standings` with one request per
> call, under the curator decisions of
> [ADR 0023 amendment A3](../adr/0023-multi-source-provider-coordination.md#amendment-a3---jolpica-standings-normalization).
> It returns one normalized standings table, carries no round and derives no
> participation span. Like the others, it is **not registered** and is
> unreachable from the Worker entry point.
>
> **An answered outcome is the coordinator's own normalized copy.** The instant
> an adapter's answer crosses the coordination boundary it is parsed rather than
> merely validated: its shape is closed against the variant it declares, each
> declared field is taken **once** through a property descriptor - so an
> inherited or accessor-backed field is refused rather than invoked - the values
> taken are what get validated, and a candidate's payload is detached. Resource
> binding is evaluated against that detached payload, and the same value is what
> is stored in the contribution, selected, assembled and published. Everything
> downstream - transport deduplication, request accounting, classification,
> selection and every log line - reads the copy, so an adapter that keeps and
> mutates the object it returned, refills one object for its next request, or
> answers through a stateful accessor cannot change what its answer means. In
> particular a retry hint reaches `providerRetryAt` / `providerRetryAfter` only
> as a validated absolute instant, so no provider-controlled string can occupy a
> logged field.
>
> The whole outcome is deliberately **not** structured-cloned: cloning discards
> symbol-keyed and non-enumerable properties, which is exactly what shape closure
> exists to see, and would launder a malformed answer into a clean one.
>
> A malformed **shape** supports no claim at all, including any attempt it
> appeared to carry, so nothing about it is counted. A valid outcome whose
> **payload** cannot be detached is a different fact and is contained as the
> existing bounded `malformed-outcome` contribution: it is never selected, never
> assembles and never publishes, while the request that really occurred stays
> accounted exactly once as the attempt it was.
>
> **A session is bound to the calendar event it is filed under.** A session
> identity is derived from its parent (`{grandPrixId}-{sessionType}`,
> GridView_Domain_Model.md §6), so the referential preflight requires every
> session attached to an event to carry that event's own canonical identity for
> its session type. A refreshed event schedule replaces a round's sessions
> wholesale, and the schedule resource names only a season and a round, so this
> is the first point at which the event and its sessions are both in hand. It is
> a **separate check from duplicate identity**: sessions borrowed from another
> calendar event collide on the stored primary key, but sessions borrowed from an
> event that is not in the calendar are unique and collide with nothing. Nothing
> is rewritten or inferred; a mismatch withholds the whole candidate as
> `inconsistent-references` with the bounded relation `session-event`.
>
> **A classification is bound to the session it is filed under.** The same rule
> applies one level down: a race result's identity is derived from its parent
> session (`{grandPrixId}-{sessionType}-results`, GridView_Domain_Model.md §4.2
> and §6.11), so the preflight requires every classification to carry its own
> parent's canonical identity, built by the same shared constructor family
> (`canonicalRaceResultId`). A `session-classification` resource names a season,
> a round and a session type and has no event identity to check the `id`
> against, so the preflight - where the result, its parent event and the
> assembled season are all in hand - is the first point at which this can be
> decided. It is a **separate check from both** `result-event`, which a
> mis-identified result satisfies because `grandPrixId` is correct, **and**
> duplicate identity, because two results carrying two different arbitrary ids
> collide with nothing. Nothing is rewritten, coerced or repaired; a mismatch
> withholds the whole candidate as `inconsistent-references` with the bounded
> relation `result-identity`, and no provider-controlled identifier reaches the
> diagnostic.
>
> Event-aware scheduling (**G5**) and persisted provenance or
> provisional/reconciled record state (**G9**) remain open, and the coordinator
> implements neither. **Deep normalized-contract validation is closed as a
> mechanism** by Phase 9B-5 (ADR 0024), which amends ADR 0023 D14: the runtime
> snapshot validator keeps its structural scope - metadata, required top-level
> document shape and provider neutrality - and per-field validation of a
> normalized value now runs at the **coordination boundary**, on the detached
> snapshot, before a payload can become a candidate. An adapter still
> *normalizes* its own source; the coordinator now *verifies* the result, and a
> failure is the existing `invalid-payload` contribution with bounded, redacted
> issues. Registering a real adapter remains gated on that adapter's own
> per-source normalization being correct, which needs recorded evidence rather
> than more validation code. The normalized outcome remains an aliasing and
> time-of-check/time-of-use guarantee, and the session-to-event and
> classification-to-session relations remain declared identity rules - now
> joined by `event-identity`, `constructor-entry-identity` and
> `driver-entry-span`; none of them activates **G4**. The same is true of
> the validated boundary for persisted version inventories
> (`GridView_Backend_Publication.md`): it contains malformed stored data inside
> the existing bounded publication vocabulary and asserts nothing about provider
> payload contents.
>
> A publication the publisher **rejects** is not automatically a successful
> run. Only a candidate older than what is already serving is a benign
> completed no-op; a contract-validation refusal, an incomplete active version
> and every other integrity refusal fail the synchronization, so a season that
> cannot be published cannot look healthy until the next cadence
> ([GridView_Backend_Operations.md](GridView_Backend_Operations.md)).

### 14.2 No public sync endpoint

The legacy pattern of public routes such as:

```text
GET /api/scraper/driverStandings
```

must not exist.

A public request may never trigger a write merely by opening an endpoint intended for reading.

---

## 15. Refresh policy

> **Superseded for the proposed sources (2026-08-19).** The per-resource cadence
> table below assumes a single metered provider that may be polled during a
> session. Neither proposed source may be used that way: OpenF1 classifies data
> as live — and therefore not free — until **30 minutes after a session ends**,
> and GridView needs no in-session data at all. The proposed replacement is
> **event-offset driven**: provisional OpenF1 attempts at +32, +35, +45 and +60
> minutes after the **actual** session end, stopping as soon as a complete and
> internally consistent result is obtained, and Jolpica reconciliation checks at
> **+5, +9, +15 and +24 hours after the session START**, then daily. Checks do
> **not** stop at the first reconciled result: a correction observed once needs a
> later check to confirm it, or it can never be published. The termination rule
> and the slow post-settlement cadence are **specified** (updated 2026-08-21,
> [ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md)
> §3-§4): a resource settles on three consecutive checks returning the published
> revision, never evaluated before +24h, with a hard `anchor + 14 days` ceiling
> and a fixed-budget weekly post-settlement sweep — see
> [GridView_Provider_Evaluation.md](GridView_Provider_Evaluation.md) §10.4.1.
> **Specified, not implemented.** There is **no polling during a session** and no
> year-round high-frequency schedule.
>
> **The two anchors differ and must not be conflated.** OpenF1 offsets run from
> the *actual session end* and are gated by §10.2's bound-or-skip rule. Jolpica
> offsets run from the *scheduled session start*, because a Jolpica race object
> publishes a `date` and an optional UTC `time` and **no end or duration** — an
> end-based anchor could not be constructed from it. Check 4 sits at start + 24
> hours so it stays inside the 24-hour reconciled-freshness objective, which is
> measured from the session end. The Jolpica calendar itself is polled **every
> six hours**, both to meet the §25 freshness target and because it is the
> trigger source for every session job.
>
> **The scheduled end must never be used as the anchor on its own.** The live
> window closes 30 minutes after the session really ends, so a delayed or
> red-flagged session moves the boundary. Offsets are measured from an anchor
> that is a justified **upper bound** on the actual end, and where no such bound
> is available **the provisional fetch is skipped** and the session waits for
> reconciliation. See
> [GridView_Provider_Evaluation.md](GridView_Provider_Evaluation.md) §10 and
> §11. The table below is retained for the enterprise-feed contingency.

The exact provider call frequency must respect quota and event timing.

Recommended baseline:

| Resource | Outside event week | Event week | During/after relevant session |
|---|---:|---:|---:|
| Current season metadata | Daily | Daily | Daily |
| Calendar | Every 6 hours | Every 2 hours | Every hour |
| Driver/team/circuit profiles | Weekly | Weekly | Weekly |
| Session schedule | Every 6 hours | Every 30 minutes | Every 15 minutes |
| Driver standings | Every 6 hours | Every hour | Every 5-10 minutes for a limited window |
| Constructor standings | Every 6 hours | Every hour | Every 5-10 minutes for a limited window |
| Race results | None before event | Every hour near event | Every 5-10 minutes until stable |
| Home snapshot | Derived after every relevant sync | Derived | Derived |

### 15.1 Important qualification

GridView v1 is not a live-timing product.

Refresh frequency should aim to provide timely post-session information, not second-by-second accuracy.

### 15.2 Dynamic due calculation

Cron may run frequently without calling the provider each time.

Example:

```text
Cron invocation every 15 minutes
    -> inspect cached due timestamps
    -> perform zero or more provider calls
```

This allows one scheduling mechanism while keeping provider usage controlled.

---

## 16. Provider quota management

> **Not satisfiable from responses under the proposed sources (2026-08-19).**
> Neither OpenF1 nor Jolpica returns rate-limit headers, an `ETag` or a usable
> `Last-Modified`, so daily and per-minute limits and remaining counts cannot be
> read from a response. Under the proposed model they must be **modelled locally
> per source** from each project's published limits, and the warning thresholds
> below driven by GridView's own counters. Conditional requests are also
> unavailable, so every reconciliation check is a full fetch. See
> [GridView_Provider_Evaluation.md](GridView_Provider_Evaluation.md) §8.6.

The synchronization layer must record, **per source and in that source's own
windows** — daily and per-minute are the shape of the superseded metered
provider and cannot represent either adopted source:

- The **window set that source publishes**, and the modelled remaining count in
  each. OpenF1 publishes **per-second and per-minute**; Jolpica publishes
  **per-second and per-hour**. Neither publishes a daily figure, so a daily
  bucket is a derived convenience at best and must not be the only bucket.
- Provider response status.
- Last provider success.
- Last provider failure.
- Requests used by job type.

Counts are **modelled locally**, since neither source returns rate-limit headers
([GridView_Provider_Evaluation.md](GridView_Provider_Evaluation.md) §8.6, gap
G-k).

### 16.1 Quota safety

Rules:

- Reserve a percentage of the **longest published window** for manual recovery —
  Jolpica's hour, OpenF1's minute — not of a daily figure neither source states.
- Skip low-priority profile refreshes when quota is low.
- Never consume quota for public mobile requests.
- Stop retries when the provider reports rate limiting.
- Respect `Retry-After` when supplied.
- Alert when the remaining count in **any** of a source's published windows
  crosses a threshold. A per-second burst breach and an hourly exhaustion are
  different failures and must both be visible.

**Thresholds must differ by window size, because percentages collapse on small
ones.** OpenF1's burst window allows three requests per second: 30%, 15% and 5%
remaining are 0.9, 0.45 and 0.15 requests, so on integer counts all three
severities fire at the same moment — zero capacity — and none of them warns
about anything. Worse, applied to every rolling second they would fire during
bursts the provider explicitly permits.

**Sustained windows** — Jolpica's 500/hour, OpenF1's 30/minute — use
percentages, which are meaningful at that size:

- Warning: 30% remaining.
- High warning: 15% remaining.
- Critical: 5% remaining.

**The per-provider rate limiter now exists** (Phase 9B-2,
[ADR 0021](../adr/0021-hardened-provider-boundary-and-durable-object-rate-limiter.md)).
It is a **Cloudflare Durable Object, one identity per canonical real source**,
so `jolpica` and `openf1` each have exactly one global budget rather than one
per isolate or per Cloudflare location. It performs an exact sliding-window
reservation across every window that source publishes, atomically and
all-or-nothing, and returns a deterministic `retryAt` when it defers.

Isolate state, Workers KV and Cloudflare's native Rate Limiting binding were
all rejected as the authority: an isolate is neither durable nor global, KV is
eventually consistent with a one-write-per-second same-key limit and no atomic
read-modify-write, and the Rate Limiting binding is per location, explicitly
permissive and eventually consistent, and supports only 10- or 60-second
periods — it cannot express 3/second plus 30/minute, or 4/second plus
500/hour, as one budget.

**Reservation and provider attempt are different things.** A reservation is
permission to send; an attempt is a request that actually left GridView. A
locally deferred reservation increments no request ledger, no quota usage and
no success or failure timestamp, because nothing was sent. The quota model
above remains the reporting and scheduling surface; the Durable Object is the
pacing authority. Neither is a relabelling of the other.

**Burst windows** — the per-second limits — use absolute counts and a
saturation signal instead:

- Alert on **repeated saturation**, not on a single saturated second: a burst
  window reaching zero is normal and expected when a scheduled batch runs.
- Alert on any request **rejected** for rate limiting (HTTP 429), which is the
  only unambiguous burst failure.
- Treat the per-second limit primarily as a **pacing input** for the rate
  limiter (§11.4 of the evaluation) rather than as an alerting surface.

---

## 17. Synchronization validation

A provider response must pass validation before publication.

Examples:

### Calendar

- Season matches request.
- Round numbers are unique.
- Event dates are parseable.
- Circuit mappings exist.
- Required sessions are structurally valid.
- Event count is within a reasonable range.

### Drivers

- Stable mapping exists.
- Names are non-empty.
- Driver number is valid or null.
- Constructor association resolves.
- No duplicate stable IDs.

### Standings

- Positions are positive.
- Points are numeric.
- Stable driver/team mappings exist.
- Entries are unique.
- Major count reduction triggers a warning.
- Empty standings cannot replace previously valid non-empty standings without explicit override.

### Results

- Event identity matches requested season/round.
- Finishing entries have stable identities.
- Duplicate positions are only accepted when the provider model supports a valid reason.
- Provisional/final status is preserved when available.

---

## 18. Failure and fallback behavior

## 18.1 Provider unavailable

- Keep active snapshot.
- Log failure.
- Update internal sync status.
- Do not overwrite data.
- Public API continues serving stale snapshots.
- `meta.staleAfter` indicates age.

## 18.2 Invalid provider response

- Reject publication.
- Save redacted diagnostics.
- Keep previous snapshot.
- Alert if repeated.

## 18.3 Curated content invalid

- CI blocks deployment.
- Scheduled sync continues using last deployed valid content.
- No production runtime should parse an unvalidated content commit.

## 18.4 KV unavailable

- Return edge-cached response where available.
- Otherwise return a controlled service-unavailable response.
- Do not call the provider directly as an emergency path for every mobile request.

## 18.5 Media missing

- API returns fallback media category or null.
- App uses bundled placeholder.
- API data request remains successful.

---

## 19. HTTP caching

The backend should use standard HTTP caching.

Recommended headers:

```text
Cache-Control
CDN-Cache-Control
ETag
Last-Modified
Vary
```

### 19.1 Suggested policies

| Endpoint | Edge TTL | Client revalidation |
|---|---:|---|
| `/status` | 60 seconds | Yes |
| `/home` | 5-15 minutes | Yes |
| Calendar | 30-120 minutes | Yes |
| Standings | 5-15 minutes during event window | Yes |
| Driver/team/circuit list | 6-24 hours | Yes |
| Profile details | 24 hours or content-version based | Yes |
| Completed historic result | 7 days or immutable after final | Yes |
| Content manifest | 1 hour | Yes |

The Worker should generate deterministic `ETag` values from snapshot content or version.

### 19.2 Cache layering

```text
Flutter Drift database
    <- HTTP conditional request
Cloudflare edge cache
    <- Worker snapshot read
Workers KV
    <- scheduled provider synchronization
External provider
```

Each layer reduces load on the next.

---

## 20. Media architecture

## 20.1 R2 key layout

```text
media/
├── drivers/
│   └── max-verstappen/
│       └── v1/
│           ├── thumbnail.webp
│           ├── card.webp
│           ├── detail.webp
│           └── hero.webp
├── constructors/
├── circuits/
└── placeholders/
```

### 20.2 Media variants

Suggested maximum dimensions:

| Variant | Intended use | Suggested maximum |
|---|---|---|
| Thumbnail | Dense rows | 160 px |
| Card | Lists and cards | 480 px |
| Detail | Profile body | 960 px |
| Hero | Large header | 1440 px |

Actual dimensions depend on aspect ratio and visual testing.

### 20.3 Media processing

The CI media pipeline should:

1. Validate rights metadata.
2. Read the approved source master.
3. Remove unnecessary metadata.
4. Resize without upscaling.
5. Generate WebP variants.
6. Optionally generate AVIF after compatibility/performance evaluation.
7. Compute content hashes.
8. Upload immutable files.
9. Publish the media manifest.
10. Never overwrite an immutable versioned key.

### 20.4 Media legal metadata

Every non-GridView-owned asset should record:

```json
{
  "assetId": "driver:max-verstappen:portrait:v1",
  "source": "...",
  "rightsHolder": "...",
  "license": "...",
  "attribution": "...",
  "territory": "...",
  "expiresAt": null,
  "approvedForCommercialUse": true
}
```

An asset without approval must not be published.

---

## 21. Administrative operations

No public administration UI is required for v1.

Operational actions may use:

- Protected HTTP routes.
- GitHub Actions manual workflow dispatch.
- Cloudflare dashboard.
- Wrangler CLI.

Required operations:

- Synchronize all current-season data.
- Synchronize one resource type.
- Synchronize one Grand Prix.
- Rebuild Home snapshot.
- Publish curated content.
- Roll back active snapshot version.
- Purge selected HTTP cache tags.
- Inspect provider quota.
- Inspect last synchronization status.

### 21.1 Authentication

Administrative endpoints must use one of:

- Cloudflare Access.
- A strong secret stored as a Worker secret.
- GitHub Actions with scoped Cloudflare credentials.

Cloudflare Access is preferred if a browser-based operator flow is introduced.

---

## 22. API rate limiting and abuse protection

The public API is read-only but may still be abused.

Requirements:

- Apply per-IP or per-client rate limits.
- Cache successful public responses.
- Reject malformed or excessive query parameters.
- Limit season ranges.
- Do not offer arbitrary provider-query proxying.
- Do not allow arbitrary URL fetches.
- Return `429` with retry guidance when limited.
- Monitor sudden request-volume growth.
- Set Cloudflare budget alerts.

Suggested initial public limit:

```text
60 requests per minute per IP
```

This is provisional and should be adjusted using real usage.

The normal app should require far fewer requests because of bootstrap and local caching.

---

## 23. Security

### 23.1 Secrets

Store as Worker secrets:

```text
FORMULA_ONE_PROVIDER_API_KEY
ADMIN_SYNC_SECRET
SENTRY_DSN if a server error service is adopted
```

> **Note (2026-08-19).** Neither proposed source requires authentication for the
> access GridView needs, so under the proposed model
> `FORMULA_ONE_PROVIDER_API_KEY` **would not exist**. That makes the "no secret
> in the app" property of §5.5 trivially true: there is no provider credential
> to protect, leak or rotate. The name is retained here because it would apply
> again to any paid fallback.

Never store secrets in:

- Git.
- Flutter build configuration.
- Public Worker variables.
- JSON content.
- Mobile Remote Config.
- API responses.
- Logs.

### 23.2 Input validation

Validate:

- Season range.
- Round range.
- Entity ID pattern.
- Query parameter allow-list.
- Maximum parameter length.
- Administrative job type.

### 23.3 Outbound requests

**Implemented in Phase 9B-2** as a single hardened boundary
(`src/providers/http/provider-http-client.ts`,
[ADR 0021](../adr/0021-hardened-provider-boundary-and-durable-object-rate-limiter.md)).
Every future real provider request must pass through it; an adapter cannot call
global `fetch`, cannot choose an origin and cannot skip pacing. **No adapter
exists and no provider request is sent.**

| Rule | Implementation |
|---|---|
| Fixed provider hostnames | Pinned HTTPS origins: Jolpica `https://api.jolpi.ca`, OpenF1 `https://api.openf1.org`. Re-verified after URL resolution. |
| No caller-provided upstream URL | The caller supplies a canonical `ProviderSourceId`, a relative path inside the documented prefix (`/ergast/f1/`, `/v1/`) and structured query parameters. HTTP, credentials, fragments, ports, alternative or lookalike hosts, protocol-relative input and traversal are rejected. |
| Timeouts | A named **10-second** cap covering the whole operation, body consumption included. Caller cancellation is preserved and stays distinct from the timeout. |
| Redirects | `redirect: "manual"`; every 3xx is rejected rather than followed. |
| Content type | Only `application/json` and `application/*+json`, parameters such as `charset=utf-8` allowed. Rejected before parsing. |
| Response size | A named **2 MiB** decoded cap, enforced by a trustworthy `Content-Length` *and* bounded streaming, so a missing or false header cannot bypass it. The stream is cancelled on rejection. |
| Header redaction | No `Authorization`, cookie or caller-supplied header is accepted or forwarded — neither adopted source authenticates. Jolpica receives a reviewed constant identifying `User-Agent`. No body, query string, full URL, header or raw exception is ever logged. |

Nothing is retried automatically: not timeouts, network errors, HTTP 429, 5xx,
redirects or validation failures. The 10-second and 2 MiB figures are chosen
engineering constants, not published provider limits, and are tunable only
while preserving the bounded-wait and bounded-memory invariants.

### 23.4 CORS

The Android app does not require browser CORS.

If a future website uses the API:

- Allow only approved origins.
- Do not use permissive `*` with credentials.
- Maintain CORS separately from mobile access assumptions.

---

## 24. Observability

### 24.1 Structured logs

Each request or synchronization should record:

- Request ID.
- Environment.
- Route or job.
- Status.
- Duration.
- Snapshot version.
- Cache outcome.
- Provider call count.
- Provider status.
- Error category.
- No secret or full sensitive response.

**Provider outbound events (Phase 9B-2,
[ADR 0021](../adr/0021-hardened-provider-boundary-and-durable-object-rate-limiter.md)).**
Six bounded structured events exist: reservation allowed, reservation deferred,
limiter failure, outbound request completed, outbound request failed, and
provider 429.

Permitted fields are only: operation, canonical source id, bounded failure
category, HTTP status, duration, limiting window kind, `retryAt`, integer
remaining counts, and whether a request was attempted.

Never logged: request or response bodies, full URLs, query strings,
provider-controlled messages, headers, the `User-Agent`, authorization
material, raw exception messages, stack traces, or Durable Object storage keys
and object ids.

**Coordination events (Phase 9B-4,
[ADR 0023](../adr/0023-multi-source-provider-coordination.md)).** Three bounded
structured events exist: one source's contribution to one resource, the
coordinated selection for one resource, and the run summary.

Permitted fields are only: operation, season, canonical source id, declared
source role, coordinated resource kind, job category, contribution or run
status, selection outcome, whether a request was attempted, a closed failure
reason, an already-validated `retryAt` or `retryAfter`, and integer counts.

Never logged: provider payloads, public snapshot bodies, entity identities,
transport references, raw exceptions — or the Phase 9B-3 mapping-failure
detail, which the mapping boundary raises itself and which is never duplicated
here.

### 24.2 Metrics

Track:

- Public API request count.
- Response status distribution.
- p50, p95 and p99 duration.
- Edge cache hit ratio.
- KV read errors.
- Scheduled job success rate.
- Snapshot age.
- Provider calls per day.
- Provider quota remaining.
- Invalid provider-response count.
- Manual rollback count.
- R2 operation volume.

### 24.3 Alerts

Recommended alerts:

- No successful current-season sync within expected window.
- Standings snapshot older than threshold after a race.
- Provider remaining quota below critical level.
- Repeated invalid-response validation.
- Public API 5xx rate above threshold.
- Cron job repeated failure.
- Unexpected cost or request-volume spike.

---

## 25. Service targets

Initial operational targets:

| Metric | Target |
|---|---|
| Cached API availability | 99.5% monthly |
| Cached public API p95 | <= 300 ms |
| Error rate | < 1% excluding client errors |
| Provider failure data loss | Zero overwrite of last valid snapshot |
| Calendar freshness outside event | <= 6 hours (met by the 6-hourly Jolpica calendar fetch, [GridView_Provider_Evaluation.md](GridView_Provider_Evaluation.md) §11.2) |
| Standings freshness after race | Target <= 15 minutes, provider-dependent |
| Media availability | 99.5% |
| Recovery from bad snapshot | <= 30 minutes through rollback |

These are internal targets, not contractual SLAs.

---

## 26. Environments

Use separate Cloudflare resources for:

- Development.
- Staging.
- Production.

Recommended resource separation:

```text
gridview-api-dev
gridview-api-staging
gridview-api-production

GRIDVIEW_DATA_DEV
GRIDVIEW_DATA_STAGING
GRIDVIEW_DATA_PRODUCTION

gridview-media-staging
gridview-media-production
```

### 26.1 Rules

- Development may use mock provider data.
- Staging may use a provider test/free key within its allowed terms.
- Production **will use** the **free, unauthenticated** sources adopted in
  [ADR 0019](../adr/0019-formula-one-provider-legal-gate.md): Jolpica once its
  adapter exists, and OpenF1 only once its live-window bound is recorded.
  **Neither adapter is built**, production is still `PROVIDER_MODE = "none"`,
  and no production cron exists, so production currently fetches nothing. **No paid provider account
  and no provider credential exists**, so there is none to approve, store or
  rotate. The "approved paid provider account" this line previously required is
  superseded.
- Production and staging secrets must differ.
- Staging media must not be exposed as production content.
- Production deployment requires protected GitHub environment approval.

---

## 27. Backend project structure

Recommended structure:

```text
services/edge-api/
├── src/
│   ├── index.ts
│   ├── config/
│   ├── routes/
│   ├── providers/
│   │   ├── formula-one-provider.ts
│   │   ├── jolpica/
│   │   ├── openf1/
│   │   └── mock/
│   ├── normalization/
│   ├── snapshots/
│   ├── sync/
│   ├── storage/
│   ├── validation/
│   ├── errors/
│   ├── logging/
│   └── types/
├── test/
│   ├── fixtures/
│   ├── contract/
│   ├── routes/
│   └── sync/
├── wrangler.toml
├── package.json
├── tsconfig.json
└── README.md
```

---

## 28. Validation and schemas

Use runtime validation for:

- Provider responses.
- Curated content.
- Public response generation.
- Environment configuration.

A schema library such as Zod may be used.

Requirements:

- Static TypeScript types alone are insufficient for external JSON.
- Unknown provider fields may be ignored.
- Missing required fields fail the relevant sync job.
- Validation errors must identify the resource without logging secrets.
- Public API examples and schemas should be generated or tested against the same models.

---

## 29. API documentation

The backend should maintain an OpenAPI document.

Recommended location:

```text
services/edge-api/openapi/gridview-api-v1.yaml
```

Requirements:

- Every public endpoint documented.
- Request parameters documented.
- Response examples provided.
- Error responses documented.
- Enum values documented.
- Nullable fields explicit.
- Schema changes reviewed.
- CI validates the OpenAPI document.
- Flutter DTO fixtures align with the contract.

The OpenAPI specification is the public contract between backend and mobile client.

---

## 30. Testing

## 30.1 Unit tests

Test:

- Provider mapping.
- Stable-ID resolution.
- Date/time normalization.
- Points and position parsing.
- Curated override precedence.
- Snapshot generation.
- Freshness calculation.
- Error mapping.
- ETag generation.
- Quota decisions.

## 30.2 Contract tests

Fixtures must cover:

- Standard race weekend.
- Sprint weekend.
- Cancelled session.
- Fractional points.
- Mid-season driver change.
- Team rebranding.
- Missing optional profile fields.
- Provider rate-limit response.
- Empty unexpected standings.
- Malformed provider date.
- Unknown provider entity.
- Provisional and final results.

## 30.3 Route tests

Test:

- Valid success.
- `ETag` and `304`.
- Invalid season.
- Unknown entity.
- Missing snapshot.
- Stale snapshot.
- Safe error body.
- Cache headers.
- HEAD requests.

## 30.4 Synchronization tests

Test:

- Complete successful publish.
- One provider job failure.
- Validation rejection.
- Previous snapshot preservation.
- Atomic active-version switch.
- Rollback.
- Quota-low behavior.
- Manual job authorization.

## 30.5 Integration tests

Use a local Worker runtime and mock provider.

A production provider smoke test should run manually or on a controlled schedule to avoid quota consumption and accidental publication.

---

## 31. Deployment

GitHub Actions deploys the Worker using Cloudflare's supported tooling.

Suggested workflows:

```text
edge-api-pr.yml
edge-api-staging.yml
edge-api-production.yml
content-publish.yml
media-publish.yml
```

### 31.1 Pull request

- Install dependencies.
- Type-check.
- Lint.
- Run unit and route tests.
- Validate OpenAPI.
- Validate curated content.
- Verify generated snapshot examples.
- Run secret scan.

### 31.2 Staging deploy

- Deploy Worker.
- Publish staging content.
- Run endpoint smoke tests.
- Validate cache headers.
- Validate protected sync.
- Produce deployment summary.

### 31.3 Production deploy

- Require environment approval.
- Deploy Worker version.
- Run health smoke test.
- Do not change active data snapshot automatically unless intended.
- Preserve previous Worker version for rollback.
- Record commit and deployment ID.

---

## 32. Cost model

The backend is intentionally designed to remain inexpensive for a small user base.

### 32.1 Cloudflare

Current public pricing indicates:

- Workers has a free plan.
- The paid Workers plan has a minimum charge of USD 5 per month.
- Workers KV is included with limited free/paid allowances.
- R2 includes a free monthly allowance for storage and operations.
- R2 does not charge internet egress directly.

For a small GridView deployment, the likely early Cloudflare cost is:

```text
USD 0-5 per month
```

depending on whether the paid Worker plan is used.

The paid plan is recommended for predictable production capacity and monitoring.

### 32.2 Provider

> **Superseded (2026-08-19).** The provider cost model below describes
> API-Sports, which is **unselected**. Under
> [ADR 0019](../adr/0019-formula-one-provider-legal-gate.md) the provider budget
> is **EUR 0**: both adopted sources are free and unauthenticated, there is no
> plan to choose and no subscription to price. The figures are retained only as
> a reference point should a paid provider ever be reconsidered — which would
> require reopening ADR 0019 first, because monetisation and paid provision are
> coupled to the non-commercial licence the current model depends on. They were
> also never verified against a reachable official page (§6.2 of the
> evaluation).

API-Sports currently lists:

- A free plan with 100 requests per day.
- A Pro plan with 7,500 requests per day, displayed at 15 per month.
- Higher plans with substantially larger quotas.

The final price and currency must be verified at subscription.

A cache-first GridView backend should usually fit within the smallest paid plan from a technical request-volume perspective.

### 32.3 Estimated initial operational cost

Indicative infrastructure-only estimate:

```text
Cloudflare Workers paid plan: approximately USD 5/month
Formula 1 API entry paid plan: NONE - the adopted sources are free (ADR 0019)
R2/KV overages: likely zero at small scale
Domain: separate annual cost
Estimated initial total: approximately 5/month plus domain
```

The provider line is **zero** under the adopted model. The figure previously
shown here assumed the superseded API-Sports subscription.

This does **not** include:

- Any Formula 1 or organizer data-rights license.
- Licensed photography.
- Legal review.
- Enterprise support.
- Higher provider quota.
- Future live-data products.

The legal/content rights cost may be more important than the hosting cost.

---

## 33. Alternatives considered

## 33.1 Direct mobile-to-provider connection

Rejected because:

- The key would be extractable.
- Provider changes would require mobile releases.
- User traffic would consume provider quota directly.
- There would be no unified cache or fallback.
- Provider DTOs would leak into the app model.

## 33.2 Existing Spring Boot + MySQL

Rejected for the reconstructed v1 because:

- It is more infrastructure than the read-only use case requires.
- The current model duplicates provider data.
- It requires server lifecycle and database operations.
- It is coupled to scraper updates.
- Credentials were committed publicly.
- Scaling and caching are not the primary strengths of the current implementation.

## 33.3 Firebase-only backend

Not selected because:

- Firestore is unnecessary for immutable public snapshots.
- Cloud Functions plus Storage could work, but Cloudflare provides a simpler edge-cache and object-storage combination for this use case.
- GridView does not need user authentication or realtime user documents.

Firebase remains appropriate for mobile crash, performance and analytics services.

## 33.4 Supabase

Technically valid, especially if relational administration becomes necessary.

Not selected for v1 because:

- A relational backend is not currently required.
- User authentication is not required.
- Most public responses can be precomputed.
- It introduces another database and service surface.

## 33.5 Static JSON files only

Attractive for simplicity but insufficient alone because:

- Dynamic standings and results require automated refresh.
- Provider credentials must remain server-side.
- Conditional freshness and provider failure handling are needed.
- A stable API boundary still provides value.

The proposed backend effectively serves dynamic static-like snapshots through a small API.

---

## 34. Legacy backend migration

The current public mobile version depends on the Railway Spring Boot backend, but GridView has very few active users. Preserving long-term compatibility for the legacy client is therefore not a product requirement.

The migration will use a direct cutover strategy.

### 34.1 Migration phases

#### Phase 1 - Security repair

- Rotate exposed Railway/MySQL credentials immediately.
- Remove secrets from the active repository and Git history.
- Restrict or disable public scraper routes.
- Review service logs.
- Back up only the legacy data or configuration that may be useful as a reference.

#### Phase 2 - New backend development

- Build the edge API.
- Seed current-season curated content.
- Implement the **Jolpica adapter and the reconciliation coordinator**. The
  OpenF1 adapter is built and fixture-tested alongside them but stays **locked**
  until an end bound is recorded
  ([ADR 0019](../adr/0019-formula-one-provider-legal-gate.md)).
- Generate validated snapshots.
- Deploy and validate staging.

#### Phase 3 - New app validation

- Point the staging app to the staging edge API.
- Validate offline database synchronization.
- Validate update installation over the current public app.
- Validate the production API and media configuration.
- Complete internal and closed-track testing.

#### Phase 4 - Direct production cutover

- Deploy the production edge API.
- Publish the reconstructed app through a staged Google Play rollout.
- Keep the legacy Railway backend available only as a short rollback precaution.
- Monitor crashes, startup, synchronization and API health.

#### Phase 5 - Early legacy retirement

- Confirm that the reconstructed release is stable.
- Export any final records worth retaining.
- Remove the Railway deployment.
- Remove or close the MySQL database.
- Revoke remaining credentials.
- Archive the legacy backend repository.

### 34.2 Cutover policy

- The new edge API does not need to preserve the old Spring endpoint contract.
- The backend must not include compatibility endpoints solely for the legacy mobile client.
- No long-term dual-operation period is required.
- The legacy backend may be retired shortly after the reconstructed release is confirmed stable.
- Users who remain on the old application may lose data access after retirement.
- This is an accepted product trade-off because the legacy active-user population is negligible.

---

## 35. Operational runbook

Minimum runbook scenarios:

### Provider outage

1. Confirm provider status.
2. Confirm active snapshot age.
3. Keep serving stale data.
4. Disable repeated provider jobs if necessary.
5. Communicate only if user-visible data becomes materially outdated.

### Bad provider data

1. Stop publication.
2. Confirm previous snapshot remains active.
3. Add curated override only when the correct value is verified.
4. Add regression fixture.
5. Re-run synchronization.

### Bad backend deployment

1. Roll back Worker version.
2. Verify `/v1/status`.
3. Purge only affected cache entries if necessary.
4. Do not modify active snapshot unless the snapshot itself is bad.

### Bad snapshot

1. Switch active pointer to previous version.
2. Purge cache tags.
3. Investigate validation gap.
4. Add regression test.

### Provider quota exhaustion

1. Stop low-priority jobs.
2. Continue serving snapshots.
3. Verify unexpected call source.
4. Upgrade plan only after fixing unnecessary usage.

### Media rights removal

1. Remove asset from media manifest.
2. Publish replacement or fallback.
3. Purge CDN cache for the affected path.
4. Retain compliance record.

---

## 36. Backend acceptance criteria

The Backend Scheme is successfully implemented when:

- The Flutter app consumes only the GridView API.
- No provider key exists in the APK or source repository.
- No runtime scraper is required.
- Current-season calendar, standings, drivers, teams and circuits have normalized snapshots.
- Grand Prix detail and results are available through stable endpoints.
- Provider failure preserves the last valid snapshot.
- Synchronization does not expose public write routes.
- `ETag` and HTTP cache headers work.
- KV snapshot publication is versioned and rollback-capable.
- Curated content is schema-validated.
- Media is served from R2 through immutable versioned paths.
- Every published media asset has rights metadata.
- Provider quota is monitored.
- Staging and production resources are separated.
- OpenAPI documentation exists.
- Automated backend tests pass.
- The legacy backend is retired shortly after the reconstructed release is confirmed stable.
- Production provider use has passed the legal/licensing gate.

---

## 37. Decisions established by this document

This document establishes:

- A serverless edge backend rather than Spring Boot/MySQL.
- Cloudflare Workers as the API runtime.
- TypeScript as the backend language.
- Workers KV as the normalized snapshot store.
- R2 as the media store.
- Cron-based provider synchronization.
- Precomputed public API responses.
- ~~API-Sports as the first technical adapter candidate.~~ **Superseded by
  [ADR 0019](../adr/0019-formula-one-provider-legal-gate.md):** the adopted
  sources are **Jolpica F1** (selected and unlocked) and **OpenF1** (selected but
  locked) — **neither adapter is built**,
  used under their published CC BY-NC-SA 4.0 licence at zero cost. API-Sports is
  unselected and its terms remain unverified.
- A mandatory **licence-compliance** gate before production provider activation.
  It is satisfied by demonstrating compliance with the published licence, **not**
  by obtaining a provider reply — see ADR 0019 and
  `GridView_Implementation_Plan.md` §14.2.
- GridView-owned stable entity identifiers.
- Version-controlled curated content.
- Versioned snapshot publication and rollback.
- No public scraper or synchronization routes.
- Direct production cutover with only a short rollback window for the legacy backend.

---

## 38. Open decisions

The following must be resolved before production launch:

- ~~Written approval or rights assessment for the chosen data provider.~~
  **Closed by [ADR 0019](../adr/0019-formula-one-provider-legal-gate.md):**
  GridView relies on the published CC BY-NC-SA 4.0 licence, and a rights
  assessment is recorded in
  [GridView_Provider_Evaluation.md](GridView_Provider_Evaluation.md) §7 and §14.
  **No provider approval was obtained or is required**, and the residual
  Formula 1 competition-data and trademark exposure is accepted rather than
  resolved.
- ~~Final Formula 1 provider subscription.~~ **Closed: there is none.** The
  provider budget is EUR 0 and both adopted sources are free and
  unauthenticated. Any future monetisation reopens this and must be settled
  before implementation.
- **Still open:** recording a justified upper bound on a session's actual end,
  which is what unlocks the OpenF1 provisional path. Until it exists every
  session is skipped and Jolpica is the source for everything. No adapter for
  either source exists yet. The bound-or-skip rule itself is **decided and
  binding** ([ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md)
  §5); what is open is the bound.
- ~~How `sourceUpdatedAt` is derived when the source publishes no recency
  signal.~~ **Closed by
  [ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md) §1:**
  the published value is `snapshotObservedAt`, GridView's first observation of
  the currently published normalized **snapshot revision**, assigned strictly
  monotonically per snapshot key. (The per-resource `sourceObservedAt` exists too
  but is internal reconciliation state and is never published.) The field stays
  required and the wire shape is unchanged; the proxy can understate data age by
  up to one polling interval, which is documented rather than hidden.
- Final custom API and media domains.
- Whether the Cloudflare paid plan is enabled from the start.
- Final public rate limit.
- Final refresh windows after provider testing.
- Exact provider endpoint mapping.
- Exact media sources and licenses.
- Whether Cloudflare Access is used for administration.
- Whether a server error platform beyond Cloudflare logs is required.
- Retention period for old snapshots.
- Length of the short rollback window before legacy-backend shutdown.
- Final operational budget.

---

## 39. Recommended next implementation proof

> **Updated (2026-08-19).** The slice starts from **Jolpica** or a fixture, not
> API-Sports, which is unselected. It must not start from OpenF1 either: that
> path is specified but **locked** until an end bound is recorded, so a proof
> built on it could not run against the live service. See
> [ADR 0019](../adr/0019-formula-one-provider-legal-gate.md).

Before implementing every endpoint, build one backend vertical slice:

```text
Jolpica calendar or mock calendar fixture
    -> provider adapter
    -> runtime validation
    -> stable ID mapping
    -> normalized calendar snapshot
    -> versioned KV publication
    -> GET /v1/seasons/2026/calendar
    -> ETag / 304
    -> Flutter staging sync
```

Then extend the same path to:

```text
Home
Grand Prix detail
Drivers
Constructors
Circuits
Standings
Results
```

This proof validates the most important backend boundaries before the system grows.

---

## 40. Reference sources

Current provider and platform details should be rechecked before subscription or deployment:

- [API-Sports Formula 1 product](https://api-sports.io/sports/formula-1)
- [API-Sports Formula 1 documentation](https://api-sports.io/documentation/formula-1/v1)
- [API-Sports terms](https://api-sports.io/terms)
- [OpenF1](https://openf1.org/)
- [OpenF1 documentation](https://openf1.org/docs/)
- [Jolpica F1 repository](https://github.com/jolpica/jolpica-f1)
- [Jolpica terms](https://github.com/jolpica/jolpica-f1/blob/main/TERMS.md)
- [Cloudflare Workers pricing](https://developers.cloudflare.com/workers/platform/pricing/)
- [Cloudflare Workers KV](https://developers.cloudflare.com/kv/)
- [Cloudflare KV pricing](https://developers.cloudflare.com/kv/platform/pricing/)
- [Cloudflare KV consistency](https://developers.cloudflare.com/kv/concepts/how-kv-works/)
- [Cloudflare Cron Triggers](https://developers.cloudflare.com/workers/configuration/cron-triggers/)
- [Cloudflare R2 pricing](https://developers.cloudflare.com/r2/pricing/)
- [Cloudflare Workers cache](https://developers.cloudflare.com/workers/runtime-apis/cache/)

---

## 41. Backend summary

GridView does require a backend boundary, but it does not require a traditional server and relational database.

The recommended backend is a small, read-optimized edge service that:

- Synchronizes external Formula 1 data.
- Normalizes it into GridView's own contract.
- Publishes validated snapshots.
- Serves cached data globally.
- Protects credentials and quota.
- Keeps working when the provider is temporarily unavailable.
- Hosts only licensed and optimized media.
- Costs little at the initial scale.

The key architectural distinction is:

```text
The mobile app reads GridView snapshots.
The backend manages the external provider.
The user never waits for a scraper or provider transformation.
```

This preserves the simplicity expected from an information application while giving GridView the control needed to remain reliable and extensible.

## U0 amendment - 2026-11-13

Status: Accepted architecture; implementation and activation pending separate approval.

For sections 6.5, 8.1 and 9, [ADR 0029](../adr/0029-persistent-identity-discovery-and-reviewed-runtime-catalog.md) and [ADR 0031](../adr/0031-identity-review-authority-and-catalog-cutover.md) replace repository-only runtime identity authority after controlled migration with one SQLite-backed IdentityCatalog. It owns verified driver profiles and all exact typed season-scoped provider bindings, with sealed reviewed non-driver/base imports. Git remains seed/export/historical provenance, never a live editable overlay. Existing IDs are stable; identities are never guessed. Before cutover the bundled authority remains in effect.

For section 8.1's blanket unknown-identity failure and section 17 validation, [ADR 0030](../adr/0030-provider-driver-inventory-and-required-identity-closure.md) permits only explicitly accounted private unresolved driver inventory in separately activated optional mode. Constructor inventory, classifications, standings and required references remain strict. Race participation derives only from accepted selected race evidence; whole-season publication and D14-D16 remain required. Reconciliation and catalog acceptance do not grant publication authority.

Season metadata ownership: the seed dataset version stays `2026.10.07.1`. After migration, effective identity-content changes reserve new season dataset labels through ADR 0031 D3; evidence-only changes do not. Catalog revisions, public dataset labels and sequencer release versions remain distinct. Media/attribution policy retains its existing owner and reviewed-base admission. Historical snapshots remain immutable and readable.

Sections 18, 21 and 26 gain fail-closed pre-request catalog pinning, individually authenticated catalog mutations and per-Worker installation isolation under ADR 0031. A catalog outage does not affect existing snapshot reads; there is no silent bundled fallback. Shared ADMIN_TOKEN remains for existing unrelated operations, never catalog mutation. No legacy Spring Boot/MySQL/scraper foundation, public API v1/Flutter change, infrastructure change or deployment is introduced by U0.
