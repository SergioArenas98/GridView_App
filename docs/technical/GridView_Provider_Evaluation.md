# GridView - Formula 1 Data Provider Evaluation

## Document information

- Product: GridView
- Document type: Provider evaluation and public-licence compliance basis
- Version: 0.7
- Status: Decided - **relying on the providers' published public licence; no provider has approved GridView**
- Phase: 9A (provider evaluation and licensing basis), extended by the Phase 9B-0 entry decisions, the Phase 9B-1 accounting/quota implementation, the Phase 9B-2 outbound hardening and rate limiter, and the Phase 9B-3 identifier mapping registry
- Related documents:
  - [`GridView_Backend_Scheme.md`](GridView_Backend_Scheme.md) §3, §7, §14-§18
  - [`GridView_Implementation_Plan.md`](GridView_Implementation_Plan.md) §14
  - [`GridView_Backend_Operations.md`](GridView_Backend_Operations.md)
  - [`../adr/0019-formula-one-provider-legal-gate.md`](../adr/0019-formula-one-provider-legal-gate.md)
  - [`../adr/0020-provider-source-observation-and-reconciliation.md`](../adr/0020-provider-source-observation-and-reconciliation.md)
  - [`../adr/0018-advertising-not-retained-for-v1.md`](../adr/0018-advertising-not-retained-for-v1.md)
- Research access date: **2026-08-19** (no new external research was performed for versions 0.4 or 0.5; no inquiry has been sent to any provider). One further authorised calendar observation is dated **2026-09-19** (§8.8)
- Document date: 2026-08-25

### Revision history

| Version | Date | Change |
|---|---|---|
| 0.1 | 2026-08-19 | First evaluation. Four candidates; Sportmonks proposed as the first written-inquiry candidate. |
| 0.2 | 2026-08-19 | **Superseded by a product-constraint change.** A zero-provider-budget, no-monetisation constraint was recorded (§2). Sportmonks is rejected for v1 on budget grounds only. The proposal becomes a **dual-source, zero-cost, post-session model using OpenF1 (provisional) and Jolpica (reconciled)**, validated by an unauthenticated feasibility check (§8) and specified as a synchronisation design (§10). Two provider-specific inquiries replace the single Sportmonks draft. |
| 0.3 | 2026-08-19 | **The individual-permission gate is withdrawn.** The product owner decided that GridView relies on the **public CC BY-NC-SA 4.0 licence** both projects publish, rather than on a per-project written reply. The licence itself is the permission for uses inside its scope. §7 is rewritten as a compliance analysis against the official Creative Commons deed and legal code; §14 becomes an accepted-residual-risk record; §15 becomes an objective Phase 9B entry gate with no provider-response prerequisite. The two inquiry drafts are retained as **optional, unsent, non-blocking clarification templates**. The dual-source technical design in §8-§12 is unchanged. |
| 0.4 | 2026-08-21 | **Phase 9B-0 entry decisions recorded** ([ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md)). E5a is decided: the snapshot-level `snapshotObservedAt`, bound to `snapshotRevision`, is adopted as the value published under the contract-required `sourceUpdatedAt`, while the resource-level `sourceObservedAt` stays internal reconciliation state and is never published (§10.7.1, ADR 0020 D1.9, D1.12), and the residual reconciled-ordering risk is accepted with monitoring (§10.9.1). E5b is satisfied: I1-I5 are binding, and the settling state machine, cadence bounds and slow post-settlement sweep are now **specified** in §10.4.1 rather than deferred, which closes gap G-j and bounds the volume model (§11.3.1). E6 is specified and binding, with the OpenF1 bound-or-skip rule and the explicit absence of exceptions. **No implementation, no adapter, no live request and no licensing change.** |
| 0.5 | 2026-08-23 | **Phase 9B implementation started with Phase 9B-1** (source-aware provider accounting and quota foundation). **G6** and **G-h** are closed: provider request accounting is typed at compile time, per canonical source and per job category, counting successful, failed and rate-limited attempts. **G10** and **G-k** are closed: `QuotaState` is per source with an extensible window collection matching what each source publishes — OpenF1 per-second and per-minute, Jolpica per-second and per-hour, **no daily bucket for either** — persisted under `quota:provider:<sourceId>`, with the §16.1 warning thresholds implemented. Stale provenance wording in the 0.4 entry, §14.4 G-i and §15.2 E5a is corrected to say that the **snapshot-level** `snapshotObservedAt` is what reaches the wire. **G4, G7 and every other gap remain open. No adapter, no outbound request, no rate limiter, no coordinator, no deployment, no provider contact, and no licensing change.** `PROVIDER_MODE` still admits exactly `mock` and `none`, production remains `"none"`, and the OpenF1 path stays fail-closed. |
| 0.6 | 2026-08-23 | **Phase 9B-2: G7 closed** ([ADR 0021](../adr/0021-hardened-provider-boundary-and-durable-object-rate-limiter.md)). One hardened outbound boundary supplies every Backend Scheme §23.3 control - pinned origins and path prefixes, GET only, no followed redirects, a 10-second timeout, JSON-only content types, a 2 MiB streamed body cap, no automatic retry, no forwarded caller header or credential, and Jolpica's identifying `User-Agent` as a reviewed constant. The per-provider rate limiter is a **Durable Object with one identity per real source**, performing exact sliding-window reservations across every published window atomically; isolate state, KV and Cloudflare's native Rate Limiting binding were rejected as the authority and the reasons are recorded. G-f is closed with it. **No adapter, no provider request, no provisioned or deployed Cloudflare resource, no licensing change.** `PROVIDER_MODE` still admits exactly `mock` and `none`, production remains `"none"`, and OpenF1 stays fail-closed. G4, G5, G8 and G9 remain open. |
| 0.8 | 2026-08-26 | **Phase 9B-4: G4 and G-c closed as a coordination mechanism** ([ADR 0023](../adr/0023-multi-source-provider-coordination.md)). The single-call `fetchSeasonSource(season, jobs)` whole-season assumption is superseded by a typed multi-source coordination seam: **independent per-source resource ports** that never import, call, inspect or know about one another; a closed discriminated union of per-resource requests carrying source, canonical resource identity and season/round/session scope, with the job category **derived** from the resource kind so attribution is exact and `home-rebuild` can never become a provider request; source **role and capability owned above the adapters** (Jolpica `reconciled` over every resource, OpenF1 `provisional` over the documented post-session result and championship resources only, with no telemetry, live-timing, media, baseline-metadata or health-check exception); a closed outcome taxonomy in which **not-attempted is structurally unrepresentable as an attempt**; deterministic selection by declared role alone, so a provisional payload never overwrites a reconciled one and neither arrival order, plan order, payload size nor string similarity can influence it; exact **once-per-transport-request** accounting, including one request serving several derived resources; fail-closed rejection of a duplicate plan with nothing attempted; mapping failures contained to the affected source contribution without duplicating the Phase 9B-3 signal; bounded cancellation and bounded concurrency; and a guarded bridge that calls the unchanged publisher **at most once** for a complete run and withholds every partial one, preserving atomic publication and last-known-good. **The seam is dormant: no adapter consumes it, no port is registered in production wiring, no provider was contacted, no request was made or made possible, nothing was deployed, and no licensing conclusion changes.** `PROVIDER_MODE` still admits exactly `mock` and `none`, production remains `"none"`, and OpenF1 stays fail-closed - the coordinator consumes an already-decided session-end bound and **none is recorded**. G5, G9 and G-l remain open. |
| 0.7 | 2026-08-25 | **Phase 9B-3: G8 and G-e closed** ([ADR 0022](../adr/0022-curated-provider-identifier-mappings.md)). A curated, version-controlled, season-qualified provider-identifier mapping registry, keyed on season, source, entity kind, exact provider field and exact provider value together, matched by **exact typed equality** - no case folding, trimming, slug minting, transliteration, substring or fuzzy matching, and integer `1` is never string `"1"`. Season-qualification is forced for OpenF1, whose `driver_number` is reassigned between seasons (§8.7 M2). Validation is structural (JSON Schema 2020-12) and semantic (composite-key uniqueness, target existence, evidence coverage), both inside `npm run validate:content`; one invalid record blocks the whole resolver and no partial index is ever exposed. Unknown entities fail closed with a bounded operational signal. Only identifiers **already recorded in §8** are seeded: `Cadillac` and `Racing Bulls` remain unmapped because no canonical GridView constructor identity exists for them, and no OpenF1 `circuit_key` value is recorded anywhere - dataset coverage is therefore incomplete and is tracked as the new gap **G-l**. **The registry is dormant: no adapter consumes it, no provider was contacted, no request was made or made possible, nothing was deployed, and no licensing conclusion changes.** `PROVIDER_MODE` still admits exactly `mock` and `none`, production remains `"none"`, and OpenF1 stays fail-closed. G4, G5 and G9 remain open. |
| 0.9 | 2026-09-02 | **Phase 9B-5: deep normalized-contract validation closed as a mechanism** ([ADR 0024](../adr/0024-deep-normalized-contract-validation.md)), amending [ADR 0023](../adr/0023-multi-source-provider-coordination.md) D14. An authoritative per-field validator covers every entity the seven `CoordinatedPayload` variants carry, with property presence taken from `contract/types.ts` and value rules from the OpenAPI schema, and **only the bounds the contract states** - no sign or range rule is invented for wins, podiums, laps, lengths, corner counts, coordinates, aspect ratios, durations, gaps or points. Unknown own properties are **refused**, because the snapshot generator carries a normalized entity into the detail, results, standings, home and bootstrap documents verbatim; that is the producing direction and does not disturb the tolerant-consumer posture, and both consumer-tolerance fixtures are asserted to be refused by it. `unknown` remains a valid enum member; a raw upstream token is refused. Validation runs at the **coordination boundary** on the same detached snapshot that is later selected, assembled and published, and a failure is the **existing** `invalid-payload` attempted-failure contribution - attempted, counted exactly once, never selected, never assembled, never published, with a healthy fallback still able to carry the resource - carrying bounded structural paths and closed codes that reach neither a contribution nor a log line. The deferred **F3**, **F4** and **F5** findings are closed as three independent relations (`driver-entry-span`, `event-identity`, `constructor-entry-identity`) and recorded in the repository rather than only in PR #12's discussion. **Dormant: no adapter consumes any of it, no provider was contacted, no request was made or made possible, nothing was deployed, and no licensing conclusion changes.** `PROVIDER_MODE` still admits exactly `mock` and `none`, production remains `"none"`, and OpenF1 stays fail-closed with no recorded bound. G1, G3, G5, G9 and G-l remain open, both adapters remain unimplemented, and the attribution and ShareAlike surfaces remain outstanding. |
| 1.0 | 2026-09-03 | **Phase 9B-6 (PR 1): `snapshotRevision` implemented as a mechanism; the observation clock is blocked.** The binding canonical revision input of [ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md) D1.7 now exists and is tested: a schema-aware canonical representation of the normalized public `data` payload plus its `schemaVersion`, **constructed** from a per-snapshot-key declaration rather than filtered out of a serialized envelope, so every exclusion holds by construction - including `HomeData.freshness`, the one place where excluded metadata (`generatedAt`, `sourceUpdatedAt`, `staleAfter`, the server-stale flag) lives *inside* `data`. Deterministic UTF-8 byte key ordering with a dedicated comparator (JavaScript's default UTF-16 unit order is not the documented rule), domain order preserved for ordered arrays, exactly two arrays declared unordered with their stable GridView identity, absent/null collapsed only for the properties the contract declares with `?`, RFC 3339 canonicalized to UTC **without truncating fractional precision** and without `Date` (which would roll a leap second), one canonical numeric spelling, and SHA-256 over a length-framed canonical text prefixed `gv-canon/1`, rendered `sha256:<64 hex>`. **`snapshotObservedAt` is not implemented and D1.10 is blocked**: the strictly-monotonic assignment must be computed pre-commit from the pair the active pointer names, and two publications for one season can both reach `SnapshotPublisher` (the staging cron and the protected `/internal/admin/sync/full`, which forces every job and always publishes) without observing each other, so two changed revisions can receive equal or decreasing timestamps. Workers KV offers no compare-and-set and no cross-isolate lock ([ADR 0007](../adr/0007-versioned-kv-publication-active-pointer.md), [ADR 0010](../adr/0010-workers-kv-consistency-limitation.md)); closing it needs a serialization mechanism that is an infrastructure decision this pass was not authorized to take. **`meta.sourceUpdatedAt` is unchanged** - still provider-supplied, staging still publishing the mock provider's constant - and the module has **no production caller**. **G-i therefore stays open in both halves.** **G3 gains an explicit prerequisite: production operational runbooks.** Dormant throughout: no adapter, no provider contacted, no request made or made possible, nothing deployed, no licensing conclusion changed. `PROVIDER_MODE` still admits exactly `mock` and `none`, production remains `"none"`, and OpenF1 stays fail-closed with no recorded bound. G1, G3, G5, G9 and G-l remain open. |
| 1.1 | 2026-09-16 | **Phase 9B: Grand Prix event identity decided, not implemented** ([ADR 0022 amendment](../adr/0022-curated-provider-identifier-mappings.md#amendment-2026-09-16-grand-prix-event-identity)). §8.4 records no event identifier on a Jolpica race object, so the first calendar adapter slice stopped before editing. A curated GridView event registry now owns an immutable, curator-created `eventSlug`, and Jolpica events resolve only through a season-scoped provider locator - the complete tuple `season`, `round`, exact `raceName`, exact `circuitId` - with no subset, fuzzy or normalized matching and fail-closed resolution. The Jolpica calendar emits `unknown` statuses, `hasResults` is owned by season assembly, and no timestamp is manufactured. New gap **G-m** tracks the unimplemented mechanism. **Documentation only: no provider was contacted, no request was made, nothing was deployed, and no licensing conclusion changes.** G1, G5, G9 and G-l remain open. |
| 1.2 | 2026-09-19 | **Phase 9B: the event-registry mechanism is implemented; the dataset is not** ([ADR 0022 amendment](../adr/0022-curated-provider-identifier-mappings.md#amendment-2026-09-16-grand-prix-event-identity) A5). A curated GridView event registry owns every immutable `eventSlug`, `event` joins the mapping entity union as a seventh closed combination (Jolpica only), and the Jolpica locator is a closed composite value - the file's season plus `round`, exact `raceName`, exact `circuitId` - keyed as `eventLocator` with an injective length-prefixed encoding whose type tag makes a locator key incapable of colliding with a scalar one. A record never carries its own season, and one that does is rejected by the schema and the resolver alike. Matching is exact: no subset, fuzzy, slugified, case-folded, trimmed or punctuation-normalized match exists, and absent, ambiguous, duplicated, dangling or malformed records fail the whole registry closed. JSON Schema and `npm run validate:content` cover the registry, the mapping and the evidence corpus, and duplicate canonical registry ids are now rejected rather than silently collapsed. **Dormant and unbundled: no adapter consumes it, no runtime module outside `src/providers/mappings/` imports it, the Worker entry point cannot reach it, no provider was contacted, no request was made or made possible, nothing was deployed, and no licensing conclusion changes.** **The curated event dataset is deliberately absent**: the registry is committed empty and no complete locator is recorded (**G-l**). `PROVIDER_MODE` still admits exactly `mock` and `none`, production remains `"none"`, and OpenF1 stays fail-closed. G1, G5, G9 and G-l remain open, and both adapters remain unimplemented. |
| 1.3 | 2026-09-19 | **Phase 9B: the curated 2026 event dataset exists** (§8.8). One further public `GET`, separately authorised - `https://api.jolpi.ca/ergast/f1/2026/races/?limit=100` at 2026-09-19T19:38:15Z, HTTP 200, 23 of 23 races, SHA-256 `87dd8cad5d33eb67f97aa46de7d024715135b9429707de99f8966c498c8e0bed` - supplied the 2026 calendar's 23 exact Jolpica event locators, corroborated against the official Formula 1 2026 calendar accessed the same day. A curator approved all 23 `eventSlug` identities; the curated event registry now holds exactly those 23, and every observed locator has a reviewed mapping and an evidence-corpus entry. The raw response stays outside the repository; §8.8 records its metadata, licence and attribution. **Event-mapping coverage of the observed 2026 calendar is complete, and it is a point-in-time observation**: any later calendar change fails closed until another reviewed mapping update. **G-l stays open**: 22 of the 23 observed circuit identifiers still lack a curated circuit mapping, so a working calendar adapter remains blocked. **No Jolpica adapter exists**, the `hasResults` assembly change (ADR 0022 amendment A7) is not implemented, and no Worker or GridView runtime has contacted a provider. The earlier "no request was made" statements in this history describe each phase's own work; §0.3 and §8.1 record the ~25 authorised research requests of 2026-08-19. `PROVIDER_MODE` still admits exactly `mock` and `none`, production remains `"none"`, and no licensing conclusion changes. G1, G5, G9 and G-l remain open. |
| 1.4 | 2026-09-19 | **Phase 9B: the five already-canonical 2026 circuit identifiers are mapped** (§8.8.1). The same 2026-09-19 response recorded in §8.8 - SHA-256 `87dd8cad5d33eb67f97aa46de7d024715135b9429707de99f8966c498c8e0bed` - also carries a `Circuit` object per race. Five observed `circuitId`s name a venue for which a canonical GridView circuit identity already existed, so each was curated as a mapping only: `monaco` → `monaco`, `monza` → `monza`, `silverstone` → `silverstone`, `suzuka` → `suzuka` and `spa` → `spa-francorchamps`. **No circuit identity was created, renamed or removed**; the curated circuit registry is unchanged at six identities. **No additional provider request was made** - no provider, service or device was contacted - so the request history in §0.3, §8.1 and §8.8 is unchanged. **G-l stays open**: curated circuit coverage is now **6 of the 23** observed 2026 circuit identifiers, **17 remain unresolved** (`hungaroring` acknowledged unmapped, and 16 that require a new canonical GridView circuit identity), so **a working calendar adapter remains blocked on circuit coverage**. No Jolpica adapter exists, ADR 0022 amendment A7 is not implemented, `PROVIDER_MODE` still admits exactly `mock` and `none`, production remains `"none"`, and no licensing conclusion changes. |
| 1.5 | 2026-09-20 | **Phase 9B: the 2026 circuit identity dataset is complete** (§8.8.1). A curator approved a canonical GridView circuit identity for each of the 17 observed 2026 `circuitId`s that lacked one, and each was mapped from the same 2026-09-19 response already recorded in §8.8 - SHA-256 `87dd8cad5d33eb67f97aa46de7d024715135b9429707de99f8966c498c8e0bed`. **No additional provider request was made**; no provider, service or device was contacted, so the request history in §0.3, §8.1 and §8.8 is unchanged. Curated circuit coverage of the observed 2026 calendar is now **23 of 23**, no observed 2026 `circuitId` is acknowledged as unmapped, and the season-2026 dataset holds **53 exact mappings**, **57 approved evidence identities** and **four acknowledgements** (`antonelli`, OpenF1 `driver_number` 12, `Cadillac`, `Racing Bulls` - none of them a circuit). Commercially named venues take an immutable geographic ID (`red_bull_ring` → `spielberg`, `madring` → `madrid`) with the branding carried by the mutable display name; official names win over colloquial ones (`interlagos` → `jose-carlos-pace`, `losail` → `lusail`). Each new registry row carries **only `id` and `name`** - no locality, country or coordinates. **The circuit portion of G-l is complete and circuit coverage no longer blocks the calendar adapter, but no Jolpica adapter exists**, ADR 0022 amendment A7 is not implemented, and a complete dataset is not an adapter or a production path. **G-l itself stays open** on the four non-circuit acknowledgements and the unrecorded OpenF1 `circuit_key`. `PROVIDER_MODE` still admits exactly `mock` and `none`, production remains `"none"`, **no live provider mode has been enabled**, G1 remains open, and no licensing conclusion changes. |
| 1.6 | 2026-09-21 | **Phase 9B: a dormant Jolpica `season-calendar` port exists** (Implementation Plan §14.0.16). `src/providers/jolpica/` now holds a fixture-tested port that implements the §12 coordination seam's port contract, decodes and normalizes a season calendar, and resolves identities through the curated mapping and event registries. **It is dormant**: it is absent from the runtime composition and from the Worker entry point's import closure, is not registered with the coordination seam, is not selectable through `PROVIDER_MODE` - which still admits exactly `mock` and `none`, with production on `"none"` - and is invoked by no production coordinator or event-aware scheduler. It consumes the curated mappings and reserves through the rate limiter **only when exercised directly by tests**. **No provider request was made for this change**, so the request history in §0.3, §8.1 and §8.8 is unchanged, and Worker bundle dormancy is proven byte-identical. **This supersedes the "no adapter exists" statements carried by the earlier dated rows above (0.7, 0.8, 0.9, 1.2 and 1.5, each left unrewritten as the historical record) and by the §8.8.1, §10, §11.4, §11.5, §13, §15.1 and Appendix D.3 passages below**, each of which now distinguishes this calendar-only port from the **complete Jolpica adapter, which remains unimplemented** along with ADR 0022 amendment A7, every other Jolpica resource, G1 and the OpenF1 path. |
| 1.7 | 2026-09-22 | **Phase 9B: a dormant Jolpica `season-circuits` port exists** (Implementation Plan §14.0.17). `src/providers/jolpica/` now also holds a fixture-tested port for the `season-circuits` coordinated resource: one `GET /ergast/f1/{season}/circuits/?limit=100` through the hardened boundary, strict envelope and pagination decoding, and every `circuitId` resolved through the curated season-qualified mapping, with the canonical identity, name and descriptive facts taken from the curated circuit registry - never from `circuitName`, `Location` or coordinates, which are not decoded at all. **§8.7 M8 stays open and unexplained**: no rule was invented for it. The port applies the existing ADR 0022 D10 rule - every provider row must resolve and no row is dropped from an otherwise accepted resource - so a 24th row without a curated mapping fails the whole resource as `mapping-failure`, and the resource is never filtered against the calendar. **It is dormant** exactly like the calendar port: absent from the runtime composition and the Worker entry point's import closure, not registered, not selectable through `PROVIDER_MODE` (still exactly `mock` and `none`), and invoked by no production coordinator; the dry-run Worker bundle is byte-identical. **No provider request was made for this change**, so the request history in §0.3, §8.1 and §8.8 is unchanged, and GridView software has never fetched circuit data. This supersedes the "only a `season-calendar` port" statements in §8.8.1, §10.1, §11.4, §11.5 and §15.1 below, which now name both ports; the earlier dated rows are left unrewritten as the historical record. **The complete Jolpica adapter remains unimplemented** - participants, event schedules, classifications and standings - as do ADR 0022 amendment A7, G1 and the OpenF1 path. |
| 1.8 | 2026-09-23 | **Phase 9B: season-participation semantics decided, not implemented** ([ADR 0026](../adr/0026-season-participation-semantics-and-derivation.md)). `/{season}/drivers/?limit=100` and `/{season}/constructors/?limit=100` define the complete identity universe: every row must resolve through a curated mapping or the identity resource fails, and the 31 recorded 2026 driver identities remain identities even if some never race. They never create participation. A `DriverSeasonEntry` is derived by season assembly **only** from selected, classified race-result rows - never from standings, qualifying, sprint, practice, the calendar or a clock - so no second result request and no participants schedule is introduced. The §8.4 reading of the 31 rows as "mid-season churn" is left as recorded but is **unverified**: the same pass recorded 22 driver-standings rows at round 11. The §11.2 weekly participants budget line must be reconciled with this ownership before runtime wiring. **No provider request was made** and no evidence was captured, so §0.3, §8.1 and §8.8 are unchanged. No port, assembly change, relation or mapping exists for it; `antonelli` and the three OpenF1 acknowledgements are unchanged, and G1, G5, G9 and G-l remain open. |
| 1.9 | 2026-09-23 | **Phase 9B: the 2026 constructor identity dataset is complete; drivers are not** (§8.9). One separately authorised public `GET` of `https://api.jolpi.ca/ergast/f1/2026/constructors/?limit=100` at 2026-09-23T18:33:16Z returned HTTP 200 with 11 of 11 rows (SHA-256 `bbf4c76a4d5ad9e519e26e73af9641fcee7cd97942185866d5c30f82ab2c988e`). The raw response is not committed. A curator approved a mapping for every observed `constructorId`. `audi` continues the stable `sauber` identity, whose current canonical name and short name are now `Audi` by curator decision (Domain Model §6.3 naming layers; the 2026 entrant name stays season-scoped), and no `audi` identity exists. `rb` maps to the curator-authored `racing-bulls` and is never an ID. `aston-martin`, `cadillac`, `haas`, `racing-bulls` and `williams` are new identity-only rows. The constructor registry holds **11** identities, the season-2026 dataset **62 exact mappings**, **66 approved evidence identities** and **four acknowledgements**. The OpenF1 `Cadillac` and `Racing Bulls` acknowledgements stay unmapped with the corrected reason `no-approved-provider-mapping`. **Driver identity coverage remains incomplete**, participant identities as a whole are not complete, and no drivers, constructors or participants port exists. The two Jolpica ports remain dormant, and the ADR 0026 implementation prerequisites remain open. `PROVIDER_MODE` still admits exactly `mock` and `none`, no live provider mode has been enabled, nothing was deployed, no cutover occurred, and no licensing conclusion changes. G1, G5, G9 and G-l remain open. |
| 1.11 | 2026-09-24 | **Phase 9B: a dormant Jolpica `season-participants` port exists** (Implementation Plan §14.0.21; §10.1). It makes two sequential requests, `/{season}/drivers/?limit=100` then `/{season}/constructors/?limit=100`, and returns the canonical drivers and constructors, one constructor season entry per constructor, and no driver entry. [ADR 0023 amendment A1](../adr/0023-multi-source-provider-coordination.md#amendment-a1---ordered-attempts-and-interrupted-executions) lets one outcome report every request it made. It is fixture-tested only, has never contacted Jolpica, is registered nowhere and is absent from every Worker bundle. This supersedes the "only two dormant ports" statements in §8.8.1, §10.1, §11.4, §11.5 and §15.1. The earlier dated rows and the §8.9 and §8.10 records are left unrewritten. Participation spans, race-result derivation, publication and G1, G5, G9 and G-l remain open. |
| 1.10 | 2026-09-23 | **Phase 9B: the 2026 driver identity dataset is complete** (§8.10). The driver response of the same separately authorised capture, `GET https://api.jolpi.ca/ergast/f1/2026/drivers/?limit=100` at 2026-09-23T18:33:12Z, returned HTTP 200 with 32 of 32 rows (SHA-256 `2af29a2ae8fe8d3c1f2774d708fa9f8594ff27be69e0b2ce70b1d0513a4f0743`). The raw response is not committed. A curator approved a mapping for every observed `driverId`, with curator-authored canonical IDs built from the complete recorded given and family name (`antonelli` maps to `andrea-kimi-antonelli`) and display names that keep their diacritics. 25 identity-only rows were added, nine of them from name-only provider rows, and no provider descriptive field was imported. `max-verstappen` and `lando-norris` lost their unreliable `permanentNumber`. The driver registry holds **33** identities, the season-2026 dataset **93 exact mappings**, **96 approved evidence identities** and **three acknowledgements**, all OpenF1: `driver_number` `12` stays unmapped with the reason `no-approved-provider-mapping`. No participants port exists, the two Jolpica ports remain dormant, and the ADR 0026 implementation prerequisites remain open. `PROVIDER_MODE` still admits exactly `mock` and `none`, no live provider mode has been enabled, nothing was deployed, no cutover occurred, and no licensing conclusion changes. G1, G5, G9 and G-l remain open. |
| 1.12 | 2026-09-26 | **Phase 9B: the 2026 rounds 1-14 race results are observed, and a dormant Jolpica race-results port exists** (§8.11; Implementation Plan §14.0.22; §10.1). A separately authorised capture on 2026-09-24 made 14 requests, `GET https://api.jolpi.ca/ergast/f1/2026/{round}/results/?limit=100` for rounds 1-14. Every one returned HTTP 200 with one race and 22 rows, 308 rows in all, naming 23 drivers and 11 constructors, and every identity maps. The raw responses are not committed. Their SHA-256 values and the curator decisions C-1 to C-9 are recorded in [ADR 0023 amendment A2](../adr/0023-multi-source-provider-coordination.md#amendment-a2---jolpica-race-result-normalization). Non-starters are listed (seven rows), which answers ADR 0026 D3. The `liam-lawson` change at round 12 makes ADR 0026 D12 item 1 a real blocker. The port answers the race `session-classification` only, with one request, and returns one `final` `RaceResult` per round. It produces no span or season entry and derives no `hasResults`. It is fixture-tested only, was not used to contact Jolpica, is registered nowhere and is absent from every Worker bundle. This supersedes the "three dormant ports" statements in §8.8.1, §10.1, §11.4, §11.5 and §15.1. Span derivation, A7, publication and G1, G5, G9 and G-l stay open. |
| 1.14 | 2026-09-27 | **Phase 9B: the 2026 driver and constructor standings are observed, and a dormant Jolpica standings port exists** (§8.12; Implementation Plan §14.0.28; §10.1). Two separately authorised requests captured both tables after round 15; every identity maps. The curator decisions S-1 to S-13 are recorded in [ADR 0023 amendment A3](../adr/0023-multi-source-provider-coordination.md#amendment-a3---jolpica-standings-normalization). A driver listing two constructors gets `constructorId: null`; `provisional: false` is curator policy, not provider evidence. Round coherence with the selected classifications and empty-table replacement remain open activation questions. No provider was contacted during implementation, and `PROVIDER_MODE` still admits exactly `mock` and `none`. |
| 1.13 | 2026-09-26 | **Phase 9B: season assembly derives `hasResults` (ADR 0022 amendment A7).** No provider-evaluation conclusion changes. The dormant coordination path now sets each event's `hasResults` from its selected `final` or `provisional` race classifications (Implementation Plan §14.0.25). No provider was contacted, no evidence was captured and `PROVIDER_MODE` still admits exactly `mock` and `none`. |
| 1.15 | 2026-09-27 | **Phase 9B: the §10.4.1 state machine and the event-aware planner are implemented as pure, dormant policy** (Implementation Plan §14.0.31; [ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md) C2 note). They are not connected to any runtime, and no provider or Cloudflare resource was contacted. Owner decisions O-3, O-4, O-5(a) and O-7 (a planning target only) are recorded. O-3 raises the modelled Jolpica cost of a race check from 3 requests to `6 + k + d` (§11.1 note). The weekly eight-slot sweep of §10.4.1 is subsumed by full-backfill publication runs. `PROVIDER_MODE` still admits exactly `mock` and `none`, and G5 and G9 are not complete. |
| 1.16 | 2026-09-28 | **Phase 9B: the minimum Jolpica attribution surfaces exist** (§7.6.2 note; Implementation Plan §14.0.32). A repository-owned, per-source record (`content/attribution/data-sources.json`, version `data-sources-v1`) credits Jolpica F1 with a link to the project, its terms, CC BY-NC-SA 4.0 and its link, the modification notice, a non-endorsement notice and Jolpica's warranty-disclaimer notice; the Flutter Acknowledgements screen renders it and the OpenAPI `info` carries the equivalent notice, replacing the "GridView-owned snapshots" wording and the blanket "Proprietary" licence label (§7.6.4). Jolpica is recorded as **dormant**, so neither surface claims that provider data is served. OpenF1 is not credited, because no OpenF1 adapter exists; its entry is added with its adapter. Jolpica's `TERMS.md` was re-read on 2026-09-28 and is unchanged since 27 August 2025. **No Jolpica API request was made**, and no provider or Cloudflare resource was contacted. This prepares the surfaces only: it is not a legal conclusion about commercial use, it does not complete the §15.3 licence-compliance sweep, and it does not authorize staging activation. Owner decision **O-9** still requires an explicit activation decision. |
| 1.17 | 2026-09-28 | **Phase 9B: standings round coherence is implemented, dormant** ([ADR 0023 A3.5](../adr/0023-multi-source-provider-coordination.md#a35---standings-publication-rules) item 1; Implementation Plan §14.0.33). No provider-evaluation conclusion changes. §8.12 keeps its dated account and gains a note; §10.1's standings note now states that the port carries the round internally, that round coherence is decided, and that the port is bundled but constructed in no committed configuration and has made no provider request. The read-only staging predecessor gate is not implemented and still blocks staging activation. The empty pre-season response is unobserved. No provider or Cloudflare resource was contacted. |
| 1.18 | 2026-10-07 | **Phase 9B: gap M8 is identified, and the off-calendar circuit is proposed for curation** (§8.13; Implementation Plan §14.0.48). The first owner-authorised frozen-APK capture (22 `GET`s, 2026-10-07) recorded `https://api.jolpi.ca/ergast/f1/2026/circuits/?limit=100` for the first time: **24 circuit-resource rows against 23 calendar races**. The 24th row is `jeddah` (Jeddah Corniche Circuit, Saudi Arabia), which no 2026 round uses. Because it had no curated mapping, the whole `season-circuits` resource failed and the offline generator withheld the season (ADR 0022 D10). A canonical identity `jeddah-corniche` and the exact mapping are proposed for curator review, as a circuit only, with no event, round or season entry. ADR 0022 D10 is unchanged, and the 2026 dataset version is reissued as `2026.10.07.1` (O-14). **No additional provider request was made.** |
| 1.19 | 2026-10-13 | **Phase 9B: Jolpica F1 is credited `active`, for operator-run batches only** (§7.6.2 note; Implementation Plan §14.0.52; [ADR 0021 A1](../adr/0021-hardened-provider-boundary-and-durable-object-rate-limiter.md#amendment-a1---the-operator-run-jolpica-capture), [ADR 0023 A4](../adr/0023-multi-source-provider-coordination.md#amendment-a4---operator-run-season-batches)). `data-sources-v2` changes only Jolpica's status, `dormant` to `active` (O-9, DP-7). The app and API wording say no Worker retrieves Jolpica data automatically and never claim that any is shown; a release carries it only when its content manifest's `attributionVersion` is the record's version. No provider-evaluation conclusion changes; nothing was captured, deployed or submitted. |
| 1.20 | 2026-11-03 | **Jolpica F1 is credited `automatic`: GridView may retrieve its data on a schedule** (§7.6.2 note; Implementation Plan §14.0.62; [ADR 0028](../adr/0028-automatic-end-to-end-season-updates.md)). The owner approved describing GridView's automatic retrieval of Jolpica data accurately while keeping the source attribution. **This supersedes the batches-only wording of 1.19 (2026-10-13).** `data-sources-v3` changes only Jolpica's status, `active` to `automatic`; the credit, links, licence and notices are unchanged. The app and API wording now say that where automatic updates are enabled a GridView Worker requests the data on an hourly schedule within Jolpica F1's published rate limits and publishes it only after validation and the publication guard, that batches remain possible, and that the data is not live. **This is a wording decision, not a legal clearance:** no provider-evaluation or licensing conclusion changes, nothing beyond the evidence already recorded here is relied on, and Jolpica was not contacted. Nothing was deployed. |

---

## 0. What this document does and does not claim

### 0.1 The basis GridView relies on

GridView relies on the **public Creative Commons Attribution-NonCommercial-ShareAlike
4.0 International licence (CC BY-NC-SA 4.0)** that OpenF1 and Jolpica F1 each
publish for their data. That standardised public licence is a grant made in
advance to everyone who complies with it. **For uses that stay inside its scope,
the licence is the permission**, and GridView does not need a separate reply from
either project before proceeding.

This is a **product risk decision and a licence interpretation**. It is not a
legal certification.

### 0.2 What is explicitly not claimed

| Not claimed |
|---|
| That OpenF1, Jolpica, Formula 1, the FIA, Formula One Management, Formula One Licensing B.V. or any other rights holder has **approved, endorsed or reviewed** GridView |
| That any lawyer has reviewed or certified this analysis |
| That GridView **owns** the source data |
| That the licence grants rights the providers **do not themselves possess** — a licensor can only license what it holds |
| That GridView has **Formula 1 competition-data clearance** |
| That Formula 1 names, marks or logos are licensed to GridView — CC BY-NC-SA 4.0 §2(b) expressly does not license trademark rights |
| That no dispute, objection or enforcement action can ever occur |

No provider is described as officially approving GridView anywhere in this
document or in the product.

### 0.3 What has not happened

Producing this document did not send any message, submit any form, create any
account, start any trial, purchase any plan, accept any bespoke terms, request or
handle any API key, or call any authenticated endpoint. **No inquiry has been
sent to either project.** No production adapter exists and none is authorised
here.

A small number of **unauthenticated public `GET` requests** — roughly 25 — was
made on 2026-08-19 under the authorisation recorded in §8.1, solely to validate
the data mapping. **One further unauthenticated `GET`**, separately authorised,
was made on 2026-09-19 to record the 2026 calendar's event locators (§8.8). No
credential, cookie or token was used; no paid or live endpoint was touched; no
image was downloaded; no response was retained inside the repository. None of
these requests was made by GridView's software: the Worker, its hardened
provider client and its rate limiter have made no provider request.

### 0.4 Why silence is not the question

Earlier versions of this document treated a written reply from each project as a
blocking gate, and therefore had to reason about what silence would mean.

That framing is withdrawn. **GridView is not treating silence as permission —
it is relying on a published licence that was granted in advance.** Whether
either project replies to an optional clarification message changes nothing
about the licence already published. The question of how long to wait for a
reply no longer arises, and no waiting period appears anywhere in this
documentation.

---

## 1. Scope

### 1.1 In scope

- Reading the governing GridView documentation and the existing Edge API
  provider abstraction.
- Researching current public provider documentation, pricing and terms.
- A minimal unauthenticated feasibility check against public endpoints.
- Classifying each intended use against published evidence.
- Designing, on paper, a dual-source synchronisation policy.
- Estimating GridView's expected upstream request volume.
- Recommending candidates for **written legal inquiry**.
- Drafting, but not sending, those inquiries.

### 1.2 Out of scope

- Any purchase, account, trial, credential, sponsorship or provider contact.
- Any production provider adapter, provider DTO, mapping or authentication code.
- Any change to Worker configuration, secrets, routes, cron schedules or
  environment variables.
- Any media, image, headshot or logo acquisition or publication.
- Self-hosting of either project (contingency only, §12.5).

---

## 2. Product constraints

These constraints are **non-negotiable inputs** to the evaluation. They were
recorded after version 0.1 and they are what supersede its recommendation.

| # | Constraint |
|---|---|
| C1 | **Provider budget for v1 is EUR 0.** No paid data plan, no sponsorship tier, no supporter tier. |
| C2 | GridView **remains free** for as long as it relies on non-commercial data sources. |
| C3 | **No monetisation of any kind**: no advertising, no in-app purchases, no paid subscriptions, no affiliate links, no sponsorship, no other direct revenue. |
| C4 | Any future monetisation requires **either** explicit written commercial permission from every affected provider, **or** migration to a provider whose licence permits it. Monetisation reopens the provider decision entirely. |
| C5 | GridView **does not need live telemetry or live timing** during a session. |
| C6 | Freshness objective for **provisional** session results, points and standings: **30-60 minutes after a session ends**. |
| C7 | Freshness objective for **reconciled / final** data: **within 24 hours**, subject to provider availability. |
| C8 | **Reliability and replaceability matter more** than obtaining updates during a session. |

### 2.1 Two clarifications that must not be misread

**C6 and C7 are GridView objectives, not provider guarantees.** Neither OpenF1
nor Jolpica publishes a service-level agreement, an uptime commitment or a
correctness guarantee, and both explicitly disclaim them. The 30-60 minute and
24-hour figures are targets GridView aims at and must degrade gracefully from.
They must never be described, in documentation or in the product, as an SLA, a
guarantee, or a provider commitment.

**C3 is what makes the licence usable, and it is now a binding obligation, not
a preference.** CC BY-NC-SA 4.0 permits use only for NonCommercial purposes,
defined in §1 of the legal code as *"not primarily intended for or directed
towards commercial advantage or monetary compensation"*. C1-C3 are therefore not
merely product choices — while these sources are in use they are **licence
compliance requirements**, enumerated in §7.6.1. Breaching them would put
GridView outside the licence, not merely outside its own plan.

**Advertising is not being removed by this decision.** It was already absent
from v1 before this pass: [ADR 0018](../adr/0018-advertising-not-retained-for-v1.md)
records that GridView ships with no advertising SDK, no consent SDK, no ad unit
and no ad request, and the repository confirms it. C3 restates and hardens an
existing state; **it is not the removal of an implemented advertising SDK,
because none exists.**

**C3 alone does not discharge the other licence obligations.** Being
unmonetised satisfies the NonCommercial term. Attribution (§7.6.2), ShareAlike
(§7.6.3), the no-additional-restrictions rule (§7.6.4) and the excluded-material
rule (§7.6.5) are separate, independent obligations that must each be met.

---

## 3. Intended architecture being assessed

The licence analysis in this document is about **this specific architecture**,
not about "using an F1 API" in the abstract. §7.5 states exactly which acts
GridView performs and maps each to the licence provision that permits it.

```text
                        Cloudflare (server side)
  OpenF1   --(1a)-->                                     no credential is
  Jolpica  --(1b)-->  GridView sync job  --(2)-->  KV    used or held by
                      (Cron Trigger)                |    either adapter
                                                   (3)
                                                    v
                                    GridView public API (/v1/...)
                                                    |
                                                   (4)
                                                    v
                                    GridView Android app (Google Play, free)
```

1. **Scheduled, server-side fetch only, after the session has ended.**
   - (1a) **OpenF1** supplies *provisional* post-session data, fetched only
     after its free historical window opens.
   - (1b) **Jolpica** supplies *complete metadata, historical coverage and
     reconciled final results*.
   - Neither project is ever called from the mobile application.
2. **Validate, normalize, map.** Responses are validated, normalized into
   GridView's own domain model, and mapped from provider identifiers to
   GridView's own stable public identifiers
   ([`GridView_Backend_Scheme.md`](GridView_Backend_Scheme.md) §8). No provider
   DTO reaches the public contract.
3. **Serve normalized snapshots.** The public GridView API serves stored,
   normalized snapshots. Public read traffic performs **zero** upstream requests
   ([`GridView_Backend_Scheme.md`](GridView_Backend_Scheme.md) §14.2, enforced
   by the test `public reads consume no provider quota`).
4. **Publicly distributed app.** The Android client is intended for public
   distribution on Google Play, free of charge, with no monetisation (C1-C3).

Additional properties material to the assessment:

| Property | Statement |
|---|---|
| Credentials | Neither candidate requires authentication for the access GridView needs. No API key would exist, therefore none can be shipped, logged or leaked. |
| Upstream volume | Independent of the number of app users or app requests. Driven only by the session calendar. |
| Live data | **Never fetched.** GridView does not call OpenF1 inside its live window, and neither project is used for live timing or telemetry. |
| Monetisation | None, now or while these sources are used (C1-C4). |
| Historical retention | Snapshots are versioned and retained. Permitted under CC BY-NC-SA 4.0 §2(a)(1) and §4(a), subject to the obligations in §7.6. |
| Provider images and logos | **Not used.** Both projects expose media URLs pointing at third-party hosts; none is treated as cleared. See §7.4 and §7.6.5. |
| Attribution | **Mandatory.** Displayed in-app and in the public API documentation, per §7.6.2. |
| Open-sourcing | GridView may later publish adapter code. The ShareAlike boundary is analysed in §7.6.3. |
| Automated tests | Continue to use the mock provider and small derived fixtures. The mock provider is preserved permanently. |

This architecture is **not** private API consumption. The intended public Google
Play distribution and the redistribution of normalized data through GridView's
own public API mean GridView is **Sharing**, and potentially **Adapting**,
licensed database material within the meaning of the licence. §7.5 classifies it
that way deliberately, and the obligations in §7.6 follow from that
classification rather than from a weaker one.

---

## 4. Current Phase 9 requirements

Extracted from
[`GridView_Implementation_Plan.md`](GridView_Implementation_Plan.md) §14 and
[`GridView_Backend_Scheme.md`](GridView_Backend_Scheme.md) §3, §7, §14-§18.

### 4.1 Legal gate

The gate as originally written assumed a negotiated commercial provider. Each
item is retained and mapped to how it is now satisfied.

| # | Requirement | Source | How it is satisfied |
|---|---|---|---|
| L1 | Provider contract confirmed | Plan §14.2 | **No contract exists and none is sought.** The public CC BY-NC-SA 4.0 licence is the grant. §7.3 records what it permits; §14 records what that does and does not give GridView. |
| L2 | The intended mobile-app use is permitted | Scheme §3.2 | §7.5, mapped act by act to licence provisions |
| L3 | Whether advertising changes the applicable rights | Scheme §3.2 | Yes, decisively — §7.6.1. Any monetisation leaves the NonCommercial scope and must reopen the provider decision **before** implementation. |
| L4 | Caching of normalized data is permitted | Plan §14.2, Scheme §3.2 | §7.5 acts 2-4, under §2(a)(1) and §4(a) |
| L5 | Redistribution terms for GridView's own public API | Plan §14.2, Scheme §3.2 | §7.5 acts 8-9, under §2(a)(1) Share and §4(a), conditioned by §7.6.2 and §7.6.3 |
| L6 | Historical snapshot retention is permitted | Scheme §3.2 | §7.5 act 7 |
| L7 | Attribution requirements | Plan §14.2, Scheme §3.2 | §7.6.2, mandatory |
| L8 | Image and logo exclusions | Plan §14.2, Scheme §3.2 | §7.4 and §7.6.5, mandatory |
| L9 | Approval recorded in project documentation | Plan §14.2 | This document and [ADR 0019](../adr/0019-formula-one-provider-legal-gate.md). **What is recorded is a licence-compliance decision, not a provider approval.** |

**L1 has no counterparty.** There is no subscription, no commercial agreement
and no signature. The public licence is a standing grant to everyone who
complies with it, which is materially different from a contract: there is no
negotiated obligation running in GridView's favour, and no counterparty
commitment to service, accuracy or continuity. §14.1 records that plainly.

### 4.2 Technical and operational requirements

| # | Requirement | Source |
|---|---|---|
| T1 | Quota and rate-limit capture | Scheme §16 |
| T2 | Provider failure preserves the previous snapshot | Plan §14.8, Scheme §18.1 |
| T3 | Public traffic remains independent of provider request volume | Plan §14.5, Scheme §14.2 |
| T4 | No provider DTO leaks into the GridView public contract | Plan §14.8, Scheme §7.1 |
| T5 | The mock provider is preserved for automated tests | Plan §14.6 |
| T6 | All v1 resources supplied reliably | Plan §14.8 |
| T7 | Provider IDs must not become GridView public IDs | Scheme §7.2, §8.1 |
| T8 | Reserve quota for manual recovery; alert on quota thresholds | Scheme §16.1 |

**T1 is not satisfiable as written by either candidate.** Neither exposes
quota headers (§8.6). Daily and per-minute limits must be modelled locally from
published limits rather than read from responses.

### 4.3 Product reconciliation

[`GridView_Implementation_Plan.md`](GridView_Implementation_Plan.md) §14.2
requires confirming **"ad-supported use"**, and
[`GridView_Backend_Scheme.md`](GridView_Backend_Scheme.md) §2, §3.1 and §7.3
assess candidates against an **"ad-supported GridView release"**. Those
statements predate [ADR 0018](../adr/0018-advertising-not-retained-for-v1.md)
and are now doubly stale: v1 has no advertising, and under C3 v1 has no
monetisation of any kind.

**Reconciled position.** The gate is assessed against a free, unmonetised,
publicly distributed application that redistributes normalized data through its
own public API. The §14.2 wording is read as *"confirm the intended use, which
for v1 is free and unmonetised, and separately establish whether any future
monetisation would change the answer."*

---

## 5. Evidence method

### 5.1 What counts as the grant

The grant GridView relies on is a **published public licence**, read from its
official text. Every permission claimed in §7.5 cites the specific provision of
the CC BY-NC-SA 4.0 legal code that provides it, and every obligation in §7.6
cites the provision that imposes it.

Sources are the **official Creative Commons deed, legal code and FAQ**, plus each
project's own published licence identification and terms. No secondary legal
summary, blog, comparison site or search-result snippet is used for any claim in
this document.

### 5.2 What still does not count as a grant

The shift to a public-licence basis narrows what needs asking. It does not
loosen what counts as evidence. None of the following is treated as permission
for anything:

- a free public API; an endpoint that responds; a request that succeeds; the
  absence of authentication; a paid tier existing; a free tier existing;
- an open-source **code** repository or a permissive **code** licence.

The last point is worth stating plainly because it is a tempting and specific
error. **An open-source server implementation grants rights to the code, not to
the data it serves.** Jolpica demonstrates the separation in its own repository:
Apache-2.0 code, CC BY-NC-SA 4.0 data. Code licence and data licence are treated
as separate questions throughout.

### 5.3 The limit of the licence itself

A licensor can only license rights it actually holds. CC BY-NC-SA 4.0 §2(a)(1)
grants only the *Licensed Rights* — the copyright and similar rights the licensor
has authority to grant — and §2(b) confirms that trademark and patent rights are
not licensed, and that publicity, privacy and personality rights may still limit
use. **A CC licence on a Formula 1 dataset therefore cannot, and does not,
deliver Formula 1 competition-data or trademark clearance.** That residual gap is
recorded in §14.1 and accepted knowingly; it is not argued away.

### 5.4 Recording tensions rather than resolving them conveniently

Where official sources are in tension, the tension is recorded, GridView's
working interpretation is stated as an interpretation, and its limits are
labelled. §7.1.1 is the worked example.

---

## 6. Candidates

| Provider | Role | Licensing basis | Evidence status |
|---|---|---|---|
| **OpenF1** | **Provisional fast source** — post-session results, points and championship state, fetched after its free historical window opens | Its published CC BY-NC-SA 4.0 licence (§7.1) | Primary sources retrieved; feasibility-checked |
| **Jolpica F1** | **Complete and reconciled source** — season metadata, calendar, drivers, constructors, circuits, historical coverage, reconciliation and final results | Its published CC BY-NC-SA 4.0 licence (§7.2) | Primary sources retrieved; feasibility-checked |
| Sportmonks | **Rejected for v1 — budget only** (§6.1) | n/a | Primary sources retrieved in v0.1; retained as evidence |
| API-Sports | **Unselected** — free availability, terms and redistribution permission all unverified (§6.2) | n/a | Official sources unreachable |

### 6.1 Sportmonks: rejected for v1, on budget grounds only

Sportmonks was the preferred inquiry candidate in version 0.1. It is rejected
for v1 because its lowest published Formula 1 tier is EUR 69-79 per month
(§9.4), which conflicts irreconcilably with C1 (budget EUR 0).

**This is not a finding that Sportmonks is technically or legally unsuitable.**
The opposite is closer to true, and the record should be preserved accurately:

- Its terms are the only ones among the four that **affirmatively permit
  commercial use** and state that "distribution, transfer, and storage" of the
  data is allowed.
- Its media position — logos and photos are the copyright of their owners and
  the customer must arrange proof of intellectual property and attribute them —
  already matches GridView's own documented assumption.
- Its data coverage includes driver and constructor standings, sessions and
  classifications.

Its one decisive legal ambiguity (permitted distribution versus prohibited
resale) and its pricing conflict were never resolved, because it was never
contacted.

**Sportmonks is therefore the natural first candidate to revisit if C1 or C3 is
ever relaxed** — for example if monetisation is reconsidered under C4. That is
recorded rather than discarded.

### 6.2 API-Sports: still unselected and still unverified

Every official API-Sports host returned **HTTP 403** to every retrieval method
available on 2026-08-19: `api-sports.io` (root, `/terms`, `/pricing`,
`/documentation/formula-1/v1`, `/sports/formula-1`),
`www.api-football.com/pricing`, `dashboard.api-football.com` and
`v1.formula-1.api-sports.io`. The responses are bot mitigation, not
authentication; nothing was logged into and no credential was presented.

Consequently **no API-Sports statement is asserted anywhere in this document**,
including any statement about whether a free tier exists, what it permits, or
whether redistribution is allowed. It stays unselected until someone reads the
terms and pricing in an ordinary browser.

**This also invalidates the repository's existing API-Sports claims as
evidence.** [`GridView_Backend_Scheme.md`](GridView_Backend_Scheme.md) §3.1
asserts six specific things about API-Sports terms and §7.2 asserts six
technical properties. None carries a source URL or an access date and none could
be verified. They are **unverified legacy assertions**, not findings, and are
flagged as such in the Backend Scheme itself.

---

## 7. Licensing basis and compliance

Both proposed sources publish their data under the **same** public licence:
**Creative Commons Attribution-NonCommercial-ShareAlike 4.0 International
(CC BY-NC-SA 4.0)**. That licence is the basis GridView relies on. This section
records each project's published position, what the licence permits and
requires, exactly which acts GridView performs, and the obligations that follow.

### 7.1 OpenF1 — official position

Recorded from OpenF1's own site on 2026-08-19 (source S1, §13).

| Point | Recorded position |
|---|---|
| Cost of historical access | **Free.** The Community tier is "Free / forever". |
| Authentication | **None required** for historical access. |
| Licence | Identified on the site as **"Licensed under CC BY-NC-SA 4.0"**. |
| Free tier label | **"Community \| Historical data \| Personal use \| Free / forever"** |
| Stated intended uses | *"OpenF1 is intended for educational purposes, personal learning projects, research, and non-commercial fan engagement."* |
| Live window | *"Data is considered live from 30 minutes before a session starts until 30 minutes after it ends. Outside of this window, data is classified as historical and is free to access."* |
| Other use cases | *"For other use cases, please contact us to discuss appropriate licensing and ensure compliance with all applicable rights."* |
| Independence | *"OpenF1 is an unofficial, community-operated project…It is not associated, affiliated, endorsed, or sponsored by Formula One World Championship Limited, Formula One Management, Formula One Licensing B.V., or any of their subsidiaries."* |
| Ownership | *"The project does not claim ownership of Formula 1 data, trademarks, or broadcasts, and does not attempt to compete with or substitute official Formula 1 products or licensed data services."* |

**GridView will not use the paid live feed.** Historical data is free **only**
outside the defined live window, and every GridView fetch is scheduled outside
it (§10.2). The Sponsor tier buys live access, which C5 says GridView does not
need.

**OpenF1's disclaimers are not Formula 1 rights clearance.** A project stating
that it does not claim ownership of Formula 1 data is telling the truth about the
limit of what it can license. It does not supply the missing clearance to anyone
downstream. See §14.1.

#### 7.1.1 The "personal use" / "non-commercial fan engagement" tension

There is a genuine wording tension in OpenF1's published material, and it is
recorded rather than smoothed over:

- The **free tier label** reads **"Personal use"**. Read strictly, "personal"
  could suggest use by an individual for themselves.
- The **FAQ** describes intended uses as *"educational purposes, personal
  learning projects, research, and **non-commercial fan engagement**"*. "Fan
  engagement" is inherently plural — it describes engaging fans, not one person
  studying alone — and it is qualified by "non-commercial", not by "private".
- The **licence identified for the data** is CC BY-NC-SA 4.0, whose operative
  restriction is **NonCommercial**, defined in §1 of the legal code as *"not
  primarily intended for or directed towards commercial advantage or monetary
  compensation"*. That licence contains no "personal use only" or "private use
  only" term at all.

**The product owner's interpretation.** A free, unmonetised, publicly
distributed fan application falls within *non-commercial fan engagement*, and
therefore within the NonCommercial term of the licence that governs the data.
The tier label is read as shorthand for the non-commercial tier, in contrast to
the paid live tier, rather than as a narrower separate condition — an
interpretation supported by the licence being the thing actually applied to the
data.

**The limits of that interpretation, stated plainly.** This is GridView's
reading. It is:

- **not** a judicial determination;
- **not** a provider-specific determination — OpenF1 has not been asked and has
  not answered;
- **not** legal advice;
- a reading that could be disputed, in which case §14.2's reassessment trigger
  applies.

If certainty on this specific point is later wanted, Appendix A is an optional
clarification template. It is **not** a prerequisite for Phase 9B.

### 7.2 Jolpica F1 — official position

Recorded verbatim from `TERMS.md` (last updated 27 August 2025) and the
rate-limit guide on 2026-08-19 (sources S5, S6, §13).

| Point | Recorded position |
|---|---|
| Openness | *"The jolpica-f1 API is free and open for public use."* |
| Cost and scope | *"The API is freely available for **non-commercial use**."* |
| Licence | *"The data is licensed under Creative Commons Attribution-NonCommercial-ShareAlike 4.0 International (CC BY-NC-SA 4.0)."* |
| Commercial use | *"For commercial usage, please contact us via `admin@jolpi.ca`"* |
| Fair use and limits | Rate limits apply and must be respected: burst 4 requests/second, sustained 500 requests/hour unauthenticated, HTTP 429 on breach. Abuse "may result in temporary or permanent blocking", possibly without notice. Limits are stated to be subject to change and **expected to decrease**. |
| Operation | *"volunteer-run, donation-supported"* |
| Guarantees | *"we **do not guarantee** uptime, availability, or correctness of the data"*; use is *"entirely at your own risk"*. |
| Changes | *"We reserve the right to change these terms."* |
| Identification | A custom `User-Agent` identifying the application and version is **required**. |

GridView's use is unmonetised (C1-C3), so the commercial-contact route in
Jolpica's terms is not the applicable path today. **If monetisation is ever
contemplated, that route becomes mandatory before implementation** (§7.6.1).

Jolpica's terms are explicitly changeable and its limits explicitly expected to
fall. Both are accepted risks (§14.2) with monitoring as the mitigation
(§12.3 S10, §14.3).

### 7.3 CC BY-NC-SA 4.0 — what it permits and what it requires

Read from the official Creative Commons deed, legal code and FAQ on 2026-08-19
(sources S15, S16, S17, §13). Section numbers are those of the legal code.

#### 7.3.1 Permissions

| # | Permission | Provision |
|---|---|---|
| P1 | Reproduce and Share the licensed material, in whole or in part, **for NonCommercial purposes only** | §2(a)(1)(A) |
| P2 | Produce, reproduce and Share **Adapted Material**, for NonCommercial purposes only | §2(a)(1)(B) |
| P3 | The licence covers **applicable sui generis database rights** as well as copyright and similar rights | §1 definitions, §2(a)(1), §4 |
| P4 | Where sui generis database rights apply: **extract, reuse, reproduce and Share all or a substantial portion of the contents of the database**, for NonCommercial purposes only | §4(a) |

"NonCommercial" is defined in §1 as *"not primarily intended for or directed
towards commercial advantage or monetary compensation."*

#### 7.3.2 Conditions

| # | Condition | Provision |
|---|---|---|
| O1 | **Attribution** when licensed material is Shared. §3(a)(1)(A) requires retaining, **if supplied by the Licensor**: (i) identification of the creator(s) and any others designated to receive attribution, in any reasonable manner requested; (ii) a copyright notice; (iii) a notice referring to the licence; (iv) a notice referring to the disclaimer of warranties; (v) a URI or hyperlink to the licensed material, to the extent reasonably practicable | §3(a)(1)(A) |
| O1a | **Removal on request** — if the Licensor asks, the §3(a)(1)(A) information must be removed to the extent reasonably practicable | §3(a)(3) |
| O2 | **Identify modifications** — *"indicate if You modified the Licensed Material and retain an indication of any previous modifications"* | §3(a)(1)(B) |
| O3 | **ShareAlike** — Adapted Material that is Shared must carry *"a Creative Commons license with the same License Elements, this version or later, or a BY-NC-SA Compatible License"* | §3(b)(1) |
| O4 | **No additional restrictions** — *"You may not offer or impose any additional or different terms or conditions on, or apply any Effective Technological Measures to, the Licensed Material if doing so restricts exercise of the Licensed Rights"* by recipients | §2(a)(5)(C) |
| O5 | **Attribution also applies to database sharing** — §3(a) must be complied with when Sharing all or a substantial portion of database contents | §4(c) |

#### 7.3.3 The database-adaptation boundary

§4(b) is the provision that determines how far ShareAlike reaches when the
licensed material is a database:

> if You include all or a substantial portion of the database contents in a
> database in which You have Sui Generis Database Rights, then the database in
> which You have Sui Generis Database Rights (**but not its individual
> contents**) is Adapted Material.

The parenthesis is doing real work: the **derived database** is Adapted Material
and therefore carries ShareAlike; the **individual contents** are not made
Adapted Material by that act. §4 also states it *"supplements and does not
replace"* obligations arising from other Copyright and Similar Rights, so where
both apply, both apply.

#### 7.3.4 Limits of the grant

| # | Limit | Provision |
|---|---|---|
| N1 | The licence grants **only** the copyright and similar rights the **licensor has authority to grant** | §2(a)(1), definition of Licensed Rights |
| N2 | **Patent and trademark rights are not licensed** | §2(b)(2) |
| N3 | Publicity, privacy and personality rights are **not licensed** — but the Licensor does give a **limited waiver of its own** such rights | §2(b)(1), Deed "Notices" |
| N3a | That waiver reaches **only rights held by the Licensor**, and only *"to the limited extent necessary to allow You to exercise the Licensed Rights, but not otherwise"*. **Third-party publicity and personality rights — a driver's, for instance — are untouched by it.** | §2(b)(1) |
| N4 | Moral rights, such as the right of integrity, are not licensed — subject to the same limited Licensor waiver as N3a | §2(b)(1) |
| N5 | **No warranty of any kind**, including as to title or accuracy, unless separately given | §5, Deed "Notices" |

N1 and N2 are the reason this document never claims Formula 1 clearance. The
official deed itself carries the warning that *"other rights such as publicity,
privacy, or moral rights may limit how you use the material."*

N3a is worth separating from N3 rather than collapsing the two. The licence is
not silent on personality rights: it contains a real, if narrow, waiver. But
that waiver is bounded twice over — to rights **the Licensor holds**, and to the
extent **necessary to exercise the licensed rights**. Neither OpenF1 nor Jolpica
holds the personality rights of Formula 1 drivers, so nothing in §2(b)(1)
reaches them. The residual exposure recorded in §14.1 is therefore about
**third-party** rights, and the Licensor's limited waiver neither creates nor
reduces it.

### 7.4 Media: nothing from either source is cleared

Both projects expose URLs that look like usable media and are not.

| Field | Source | Host | Treatment |
|---|---|---|---|
| `headshot_url` on `drivers` | OpenF1 | `media.formula1.com` | **Never fetched, never stored, never displayed.** |
| `circuit_image` on `meetings` | OpenF1 | `media.formula1.com` | Same. |
| `country_flag` on `meetings` | OpenF1 | `media.formula1.com` | Same. |
| `circuit_info_url` on `meetings` | OpenF1 | `api.multiviewer.app` | Third-party API, not a GridView dependency. Not used. |
| `url` on drivers, constructors, circuits, races | Jolpica | `en.wikipedia.org` | Article links, not media. Not treated as image rights; not fetched. |

A media URL being reachable through a data API establishes nothing about the
right to redistribute the image, and CC BY-NC-SA 4.0 §2(b)(2) confirms trademark
rights are not licensed in any case. GridView's media continues to follow its
own separate rights and publication process
([`GridView_Media.md`](GridView_Media.md)). **No media was downloaded during any
pass.** The binding exclusion list is §7.6.5.

### 7.5 The exact permitted GridView use

Each act GridView performs, with the licence provision relied on.

| # | Act | Provision relied on |
|---|---|---|
| 1 | **Fetch permitted historical data** — OpenF1 only outside its live window; Jolpica within its published rate limits | P1, P4 |
| 2 | **Cache provider responses** server-side | P1, P4 (reproduce) |
| 3 | **Extract the required fields** from responses | P4 (extract) |
| 4 | **Transform and normalize** identifiers and structures into GridView's own model | P2, P4 (reuse) |
| 5 | **Combine data from OpenF1 and Jolpica** into a single normalized model | P2, P4; both sources are under the same licence and version, so no incompatibility arises (§7.6.3) |
| 6 | **Calculate internal derived state** where necessary (for example provisional-versus-reconciled state, freshness, materialisation) | P2 |
| 7 | **Retain historical snapshots** of past seasons | P1, P4 (reproduce) |
| 8 | **Expose normalized read-only data to the Android app** | P1, P2, P4 (Share) |
| 9 | **Expose that data through GridView's public API** | P1, P2, P4 (Share) |
| 10 | **Preserve last-known-good snapshots** during provider failure | P1 (reproduce), plus §10.6 |

#### 7.5.1 Classification

Acts 8, 9 and 10 mean GridView is **Sharing** licensed material publicly, and
acts 4, 5 and 6 mean the result is very likely **Adapted Material** and a
derived database within §4(b).

**This is deliberately classified as sharing and potentially adapting licensed
database material — not as private API consumption.** The stricter
classification is chosen on purpose: it is the one that triggers attribution
(O1, O5), modification-indication (O2) and ShareAlike (O3), and building to the
stricter reading is safer than building to a weaker one and being wrong.

Nothing in this section supports a statement like "GridView can do anything with
the data". Every act above is permitted **only** for NonCommercial purposes and
**only** subject to every obligation in §7.6.

### 7.6 Mandatory compliance obligations

These are **not optional and not aspirational**. They are Phase 9B
implementation requirements and public-release requirements. Failing any of them
puts GridView outside the licence it relies on.

#### 7.6.1 Non-commercial operation

While OpenF1 or Jolpica data is in use, GridView must have:

| # | Prohibited |
|---|---|
| 1 | Advertising |
| 2 | In-app purchases |
| 3 | Paid subscriptions |
| 4 | Affiliate income |
| 5 | Sponsorship |
| 6 | Sale of data or of API access |
| 7 | Any indirect monetisation designed around the provider data |

Item 7 is included so the rule cannot be met on a technicality: monetising
something built around the licensed data, rather than the data itself, is still
directed towards commercial advantage.

[ADR 0018](../adr/0018-advertising-not-retained-for-v1.md) already records that
advertising is absent. **This is not the removal of an implemented advertising
SDK — none exists.** The obligation is to keep it that way.

**Any future monetisation must reopen the provider decision before
implementation**, not after. Under Jolpica's terms that means the
`admin@jolpi.ca` route; under OpenF1's it means its stated contact route for
other use cases; and it would supersede
[ADR 0019](../adr/0019-formula-one-provider-legal-gate.md).

#### 7.6.2 Attribution

Required by O1, O2 and O5. GridView must provide a **clear attribution surface
reachable from the application**, expected to carry:

| # | Element |
|---|---|
| 1 | **OpenF1** named as a data source |
| 2 | **Jolpica F1** named as a data source |
| 3 | A link to each project |
| 4 | A link to **CC BY-NC-SA 4.0** (`https://creativecommons.org/licenses/by-nc-sa/4.0/`) |
| 5 | Notice that **GridView transforms, normalizes and combines** the data — this is the O2 modification indication, and it must not be omitted |
| 6 | Notice that **GridView is unofficial and not affiliated with Formula 1, the FIA or related entities** |

**The public API documentation must carry equivalent attribution and licence
information**, because the API is itself a Sharing surface (§7.5 act 9).

Attribution must be **per source**, not merged into one generic credit: each
licensor is separately entitled to attribution.

**The six elements above are a floor, not a ceiling.** §3(a)(1)(A) is
*conditional*: whatever the Licensor actually supplies with the material must be
retained. Elements 1-4 cover the parts GridView knows are supplied today, but a
compliant implementation must also:

| # | Conditional duty | Provision |
|---|---|---|
| 7 | Retain any **copyright notice** either project supplies | §3(a)(1)(A)(ii) |
| 8 | Retain any **notice referring to the disclaimer of warranties** either project supplies | §3(a)(1)(A)(iv) |
| 9 | Retain **creator identification** in any reasonable manner the Licensor requests, including a designated pseudonym or additional parties designated to receive attribution | §3(a)(1)(A)(i) |
| 10 | Retain a **URI or hyperlink to the licensed material** to the extent reasonably practicable | §3(a)(1)(A)(v) |
| 11 | **Remove** any §3(a)(1)(A) information if the Licensor requests it, to the extent reasonably practicable | §3(a)(3) |

**Phase 9B must implement the attribution surface so these are possible, not
merely so the six known elements render.** Concretely, that means attribution
content is **data, not hard-coded strings**: a per-source record that can carry a
copyright notice, a warranty-disclaimer notice and a requested creator
designation if one appears, and from which an entry can be removed under duty 11.
An implementation that hard-codes six literals cannot satisfy §3(a)(1)(A) if
either project later ships a notice, and cannot satisfy §3(a)(3) at all.

Duty 11 is easy to overlook because it runs the other way from the rest: it is an
obligation to **stop** displaying something on request.

Whether a stable machine-readable attribution or data-sources endpoint is
appropriate is a **Phase 9B determination**. It is deliberately not added in this
documentation-only pass.

> **Implemented on 2026-09-28 as the minimum surfaces, for Jolpica F1 only**
> (Implementation Plan §14.0.32). The per-source record is
> `content/attribution/data-sources.json` (schema
> `content/schemas/data-source-attribution.schema.json`), and it carries fields
> for duties 7-9 so a supplied notice needs no code change; duty 11 is a removal
> of the entry under a new version. Duty 8 is met with Jolpica's own disclaimer
> from its `TERMS.md` §3 (re-read 2026-09-28, last updated 27 August 2025,
> SHA-256 `2c196c2e…7ffdda`); Jolpica supplies no copyright notice or creator
> designation today. The app renders elements 2-6 for Jolpica, and element 1
> (OpenF1) is deliberately absent while no OpenF1 adapter exists. The public API
> documentation carries the equivalent notice in the OpenAPI `info.description`.
> The record's `version` identifies its exact content and is the value intended
> for `SeasonSnapshotMetadata.attributionVersion`; nothing publishes it yet. No
> machine-readable attribution endpoint was added. The source is recorded as
> **dormant**, and moving it to `active` belongs to the explicit activation
> decision (O-9), which this work does not take.
>
> **Note 2026-10-13 (v1.19).** O-9 is taken for the operator-run batch path:
> `data-sources-v2` records Jolpica F1 as `active`, its status alone changed.
> `active` (accepted by the owner on 2026-10-13) means data from it is eligible
> to reach GridView only through operator-run, reviewed batches, not that the
> served release contains any ([ADR 0023 A4](../adr/0023-multi-source-provider-coordination.md#amendment-a4---operator-run-season-batches)),
> never through a Worker request. Because a Worker that can accept a batch
> bundles the `active` record before the first batch exists, neither surface
> claims that Jolpica data is shown. The record's `version` is now what a
> batch release publishes as `attributionVersion`, and the API notice names it
> as the per-release signal. Element 1 (OpenF1) stays absent.
>
> **Note 2026-11-03 (v1.20), superseding the batches-only meaning above for
> Jolpica F1.** The owner approved describing GridView's automatic retrieval
> accurately while retaining the source attribution. `data-sources-v3`
> records Jolpica F1 as `automatic`, its status alone changed: a GridView
> Worker may request the data itself, on a schedule, and publish it without
> an operator once it passes validation and the publication guard; where no
> Worker does so, an operator-run batch remains the path (a Worker that
> retrieves automatically refuses batches). Elements 2-6 and duties 7-11 are
> unchanged. Both surfaces still claim neither live data nor that Jolpica
> data is shown, because the record is bundled before an environment's first
> automatic publication and in environments that publish batches only. The
> per-release `attributionVersion` stays the signal. This is a wording
> decision; it is not a legal clearance and rests on no evidence beyond what
> this document records.

#### 7.6.3 ShareAlike

The intended separation, following §4(b) (§7.3.3):

| Artefact | Treatment |
|---|---|
| **GridView Flutter application source code** | Separate from the licensed sporting dataset. The current interpretation is that unrelated application code does **not** become CC BY-NC-SA licensed merely because it processes licensed data. |
| **GridView Worker / backend source code** | As above. |
| **Adapted provider data** | ShareAlike applies. |
| **The normalized database material** derived from provider databases | ShareAlike applies where §4(b) makes the derived database Adapted Material. |
| **Publicly redistributed derived datasets** | ShareAlike applies. |
| **Per-source attribution** | Retained individually for OpenF1 and Jolpica in all of the above. |

**Combining the two sources creates no licence incompatibility**: both are
CC BY-NC-SA 4.0, the same licence elements at the same version, which §3(b)(1)
accommodates directly.

**The boundary is not asserted as settled law.** Exactly where the line falls
between application code, database structure and individual facts is a genuinely
contested area, and this document makes **no absolute legal claim** about it.
§4(b)'s "but not its individual contents" is the anchor for the interpretation
above, not a guarantee that every reading agrees.

What follows from that uncertainty is an engineering obligation:
**preserve the boundary technically** so that whichever way the line is drawn,
the artefacts are already separable. Concretely — provider-derived data stays out
of application source; normalized data lives in snapshots and the database, not
baked into code; adapters are isolated; and the public DTO contract stays
provider-neutral. The boundary is documented here for the final licence-
compliance review before public release (§15.3).

#### 7.6.4 No additional restrictions

Required by O4. GridView's API documentation and terms **must not**:

- claim exclusive ownership of provider-derived data;
- prohibit reuse that CC BY-NC-SA 4.0 permits;
- impose terms that restrict recipients from exercising the licensed rights.

**Operational controls remain permitted and are distinct from the licence.**
Rate limiting, abuse prevention, bot mitigation, caching rules and
service-security controls protect GridView's own infrastructure. They govern
*access to GridView's service*; they are not, and must not be presented as,
restrictions on the *downstream licence* applying to the data. GridView's
published terms must keep those two things visibly separate.

#### 7.6.5 Excluded material

GridView must not obtain from these providers, nor imply permission for:

| # | Excluded |
|---|---|
| 1 | Team logos |
| 2 | Formula 1 logos |
| 3 | Driver photographs or headshots |
| 4 | Audio |
| 5 | Radio recordings |
| 6 | Broadcasts |
| 7 | Protected artwork |
| 8 | Official branding |
| 9 | Live telemetry |
| 10 | Any indication that GridView is official or endorsed |

Items 1-8 are outside what a CC licence on a dataset can convey, and §2(b)(2)
confirms trademark rights are not licensed. Item 9 is excluded by C5 and by
OpenF1's live-window terms. Item 10 is a statement GridView must never make in
any surface, and §7.6.2 element 6 requires the opposite statement.

### 7.7 Summary of the position

| Question | Position |
|---|---|
| What permits GridView's use? | The public CC BY-NC-SA 4.0 licence published by each project. |
| Is a per-project reply required first? | **No.** It is an optional clarification, never a gate. |
| Is GridView's use non-commercial? | Yes, as long as §7.6.1 holds — and §7.6.1 is binding, not aspirational. |
| Does the licence cover the database, not just prose? | Yes — §4 covers sui generis database rights explicitly. |
| Does ShareAlike reach GridView's app and backend code? | On the current interpretation, no. On the derived **database** and publicly shared derived datasets, yes. The boundary is not asserted as settled and is preserved technically. |
| Does any of this clear Formula 1 competition-data or trademark rights? | **No.** §2(b)(2) and N1 make that impossible, and §14.1 records it as accepted residual risk. |
| Has any provider approved GridView? | **No, and none has been asked.** |

---

## 8. Feasibility check

### 8.1 Authorisation and restrictions observed

A small number of public `GET` requests was explicitly authorised solely to
validate the proposed mapping. Every restriction was observed:

| Restriction | Compliance |
|---|---|
| No account, login, token, key, cookie or authenticated endpoint | No credential of any kind existed or was sent. |
| No paid or live OpenF1 endpoints | Only free historical endpoints were called. |
| No requests during an active live-session window | The target session ended **2026-07-26T15:00:00Z**, 24 days before the check at 2026-08-19T18:12Z — far outside the 30-minute live window. The 2026 season was in its summer break; no session was live. |
| Respect documented public rate limits | Requests were issued sequentially, roughly 25 in total across both projects, against limits of 3/s and 30/min (OpenF1) and 4/s burst and 500/hour (Jolpica). |
| No images, headshots or logos downloaded or retained | None was requested. |
| Raw responses kept outside the repository | Stored only in the session scratchpad; nothing was committed. |
| No personal identifiers or machine-specific paths in documentation | None appears below. |
| Stop if authentication, payment or permission is indicated | No such response was received; every call returned HTTP 200. |

One further request, separately authorised on 2026-09-19 under the same
restrictions, is recorded in §8.8.

### 8.2 Target event

The latest safely completed session was selected programmatically as the most
recent session whose end time was more than 30 minutes in the past:

| Field | Value |
|---|---|
| Event | Hungarian Grand Prix 2026 |
| OpenF1 `meeting_key` | 1291 |
| OpenF1 `session_key` | 11342 (Race) |
| Jolpica season / round | 2026 / 11 |
| Session end | 2026-07-26T15:00:00+00:00 |

### 8.3 OpenF1 — what it can supply

| Requirement | Result | Endpoint and evidence |
|---|---|---|
| Meeting identity | **Yes** | `/v1/meetings` — `meeting_key`, `meeting_name`, `meeting_official_name`, `location`, `country_*`, `circuit_key`, `circuit_short_name`, `circuit_type`, `gmt_offset`, `date_start`, `date_end`, `year`, `is_cancelled` |
| Session identity | **Yes** | `/v1/sessions` — `session_key`, `session_type`, `session_name`, `date_start`, `date_end`, `meeting_key`, `circuit_key`, `gmt_offset`, `year`, `is_cancelled`. 131 sessions returned for 2026, of which 10 carry `is_cancelled = true`. |
| Drivers | **Yes, with gaps** | `/v1/drivers` — 22 rows for the session. Carries `driver_number`, `full_name`, `first_name`, `last_name`, `name_acronym`, `broadcast_name`, `team_name`, `team_colour`. **No stable driver ID and no stable team ID.** `country_code` was `null` on every row and is documented as deprecated, to be removed at the end of the 2026 season. |
| Session classification / results | **Yes** | `/v1/session_result` — 22 rows carrying `position`, `driver_number`, `number_of_laps`, `points`, `dnf`, `dns`, `dsq`, `duration`, `gap_to_leader`. Disqualification, retirement and non-start are represented as explicit booleans. |
| Driver championship state | **Yes (beta)** | `/v1/championship_drivers` — 22 rows carrying `position_start`, `position_current`, `points_start`, `points_current`. Documented as **beta** and **only available for race sessions**. |
| Team championship state | **Yes (beta)** | `/v1/championship_teams` — 11 rows, same shape keyed by `team_name`. Documented as **beta** and **only available for race sessions**. |
| Stable identifiers for reconciliation | **Partial** | `meeting_key` and `session_key` are stable integers. Driver identity is `driver_number` only. **Team identity is a display string.** |
| Update timestamps | **No** | No `updated_at` field on any payload, and no `Last-Modified`, `ETag` or `Cache-Control` response header (§8.6). Reconciliation must use GridView's own fetch time. |

### 8.4 Jolpica — what it can supply

| Requirement | Result | Endpoint and evidence |
|---|---|---|
| Season and calendar | **Yes** | `/2026/races/` — 23 races, `MRData.total` 23. Each race carries `season`, `round`, `raceName`, `Circuit` with `Location` (lat, long, locality, country), `date`, UTC `time`, and optional `FirstPractice`, `SecondPractice`, `ThirdPractice`, `Qualifying`, `Sprint`, `SprintQualifying`. |
| Sprint weekends | **Yes** | Round 2 (Chinese Grand Prix) carries `Sprint` and `SprintQualifying` and omits `SecondPractice`/`ThirdPractice`, correctly modelling the sprint format. |
| Race results | **Yes** | `/2026/11/results/` — 22 rows with `position`, `positionText`, `points`, `grid`, `laps`, `status`, `Time.millis`, `FastestLap`, plus full `Driver` and `Constructor` objects. |
| Retirement / DSQ representation | **Yes** | Non-numeric `positionText` distinguishes classification outcomes; the Hungarian GP returned three `R` (Retired) entries with matching `status`. |
| Sprint results | **Yes** | `/2026/2/sprint/` — 22 rows in the same shape as race results, with sprint points. |
| Driver standings | **Yes** | `/2026/driverstandings/` — 22 rows at `round` 11 with `position`, `positionText`, `points`, `wins`, full `Driver`, and the driver's `Constructors`. |
| Constructor standings | **Yes** | `/2026/constructorstandings/` — 11 rows at `round` 11 with `position`, `points`, `wins`, full `Constructor`. |
| Drivers | **Yes** | `/2026/drivers/` — **31 rows** for 2026, against 22 on the grid at any one race. Strong evidence of substantial mid-season driver churn, which the season-scoped endpoint captures. |
| Constructors | **Yes** | `/2026/constructors/` — 11 rows with `constructorId`, `name`, `nationality`. |
| Circuits | **Yes** | `/2026/circuits/` — 24 rows with `circuitId`, `circuitName` and `Location`. Note 24 circuits against 23 races; the discrepancy is unexplained and is listed as a mapping check in §8.7. **Status 2026-09-22 (v1.7):** still unexplained; the dormant `season-circuits` port resolves every returned row through the curated mapping and fails closed on an unmapped one (§8.7 M8). **Status 2026-10-07 (v1.18):** identified. The 24th row is `jeddah`, a circuit no 2026 round uses (§8.13). |
| Stable identifiers | **Yes** | Lower-case string slugs: `driverId` (`norris`, `antonelli`), `constructorId` (`mclaren`, `mercedes`), `circuitId` (`hungaroring`, `albert_park`). These are the natural anchor for GridView's own IDs. |
| Update timestamps | **No** | Ergast-compatible payloads carry none. `Last-Modified` equals `Date` on every response, so it reports generation time, not data-change time (§8.6). |
| Recoverability | **Yes** | Database dumps are published; the free non-commercial tier is available 14 days after upload with no authentication (§12.4). |

> **Note 2026-09-23 (v1.8).** The table above is the 2026-08-19 observation and
> is left as recorded. Under
> [ADR 0026](../adr/0026-season-participation-semantics-and-derivation.md) the
> 31 `/2026/drivers/` rows are treated as the season's **identity universe**,
> not as a count of race participants. Whether any extra row ever raced is
> **unverified**: this same pass recorded 22 `driverstandings` rows at round 11,
> and no response was preserved. The "strong evidence of substantial mid-season
> driver churn" reading is therefore an interpretation awaiting evidence.
> Participation spans come only from selected race classifications.

### 8.5 Cross-source agreement — the decisive result

The two sources were compared on the same event. This is the evidence that the
dual-source model is viable at all.

| Comparison | Result |
|---|---|
| **Race winner** | OpenF1 `session_result` position 1: `driver_number` 1, `points` 25, `number_of_laps` 70, `duration` 5996.18 s. Jolpica results position 1: Norris, `points` "25", `laps` "70", `Time.millis` "5996180". **5996.18 s = 5 996 180 ms — exact agreement.** |
| **Driver championship** | OpenF1 `championship_drivers` leader: `driver_number` 12, `points_current` 219, `position_current` 1. Jolpica `driverstandings` leader: Antonelli, `permanentNumber` "12", `points` "219", `position` "1". **Exact agreement.** |
| **Driver join, all 22 entries** | Joining `driver_number` to `permanentNumber` and comparing championship points: **22 / 22 matched exactly.** |
| **Constructor championship** | OpenF1 `championship_teams` leader: `Mercedes`, `points_current` 379. Jolpica `constructorstandings` leader: Mercedes, `points` "379". **Exact agreement.** |
| **Constructor join by name string** | **Only 7 / 11 matched.** |

**The constructor name mismatch is the single most important technical finding
of this check:**

| OpenF1 `team_name` | Jolpica `Constructor.name` |
|---|---|
| Alpine | Alpine F1 Team |
| Cadillac | Cadillac F1 Team |
| Racing Bulls | RB F1 Team |
| Red Bull Racing | Red Bull |

Four of eleven constructors are named differently by the two sources. **A
curated constructor mapping registry is therefore mandatory, not optional** —
which is exactly what
[`GridView_Backend_Scheme.md`](GridView_Backend_Scheme.md) §8.1 already
requires, and which §8.1 also requires to *fail validation* rather than silently
invent an identifier when an unknown entity appears.

### 8.6 Response headers — neither source supports conditional or quota-aware fetching

| Header | OpenF1 | Jolpica |
|---|---|---|
| `ETag` | absent | absent |
| `Last-Modified` | absent | present, but equal to `Date` — generation time, not data-change time |
| `Cache-Control` | absent | `max-age=600` |
| Rate-limit headers (`X-RateLimit-*` or equivalent) | **absent** | **absent** |
| `Retry-After` | not observed (no 429 encountered) | documented behaviour is HTTP 429; header not observed |

Consequences:

1. **Conditional requests are not available.** GridView cannot use `If-None-Match`
   or a meaningful `If-Modified-Since` against either source, so every
   reconciliation check is a full fetch. The request model in §11 assumes this.
2. **`QuotaState` cannot be populated from responses, and its *windows* do not
   match either source** (T1). The existing type carries daily and per-minute
   limits only (`services/edge-api/src/storage/types.ts`), which is the shape of
   the superseded metered provider. **OpenF1 publishes per-second and
   per-minute; Jolpica publishes per-second and per-hour.** So Jolpica's
   500-per-hour allowance and both burst limits have nowhere to live, and the
   §16.1 warning thresholds cannot track them. Phase 9B must model **per-source
   windows** rather than carry the old shape forward, and drive the thresholds
   from GridView's own counters. Recorded as gap G-k.
3. Jolpica's `max-age=600` means a repeat request inside ten minutes may be
   served from cache, so polling faster than that gains nothing.

### 8.7 Mapping gaps, beta dependencies and derived logic required

| # | Gap | Consequence |
|---|---|---|
| M1 | **Constructor identity differs between sources** (§8.5) | Curated mapping registry required before any adapter can reconcile. |
| M2 | **OpenF1 has no stable driver or team identifier** | Driver joins must go through `driver_number`, scoped to a season. Numbers are reassigned between seasons and the champion's `#1` is a per-season choice, so the number is not a cross-season key. Jolpica's `driverId` slug is the only durable anchor. |
| M3 | **Both championship endpoints are beta** and documented as available for race sessions only | GridView's standings freshness path depends on a beta interface. Whether they populate for **sprint** sessions is `unverified`; OpenF1 types a sprint as `session_type = "Race"`, which makes it plausible but unconfirmed. |
| M4 | **OpenF1 conflates sprint and race in `session_type`** | `session_type` takes only `Practice`, `Qualifying`, `Race`. Sprint appears as `session_name = "Sprint"` with `session_type = "Race"`, and sprint qualifying as `session_name = "Sprint Qualifying"` with `session_type = "Qualifying"`. Derived logic on `session_name` is required to populate GridView's session type, which the local schema keys on (`UNIQUE(race_results gp + sessionType)`). |
| M5 | **OpenF1 sessions include pre-season testing** | `session_name` values include `Day 1`, `Day 2`, `Day 3`. These must be filtered out of the Grand Prix calendar. |
| M6 | **No update timestamps anywhere** (§8.6) | Provenance must record GridView's own fetch time; "has this changed?" can only be answered by content comparison. |
| M7 | **OpenF1 `country_code` on drivers is deprecated and was null** | Documented for removal at the end of the 2026 season. Must not be depended on. |
| M8 | **Jolpica `/2026/circuits/` returned 24 for 23 races** | Unexplained. Must be reconciled against the calendar rather than assumed one-to-one. **Status 2026-09-22 (v1.7): still open and unexplained.** The dormant `season-circuits` port assumes no row count and does not filter against the calendar: under ADR 0022 D10 every returned row must resolve through a curated mapping, so an extra row with none fails the whole resource as `mapping-failure` until a reviewed mapping lands on separately authorized evidence. Whether every calendar circuit is present remains the season preflight's `event-circuit` relation (ADR 0023). The identity of the 24th row is recorded nowhere in this repository. **Status 2026-10-07 (v1.18): identified, and proposed for curation (§8.13).** The circuit resource has **24 rows** and the calendar **23 races**: the extra row is `jeddah`, which no 2026 round uses. It is curated as a circuit identity (`jeddah-corniche`) with no event, round or season entry. The rule is unchanged: any other unmapped row still fails the whole resource. |
| M9 | **Jolpica `/last` and `/next` are date-derived** | A public issue records `/current/last` returning the previous round on a Sunday evening after a race, reported and later fixed. Explicit `season/round` addressing should be preferred over `last`/`next`. |
| M10 | **Jolpica pagination** | `limit` defaults to 30 and caps at 100. **The 31-driver season result exceeds the default and is silently truncated without an explicit `limit`; the 23-race calendar does not.** An earlier draft said both did, which was wrong. Season-scoped queries should still pass `limit` explicitly — a calendar can grow past 30 and the cost of being explicit is nil — but only the participant endpoints are known to need it today. |
| M11 | **Whether OpenF1 revises `date_end` after an overrun is `unverified`** | A red-flagged or delayed session actually ends later, which moves the live-window boundary. Anchoring on the scheduled end alone would place a request inside the paid live window. Because the revision behaviour is unverified, the detect-and-re-anchor backstop (§10.2 rule 4) **cannot be relied on to notice the overrun**. The operative control is therefore §10.2 rule 3: fetch only from a justified upper bound, otherwise **skip the provisional fetch** and wait for reconciliation. Both are Phase 9B requirements. |

**No adapter was implemented.** These are recorded as Phase 9B requirements.

### 8.8 2026 calendar observation and the curated event dataset (2026-09-19)

One further public `GET` was **separately and explicitly authorised on
2026-09-19**, solely to collect evidence for the curated Grand Prix event
dataset. It is recorded here because [ADR 0022](../adr/0022-curated-provider-identifier-mappings.md#a4---evidence-and-review-are-at-least-as-strict-as-existing-mappings)
amendment A4 requires every event mapping's evidence to point inside this
repository. It was a one-off request from a developer machine, **not** a request
by GridView's Worker, its hardened provider HTTP client or its rate limiter:
GridView's application code has still made no provider request. No other
request, to Jolpica or to OpenF1, accompanied it.

| Field | Value |
|---|---|
| Provider | Jolpica F1 |
| Endpoint | `https://api.jolpi.ca/ergast/f1/2026/races/?limit=100` |
| Method | One unauthenticated `GET`. No credential, cookie or token; no redirect followed; no retry |
| Request window (UTC) | Started `2026-09-19T19:38:14.947Z`, completed `2026-09-19T19:38:15.183Z`; response `Date` `2026-09-19T19:38:15Z` |
| Status | HTTP 200, `application/json` |
| Count | `limit` 100, `offset` 0, `total` 23; 23 race objects returned, so the declared and returned counts agree |
| Body | 14 295 bytes; SHA-256 `87dd8cad5d33eb67f97aa46de7d024715135b9429707de99f8966c498c8e0bed` over the exact bytes received |
| Freshness | Served from Jolpica's CDN cache (`cf-cache-status: HIT`, `Age: 135`), so it reflects Jolpica's state when that response was generated |
| Structural checks | Strict UTF-8 JSON; every race carries `season` "2026"; rounds unique, contiguous 1-23 and ascending; no `raceName` or `circuitId` has edge whitespace; every complete tuple unique; no `circuitId` hosts two events |
| Raw capture | Held by the operator **outside the repository and not committed**, like the §8.1 responses. This section is the repository-owned record; the hash above lets a reviewer holding the capture confirm it is the one summarised here |

**Licence and attribution** ([ADR 0019](../adr/0019-formula-one-provider-legal-gate.md),
§7.2, §7.6.2, §7.6.3). The `round`, `raceName` and `circuitId` values below are
**Jolpica F1** data (`https://github.com/jolpica/jolpica-f1`, §13 S5, S8, S10),
licensed under **CC BY-NC-SA 4.0**
(`https://creativecommons.org/licenses/by-nc-sa/4.0/`). GridView records those
three fields of each race, verbatim, and pairs each tuple with its own curated
`eventSlug`; that pairing is GridView's modification. For the five circuits
mapped below, and only for those five, this section additionally reproduces the
observed `Circuit.circuitName` and `Circuit.Location` (`locality`, `country`,
`lat`, `long`), verbatim, under the same attribution and licence, solely as
corroboration for the curator's choice of canonical circuit. No other response
content is reproduced. ShareAlike applies to this recorded data as
§7.6.3 describes. The locators are internal ([ADR 0022](../adr/0022-curated-provider-identifier-mappings.md)
D10) and are published nowhere.

**Official corroboration.** The official Formula 1 2026 calendar,
`https://www.formula1.com/en/racing/2026`, **accessed 2026-09-19**, lists the
same 23 rounds in the same order. It is used only to corroborate each event's
identity. It is not a licensed data source, nothing from it is committed beyond
the location labels in the table below, and no Formula 1 name or mark is
licensed to GridView (§0.2).

**Curator decisions, approved 2026-09-19.** Every `eventSlug` below is an
explicit curator decision recorded in the reviewed change that added it, as
ADR 0022 amendment A1 requires. None was derived by software from a `raceName`:

- **Round 7** is the distinct Barcelona-Catalunya event and uses
  `barcelona-grand-prix`.
- **Round 14** is the Madrid event, which retains the official Spanish Grand
  Prix identity and uses `spanish-grand-prix`.
- **Round 16** retains the Bahrain Grand Prix identity despite its 2026
  relocation to Sepang. The circuit belongs to the season's provider locator,
  not to the identity.
  - *Note 2026-12-19 (ADR 0033 D6):* the identity decision stands, but the
    published name was wrong.
    - The registry's reviewer label "Bahrain Grand Prix" was published as
      `GrandPrix.name`.
    - The displayed name now comes from a manually curated, season-scoped
      display name, expected to be "Bahrain Grand Prix in Malaysia".
    - `eventSlug` and the edition ID are unchanged.
- **Round 20** uses the official contemporary event identity
  `sao-paulo-grand-prix`, although Jolpica exposes `Brazilian Grand Prix`.
- **Eight slugs that already appeared in mocks, contract fixtures or tests** -
  `australian-grand-prix`, `japanese-grand-prix`, `monaco-grand-prix`,
  `british-grand-prix`, `belgian-grand-prix`, `hungarian-grand-prix`,
  `dutch-grand-prix` and `italian-grand-prix` - are adopted explicitly here.
  Their earlier appearance was not the approval, and the mock rounds they
  carried were never evidence.
- `french-grand-prix`, `mystery-grand-prix` and `test-grand-prix` are synthetic
  test identities and are **not** canonical.

Each mapping's locator is the exact observed tuple; its season is the season of
the file it lives in, never a field of the record.

| Round | Exact `raceName` | Exact `circuitId` | Curated `eventSlug` | Official calendar, 2026-09-19 |
|---|---|---|---|---|
| 1 | `Australian Grand Prix` | `albert_park` | `australian-grand-prix` | Round 1, Australia |
| 2 | `Chinese Grand Prix` | `shanghai` | `chinese-grand-prix` | Round 2, China |
| 3 | `Japanese Grand Prix` | `suzuka` | `japanese-grand-prix` | Round 3, Japan |
| 4 | `Miami Grand Prix` | `miami` | `miami-grand-prix` | Round 4, Miami |
| 5 | `Canadian Grand Prix` | `villeneuve` | `canadian-grand-prix` | Round 5, Canada |
| 6 | `Monaco Grand Prix` | `monaco` | `monaco-grand-prix` | Round 6, Monaco |
| 7 | `Barcelona Grand Prix` | `catalunya` | `barcelona-grand-prix` | Round 7, Barcelona-Catalunya |
| 8 | `Austrian Grand Prix` | `red_bull_ring` | `austrian-grand-prix` | Round 8, Austria |
| 9 | `British Grand Prix` | `silverstone` | `british-grand-prix` | Round 9, Great Britain |
| 10 | `Belgian Grand Prix` | `spa` | `belgian-grand-prix` | Round 10, Belgium |
| 11 | `Hungarian Grand Prix` | `hungaroring` | `hungarian-grand-prix` | Round 11, Hungary |
| 12 | `Dutch Grand Prix` | `zandvoort` | `dutch-grand-prix` | Round 12, Netherlands |
| 13 | `Italian Grand Prix` | `monza` | `italian-grand-prix` | Round 13, Italy |
| 14 | `Spanish Grand Prix` | `madring` | `spanish-grand-prix` | Round 14, Spain |
| 15 | `Azerbaijan Grand Prix` | `baku` | `azerbaijan-grand-prix` | Round 15, Azerbaijan |
| 16 | `Bahrain Grand Prix in Malaysia` | `sepang` | `bahrain-grand-prix` | Round 16, Bahrain (held in Malaysia) |
| 17 | `Singapore Grand Prix` | `marina_bay` | `singapore-grand-prix` | Round 17, Singapore |
| 18 | `United States Grand Prix` | `americas` | `united-states-grand-prix` | Round 18, United States |
| 19 | `Mexico City Grand Prix` | `rodriguez` | `mexico-city-grand-prix` | Round 19, Mexico |
| 20 | `Brazilian Grand Prix` | `interlagos` | `sao-paulo-grand-prix` | Round 20, Brazil (São Paulo) |
| 21 | `Las Vegas Grand Prix` | `vegas` | `las-vegas-grand-prix` | Round 21, Las Vegas |
| 22 | `Qatar Grand Prix` | `losail` | `qatar-grand-prix` | Round 22, Qatar |
| 23 | `Abu Dhabi Grand Prix` | `yas_marina` | `abu-dhabi-grand-prix` | Round 23, Abu Dhabi |

All 23 identities are in `content/registries/events.development.json`, and all
23 locators are mapped in `content/seasons/2026/provider-mappings.development.json`
and recorded in `content/seasons/2026/provider-evidence.development.json`. A
test reconstructs this table from those files and fails if either side drifts.

#### 8.8.1 Circuit evidence for the 23 season-2026 circuits

Each race in the same response carries a `Circuit` object, so the single
response recorded at the top of §8.8 supplies all 23 observed `circuitId`s.
Every one of them now has a canonical GridView circuit identity, a reviewed
mapping and an evidence-corpus entry, reached in two recorded passes: **five
mapping-only decisions on 2026-09-19**, where the canonical identity already
existed, and **seventeen curated identities approved on 2026-09-20**, where it
did not. An event mapping never implies a circuit ([ADR 0022](../adr/0022-curated-provider-identifier-mappings.md)
amendment A3), so every row here is its own curated mapping and its own entry in
the evidence corpus. The provider value is never the identity: `spa` maps to
`spa-francorchamps` precisely because the two strings differ and neither may be
derived from the other.

##### The five mapped on 2026-09-19 (mapping decisions only)

Five of the 23 observed `circuitId`s name a venue for which a canonical GridView
circuit identity **already existed** in `content/registries/circuits.mock.json`,
so each pair below was a **mapping decision only**: no circuit identity was
created, renamed or removed for any of them.

| Round | Exact `circuitId` | Observed `circuitName` | Observed locality, country | Observed `lat`, `long` | Canonical GridView circuit |
|---|---|---|---|---|---|
| 3 | `suzuka` | `Suzuka Circuit` | `Suzuka`, `Japan` | `34.8431`, `136.541` | `suzuka` |
| 6 | `monaco` | `Circuit de Monaco` | `Monte Carlo`, `Monaco` | `43.7347`, `7.42056` | `monaco` |
| 9 | `silverstone` | `Silverstone Circuit` | `Silverstone`, `UK` | `52.0786`, `-1.01694` | `silverstone` |
| 10 | `spa` | `Circuit de Spa-Francorchamps` | `Spa`, `Belgium` | `50.4372`, `5.97139` | `spa-francorchamps` |
| 13 | `monza` | `Autodromo Nazionale di Monza` | `Monza`, `Italy` | `45.6156`, `9.28111` | `monza` |

**How each row was corroborated, including where the two sides differ.** The
curated registry's own physical facts are illustrative development data, so they
corroborate an identity choice; they are not a second source and they were not
amended to match. Coordinates agree to four decimal places for `monaco`, `spa`
and `monza`, and exactly for `suzuka`. Four differences are recorded rather than
reconciled, and none of them is a conflict of identity:

- `suzuka` - observed `Suzuka Circuit` against the registry's
  `Suzuka International Racing Course`: the same venue under its short and full
  names.
- `silverstone` - observed `52.0786`, `-1.01694` against the registry's
  `52.0733`, `-1.0142`: the same venue, to a different precision, about 600 m
  apart on a 5.9 km circuit.
- `spa` - observed locality `Spa` against the registry's `Stavelot`: both are
  real localities of the same circuit, which straddles them.
- `monza` - observed `Autodromo Nazionale di Monza` against the registry's
  `Autodromo Nazionale Monza`: the same venue, with and without the preposition.

**Note 2026-12-19 ([ADR 0033](../adr/0033-published-curated-content.md)).**
The "illustrative development data" above reached staging and production.

- **How.** The Jolpica ports and the identity seeds R0 and P0 read the same
  mock files. P0 records them as `"sourceStatus": "mock"`.
- **What it showed.** The 2026-12-19 validation found, for example, the Spa lap
  record shown as Verstappen 2020, 1:46.286.
  - Correct value: Sergio Pérez 2024, 1:44.701 (formula1.com).
  - The time shown, 1:46.286, is Valtteri Bottas's 2018 lap.
- **What changes.** Under ADR 0033 D1-D4, published circuit facts and venue
  timezones become manually curated values with citations, held in `curated`
  files separate from the mock fixtures.
  - Jolpica circuit names, locations and coordinates stay unused, even as
    evidence.
  - The observations above remain identity evidence only.

##### The seventeen curated on 2026-09-20 (new canonical identities)

The remaining 17 observed `circuitId`s had no canonical GridView circuit
identity, so a curator created one for each. Every canonical ID and display name
below is **curator-authored**: no provider name was adopted as an identity, no
alias was created and no provider value was normalised into an ID.

The canonical ID is **immutable**. The display name carries the venue's current
public branding and **may be updated later** if that branding changes. Three
decisions are recorded explicitly:

- **A commercially named venue takes a geographic ID.** `red_bull_ring` and
  `madring` name venues whose public branding is commercial and can change, so
  the curated IDs are `spielberg` and `madrid` — the geography, which does not
  change when a sponsor does — while the display names `Red Bull Ring` and
  `Madring` carry the branding.
- **An official name wins over a colloquial one.** `interlagos` and `losail` are
  the provider's colloquial and alternative-romanisation forms; the curated
  identities are the official `jose-carlos-pace` and `lusail`.
- **Generic circuit words are stripped from the ID** and kept in the display
  name. Where that leaves the curated ID equal to the provider value —
  `hungaroring` and `sepang`, approved as canonical IDs in their own right, and
  `shanghai`, `miami`, `zandvoort` and `baku` — the agreement is a curator
  decision, never a matching rule.

| Round | Exact `circuitId` | Canonical GridView circuit | Canonical display name |
|---|---|---|---|
| 2 | `shanghai` | `shanghai` | `Shanghai International Circuit` |
| 4 | `miami` | `miami` | `Miami International Autodrome` |
| 5 | `villeneuve` | `gilles-villeneuve` | `Circuit Gilles Villeneuve` |
| 7 | `catalunya` | `barcelona-catalunya` | `Circuit de Barcelona-Catalunya` |
| 8 | `red_bull_ring` | `spielberg` | `Red Bull Ring` |
| 11 | `hungaroring` | `hungaroring` | `Hungaroring` |
| 12 | `zandvoort` | `zandvoort` | `Circuit Zandvoort` |
| 14 | `madring` | `madrid` | `Madring` |
| 15 | `baku` | `baku` | `Baku City Circuit` |
| 16 | `sepang` | `sepang` | `Sepang International Circuit` |
| 17 | `marina_bay` | `marina-bay` | `Marina Bay Street Circuit` |
| 18 | `americas` | `circuit-of-the-americas` | `Circuit of the Americas` |
| 19 | `rodriguez` | `hermanos-rodriguez` | `Autódromo Hermanos Rodríguez` |
| 20 | `interlagos` | `jose-carlos-pace` | `Autódromo José Carlos Pace` |
| 21 | `vegas` | `las-vegas-strip` | `Las Vegas Strip Circuit` |
| 22 | `losail` | `lusail` | `Lusail International Circuit` |
| 23 | `yas_marina` | `yas-marina` | `Yas Marina Circuit` |

**Each new registry row carries only `id` and `name`.** No locality, country,
coordinates, length, corner count, direction, first-Grand-Prix year or lap
record was committed for any of them. Those are descriptive facts GridView does
not own for these venues, and the observed `Circuit` object is not a licence to
publish them; the identity is all this dataset needs and all it records. The
curated circuit registry therefore holds **23 identities**, six of them
pre-existing rows with illustrative development facts and seventeen of them
identity-only.

**What this does and does not cover.** Curated circuit coverage of the observed
2026 calendar is now **23 of 23**, and **no observed 2026 `circuitId` is
acknowledged as unmapped**. The season-2026 dataset holds **53 exact mappings**
and **57 approved evidence identities**, with **four acknowledgements**
remaining — `antonelli`, OpenF1 `driver_number` `12`, `Cadillac` and
`Racing Bulls`, none of them a circuit.

**Circuit coverage no longer blocks the calendar adapter, and no adapter
exists.** The two statements are independent and both are true: the dataset gap
that blocked a Jolpica calendar adapter is closed, and **no Jolpica adapter has
been written**. A complete mapping dataset is not an adapter, a runtime path or
a production capability. `PROVIDER_MODE` still admits exactly `mock` and `none`,
production remains `"none"`, **no live provider mode has been enabled**, and
**G1 remains open**. The **circuit portion of G-l is complete**; **G-l itself
remains open** because the four non-circuit identities above are still
acknowledged as unmapped and no OpenF1 `circuit_key` value is recorded anywhere.

This coverage is a **point-in-time observation** of the calendar as it stood on
2026-09-19. A later calendar change fails closed until another reviewed mapping
update.

**No additional provider request was made.** Every value in this subsection was
read from the single response already recorded at the top of §8.8, whose exact
bytes hash to
`87dd8cad5d33eb67f97aa46de7d024715135b9429707de99f8966c498c8e0bed`. No provider,
service or device was contacted for it, and the request history in §0.3, §8.1
and above is unchanged.

**Limits of this evidence:**

- **It is a point-in-time observation from 2026-09-19.** Rounds 15-23 were
  still in the future. A later calendar change, rename, round shift or venue
  change produces a tuple no record matches, so the calendar **fails closed**
  until another reviewed mapping update lands on new, separately authorised
  evidence (ADR 0022 amendment A3; Mapping Guide §15.3).
- **`round` arrives as a JSON string** (`"1"`); the curated locator stores an
  integer. The adapter's one strict parse is A5 item 2's concern and is not
  implemented.
- **Circuit coverage is complete for this calendar.** The 23 `circuitId`s are
  locator components in the event table above, and every one of them now also
  has a curated circuit identity and mapping in its own right - `albert_park`
  from §8.4, five approved in §8.8.1 on 2026-09-19 and 17 approved there on
  2026-09-20. An event mapping still never implies a circuit (A3), so each is
  its own record. **Circuit coverage no longer blocks a calendar adapter.**
  **Superseded 2026-09-21** (v1.6, Implementation Plan §14.0.16): a **dormant,
  fixture-tested `season-calendar` port** now consumes this coverage when
  exercised directly by tests. It is outside the runtime composition and the
  Worker entry point's import closure, is not selectable through
  `PROVIDER_MODE`, and is invoked by no production coordinator or event-aware
  scheduler, so no deployed or application path consumes it. **The complete
  Jolpica adapter remains unimplemented.**
- §8.4's 24 circuits against 23 races (M8) is not explained by this response,
  which carries 23 distinct `circuitId`s. *Superseded 2026-10-07 (v1.18): the
  circuit resource itself, recorded in §8.13, explains it.*
- **Only two dormant, fixture-tested Jolpica ports exist** - `season-calendar`
  (v1.6, Implementation Plan §14.0.16) and `season-circuits` (v1.7,
  Implementation Plan §14.0.17) - *superseded 2026-09-24 (v1.11): a third,
  `season-participants` (Implementation Plan §14.0.21), exists on the same
  terms, and since 2026-09-26 (v1.12) a fourth, the race
  `session-classification` port (Implementation Plan §14.0.22)* - outside
  the runtime composition and
  the Worker entry point's import closure, not selectable through
  `PROVIDER_MODE`, invoked by no production coordinator or event-aware
  scheduler. **The complete Jolpica adapter is unimplemented**, and the
  `hasResults` assembly change (ADR 0022 amendment A7) is still open.
  *Superseded 2026-09-26 (v1.13): A7 is implemented in dormant season
  assembly (Implementation Plan §14.0.25).*

> **Note 2026-09-23 (v1.9).** The dataset totals above are those of
> 2026-09-20 and are left as recorded. The 2026 constructor dataset (§8.9)
> added nine Jolpica constructor mappings and nine evidence identities, so the
> season-2026 dataset now holds **62** exact mappings and **66** approved
> evidence identities. The acknowledgement count is still four, and no circuit
> row changed. **Note 2026-09-23 (v1.10):** the 2026 driver dataset (§8.10)
> brought the totals to **93** exact mappings, **96** approved evidence
> identities and **three** acknowledgements; no circuit row changed.

### 8.9 2026 constructor identity observation and the curated constructor dataset (2026-09-23)

One public `GET` of the season-2026 Jolpica constructor list was **separately
and explicitly authorised on 2026-09-23**, together with one of the driver
list, solely to collect identity evidence under
[ADR 0026](../adr/0026-season-participation-semantics-and-derivation.md). Only
the constructor response is recorded here. The driver response is not used by
this dataset and is not curated yet. The request came from a developer
machine. It was **not** made by GridView's Worker, its hardened provider HTTP
client or its rate limiter.

| Field | Value |
|---|---|
| Provider | Jolpica F1 |
| Endpoint | `https://api.jolpi.ca/ergast/f1/2026/constructors/?limit=100` |
| Method | One unauthenticated `GET`, with no credential, cookie or token, no redirect followed and no retry |
| Request window (UTC) | Started `2026-09-23T18:33:15.982Z`, completed `2026-09-23T18:33:16.334Z`; response `Date` `2026-09-23T18:33:16Z` |
| Status | HTTP 200, `application/json` |
| Count | `limit` 100, `offset` 0, `total` 11; 11 constructor rows returned, so the declared and returned counts agree |
| Body | 1 591 bytes; SHA-256 `bbf4c76a4d5ad9e519e26e73af9641fcee7cd97942185866d5c30f82ab2c988e` over the exact bytes received |
| Freshness | `cf-cache-status: MISS`, so the response was generated for this request |
| Structural checks | Strict UTF-8 JSON with no BOM; `ConstructorTable.season` is `"2026"`; 11 unique `constructorId`s, each a non-empty `[a-z0-9_]+` string |
| Raw capture | Held by the operator **outside the repository and not committed**, like the §8.1 and §8.8 responses. This section is the repository-owned record; the hash above lets a reviewer holding the capture confirm it is the one summarised here |

**Licence and attribution** ([ADR 0019](../adr/0019-formula-one-provider-legal-gate.md),
§7.2, §7.6.2, §7.6.3). The `constructorId` values below are **Jolpica F1** data
(`https://github.com/jolpica/jolpica-f1`), licensed under **CC BY-NC-SA 4.0**
(`https://creativecommons.org/licenses/by-nc-sa/4.0/`). GridView records each
exact `constructorId` and pairs it with a curated GridView constructor; that
pairing is GridView's modification. ShareAlike applies to this recorded data as
§7.6.3 describes. The provider values are internal ([ADR 0022](../adr/0022-curated-provider-identifier-mappings.md)
D10) and are published nowhere.

**Curator decisions, approved 2026-09-23.** Every canonical ID and display name
below is **curator-authored**. No provider `name` became a display name by
pass-through, and no provider nationality, URL or other optional fact was
imported into curated content. Each observed `constructorId` is corroborated
only by its own row in the response.

- *Note 2026-12-19 (ADR 0033 D1, D3):* the `sauber` row kept fixture facts
  from the July 2026 mock content when it was renamed, and those facts were
  published: Swiss nationality, `#52e252` and a fixture biography.
  - Owner decision for the curated dataset: German nationality (`DE`,
    corroborated by Jolpica's constructor nationality as reviewed evidence),
    the 2026 Audi livery colours, curated manually, and no biography.
  - The stable ID `sauber` and the name "Audi" are unchanged.
- **`audi` continues the existing `sauber` identity.** Jolpica now returns
  `constructorId` `audi` with the name "Audi", and no `sauber` row. The
  provider's ID change is not a GridView lineage ruling: the mapping
  `audi` → `sauber` is a **curator-authored lineage decision**, and Jolpica
  supplied neither the `sauber` ID nor that ruling. The stable, immutable ID
  `sauber` is kept. **No separate `audi` identity was created.**
  *Amended 2026-09-23 (curator decision, superseding this bullet's first
  wording, which treated the change as the §6.8 season-branding rule):* the
  curator classified the change as a **substantive transformation of the
  constructor's public identity** under the Domain Model §6.3 naming layers,
  not an ordinary sponsor rename. The **current canonical public name and
  short name** of the `sauber` lineage are both **`Audi`**. The exact 2026
  entrant name is deferred to the 2026 `ConstructorSeasonEntry.fullName`, and
  historical season names (Sauber, Alfa Romeo, Stake variants) stay in their
  own season entries. Every other property of the `sauber` registry row,
  including its biography, is unchanged.
- **`rb` is rejected as a canonical ID.** Jolpica's `rb` (provider name "RB F1
  Team") maps to the curator-authored **`racing-bulls`**, displayed as
  `Racing Bulls`. A two-character provider slug is never a GridView
  identity. It also can never be a string leak marker, so its mapping is
  pinned by an exact dataset assertion rather than by substring containment.
- **Five new identities** - `aston-martin`, `cadillac`, `haas`,
  `racing-bulls` and `williams` - each carry **only `id` and `name`**.
- **`alpine`, `ferrari` and `red_bull`** map to identities that already
  existed. These are mapping decisions only.
- **`mclaren` and `mercedes`** were already mapped (§8.4) and are unchanged.

| Exact `constructorId` | Canonical GridView constructor | Canonical display name | Decision |
|---|---|---|---|
| `alpine` | `alpine` | `Alpine` | Mapping only; identity already existed |
| `aston_martin` | `aston-martin` | `Aston Martin` | New identity-only row |
| `audi` | `sauber` | `Audi` | Lineage: existing `sauber` continued; current canonical name and short name changed to Audi by curator decision |
| `cadillac` | `cadillac` | `Cadillac` | New identity-only row |
| `ferrari` | `ferrari` | `Ferrari` | Mapping only; identity already existed |
| `haas` | `haas` | `Haas` | New identity-only row |
| `mclaren` | `mclaren` | `McLaren` | Pre-existing mapping (§8.4), unchanged |
| `mercedes` | `mercedes` | `Mercedes` | Pre-existing mapping (§8.4), unchanged |
| `rb` | `racing-bulls` | `Racing Bulls` | New identity-only row; `rb` rejected as an ID |
| `red_bull` | `red-bull` | `Red Bull` | Mapping only; identity already existed |
| `williams` | `williams` | `Williams` | New identity-only row |

All 11 identities are in `content/registries/constructors.mock.json`. All 11
provider values are mapped in `content/seasons/2026/provider-mappings.development.json`
and recorded in `content/seasons/2026/provider-evidence.development.json`, and
every new record cites this section and the response hash. A test reconstructs
this table from those files and fails if either side drifts.

**What this does and does not cover.** Curated constructor identity coverage of
the observed 2026 list is **11 of 11**, and no Jolpica constructor identity is
acknowledged as unmapped. The season-2026 dataset holds **62 exact mappings**
and **66 approved evidence identities**, with **four acknowledgements**
remaining: Jolpica `antonelli`, OpenF1 `driver_number` `12`, `Cadillac` and
`Racing Bulls`. The two OpenF1 constructor acknowledgements stay unmapped. Their
reason is now `no-approved-provider-mapping`, because a canonical GridView
identity exists for each but no OpenF1 mapping to it has been approved.

**Driver identity coverage remains incomplete**: the driver registry still holds
eight identities, and only one Jolpica driver mapping exists. Participant
identities as a whole are therefore not complete, and no drivers, constructors
or participants port exists. The ADR 0026 implementation prerequisites remain
open. The two existing Jolpica ports, `season-calendar` and
`season-circuits`, remain dormant. `PROVIDER_MODE` still admits exactly `mock`
and `none`, and **no live provider mode has been enabled**. Nothing was deployed
and no cutover occurred.

**No additional provider request was made** for this dataset. Every value was
read from the single constructor response above. No provider, service or
device was contacted.

**Limits of this evidence.** It is a point-in-time observation from
2026-09-23. A constructor added, renamed or re-keyed later produces a
`constructorId` no record matches, and the identity resource fails closed until
another reviewed update lands on new, separately authorised evidence.

> **Note 2026-09-23 (v1.10).** The totals and the driver-coverage statement
> above are those of the constructor dataset and are left as recorded. The
> 2026 driver dataset (§8.10) then curated and mapped all 32 observed Jolpica
> `driverId`s, so the season-2026 dataset holds **93** exact mappings, **96**
> approved evidence identities and **three** acknowledgements, all OpenF1.
> No constructor row, mapping or evidence record changed.

### 8.10 2026 driver identity observation and the curated driver dataset (2026-09-23)

The driver half of the two season-2026 Jolpica participant-list `GET`s
**separately and explicitly authorised on 2026-09-23** (§8.9) is recorded here,
solely as identity evidence under
[ADR 0026](../adr/0026-season-participation-semantics-and-derivation.md). The
request came from a developer machine. It was **not** made by GridView's
Worker, its hardened provider HTTP client or its rate limiter.

| Field | Value |
|---|---|
| Provider | Jolpica F1 |
| Endpoint | `https://api.jolpi.ca/ergast/f1/2026/drivers/?limit=100` |
| Method | One unauthenticated `GET`, with no credential, cookie or token, no redirect followed and no retry |
| Request window (UTC) | Started `2026-09-23T18:33:12.832Z`, completed `2026-09-23T18:33:12.964Z`; response `Date` `2026-09-23T18:33:12Z` |
| Status | HTTP 200, `application/json` |
| Count | `limit` 100, `offset` 0, `total` 32; 32 driver rows returned, so the declared and returned counts agree |
| Body | 5 598 bytes; SHA-256 `2af29a2ae8fe8d3c1f2774d708fa9f8594ff27be69e0b2ce70b1d0513a4f0743` over the exact bytes received |
| Cache headers | `cf-cache-status: MISS` together with `Age: 202`; recorded as observed and not interpreted |
| Structural checks | Strict UTF-8 JSON with no BOM; `DriverTable.season` is `"2026"`; 32 unique `driverId`s, each a non-empty `[a-z0-9_]+` string. Nine rows carry only `driverId`, `givenName` and `familyName` |
| Raw capture | Held by the operator **outside the repository and not committed**, like the §8.1, §8.8 and §8.9 responses. This section is the repository-owned record; the hash above lets a reviewer holding the capture confirm it is the one summarised here |
| Curator decision pack | A private pack built only from this capture, SHA-256 `faa23a5f9acad648489515a82e8d57f15165762c79d7732c3613a7694764c47b`, also held outside the repository and not committed. The curator approved its recommended driver payload on 2026-09-23; it is the table below |

**Licence and attribution** ([ADR 0019](../adr/0019-formula-one-provider-legal-gate.md),
§7.2, §7.6.2, §7.6.3). The `driverId` values below are **Jolpica F1** data
(`https://github.com/jolpica/jolpica-f1`), licensed under **CC BY-NC-SA 4.0**
(`https://creativecommons.org/licenses/by-nc-sa/4.0/`). GridView records each
exact `driverId` and pairs it with a curated GridView driver; that pairing is
GridView's modification. ShareAlike applies to this recorded data as §7.6.3
describes. The provider values are internal ([ADR 0022](../adr/0022-curated-provider-identifier-mappings.md)
D10) and are published nowhere.

**Curator decisions, approved 2026-09-23.** Every canonical ID and display name
below is **curator-authored**. The given and family name in each provider row
supports it, but none was copied from the provider by pass-through or by rule.

- **Canonical IDs use the complete recorded given and family name**, slugged
  once by the curator under Domain Model §4.1: lowercase ASCII, diacritics
  transliterated, punctuation dropped, spaces and underscores replaced by one
  hyphen. A surname-only provider `driverId` (`albon`, `hamilton`) is never a
  canonical ID, and no adapter ever applies this rule. A compound given name
  keeps every token: `antonelli` maps to **`andrea-kimi-antonelli`**.
- **IDs are ASCII; display names keep their diacritics**, stored NFC. A
  curator never adds a diacritic that was not observed and never strips one
  that was: `nico-hulkenberg` is displayed `Nico Hülkenberg` and
  `sergio-perez` is displayed `Sergio Pérez`.
- **The nine name-only rows are identities.** `paul_aron`, `dino_beganovic`,
  `luke_browning`, `jak_crawford`, `leonardo_fornaroli`, `colton_herta`,
  `ryo_hirakawa`, `ayumu_iwasa` and `frederik_vesti` carry nothing beyond a
  name. ADR 0026 D2 requires every `/drivers/` row to resolve, so each gets an
  identity-only row. Nothing is inferred about team, role, activity or rounds;
  their presence in the list is recorded only as "listed".
- **No provider descriptive field was imported.** The **25 new identities**
  carry **only `id` and `fullName`**. The provider's separate given and family
  name fields, code, number, nationality, date of birth and URL are evidence
  only: they are licensed provider facts, and ADR 0026 D2 forbids provider
  display fields becoming canonical content by pass-through. The
  content-loading seam supplies the explicit `null` the normalized contract
  needs for every absent optional fact.
- **`max-verstappen` and `lando-norris` no longer carry `permanentNumber`.**
  The captured field behaves as the driver's season car number - it gives
  Norris `1` (§8.7 M2) - so it cannot establish the career permanent number
  that the Domain Model §6.2 field means. The illustrative mock values are
  unsourced, so both are removed and no other number replaces them. The season
  car number belongs in `DriverSeasonEntry.raceNumber`. No other property of
  any pre-existing row changed.
- **Six provider values** - `colapinto`, `hamilton`, `leclerc`,
  `max_verstappen`, `piastri` and `russell` - map to identities that already
  existed. These are mapping decisions only.
- **`norris`** was already mapped (§8.4) and is unchanged.
- **`jack-doohan`** stays a canonical identity. No captured row maps to it,
  and no Jolpica mapping was invented for it.
- **OpenF1 `driver_number` `12` stays acknowledged and unmapped.** It refers to
  the same competitor as `antonelli` (§8.5). A canonical identity now exists,
  so its reason changes to `no-approved-provider-mapping`. Mapping it needs a
  separate curator decision.

| Exact `driverId` | Canonical GridView driver | Canonical display name | Decision |
|---|---|---|---|
| `albon` | `alexander-albon` | `Alexander Albon` | New identity-only row |
| `alonso` | `fernando-alonso` | `Fernando Alonso` | New identity-only row |
| `antonelli` | `andrea-kimi-antonelli` | `Andrea Kimi Antonelli` | New identity-only row; the Jolpica acknowledgement is removed |
| `arvid_lindblad` | `arvid-lindblad` | `Arvid Lindblad` | New identity-only row |
| `ayumu_iwasa` | `ayumu-iwasa` | `Ayumu Iwasa` | New identity-only row from a name-only provider row |
| `bearman` | `oliver-bearman` | `Oliver Bearman` | New identity-only row |
| `bortoleto` | `gabriel-bortoleto` | `Gabriel Bortoleto` | New identity-only row |
| `bottas` | `valtteri-bottas` | `Valtteri Bottas` | New identity-only row |
| `colapinto` | `franco-colapinto` | `Franco Colapinto` | Mapping only; identity already existed |
| `colton_herta` | `colton-herta` | `Colton Herta` | New identity-only row from a name-only provider row |
| `dino_beganovic` | `dino-beganovic` | `Dino Beganovic` | New identity-only row from a name-only provider row |
| `frederik_vesti` | `frederik-vesti` | `Frederik Vesti` | New identity-only row from a name-only provider row |
| `gasly` | `pierre-gasly` | `Pierre Gasly` | New identity-only row |
| `hadjar` | `isack-hadjar` | `Isack Hadjar` | New identity-only row |
| `hamilton` | `lewis-hamilton` | `Lewis Hamilton` | Mapping only; identity already existed |
| `hulkenberg` | `nico-hulkenberg` | `Nico Hülkenberg` | New identity-only row |
| `jak_crawford` | `jak-crawford` | `Jak Crawford` | New identity-only row from a name-only provider row |
| `lawson` | `liam-lawson` | `Liam Lawson` | New identity-only row |
| `leclerc` | `charles-leclerc` | `Charles Leclerc` | Mapping only; identity already existed |
| `leonardo_fornaroli` | `leonardo-fornaroli` | `Leonardo Fornaroli` | New identity-only row from a name-only provider row |
| `luke_browning` | `luke-browning` | `Luke Browning` | New identity-only row from a name-only provider row |
| `max_verstappen` | `max-verstappen` | `Max Verstappen` | Mapping only; identity already existed; `permanentNumber` removed |
| `norris` | `lando-norris` | `Lando Norris` | Pre-existing mapping (§8.4), unchanged; `permanentNumber` removed from the identity |
| `ocon` | `esteban-ocon` | `Esteban Ocon` | New identity-only row |
| `paul_aron` | `paul-aron` | `Paul Aron` | New identity-only row from a name-only provider row |
| `perez` | `sergio-perez` | `Sergio Pérez` | New identity-only row |
| `piastri` | `oscar-piastri` | `Oscar Piastri` | Mapping only; identity already existed |
| `russell` | `george-russell` | `George Russell` | Mapping only; identity already existed |
| `ryo_hirakawa` | `ryo-hirakawa` | `Ryo Hirakawa` | New identity-only row from a name-only provider row |
| `sainz` | `carlos-sainz` | `Carlos Sainz` | New identity-only row |
| `stroll` | `lance-stroll` | `Lance Stroll` | New identity-only row |
| `tsunoda` | `yuki-tsunoda` | `Yuki Tsunoda` | New identity-only row |

All 33 identities are in `content/registries/drivers.mock.json`. All 32
provider values are mapped in `content/seasons/2026/provider-mappings.development.json`
and recorded in `content/seasons/2026/provider-evidence.development.json`, and
every new record cites this section and the response hash. A test reconstructs
this table from those files and fails if either side drifts.

**What this does and does not cover.** Curated driver identity coverage of the
observed 2026 list is **32 of 32**, and no Jolpica identity is acknowledged as
unmapped. The driver registry holds **33** identities and there are **32**
Jolpica driver mappings. The season-2026 dataset holds **93 exact mappings**
and **96 approved evidence identities**, with **three acknowledgements**
remaining, all OpenF1: `driver_number` `12`, `Cadillac` and `Racing Bulls`,
each with the reason `no-approved-provider-mapping`. Constructors stay at 11 /
11, and events and circuits at 23 / 23.

Complete participant identity coverage is not a participants resource: no
drivers, constructors or participants port exists, no participant span is
derived, and no result or standing is available. The ADR 0026 implementation
prerequisites remain open. The two existing Jolpica ports, `season-calendar`
and `season-circuits`, remain dormant. `PROVIDER_MODE` still admits exactly
`mock` and `none`, and **no live provider mode has been enabled**. Nothing was
deployed and no cutover occurred. The new identities feed the mock provider,
so a later deploy of a `master` that contains them changes the staging mock
snapshot and is cutover-sensitive.

> **Note 2026-09-24 (v1.11).** The port statements in this section and in
> §8.9 describe the repository when each dataset merged. A dormant,
> fixture-tested `season-participants` port now resolves these driver and
> constructor mappings (Implementation Plan §14.0.21, §10.1 below). It is
> registered nowhere, derives no span and has never contacted the provider.

> **Note 2026-09-26 (v1.12).** A dormant race-results port now resolves
> these driver and constructor mappings and the event mappings for each
> round (Implementation Plan §14.0.22). The race results it was designed
> from are recorded in §8.11.

**No additional provider request was made** for this dataset. Every value was
read from the single driver response above. No provider, service or device was
contacted.

**Limits of this evidence.** It is a point-in-time observation from
2026-09-23. A driver added or re-keyed later produces a `driverId` that no
record matches, and the identity resource fails closed until another reviewed
update lands on new, separately authorised evidence.

### 8.11 2026 race-results observation, rounds 1-14 (2026-09-24)

**Source and licence.** Jolpica F1 (`https://api.jolpi.ca/ergast/f1/`), used
under its published CC BY-NC-SA 4.0 licence with the attribution recorded in
§7.2, §7.3 and [ADR 0019](../adr/0019-formula-one-provider-legal-gate.md).

**Requests.** 14 separately authorised, sequential public requests,
`GET https://api.jolpi.ca/ergast/f1/2026/{round}/results/?limit=100` for
rounds 1-14, from 2026-09-24T19:52:18.561Z to 19:53:04.407Z. The capture
included exactly the rounds whose scheduled race start preceded it; rounds
15-23 were future and were not requested. Every response was HTTP 200 with
exactly one race, `limit "100"`, `offset "0"`, `total "22"` and 22 rows, and
no request was retried or redirected. The raw responses are preserved
privately and are **not** committed. Their SHA-256 values are recorded in
[ADR 0023 amendment A2](../adr/0023-multi-source-provider-coordination.md#a22---evidence),
together with the hashes of the private evidence record, manifest, analysis
and decision pack.

**What was observed.**

- **308 rows, 23 drivers, 11 constructors, all mapped.** Every `driverId` and
  `constructorId` resolves through the committed curated mappings, and every
  round's `(round, raceName, circuitId)` locator resolves to exactly one
  curated event. No mapping, evidence or registry change was needed. The nine
  identity-only drivers without a race in rounds 1-14 are unaffected.
- **Non-starters are listed.** Seven rows are `Did not start` with
  `positionText "W"`: `oscar-piastri` and `nico-hulkenberg` in round 1,
  `oscar-piastri`, `lando-norris`, `gabriel-bortoleto` and `alexander-albon`
  in round 2, and `arvid-lindblad` in round 5. Each carries a positive grid
  slot. This answers the open question in ADR 0026 D3, so each of these rows
  is a participation fact.
- **Six status / `positionText` pairs**, and no others: `Finished` (143),
  `Lapped` (99), `Lapped` with `R` (2: `lance-stroll` round 1, `alexander-albon`
  round 7), `Retired` with a numeric position (6), `Retired` with `R` (51) and
  `Did not start` with `W` (7). No disqualified, excluded, non-qualified or
  not-classified row was observed.
- **Timing traps.** On a `Lapped` row, `Time.time "+x"` is the car's own total
  minus the winner's, over fewer laps, so it is not a gap. The six classified
  retirements carry an empty `Time.time` with `millis` present. `FastestLap`
  carries only `m:ss.sss` text, with no millis, and exactly one rank-1 lap per
  round. `MRData.total` counts result rows, not races.
- **Round 12 line-up change.** `liam-lawson` drove for `racing-bulls` in
  rounds 1-11 and for `red-bull` in rounds 12-14. `yuki-tsunoda` first appears
  in round 12, for `racing-bulls`. `isack-hadjar` drove for `red-bull` in
  rounds 1-11 and is absent from rounds 12-14.
- **Simulated spans, evidence only.** Applying the ADR 0026 D5 rules to these
  rows privately yields 24 spans for the 23 drivers, with `liam-lawson` the
  only driver with two. These spans are **not** published content, not
  committed data and not a derivation GridView performs. The two-span case
  makes ADR 0026 D12 item 1 a real, evidenced publication blocker.

**Curator decisions.** C-1 to C-9, approved on these observations, are
recorded in ADR 0023 amendment A2. A dormant race-results port applies them
(Implementation Plan §14.0.22, §10.1).

**No additional provider request was made** while the port was implemented,
and its tests replay small synthetic fixtures only.

**Limits of this evidence.** It is a point-in-time observation of rounds
1-14 on 2026-09-24. No empty-result body, no disqualification, exclusion or
not-classified row, no pit-lane start, no fractional points and no post-race
correction was observed. Sprint results were deliberately not captured. A
later correction or an unobserved status produces a response the port refuses
until a reviewed change on new, separately authorised evidence.

### 8.12 2026 driver and constructor standings observation (2026-09-27)

**Source and licence.** Jolpica F1 (`https://api.jolpi.ca/ergast/f1/`), used
under its published CC BY-NC-SA 4.0 licence with the attribution recorded in
§7.2, §7.3 and [ADR 0019](../adr/0019-formula-one-provider-legal-gate.md).

**Requests.** Two separately authorised, sequential public requests,
`GET https://api.jolpi.ca/ergast/f1/2026/driverstandings/?limit=100` and
`GET https://api.jolpi.ca/ergast/f1/2026/constructorstandings/?limit=100`,
from 2026-09-27T15:15:44.040Z to 15:15:47.880Z. Both were HTTP 200 with one
complete page (`limit "100"`, `offset "0"`, `total` equal to the rows: 23 and
11). No request was retried or redirected, and no pagination or discovery
request was made. Neither response carried an `ETag`. The raw responses are
preserved privately and are **not** committed. Their SHA-256 values are
recorded in
[ADR 0023 amendment A3](../adr/0023-multi-source-provider-coordination.md#a32---evidence),
together with the hashes of the private analysis and decision pack.

**What was observed.**

- **All identities mapped.** 23 of 23 drivers, 24 of 24 constructor
  references in driver rows and 11 of 11 constructors resolve through the
  committed curated mappings. No duplicate provider identity or canonical
  target exists. Provider `audi` resolves to the stable canonical `sauber`.
- **The provider chooses the round.** Both tables are bound to round `"15"`,
  stated on the table and on its one standings list. The request names no
  round.
- **One driver lists two constructors.** `liam-lawson` lists `racing-bulls`
  and then `red-bull`, with one season total. That order is both chronological
  and alphabetical, so it cannot establish which team is current.
- **Positions.** `positionText` always equals `position`. Positions are
  1..23 and 1..11 in row order, and equal points still carry distinct
  positions.
- **No finality and no podium field** in either response.
- **Not reconcilable exactly with §8.11.** The standings include round 15
  and the sprints, which the rounds 1-14 race capture does not. No
  discrepancy the evidence could establish was found.

**Curator decisions.** S-1 to S-13, approved on these observations, are
recorded in ADR 0023 amendment A3. A dormant standings port applies them
(Implementation Plan §14.0.28, §10.1).

**No additional provider request was made** while the port was implemented,
and its tests replay small synthetic fixtures only.

**Limits of this evidence.** It is a point-in-time observation after round
15. No empty table, no non-numeric or tied position, no fractional points and
no three-team driver was observed. The empty shape the port accepts is
unobserved. Whether a published standings table must be bound to the
classified rounds published beside it, and how an empty table is kept from
replacing a non-empty one, are open activation questions (A3.5).

*(Note, 2026-09-28. The paragraph above records what was open on 2026-09-27,
and is kept as written. Round coherence is now decided in
[ADR 0023 A3.5](../adr/0023-multi-source-provider-coordination.md#a35---standings-publication-rules)
item 1 and implemented, dormant, by PR #55 (Implementation Plan §14.0.33). A
candidate season carries standings only when both tables are bound to the
latest selected, classified race round. Before any race is classified, both
must be empty and state no round. Anything else withholds the whole candidate
as `standings-round-incoherent`. Empty replacement follows from that rule and
the D14 guard only while the active predecessor is itself coherent. The
read-only staging gate that must verify this is not implemented. The empty
pre-season shape is still unobserved, and no provider request was made.)*

### 8.13 2026 circuit-resource observation and the off-calendar circuit (2026-10-07)

**Source and licence.** Jolpica F1 (`https://api.jolpi.ca/ergast/f1/`), used
under its published CC BY-NC-SA 4.0 licence with the attribution recorded in
§7.2, §7.3 and [ADR 0019](../adr/0019-formula-one-provider-legal-gate.md).

**Request.** One response of the first owner-authorised frozen-APK capture
(Frozen Test APK runbook step 2): 22 sequential public `GET`s on 2026-10-07,
from 22:41:14Z to 22:41:44Z, at least one second apart, with no retry and
no credential. Every response was HTTP 200 `application/json`. This section
records only the circuit resource,
`GET https://api.jolpi.ca/ergast/f1/2026/circuits/?limit=100`, response
`Date` 2026-10-07T22:41:15Z, 5,300 bytes, SHA-256
`ece55e51feca4b9ebfadaaf85e93aa271a6dcfd613f7d406f54723de116f8a08`, one
complete page (`limit "100"`, `offset "0"`, `total "24"`). It is the first
time this endpoint was recorded since §8.4. The raw capture is preserved
privately and is **not** committed. The calendar response of the same
capture is byte-identical to the §8.8 response (SHA-256
`87dd8cad5d33eb67f97aa46de7d024715135b9429707de99f8966c498c8e0bed`).

**What was observed.** The circuit resource has **24 circuit-resource
rows**; the calendar has **23 calendar races**. 23 rows are exactly the 23
calendar `circuitId`s already curated in §8.8.1. The 24th is the row below,
which no 2026 round uses: the calendar's round 16, "Bahrain Grand Prix in
Malaysia", is at `sepang`, and no 2026 round is at `jeddah`. This explains
M8 (§8.7). Because `jeddah` had no curated mapping, the dormant
`season-circuits` port failed the whole resource (`provider_mapping_unresolved`)
and the offline season-batch generator withheld the season as
`assembly-withheld` / `resource-unavailable`.

| Row | `circuitId` | `circuitName` | `locality`, `country` | Proposed GridView ID | Proposed display name |
|---|---|---|---|---|---|
| 7 of 24 | `jeddah` | `Jeddah Corniche Circuit` | `Jeddah`, `Saudi Arabia` | `jeddah-corniche` | `Jeddah Corniche Circuit` |

**Proposal, 2026-10-07, proposed for curator review.** A canonical circuit
identity `jeddah-corniche`, display name "Jeddah Corniche Circuit", and the
exact mapping Jolpica `circuitId` `jeddah` → `jeddah-corniche` for season
2026, with evidence citing this section. The ID names the venue, not the
city, in the style of `marina-bay` and `las-vegas-strip`, so a later Saudi
venue cannot collide with it. It was checked against every curated
registry (circuits, events, drivers, constructors) and duplicates no
identity. Like the 17 identities of §8.8.1, the registry row carries only
`id` and `name`; the provider's locality, country and coordinates are not
committed as GridView facts.

**What it is not.** It is a **circuit identity only**. No 2026 calendar
round uses it, so no event identity, event locator, round, season entry or
override exists or was invented for it. The calendar, the event registry
and the 23 event mappings are unchanged.

**Rule unchanged.** ADR 0022 D10 is unchanged: every circuit-resource row
must resolve through a curated mapping, no row is dropped from an otherwise
accepted resource, and any other unmapped row still fails the whole
resource. The port is not filtered against the calendar and compares no row
count.

**Dataset totals.** The season-2026 dataset now holds **94 exact mappings**
(24 Jolpica circuit mappings), **97 approved evidence identities** and
**three acknowledgements**. The curated circuit registry holds 24
identities. Because curated 2026 identities and mappings changed, the 2026
dataset version is reissued as `2026.10.07.1` (O-14; Implementation Plan
§14.0.48).

**No additional provider request was made.** Every value above was read
offline from the preserved capture, whose hashes were re-verified first.

**Curator decision, 2026-10-08.** The curator approved the identity
`jeddah-corniche`, the display name "Jeddah Corniche Circuit" and the
dataset version `2026.10.07.1` exactly as proposed.

**Limits of this evidence.** It is a point-in-time observation. Why Jolpica
lists a circuit no 2026 round uses is not established; this section records
that it does. If a later response adds, drops or renames a circuit row, the
resource fails closed until another reviewed update.

---

## 9. Cost and quota evidence

All figures as published on the access date **2026-08-19**. Prices and limits
are time-sensitive and must be re-verified before any decision.

### 9.1 OpenF1

| Tier | Price | Currency | Billing period | Limits |
|---|---|---|---|---|
| **Community (proposed)** | **Free** | - | - | All 18 endpoints; all historical sessions since 2023; JSON and CSV; **no authentication required**; up to **3 requests/second and 30 requests/minute** |
| Sponsor — **not used** | 9.90 | EUR | per month | Adds live data during sessions via REST, MQTT and WebSocket; 6 req/s and 60 req/min; up to 10 concurrent MQTT/WebSocket connections |

**The Sponsor tier is explicitly not used** (C1). GridView needs no live data
(C5), so the only thing the paid tier would buy is the capability GridView has
decided not to use.

**The free/paid boundary is a time window, not a feature flag.** The project
states: *"Data is considered live from 30 minutes before a session starts until
30 minutes after it ends. Outside of this window, data is classified as
historical and is free to access."* This single sentence is what makes the
proposal work and what constrains it — see §10.2.

No daily or monthly cap is published. Overage behaviour is `unverified`.

### 9.2 Jolpica

| Tier | Price | Currency | Billing period | Limits |
|---|---|---|---|---|
| **Unauthenticated public access (proposed)** | **Free** | - | - | Burst **4 requests/second**; sustained **500 requests/hour**; HTTP 429 on breach; mandatory identifying `User-Agent` |
| API token access | Not yet available | - | - | "Currently in the process of implementing"; will provide higher limits |
| Free database dumps | **Free** | - | - | Published **14 days after upload**; non-commercial; no authentication |
| Supporter dumps — **not used** | Ko-fi supporter | - | - | Latest dumps immediately; **licensed for commercial use**; API key required |

**The Supporter tier is explicitly not used** (C1). It is nonetheless a material
finding: it means Jolpica has a stated commercial-licensing path for its
database dumps, which is directly relevant if C4 is ever invoked.

Published limits are stated to be subject to change and **expected to decrease**
as token access rolls out. This is a planned reduction, not a risk that might
not materialise, and §12 treats it accordingly.

### 9.3 Combined v1 cost

**EUR 0 per month**, satisfying C1. No account, no payment method, no trial and
no subscription is required for anything GridView proposes to use.

### 9.4 Sportmonks — retained for reference only

Rejected under C1. Recorded because it is the fallback if monetisation is ever
reconsidered: Full Season F1 at **EUR 69/month** (or EUR 830 billed yearly),
excluding VAT, with 2,000 API calls per hour per endpoint on the product page;
the Motorsport API standings documentation states **EUR 79/month** with 3,000
API calls per hour. **These two official pages conflict**, and the conflict was
never resolved because the provider was never contacted.

### 9.5 API-Sports

**Unverified.** No official pricing page could be retrieved (§6.2). No plan
name, price, currency, billing period, quota or free-tier claim is asserted.

### 9.6 Quota headers

Neither proposed source exposes them (§8.6). This is a documented shortfall
against requirement T1 and is carried into §14 as a risk.

---

## 10. Proposed dual-source synchronisation policy

**Design only. Nothing in this section is implemented, and no cron trigger,
provider mode, binding or route was created or changed.**

### 10.1 Roles

| Source | Role | Never used for |
|---|---|---|
| **OpenF1** | *Provisional* post-session classification, points and championship state | Live timing, telemetry, in-session data, media |
| **Jolpica** | *Complete* season metadata, calendar, participants, circuits, historical depth, and *reconciled* final results and standings | Live or near-live data |

> **Gated (see §10.2 rule 3).** OpenF1's provisional role is conditional on a
> justified upper bound on the actual session end existing. **None is recorded
> today**, so as things stand the skip rule applies to every session and
> Jolpica is the source for everything. No OpenF1 adapter exists, and on the
> Jolpica side only four **dormant, fixture-tested ports** do - `season-calendar`
> (v1.6, Implementation Plan §14.0.16), `season-circuits` (v1.7,
> Implementation Plan §14.0.17), `season-participants` (v1.11,
> Implementation Plan §14.0.21) and the race `session-classification` port
> (v1.12, Implementation Plan §14.0.22) - outside the runtime composition and
> the Worker entry point's import closure, not selectable through
> `PROVIDER_MODE`, invoked by no production coordinator or event-aware
> scheduler - so **nothing is running**: the provisional path is designed and
> specified but not unlocked, and the reconciliation path is specified but not
> built.

> **The participants resource (v1.11, 2026-09-24).** The `season-participants`
> port makes **two sequential requests** for one resource:
> `GET /ergast/f1/{season}/drivers/?limit=100`, then
> `GET /ergast/f1/{season}/constructors/?limit=100`, both through the
> hardened boundary and the Jolpica limiter. The execution fails fast: the
> constructors request is never begun after an unusable drivers response, and
> both identity lists come back or none does. Under
> [ADR 0023 A1](../adr/0023-multi-source-provider-coordination.md#amendment-a1---ordered-attempts-and-interrupted-executions)
> every request that reached transport is reported once, in order. A
> cancellation or limiter refusal between the two requests is a closed
> `interrupted` outcome carrying only the drivers attempt. A refusal before
> the first request is `not-attempted`. Only `driverId`, `constructorId` and
> strict pagination are decoded. Names and facts come from the curated
> registries. The payload holds the identity inventory, one
> `ConstructorSeasonEntry` per constructor and an empty `driverEntries`,
> because spans are season-assembly work (ADR 0026 D3, D11). **The evidence
> is fixture-only**: the tests replay synthetic envelopes built from committed
> mappings, and the port has never contacted Jolpica. It is dormant,
> registered with no coordinator, and absent from every Worker bundle. Race
> results, participation spans and a weekly schedule do not exist.

> **The race-results resource (v1.12, 2026-09-26).** A race-results port now
> answers `session-classification` for `race` only, with **one request** per
> round, `GET /ergast/f1/{season}/{round}/results/?limit=100`, through the
> hardened boundary and the Jolpica limiter. One outcome reports one attempt.
> It normalizes the classification under the curator decisions C-1 to C-9 of
> [ADR 0023 amendment A2](../adr/0023-multi-source-provider-coordination.md#amendment-a2---jolpica-race-result-normalization):
> a closed status table, every row kept, gaps always `null`, and an empty
> answer reported as `provider-unavailable` rather than an empty result. It
> produces no participation span and no `hasResults`. **The evidence behind
> it is the private §8.11 capture, and its tests are fixture-only.** It is
> dormant, registered with no coordinator and absent from every Worker
> bundle. The previous note's "race results do not exist" is superseded for
> the port only. Participation spans and a weekly schedule still do not
> exist.

> **The standings resources (v1.14, 2026-09-27).** One standings port now
> answers `driver-standings` and `constructor-standings`, with **one request**
> per call, `GET /ergast/f1/{season}/driverstandings/?limit=100` or
> `/constructorstandings/?limit=100`, through the hardened boundary and the
> Jolpica limiter. It normalizes each table under the curator decisions S-1 to
> S-13 of
> [ADR 0023 amendment A3](../adr/0023-multi-source-provider-coordination.md#amendment-a3---jolpica-standings-normalization).
> It validates the provider's round and carries it internally on the
> coordinated payload for season assembly; no public field carries it (S-2,
> as amended on 2026-09-28). It publishes no team for a
> driver listing several constructors, and never apportions points or
> derives podiums. `provisional: false` is a curator policy for the
> reconciled role. **The evidence behind it is the private §8.12 capture, and
> its tests are fixture-only.** It is **bundled but dormant**. Since the
> coordinated runtime composition (Implementation Plan §14.0.29) it is in
> the Worker bundle, routed by `JolpicaResourcePort`. It is constructed only
> when `PROVIDER_MODE` is `coordinated` and every coordinated dependency is
> bound. No committed environment selected that mode then (staging `mock`,
> production `none`), and the reconciliation ledger had no binding, so a
> coordinated run stopped at `ledger-unbound`. *(Since 2026-11-03 staging
> commits the mode and the ledger for release gate AU-4, not deployed; the
> demonstration Worker has run it on controlled data since 2026-10-21.)* The port has made **no provider
> request**. *(Updated 2026-09-28.)* Round coherence is decided and
> implemented, dormant (A3.5 item 1; Implementation Plan §14.0.33): a
> candidate carries standings only when both tables are bound to the latest
> selected, classified race round, and before any classified race only as
> empty tables stating no round. Otherwise it is withheld as
> `standings-round-incoherent`. Empty replacement follows from that rule and
> D14 only when the active predecessor is itself coherent. The read-only
> staging gate that must verify this is **not implemented**, and it blocks
> staging activation. The pre-season shape remains unobserved.

Every stored record is in exactly one of two states: **provisional** (last
written from OpenF1) or **reconciled** (last written from Jolpica). The public
contract exposes freshness semantics that already exist; the provisional and
reconciled distinction is internal unless the existing v1 contract already has a
field for it.

### 10.2 The live-window boundary is the hard constraint

OpenF1 classifies data as live from **30 minutes before** a session starts until
**30 minutes after** it ends. GridView must never fetch inside that window.

**The window closes 30 minutes after the session *actually* ends, not 30 minutes
after it was *scheduled* to end.** That distinction is the whole difficulty: a
red-flagged or delayed session pushes the real boundary later, and a schedule
anchored on the nominal end would then fire inside the live window. Detecting
that afterwards cannot undo the request. **Prevention therefore has to be
conservative, and detection is only a backstop.**

Five design rules follow:

1. **The earliest permitted provisional fetch is `actual_end + 30 minutes`.**
   GridView's C6 objective of 30-60 minutes is therefore *exactly* aligned with
   the earliest moment free access opens. There is no room to be earlier, and
   trying to be would mean using the paid live feed.
2. **A safety margin is mandatory.** The first attempt is placed at
   **+32 minutes**, not +30, so that clock skew, boundary rounding or an
   inclusive interpretation of "30 minutes after" cannot by itself place a
   request inside the window.
3. **The anchor must be *provably* at or after the actual end — and if it
   cannot be proven, GridView does not fetch at all.** GridView cannot observe
   the actual end without querying, and querying during the window is the thing
   being avoided. So the anchor may only be built from signals that are
   themselves safe to hold, and it must be an **upper bound**, not an estimate:

   ```text
   bound = a value B for which GridView can state a source and a reason
           why the session cannot still be running at B

   anchor = max(scheduled_end,
                latest date_end already known for the session,
                bound)

   first attempt = anchor + 32 minutes
   ```

   **If no such `bound` is available for a session, the provisional fetch is
   skipped.** The session waits for Jolpica reconciliation (§10.4). As the
   table below records, **no usable bound is presently recorded**, so today
   the skip applies to every session, not to an unlucky few.

   That trade is deliberate. Losing the 30-60 minute objective for one
   red-flagged session is a bounded product cost. Issuing a request inside the
   paid live window is a licence breach, and no freshness objective justifies
   it. **C6 yields to §7.6; the objective is never a reason to fetch early.**

   Candidate bounds, each of which must carry a source and an access date
   before it may be relied on:

   | Candidate bound | Status |
   |---|---|
   | A published maximum session duration from the governing sporting regulations | **Not recorded.** No such figure is cited anywhere in this document, and none may be assumed. Recording one is Phase 9B work and requires an official source. |
   | The **scheduled** start of the next session at the same meeting | **Rejected — unsound.** See below. |
   | Confirmation that the next session **actually began** | Theoretically sound, but GridView cannot obtain it without querying during the window it is trying to avoid. **Not usable.** |
   | A confirmed statement from OpenF1 that `date_end` is revised to the actual end | **Unverified** — see M11. Would make rule 4 a reliable detector rather than a backstop, but is not itself a bound. |

   **Why the scheduled next-session start is rejected.** It looks like a bound —
   a session cannot still be running once the next has begun — but the
   inference fails exactly when it is needed. Delays cascade: if a session
   overruns, the *next* session is pushed back too, so its **scheduled**
   timestamp passes while the previous session is still running. Treating that
   timestamp as an upper bound could therefore schedule a request while the
   earlier session is still under way, or inside the 30 minutes after it
   finally ends. The bound is unsound precisely in the delayed case it was
   supposed to cover, and it is not rescued by only applying it to
   non-final sessions.

   **Consequently, no usable bound is recorded today, and the skip rule is the
   operative behaviour for every session.** GridView does not perform the
   provisional OpenF1 fetch at all until a bound is recorded with its source;
   provisional freshness is supplied by nothing, and every session reaches the
   app through Jolpica reconciliation (§10.4).

   That is a real reduction in what the design delivers, and it is stated
   rather than hidden: **until a bound is recorded, the C6 objective is not met
   by any implemented mechanism.** Recording one — most plausibly a published
   maximum session duration — is the first item of Phase 9B work on this path.
4. **Detect and re-anchor, without pretending it is a cure — and without relying
   on it.** Every response carries `date_end`. If a response reveals a `date_end`
   later than the anchor used, GridView must **discard the response, write
   nothing, record a compliance incident, and re-anchor every remaining attempt
   to `actual date_end + 32 minutes`.**

   Two limits are stated plainly. Discarding does not undo the request already
   made. And whether OpenF1 revises `date_end` after an overrun is **unverified**
   (M11), so this rule may silently fail to detect the very case it is aimed at.
   **Rule 4 is therefore a backstop against repetition across the +35, +45 and
   +60 attempts, not a control that makes rule 3 optional.** Rule 3 — bound or
   skip — is what actually prevents the breach.
5. **An incomplete response is treated as a possible overrun signal.** If the
   first attempt returns absent or obviously incomplete data, GridView backs off
   rather than retrying tightly, because the most likely explanation is that the
   session ran long.

Rules 3 and 4 together are a **Phase 9B requirement**, not an implementation
detail: an adapter that anchors on the scheduled end alone, or that fetches
without a justified bound, does not satisfy §7.6 and must not ship. They are now
binding as [ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md)
§5, D5.1-D5.8. **E6 is an entry criterion and is satisfied by that
specification; nothing about the OpenF1 *implementation* is.** The exit criterion
and **M9** may not be treated as satisfied until a recorded bound or the skip
rule is actually implemented, and the OpenF1 real-network path stays locked
until a bound is recorded with its official source and access date.

This changes when — and whether — the first attempt fires. It never increases
the number of attempts, so the request-volume model in §11 remains an upper
bound. While the skip rule applies to every session, the OpenF1 component of
that model is **not exercised at all**, and actual volume is the Jolpica
baseline and reconciliation figures alone.

### 10.3 Provisional lifecycle — OpenF1

Triggered only for **polled sessions**: Qualifying, Sprint Qualifying, Sprint
and Race. Practice sessions are not polled for results.

| Attempt | Offset from the §10.2 anchor (actual session end, conservatively bounded) |
|---|---|
| 1 | +32 minutes |
| 2 | +35 minutes |
| 3 | +45 minutes |
| 4 | +60 minutes |

Offsets are measured from the anchor computed in §10.2 rule 3, **never from the
scheduled end alone**, and are re-anchored under rule 4 if a response reveals a
later actual end.

**Stop early.** The sequence terminates as soon as a response is *complete and
internally consistent*, defined as all of:

- a classification row exists for every driver listed for the session;
- positions form a contiguous sequence from 1 with no duplicates, once `dnf`,
  `dns` and `dsq` entries are accounted for;
- points are present and non-negative on every classified row;
- for race sessions, `championship_drivers` and `championship_teams` return rows
  for every driver and team, and `points_current` is greater than or equal to
  `points_start` for every entry.

If attempt 4 still fails the check, **no provisional write occurs**. The
previous snapshot stays published and the resource waits for Jolpica
reconciliation. A failed provisional pass is never an outage.

### 10.4 Reconciliation lifecycle — Jolpica

Triggered after the same polled sessions, and independently of whether the
provisional pass succeeded.

**Jolpica uses its own anchor, and it is always available.** Jolpica publishes
no live window and imposes no post-session embargo — only rate limits and fair
use. It therefore needs no upper bound on the actual session end, and its
schedule must **not** be tied to the §10.2 anchor:

**The anchor is the session *start*, because that is what Jolpica actually
supplies.** §8.4 records that a Jolpica race object carries a `date` and an
optional UTC `time` for each session — a start, never an end and never a
duration. An anchor defined as "scheduled session end" could not be constructed
from it, so the anchor is defined on the timestamp that exists:

```text
jolpica_anchor = scheduled session START, from Jolpica's calendar
                 = `date` + `time`  (UTC)

where `time` is absent (it is optional in the Ergast schema),
                 = `date` at 23:59:59 UTC
```

Falling back to the end of the day when `time` is missing errs **late**, which
is the safe direction here: Jolpica imposes no embargo, so an early check costs
one wasted request while a late one costs only freshness. Neither is a
compliance risk.

**Offsets are therefore measured from the start and sized to land after any
plausible session end.** A session runs at most a few hours, so the checks below
approximate "end + 2, 6, 12 and 24 hours" for a session of about three hours,
and remain after the end for a shorter one.

| Check | Offset from `jolpica_anchor` (session start) | After a ~2h session ends | After a ~3h session ends |
|---|---|---|---|
| 1 | +5 hours | +3 hours | +2 hours |
| 2 | +9 hours | +7 hours | +6 hours |
| 3 | +15 hours | +13 hours | +12 hours |
| 4 | **+24 hours** | +22 hours | +21 hours |

**Check 4 is deliberately at +24 hours from the start, not +27.** C7 is measured
from the session **end**, so a check at start + 27 hours would land at end + 25
hours for a two-hour session — outside the objective. Anchoring the last
pre-objective check at start + 24 hours keeps it inside C7 for any session
length, because a session's start always precedes its end.

After check 4 the cadence drops to **daily**, per §10.4's continuation rule.

**One case cannot meet C7 and is not claimed to.** Where Jolpica omits the
optional `time`, the anchor falls back to end-of-day UTC, which pushes every
offset later — potentially past end + 24 hours. C7 is an objective, not a
guarantee (§2.1), and this is one of the situations where it is not met.

This separation from §10.2 is deliberate and load-bearing. The bound-or-skip
rule exists **solely** to keep GridView out of **OpenF1's** paid window.
Applying it to Jolpica would mean that when no bound is recorded — the situation
today — *nothing* would run at all: no provisional path and no reconciliation,
so no data and no C7 either. **The reconciliation path stays available in every
case, including when every OpenF1 fetch is skipped**, and it depends on no
timestamp that Jolpica does not publish.

**The cadence does not stop at the first reconciled value.** After check 4 the
resource continues to be checked, and where a resource is still **unreconciled**
daily checks likewise continue until it reconciles or the next event week
begins, at which point it is left alone and flagged.

#### 10.4.1 Post-reconciliation cadence and the settling state machine

> **Decided (2026-08-21).** This section previously stopped at invariants and
> deferred the concrete design to Phase 9B. Under
> [ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md) §3
> the five invariants are **binding**, and §4 records that the design below was
> reachable without a further product decision, so it is specified here rather
> than deferred. **It is specified, not implemented** — no adapter,
> coordinator, scheduler or state store exists.

> *(Superseded in part on 2026-09-27, and true when written. The state machine
> below and the due-work planner are now implemented as pure functions over
> the dormant reconciliation ledger, and nothing connects them to a runtime:
> Implementation Plan §14.0.31 and the ADR 0020 C2 note. Owner decision O-3
> subsumes the weekly sweep below: every publication run rereads every
> accepted round. Under O-5(a), a publication run must also read every
> operator-backlog record, because assembly has no carry-over. That read never
> executes T11-T11d, and it withholds the season while any staged or locked
> record exists.)*

Two review rounds had produced successive settling rules that each broke a
different case — a rule tied to "unchanged across the full check sequence" is
unreachable for a result first published at check 2, and a rule that stops
polling at settlement makes the staged-review path unreachable for a later
correction. Those two failures are what the invariants below encode, and every
transition in this section is checked against them.

##### Invariants (binding)

| # | Invariant |
|---|---|
| I1 | **Corroboration must be reachable.** A change observed once must have a defined next check at which it can be confirmed or discarded, or `pendingRevision` can never resolve and the correction is never published. |
| I2 | **Settling must be reachable from any starting point**, including a result first published at check 2, 3 or 4, or changed part-way through the sequence. A definition requiring stability across a sequence that has already passed is unreachable and leaves the resource polling forever. |
| I3 | **Polling must terminate.** An unbounded daily check per session, accumulating across a season, is not acceptable. |
| I4 | **Late corrections must remain observable for the resource that changed.** Results are occasionally corrected weeks later. Termination must leave a slow ingestion path **that re-reads the same resource** — a low-frequency `results`, `sprint` or `qualifying` re-check for a session classification. The independently polled standings job does **not** satisfy this: §11.1 models classifications through separate calls, so standings can move without the corrected classification ever being re-read. |
| I5 | **C7 must still be met** for the ordinary case — an objective, not an SLA. |

##### Two axes, kept separate

Conflating them is what made the earlier drafts wrong, so they are named
separately and never collapsed into one field:

| Axis | Values | Meaning |
|---|---|---|
| **Provenance state** | `provisional` \| `reconciled` | Which source last wrote the record (§10.7 `state`). |
| **Review state** | `unsettled` \| `settled` | Whether the record may still be changed **automatically**. |

`pendingRevision` and the `staged` outcome are markers on the **review** axis
only. A record is never "half provisional"; it is `reconciled` the moment a
reconciled write lands, and independently `unsettled` until it settles.

##### States

| State | Meaning |
|---|---|
| `absent` | No stored record for this resource. The normal case today, since the OpenF1 path is locked. |
| `provisional` | Last written by OpenF1. Unreachable while §10.2's skip rule applies to every session. |
| `reconciled.unsettled` | A reconciled revision is published; it has not yet settled. |
| `reconciled.unsettled+pending` | As above, with a differing revision seen **once** and awaiting corroboration. |
| `reconciled.settled` | The published revision has settled. The normal per-session cadence has terminated and the resource is on the slow sweep. |
| `reconciled.settled+pending` | Settled, with a differing revision seen once on the slow path and awaiting corroboration. |
| `reconciled.settled+staged` | A differing revision was corroborated on the slow path and is **retained for operator review**; the published snapshot is unchanged. The record leaves the active sweep and moves to the **operator-review backlog** (below). |
| `reconciled.review_locked` | A staged correction **and** a second, independently corroborated competing correction both exist. The two-entry cap is reached, so no further candidate tracking happens even under operator verification; the record waits in the backlog for operator disposition. |

##### Persisted per resource

Beyond the §10.7 provenance fields: `publishedRevision`,
`consecutiveConfirmations` (the number of consecutive **successful** checks that
have returned `publishedRevision`, counting the check at which it was
published), `pendingRevision` with the observation time at which it was first
seen, `supersededRevisions`, `sourceObservedAt`, the review state and
`settledAt`. All of it must survive a restart — ADR 0020 D1.3.

**Review slots are fixed in number, so the record cannot grow without bound.**
A settled resource holds at most **three** review-related entries, and never a
list of provider payloads:

| Slot | Cardinality | Contents |
|---|---|---|
| `stagedCorrection` | at most 1, **immutable once written** | `{revision, payload, firstSeenAt, corroboratedAt}`. Only an operator disposes of it. |
| `candidateRevision` | at most 1, transient | `{revision, firstSeenAt, consecutiveSightings}`. Never published, never itself a review item until corroborated. |
| `competingCorrection` | at most 1, **immutable once written** | A second independently corroborated correction. Writing it puts the record in `review_locked`. |

Plus two scheduling keys, both persisted and both restart-safe: `lastSweptAt`
(rotation order) and `lastPriorityAttemptAt` (priority order).

##### Cadence

> **Amended 2026-10-21 by [ADR 0028](../adr/0028-automatic-end-to-end-season-updates.md) D5:** the dense +5/+9/+15/+24 h checks and the 17-check limit below are replaced by the first check at the first hourly tick at or after race start + 90 minutes, hourly checks through + 10 h 30 min while no result is accepted (or a change is pending), then + 15 h, + 24 h and daily to day 14 (25 checks). The settling predicate and the 14-day ceiling are unchanged.

| Phase | Checks | Terminates at |
|---|---|---|
| **Dense** | +5, +9, +15, +24 hours from the Jolpica start anchor (§10.4) | Always after 4 checks |
| **Daily continuation** | Once per day, **only while `unsettled`** | Settlement, or the deadline below |
| **Deadline ceiling** | — | **`jolpica_anchor + 14 days`** — the same scheduled session start the dense offsets run from (§10.4), never the first-publication time, so the ceiling is fixed when the session is scheduled and cannot be pushed back by a late first result. At it the resource is **settled on deadline** whatever its confirmation count, and any outstanding `pendingRevision` is **not applied** but is retained as a staged payload with a staged-review event, so it is never lost silently. Such an entry is flagged **uncorroborated** — it was seen once and the ceiling arrived before a second check — so the operator can weigh it accordingly. Like any staged record it goes to the operator backlog, not to the active sweep |
| **Slow post-settlement sweep** | A fixed-budget weekly rotating sweep (below) | The resource's season is `completed`, it has been swept once after that season's final round, **and no staged payload is outstanding** |

Maximum in the **normal per-session cadence**: **4 dense + 13 daily = 17
checks** (dense at +5/+9/+15/+24h, then one check per day on days 2-14, the
day-14 check being the one at which the ceiling fires), whatever the source
does. That is the hard bound I3 requires **of this cadence**.

**It is not a lifetime per-resource total, and must not be quoted as one.** A
settled resource then leaves this cadence for the weekly sweep, which is bounded
by a **fixed weekly request budget** rather than by a check count — that is
precisely how I3 and I4 are satisfied together. Total lifetime reads are
therefore `<= 17` on the per-session cadence plus the sweep's rate-bounded
re-reads.

The never-reconciled case is unchanged and separate: where a resource has no
reconciled write **at all**, the daily checks continue until it reconciles or
the next event week begins, at which point it is left alone and flagged (§10.4).

##### Settling predicate

```text
settled  iff  consecutiveConfirmations >= 3
        and  the current check is at or after the +24h check
        and  pendingRevision is null

or       the anchor + 14 day deadline is reached (settled on deadline)
```

Three consecutive successful checks returning the same revision, never evaluated
before `+24h`. Deliberately **not** "unchanged across the whole sequence", which
is the unreachable form I2 rules out.

**Settlement on deadline is a real settlement, and a weaker one.** A resource
that reaches `jolpica_anchor + 14 days` settles even if it was published only
one or two checks earlier and was never corroborated. That is deliberate: it
guarantees termination (I3) and it errs safe, because a settled record can no
longer be rewritten automatically — any later change is staged for review. It is
distinguished from ordinary settlement by its own event,
`reconciled.settled_on_deadline`, so an under-confirmed record is never
indistinguishable from a corroborated one.

##### Transitions

**Evaluation order is part of the design.** `review_locked` is tested **first**
(T11d) and is terminal — a locked record ignores every observation until an
operator acts. Then `absent` (T0), then the superseded-revision ledger (T5),
then the identical-revision case (T1), then the differing-revision branches,
with the `settled+staged` family (T11/T11b/T11c) taking precedence over the
unsettled ones for a staged record. Testing them in any other order either
dereferences absent state, lets a superseded revision reach the corroboration
path, or lets an observation mutate a record that is waiting on a human.

**Automatic publication is prohibited in every branch below except T0, T0b and
T3** — the unsettled-path writes. No settled, pending, staged or locked branch
publishes anything; only an operator does, through T12.

**T11-T11d are not reachable from the scheduler.** *(Corrected 2026-08-22.)*
An operator-backlog record is never polled by the weekly sweep, so a scheduled
run has no way to produce an observation for it, and **the ordinary scheduler
must never execute T11, T11b, T11c or T11d.** Those four transitions run
**only** inside an explicit **operator verification** — a manual recovery
action, deliberately requested by a human against one named backlog record:

| Property | Rule |
|---|---|
| Trigger | Explicit, per-record, human-initiated. Never a timer, never a cron, never the sweep. |
| Budget | **Outside** the eight-slot weekly sweep. It is manual-recovery traffic and is charged to the existing manual-recovery and retry reserve (§11.3), not treated as free. |
| Controls | Every operator-initiated provider request goes through the **same** outbound hardening, per-provider rate limiter, typed per-source call counter, quota checks and audit events as any other request, once those capabilities exist (gaps G6, G7, G10). A manual action is not an exemption from the provider controls. |
| Effect on review state | It may **only** set or clear `candidateRevision` and, on independent corroboration, write `competingCorrection`. It may **never** publish, remove, replace or mutate `stagedCorrection`. |
| Failure | A failed, empty, malformed or rate-limited verification is T6: `stagedCorrection`, `candidateRevision`, `competingCorrection` and every confirmation counter are preserved exactly. |
| If it never happens | The record simply stays in the backlog unchanged and T11-T11d never execute. That is a supported steady state, not a stall. |
| Disposition | Still only T12. Verification informs an operator; it never decides for them. |

> **Amended 2026-10-21 by [ADR 0028](../adr/0028-automatic-end-to-end-season-updates.md) D5 item 5 (AU-D5, accepted by the owner for 2.0.0 the same day, ADR 0028 D13; implemented on PR #86):** inside the hourly window (slots 1-9) a cadence check's first valid payload is held pending and written only when the next successful cadence check returns the same revision, still with `consecutiveConfirmations` := 1 and `sourceObservedAt` from the first sighting; a different one replaces it as T4 does. From slot 10 on, and for a manual run, T0 below is unchanged.

| # | From | Observation | Effect |
|---|---|---|---|
| T0 | `absent` | Any valid reconciled payload | **First valid write.** Publish it; `sourceObservedAt` := this check's observation time; `consecutiveConfirmations` := 1. No corroboration is required, because there is nothing to roll back — and this branch must be evaluated **first**, or a new session could never publish anything (§10.9). |
| T1 | any reconciled | `incoming.revision == publishedRevision` | **Identical: idempotent.** No content write, no stream churn. `consecutiveConfirmations += 1`; `reconciledAt := now`; `sourceObservedAt` **unchanged**; any `pendingRevision` is **cleared** — a differing revision that fails to reappear on the very next check is discarded. Then evaluate the predicate. |
| T0b | `provisional` | Any valid **reconciled** payload | **Upgrade, no corroboration.** A reconciled payload always replaces a provisional one (§10.9), so it is handled exactly as T0: publish it, stamp `sourceObservedAt` from this check, `consecutiveConfirmations` := 1, review state `unsettled`. Unreachable today, because the OpenF1 path is locked and nothing writes `provisional`. |
| T2 | `reconciled.unsettled` | A differing revision, **not** in `supersededRevisions` | **First sighting.** No write. `pendingRevision` := it, with its observation time. `consecutiveConfirmations` := 0. |
| T3 | `reconciled.unsettled+pending` | The **same** revision as `pendingRevision`, still not superseded | **Corroborated: apply.** One transaction: `supersededRevisions += publishedRevision`; `publishedRevision := pendingRevision`; `sourceObservedAt` := the time recorded at **T2**, not now; `consecutiveConfirmations` := 2; `pendingRevision` := null. Raises the reconciled-overwrite event. |
| T4 | `reconciled.unsettled+pending` | A **third**, different revision | **Pending replaced.** The previous pending was not corroborated. `pendingRevision` := the third revision (if not superseded); `consecutiveConfirmations` := 0; no write. After 3 consecutive non-corroborating sightings, raise the unstable-source event and continue on cadence to the deadline. |
| T5 | any | A revision **in `supersededRevisions`** | **Rejected.** No write, no pending. `consecutiveConfirmations` := 0, because the check did not return the published revision. |
| T6 | any | Failed, missing, malformed, empty or rate-limited response | **No state change.** Nothing written, nothing confirmed, nothing discarded: `consecutiveConfirmations`, `pendingRevision`, `candidateRevision`, `stagedCorrection`, `competingCorrection` and `supersededRevisions` are all untouched, so a failure neither counts as corroboration nor destroys a pending revision, a candidate or a staged correction. The check still counts against the cadence — and, on the sweep, still consumes its slot and advances the scheduling keys — and it feeds provider health. Absence is never written as an empty result (§10.9 conflict 6), and the previous snapshot stays served (§10.6). |
| T7 | `reconciled.*` | A `provisional` payload | **Rejected and logged**, never merged (§10.9). |
| T8 | `reconciled.settled` | A differing revision, not superseded | **First sighting on the slow path.** No write; `pendingRevision` := it, with `firstSeenAt`; `lastPriorityAttemptAt` := that same time. The resource joins the **priority queue** for the next sweeps. It is *not* promoted ahead of older candidates — see the priority ordering rule below. |
| T9 | `reconciled.settled+pending` | The **same** revision again | **Corroborated: staged, never applied.** `stagedCorrection` := the payload (immutable from here); `pendingRevision` := null; the staged-review event is raised. The resource **leaves the active sweep** for the operator-review backlog. Only an operator decision can publish or discard it. |
| T10 | `reconciled.settled+pending` | The published revision, or a third revision | `pendingRevision` cleared or replaced exactly as T1/T4; the resource stays in the active sweep and in the ordinary rotation. The T4 bound applies here too: after 3 consecutive non-corroborating sightings the unstable-source event is raised and the resource stops claiming a priority slot. |
| T11 | `reconciled.settled+staged` | An **operator verification** response only (see below) | **`stagedCorrection` is immutable. Nothing here may publish, discard, overwrite or replace it.** The staged revision seen again only refreshes its last-seen counter. The published revision seen again is recorded and changes nothing. A **different** revision B is written to the separate `candidateRevision` slot with `consecutiveSightings := 1` and raises the *candidate-observed* event — **one sighting never stages B**. |
| T11b | `reconciled.settled+staged` with a candidate | The **same** revision B again, on a later **operator verification** | **B is corroborated independently**, by the same two-observation rule as D2.5 — two verification responses, not two calendar sweeps. `competingCorrection` := B; `candidateRevision` := null; the *candidate-corroborated* event is raised and the record becomes `review_locked`. `stagedCorrection` is still untouched. Both entries now await one operator decision. |
| T11c | `reconciled.settled+staged` with a candidate | On **operator verification**: the published revision, or a third revision C | The candidate failed to corroborate: `candidateRevision` is cleared or replaced by C with `consecutiveSightings := 1`. `stagedCorrection` is untouched. Nothing is staged and nothing is published. |
| T11d | `reconciled.review_locked` | Any **operator verification** response | **No-op.** No slot is written, no candidate is tracked, nothing is published — the two-entry cap is already reached, so verification can only report. This is what keeps the representation bounded at two corroborated entries. |
| T12 | Any staged or locked record | **Operator disposition** — publish, discard, or replace. The **only** transition that clears a review entry, and the only one that can change published content from the backlog | The only transition that may change published content from a staged entry. The chosen payload is published (or nothing is), `supersededRevisions` is updated as for T3, the *review-disposed* event records who decided and what was chosen, and every review slot is cleared. The resource then re-enters the **active sweep** if it is still inside the active observation horizon (its season is not yet completed-and-swept); otherwise it retires. |

Checked against the cases the earlier drafts broke:

| First reconciled value appears at | Settles at |
|---|---|
| Check 1 (+5h) | Check 4 (+24h) — confirmations 1,2,3,4 |
| Check 2 (+9h) | Check 4 (+24h) — confirmations 1,2,3 |
| Check 3 (+15h) | Daily check 1 (+48h) |
| Check 4 (+24h) | Daily check 2 (+72h) |
| Any daily check on days 2-11 | Two further identical daily checks — always still inside the ceiling |
| Daily check on day 12 | Day 14, exactly at the ceiling, by ordinary corroboration |
| Daily check on **day 13** | Day 14 by the **deadline** only: confirmations reach 2, never 3. Settles on deadline |
| Daily check on **day 14** (the last) | Immediately, on the **deadline** only, with one confirmation. Settles on deadline |
| A corroborated change applied at any later check | `consecutiveConfirmations` is 2 on application, so **one** further identical check at or after +24h settles it; otherwise the 14-day deadline does |
| A differing revision first sighted on **day 14** | It has no further check, so it is **staged uncorroborated** at the deadline — retained, unpublished, flagged as seen once, with a staged-review event. This is where I1 is discharged by the operator path instead of by another check, and it is the only such case |

In the **ordinary** case settlement lands exactly at the end of the dense
sequence, so the daily continuation costs nothing at all.

##### The slow post-settlement sweep

A per-session timer after settlement would reintroduce the unbounded
accumulation I3 forbids. Instead, settled classification resources join **one
weekly sweep with a fixed request budget**, modelled at **8 slots per sweep**.

| Property | Rule |
|---|---|
| **Work unit** | One slot = **one request to one classification endpoint** (`results`, `sprint` or `qualifying`) for one session. The sweep re-reads the classification **only** — it never pulls the standings calls that §11.1 counts alongside a *dense* race check, so a race re-read costs 1 request here, not 3. Slots and requests are therefore the same unit. |
| **Queue membership** | **`reconciled.settled` and `reconciled.settled+pending` only.** Every resource is in exactly one of four disjoint sets: the **per-session cadence** (`absent`, `provisional`, every `unsettled` state), the **active sweep** (the two states above), the **operator-review backlog** (`settled+staged`, `review_locked`), or **retired**. Nothing is ever counted in two of them. |
| **Operator-review backlog** | A record with a `stagedCorrection` leaves the active sweep at T9 and moves here. The backlog is **durable but never automatically polled**: it consumes **no sweep slot**, makes **no scheduled provider request**, and does **not** count against the active-membership bound. The only requests it can ever cause are explicit operator verifications, which are manual-recovery traffic (above). It is retained until operator disposition (T12), for as long as that takes, subject to the capacity limit below. |
| **Entry** | A resource joins at the moment it settles — by predicate or on deadline — with `lastSweptAt` initialised to its settlement time, so it takes its turn behind resources that settled earlier rather than jumping the queue. A resource that settles on deadline **while holding a staged payload** goes straight to the operator backlog instead and never enters the sweep. |
| **Cursor** | There is **no single global cursor**. The order is derived from per-resource `lastSweptAt` persisted with the resource record, and each sweep selects the least-recently-swept eligible resources. Deriving the order from persisted per-resource state rather than an index makes it restart-safe, and makes insertion and removal ordinary writes. |
| **Failed attempts** | A failed, empty, malformed or rate-limited read is T6 — no state change to the review slots — but it **consumes its slot and still advances the scheduling key it was drawn on** (`lastSweptAt` for a rotation slot, `lastPriorityAttemptAt` for a priority slot). This is the fairness rule: if a failure left the resource at the head of its queue it would occupy a slot every week and starve everything behind it. A resource failing repeatedly is surfaced by provider health, not by monopolising the sweep. |
| **Priority reservation** | T8 corroboration re-reads are served first but may take **at most half the budget (4 of 8 slots)**; unused priority slots fall through to the rotation, so the rotation is guaranteed **at least 4 slots every sweep**. Without this reservation a wave of pending revisions could consume the whole budget indefinitely and the rotation's maximum revisit interval would not be finite. |
| **Priority ordering** | Priority candidates are drawn **least-recently-attempted first**, ordered by the persisted tuple `(lastPriorityAttemptAt ASC, pendingRevision.firstSeenAt ASC, resourceKey ASC)`. `lastPriorityAttemptAt` is **initialised at T8 to the candidate's own `firstSeenAt`**, so a brand-new candidate sorts by its arrival time and cannot overtake an older one; and every attempt — successful or failed — sets it to `now`, sending that candidate to the back. Both keys are persisted with the record and the third is a stable identifier, so the order is total, deterministic and restart-safe, with no global cursor. |
| **Exit from the active sweep** | The season is `completed` **and** the resource has been swept once after that season's final round. A staged payload no longer holds a resource in the sweep — it is in the backlog instead, which season completion does not touch, so **season completion can neither orphan nor discard a staged payload**. |
| **Re-entry** | After operator disposition (T12) the resource re-enters the active sweep **only if it is still inside the active observation horizon** — its season not yet completed-and-swept. Otherwise it retires: the season is closed and there is nothing further to observe. |

##### The operator backlog is capacity-bounded and fails closed

> **Added 2026-08-22.** Removing staged records from the sweep bounded the
> *request* cost but left the *number* of retained records unlimited. This
> closes that gap without inventing a retention right GridView does not have.

| Property | Rule |
|---|---|
| **Capacity** | A hard maximum of **60 classification-resource records**, chosen to mirror the active-membership ceiling. |
| **Scope** | The limit is **global across seasons**, not per season. A backlog carried over from an earlier season consumes the same capacity. |
| **Per-record size** | Unchanged and still structurally bounded: one immutable `stagedCorrection`, at most one corroborated `competingCorrection`, at most one transient `candidateRevision`. |
| **No automatic eviction** | **No automatic process may delete, evict, overwrite or age out an existing backlog record to make room.** There is no time-based expiry, because GridView has no legal or product approval to discard an unreviewed correction after an arbitrary period. |
| **Release** | Capacity is released only when a record is resolved through **T12**. |

**When the backlog is full, reconciliation fails closed for the affected
correction:**

- the currently published snapshot **remains unchanged**;
- the newly observed correction is **not published**;
- no existing review record is overwritten, displaced or reordered;
- a typed **capacity-exceeded** event is raised and an operator alert fires;
- **production publication remains blocked** for that resource until an operator
  releases capacity through T12.

Failing closed is the conservative direction: the cost is that a genuine
correction waits, which is visible and alarmed, rather than a silent overwrite
of something a human has not yet seen.

**The capacity limit is a storage and operational bound, not a permission.** It
says how many records the system will hold; it does not grant any right to
retain provider payloads. Retention of provider-derived payloads remains subject
to the unresolved licensing, historical-retention and ShareAlike obligations in
§7.6 — nothing here relaxes them.

**Four different limits, deliberately not conflated:**

| Limit | Value | What it bounds |
|---|---|---|
| Active sweep membership | <= 60 resources | How many resources the scheduler may rotate through |
| Operator backlog capacity | <= 60 records | How many unresolved reviews may be retained at once |
| Automatic sweep budget | 8 requests / week | Scheduled provider traffic from the sweep |
| Operator verification | manual recovery | Human-initiated traffic, charged to the §11.3 reserve and subject to the same provider controls |

**Effect on the request-volume arithmetic — stated, not assumed.** Operator
verification is manual recovery, so it is charged to the **existing 20% manual
recovery and retry reserve** already present in §11.3; no new line is added to
the model, and the scheduled figures are unchanged. **That reserve is not
demonstrated to be sufficient for a full backlog verification pass, and no such
claim is made.** On the ordinary-case month the reserve is `232 x 0.20 ~= 46`
requests, while verifying all 60 records at capacity once would cost 60 — more
than a month's reserve. Verification is therefore expected to be occasional and
per-record; a bulk pass at capacity must be paced across months or explicitly
budgeted, and the rate limiter applies to it either way.

**Maximum active membership, calculated.** Using the §11.3 season assumptions —
24 Grands Prix of which 6 are sprint weekends — and the §10.3 polled sessions:

```text
standard weekend  = qualifying + race                        = 2 resources
sprint weekend    = sprint qualifying + sprint + qualifying + race
                                                             = 4 resources

season total, A   = 18 x 2 + 6 x 4                           = 60 resources
```

`A <= 60` is now a **true** bound on active sweep membership, because staged
records leave for the backlog rather than accumulating in the queue. Under the
previous exit rule an unresolved staged record stayed in the sweep indefinitely,
so membership grew across seasons and both figures below were unsound — that was
the P2 finding, and moving the backlog out is what repairs them.

**Rotation revisit interval.**

```text
rotation slots per sweep  >= 4   (8 budget - at most 4 priority)
                          =  8   when no priority candidate exists

full rotation, no priority contention   = ceil(60 / 8) =  8 weeks
full rotation, sustained max contention = ceil(60 / 4) = 15 weeks
```

**So a settled classification resource is re-read at most every 15 weeks, and
normally every 8**, at the season's maximum population; earlier in a season the
population is smaller and the interval shorter. `8 weeks` is the **modelled
ordinary case**; `15 weeks` is the **mathematical upper bound** under sustained
maximum priority contention.

**Corroboration latency — the honest bound.**

> **Corrected 2026-08-22 (PR #8 review, P2).** An earlier draft claimed T8
> corroboration was reachable "within 7 days". With 4 priority slots that is
> false as soon as **5 or more** candidates are eligible in the same sweep, and
> no ordering rule said which 4 were served. The unconditional claim is
> withdrawn and replaced by the queue-dependent bound below.

Let `P` be the number of eligible priority candidates, and `S = 4` the priority
slots per sweep. Under the strict least-recently-attempted order above, a
candidate at queue position `k` is attempted after at most `ceil(k / S)` sweeps,
and no later arrival can overtake it:

```text
attempt within   ceil(P / 4) sweeps  =  ceil(P / 4) weeks

P <= 4    ->  1 week   (the ordinary case: corrections are rare)
P = 20    ->  5 weeks
P = 60    -> 15 weeks  (absolute worst case, P <= A <= 60)
```

Three qualifications, stated rather than glossed:

- The bound is on **attempts**, not on corroboration outcomes. A provider that
  never answers cannot be corroborated by any design; a failed attempt sends the
  candidate to the back of the queue, so `f` failures cost up to
  `(f + 1) x ceil(P / 4)` weeks. That is a provider-availability limit, not a
  scheduling defect.
- `P <= 60` is the absolute ceiling. `P` reaching 60 means every settled
  classification in the season simultaneously changed, which would itself be an
  unstable-source signal long before the queue mattered.
- T4/T10's "3 consecutive non-corroborating sightings" counts **observations of
  that resource**, not calendar sweeps. Under contention a resource's
  observations are spread across many sweeps, so the rule stops a chronically
  unstable resource from claiming priority slots indefinitely — it does **not**
  mean three consecutive weeks and must not be read that way.
- **If the provider fails indefinitely there is no finite corroboration or
  outcome bound at all.** The `ceil(P / 4)` figure bounds attempts only. This is
  a property of depending on an upstream with no SLA (§14.1 R6), stated rather
  than papered over.

Both bounds are finite and calculable from published assumptions, which is what
I4 requires — the design owes a deterministic bound, not a constant frequency.

**I4 is satisfied, and is not being reinterpreted.** I4 requires that a late
correction to a classification resource stay **observable** through a slow
ingestion path that re-reads *that* resource. That path is the sweep, and it
runs for every settled resource inside the active observation horizon. Once a
correction has been observed, corroborated and staged, the I4 path has
**succeeded** for that resource: the correction is in front of a human. Keeping
the record in the polling rotation afterwards would add nothing to
observability — the change is already detected — while making the membership
bound false. Where a human wants a further reading before deciding, the explicit
operator verification above provides it, on request and under the same provider
controls. I4 requires corrections to be observable; it does not require
indefinite provider polling of records whose correction has already been
captured, and nothing above weakens it.

**Scheduled request volume stays constant while the interval stretches:** the
cost is capped at 8 requests per week regardless of how many sessions have
accumulated or how full the operator backlog is, and the active set does not grow
year on year because of the exit rule. **The backlog is a retention obligation,
not a scheduled-polling obligation** — it holds at most 60 records durably and
issues no scheduled request, so it can never affect the sweep budget or the
intervals above. Operator verification can issue requests, but only when a human
asks, and it is charged to the manual-recovery reserve rather than to the sweep.

**Why the daily standings job cannot substitute for this.** I4 is about the
resource that changed. §11.1 models a session classification and the
championship standings as **separate calls**, so a penalty applied weeks later
moves `driverstandings` and `constructorstandings` while `results` for that
session is never re-read. A design polling only standings would satisfy the
words of I4 and still never present the corrected classification to §10.9's
staged-review path. The sweep therefore re-reads the classification endpoint
itself.

##### Operator-visible outcomes

Structured events, following the existing Worker logging conventions
(`services/edge-api/src/logging/logger.ts`):

| Event | Raised when |
|---|---|
| `reconciled.published` | T0 / T0b — a first reconciled write, or a reconciled payload replacing a provisional one |
| `reconciled.overwrite` | T3 — a reconciled payload replaced another. **Every** overwrite, per ADR 0020 D2.7 |
| `reconciled.staged_correction` | T9, and a pending revision retained unapplied at the 14-day deadline. **The existing staged correction.** Distinct from the above, per D2.8 |
| `reconciled.verification_requested` | An operator explicitly requested verification of one backlog record. Carries the requesting principal, so manual traffic is attributable |
| `reconciled.candidate_observed` | T11 — a **competing candidate** was seen once, during an operator verification, against an already-staged correction. Not a staging event: nothing is staged and nothing is published |
| `reconciled.candidate_corroborated` | T11b — that candidate met the two-observation rule independently across two verifications and became a second review entry; the record is now `review_locked` |
| `reconciled.backlog_capacity_exceeded` | A correction could not be staged because the 60-record backlog is full. **Typed, alarmed, and fails closed**: nothing is published and nothing is overwritten |
| `reconciled.review_disposed` | T12 — an **operator** published, discarded or replaced a review entry. The only event that can accompany a content change out of the backlog, and the only one that releases backlog capacity |
| `reconciled.settled` / `reconciled.settled_on_deadline` | The predicate fired, or the 14-day ceiling did |
| `reconciled.rejected_superseded` | T5 |
| `reconciled.unstable_source` | Three consecutive non-corroborating sightings (T4) |
| `reconciled.clock_regression` | The monotonic assignment in ADR 0020 D1.10 had to advance a snapshot timestamp past a backwards-moving wall clock |

Field discipline is binding (D2.9): the GridView resource key, an enumerated
event name and decision, revision **hashes truncated to a fixed length**,
integer counters and ISO-8601 timestamps. **No credentials or authorization
material, no raw upstream response bodies, no unbounded provider-supplied
strings, and nothing personal.** Provider identifiers stay internal (§10.8).

##### How the design satisfies each invariant

| # | Satisfied by |
|---|---|
| I1 | While unsettled, the daily continuation runs precisely *because* the resource is unsettled, so a pending revision always has a next check; T6 stops a failed check from consuming it; the deadline stages rather than silently drops it. While settled, T8 puts the candidate in a **totally ordered, least-recently-attempted priority queue** whose position can only improve, so an attempt is reached within `ceil(P / 4)` sweeps — 1 week in the ordinary case and at most 15 weeks at the absolute ceiling. Finite and defined, which is what I1 requires; the withdrawn "within 7 days" claim was a latency promise, not the invariant. |
| I2 | The predicate counts **3 consecutive identical reads from wherever the revision was first published**, and is evaluated at every check from +24h onward. The table above walks first-publication at checks 1, 2, 3, 4 and later; every one settles. Nothing depends on a window that has already passed. |
| I3 | 4 dense checks; at most 13 daily continuations; a hard `anchor + 14 days` ceiling; and a post-settlement sweep whose cost is a fixed weekly budget rather than a per-session timer, with a defined exit from the sweep set. Staged records leave the sweep for the operator backlog, which is **never automatically polled** and is itself capped at 60 records with a fail-closed overflow, so an unresolved review can grow neither the active membership, nor the scheduled request budget, nor storage without limit. Nothing that issues a scheduled request accumulates without bound. |
| I4 | The sweep re-reads **the same classification resource** — `results`, `sprint` or `qualifying` for that session — which is what feeds the §10.9 staged-review path, for every settled resource inside the active observation horizon. The daily standings job is explicitly **not** counted towards this. Once a correction is staged the I4 path has *succeeded* for that resource and it moves to the backlog; that is the completion of I4, not an exception to it (see the sweep section). Beyond that point further provider observation of the record is an explicit **operator verification**, never a scheduled poll — I4 asks that a correction reach a human, and at that point it has. |
| I5 | Publication is unaffected by settling: the ordinary case publishes at check 1, `+5h` after the scheduled start. Settlement at `+24h` terminates polling; it does not delay data. The documented C7 miss where Jolpica omits the optional `time` (§10.4) is unchanged. |

##### Resulting request-volume assumptions

- **Ordinary case: 4 checks per polled classification resource** — the dense
  sequence only. This is what §11.1 already models, so the reconciliation
  figures in §11 are **no longer a lower bound** for the ordinary case.
- **Worst case: 17 checks** per resource **on the per-session cadence**, at the
  14-day ceiling. Sweep re-reads are additional and are bounded by the weekly
  budget, not by this count.
- **Slow sweep: a constant ~8 requests per week** (~35 per month) for the whole
  settled population, independent of how many sessions have completed. Priority
  corroboration re-reads are served *inside* that budget, not on top of it.
- No aggressive polling and no tight retry loop at any point.

Jolpica also runs on a slow independent cadence for resources that have nothing
to do with a session: calendar **every six hours** (§11.2), participants and
circuits weekly,
standings daily during the season (which is what catches a penalty applied days
after a race).

### 10.5 No polling during a session, and no year-round high-frequency scheduler

**Explicit correction of the superseded model.** Version 0.1 documented that the
*implemented* scheduler in `services/edge-api/src/sync/scheduler.ts` uses fixed
intervals with no event awareness — `standings` and `results` every 15 minutes —
which under a 15-minute cron would issue roughly **415 upstream requests per
day, every day of the year**, polling at race-day cadence in February.

That model is superseded and must not be carried into Phase 9B. The design here
is event-driven: outside a session's post-session windows, only the slow
metadata cadence in §10.4 runs. §11 quantifies the difference.

There is **no polling at all while a session is in progress**, which is both a
licence requirement for OpenF1 and consistent with C5 and C8.

### 10.6 Last-known-good is always served

If either upstream fails, is rate-limited, returns an inconsistent payload or
disappears entirely, **the last published snapshot remains publicly available
and unchanged**. This is requirement T2 and is already enforced by the existing
test `preserves the active snapshot after provider failure`.

A failed fetch updates provenance and health state only. It never deletes,
truncates or downgrades a published snapshot.

### 10.7 Provenance recorded per synchronized resource

Internal only. Every synchronized resource retains:

| Field | Meaning |
|---|---|
| `provider` | `openf1` or `jolpica` |
| `providerResourceRef` | Provider-side anchor where one exists — OpenF1 `session_key` / `meeting_key`, Jolpica `season`/`round`. Null where the provider exposes none. |
| `providerVersion` | Provider-declared version where available. **Null for both current candidates** — neither exposes one (§8.6). |
| `fetchedAt` | GridView's own fetch time. This is the only reliable time anchor either source permits. |
| `sessionIdentity` | GridView's session identity for the record. |
| `state` | `provisional` or `reconciled`. |
| `reconciledAt` | When a reconciled write last replaced or confirmed the record. Null while provisional. |
| `contentRevision` | Stable hash of the normalized payload — **revision identity, not ordering**. A hash carries no temporal information, so it can establish that two payloads are the same or different but never which came first. Used for equality (idempotent re-checks), for corroboration, and as the key of the superseded ledger. It does **not** order reconciled writes; nothing available from these sources does (§10.9.1). |
| `pendingRevision` | A differing reconciled payload seen once and awaiting corroboration on the next check (§10.9). Null when none. |
| `supersededRevisions` | Every `contentRevision` **previously stored for this resource and since replaced**. A revision in this set is never re-applied. Note the limit: it can only block revisions GridView once stored, so an older payload it never stored is **not** caught (§10.9.1). |
| `sourceObservedAt` | When the **current** `contentRevision` was **first** observed for this resource. **Internal reconciliation state only — never published** ([ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md) D1.12). Persisted with the revision; a restart or an identical re-fetch never resets it (§10.7.1). |
| `settled` | Whether the resource's value has stopped moving, under the settling predicate specified in §10.4.1. A settled record never accepts a change automatically. |
| `conflictOutcome` | Which rule in §10.9 fired, and what it decided. |

#### 10.7.1 `sourceUpdatedAt` — decided: publish the first-observation proxy

> **Decided (2026-08-21) in
> [ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md) §1.**
> This section previously recorded a blocking, undecided design item. E5a half
> (a) is now closed: the proxy is **adopted**, ADR 0005 carries a qualification
> note and the OpenAPI description states the substituted semantics. What
> follows records the decision and its limits, not an open question.

The existing contract requires a value neither adopted source can supply:

| Existing requirement | Where |
|---|---|
| `ProviderSeasonSource.sourceUpdatedAt` is a required non-null `string` | `services/edge-api/src/providers/formula-one-provider.ts` |
| `SnapshotMeta.sourceUpdatedAt` is required; a snapshot missing it is rejected as `invalidResponse` before persisting | [ADR 0005](../adr/0005-snapshot-conflict-and-freshness.md) |
| It means *the age or revision of the underlying source data*, and is the **primary** snapshot-conflict key | [ADR 0005](../adr/0005-snapshot-conflict-and-freshness.md) |

Neither OpenF1 nor Jolpica publishes an update timestamp, a version or a usable
`Last-Modified` (§8.6). And §10.9 forbids substituting fetch or generation time
for source recency — as does ADR 0005 itself.

**The adopted rule works at two levels, and only the second is published.** The
field stays **required** and keeps its wire shape — a UTC date-time string.
Nothing becomes nullable, the conflict semantics are not re-keyed, and no client
or Drift change follows.

*Internal, per resource* (ADR 0020 D1.1-D1.3, D1.12):

- `sourceObservedAt` is stamped when a `contentRevision` **becomes published for
  that resource**, using the observation time of the check at which it was
  **first seen** — the T2 time in §10.4.1, not the corroborating check and not
  the write.
- Re-reading identical normalized content **never** advances it, so repeated
  polling of stale content does not keep refreshing its apparent age.
- It is **persisted with the revision**. A Worker restart, a redeploy or another
  identical fetch must not reset it while that revision remains current.
- It drives reconciliation only. **It is never projected to the wire.**

*Published, per snapshot key* (ADR 0020 D1.7-D1.11):

- `snapshotRevision` is a stable hash of a **deterministic canonical
  serialization of the normalized public `data` payload only**. Envelope,
  provenance, transport and time-varying metadata are all excluded —
  `requestId`, `generatedAt`, `sourceUpdatedAt`, `snapshotObservedAt`,
  `staleAfter`, ETags, server-stale flags, provider timestamps and identifiers,
  `fetchedAt`, and retry/reconciliation state — and `contentVersion` is never
  fed recursively into its own input. **ADR 0020 §1 "The canonical hash input"
  is binding** and fixes key ordering, array ordering, null-versus-absent
  normalization, UTC date form, numeric form, schema-version handling and
  publication-transaction atomicity.
- `snapshotObservedAt` is the first observation of *that* revision, and is what
  `meta.sourceUpdatedAt` carries. An identical revision keeps its original
  timestamp; any differing revision gets a new one.
- The assignment is **strictly monotonic** per snapshot key:
  `snapshotObservedAt := max(now, previous + 1 millisecond)`. This is a **local
  monotonic publication clock**: whenever the `previous + 1 ms` branch wins — two
  revisions inside one millisecond, or a backwards clock step — the value stops
  being a literal wall-clock observation and is only a conservative local
  ordering proxy. Each activation raises an operational event (ADR 0020 D1.11a).
- `fetchedAt` is never published under this field. `generatedAt` never
  substitutes for it. `contentRevision` and `snapshotRevision` remain identity,
  not ordering.

> **Corrected 2026-08-22 (PR #8 review, P1).** The snapshot-level value was
> previously defined as the **maximum** `sourceObservedAt` across contributing
> resources. That is non-decreasing only while the contributing set is stable:
> dropping the resource that supplies the maximum — a withdrawn entry, a
> membership change, a narrowed filter — makes the next snapshot's
> `sourceUpdatedAt` *older*, and ADR 0005 rule 1 rejects it before its differing
> `contentVersion` or later `generatedAt` is even consulted. A legitimate
> removal could then never reach clients. Binding the timestamp to the snapshot
> revision, with the strictly monotonic assignment above, removes that failure
> mode entirely and needs no wire, client or Drift change.

What it gives:

- It is **not** the fetch time of the current request, so it is stable and
  reproducible: the same content always carries the same timestamp for as long
  as it remains current.
- It is **strictly increasing per snapshot key** by construction (ADR 0020
  D1.10), independently of what happens to the contributing resource set. That
  keeps ADR 0005 rule 2 (newer applies) always firing for a changed snapshot,
  makes rule 1 (older rejects) unreachable against GridView's own publication
  sequence, and makes the equal-timestamp branches (rules 3 and 4) unreachable
  for successive snapshots on one key.
- **Equality and clock regression are handled explicitly**, not assumed away:
  the `max(...)` absorbs a backwards clock step, at the cost of running ahead of
  wall clock by at most the size of that step, which is logged. The 1-millisecond
  tick requires the published representation to keep millisecond precision.

**What it does not give, stated plainly because two earlier drafts of this
section got it backwards.**

1. **It is not sound ordering.** See §10.9.1: without a source recency signal,
   two reconciled payloads cannot be ordered in general, and the
   superseded-revision ledger narrows that gap without closing it. A claim that
   the ledger makes ordering by observation time *sound* was wrong and is
   withdrawn. Self-consistency of GridView's own write sequence is not the same
   property: if a stale replica supplies genuinely older content, GridView
   publishes it carrying a *newer* `sourceUpdatedAt`.
2. **It makes data look fresher than it is, by up to one polling interval.**
   If upstream changed at `t0` and GridView first observed it at `t1 >= t0`,
   then the age a consumer computes is `now - t1`, which is **smaller** than the
   true `now - t0`. So the proxy is an upper bound on the change time and a
   **lower bound on the age** — and a lower bound on age means data appears
   *newer*, not older. An earlier draft asserted the opposite and used it as an
   argument in the proxy's favour; that was wrong twice over, and the error
   mattered because this paragraph exists to justify amending a public-contract
   field that ADR 0005 defines as source-data age.

The understatement is bounded by the polling interval — up to six hours for
calendar data, less around a session. It is a **cost** the decision accepts, not
a point in its favour, and every public surface describing the field must say
so.

**The alternative that was rejected.** Re-keying change detection on
`contentRevision` and demoting `sourceUpdatedAt` to advisory or nullable was
weighed and not taken. It is the larger change — ADR 0005, the OpenAPI contract,
the Flutter remote parser, the Drift write path and the client conflict rule —
and it buys less: `contentRevision` is **identity, not ordering** (§10.7), so it
can tell you a payload differs but never which of two differing payloads is
newer. It would remove the need to publish a value GridView cannot derive
without solving §10.9.1 at all, which is why both halves of E5a were decided
together. Inventing a value — publishing fetch time under this field — was never
an option.

**Where it lands in the implementation.** Deriving `sourceObservedAt` requires
the previously stored revision, which a stateless adapter does not have, so it
is **coordinator state**, not adapter state (gap G4), and it must be persisted
alongside the other §10.7 provenance fields (gap G9). `snapshotRevision` and
`snapshotObservedAt` sit one level higher again — they belong to the
**publication** path (`snapshots/generator.ts` → `publication/publisher.ts`),
are persisted per snapshot key, and are assigned inside the same transaction
that publishes the snapshot, so the monotonic guarantee survives a crash between
generation and publication.

---

### 10.8 Provider metadata must not leak into the public contract

None of §10.7 appears in the public v1 DTOs unless the existing contract already
requires it. The public API keeps the freshness and staleness semantics it
already has. This is requirement T4, already enforced by
`test/contract/fixtures.test.ts` and `test/contract/generated-snapshots.test.ts`.

Provider identifiers in particular stay internal: `driver_number`, `team_name`,
`session_key`, `meeting_key`, `driverId`, `constructorId` and `circuitId` are
mapping inputs, never public GridView IDs (T7, Backend Scheme §8.1).

### 10.9 Conflict rules

**Governing rule: a reconciled snapshot is never replaced by a provisional one,
and never on fetch order.** Both halves hold unconditionally. Whether it can be
replaced by a genuinely *older reconciled* payload is a different question, and
the honest answer is that the rules below make it unlikely rather than
impossible — see §10.9.1. State and content, never local time, gate every write:

```text
contentRevision = stable hash of the normalized payload for the resource

accept the incoming write only if
    stored is absent
  or
    incoming.state == reconciled and stored.state == provisional
  or
    incoming.state == reconciled and stored.state == reconciled
        and not stored.settled
        and incoming.contentRevision != stored.contentRevision
        and incoming.contentRevision is CORROBORATED
  or
    incoming.state == provisional and stored.state == provisional
        and incoming.fetchedAt > stored.fetchedAt

where CORROBORATED means the same contentRevision was returned on two
consecutive reconciliation checks (§10.4), not merely once
  AND that contentRevision does not appear in supersededRevisions

and where stored.settled is true, the write is NOT accepted; it is STAGED
for review instead (see "Settled records" below)
```

**`not stored.settled` is part of the predicate, not a footnote.** Without it a
settled resource returning a new, corroborated, non-superseded payload satisfies
the accept branch and is published automatically — which is precisely what the
settled rule exists to prevent. Staging is a distinct outcome from accepting and
from rejecting: the payload is retained, the published snapshot is unchanged,
and an operational signal is raised.

**Corroboration alone is not enough; the ledger narrows the gap without closing
it.**
Repetition across fetches shows only that a value is stable at the source being
read — not that it is *current*. A stale replica, or a cache consistently
serving a pre-penalty classification, will return the same old payload on two
consecutive checks and would otherwise be corroborated and written, rolling the
stored result backwards.

So every revision that has ever been replaced is remembered:

```text
supersededRevisions = the set of contentRevisions previously stored for this
                      resource and since replaced

a revision in supersededRevisions is NEVER re-applied, however many
consecutive checks return it
```

Re-reading a revision **GridView once stored** is therefore inert no matter how
persistent the stale source is. A genuinely new correction has a revision that
has never been stored, so it is unaffected by the ledger and is accepted on
corroboration as before.

**The limit is the same fact stated the other way round.** The ledger only
remembers revisions that were once current *here*, so an older payload GridView
never stored is invisible to it: two consecutive reads corroborate it and the
predicate accepts it while the record is unsettled. That residual rollback path
is documented in §10.9.1 and is one of the things E5a must take a position on.
Nothing in this section should be read as closing it.

**For a `settled` record the bar is higher still.** A corroborated, non-superseded
change to a settled resource is **not applied automatically**; it is staged and
raises an operational signal for review. Results are occasionally corrected weeks
later, so the path must exist — but at that distance from the event a silent
rewrite is more likely to be a source defect than a real correction.

**`reconciledAt` orders nothing.** It records *when GridView last confirmed* a
record; it is never used to decide which of two differing reconciled payloads is
newer. Jolpica exposes no update timestamp, no version and no usable
`Last-Modified` (§8.6), so **fetch order cannot demonstrate source order.**
Ordering reconciled writes by local time would let a stale replica or a cached
pre-penalty classification, simply because it was fetched later, overwrite a
newer and correct stored result — regressing published positions or points. It
would also contradict
[ADR 0005](../adr/0005-snapshot-conflict-and-freshness.md), which forbids
substituting generation time for source recency.

**Corroboration and the ledger reduce the risk; they do not eliminate it.** A
differing reconciled payload changes nothing on first sight and must return on
the next check before it is written, so a single anomalous read is inert, while
a genuine correction persists across checks and is accepted at a cost of one
check interval — well inside C7. But see §10.9.1: this is mitigation, not proof
of ordering, and it must not be described as though it were.

#### 10.9.1 Reconciled ordering cannot be made sound from these sources

**Without a source-provided timestamp or version, two reconciled payloads cannot
in general be ordered.** That is a property of the sources, not a gap in the
rules above, and three successive attempts in review to close it with a cleverer
rule each left a hole. The remaining hole is concrete: a stale replica may serve
an **older payload GridView never stored**. Its hash is absent from
`supersededRevisions`, because the ledger only remembers revisions that were
once current here; two consecutive reads corroborate it; and the predicate
accepts it while the record is unsettled. Positions or points roll back.

What the rules actually achieve:

| Mechanism | Catches | Does not catch |
|---|---|---|
| Corroboration | A single transient anomalous read | A persistently stale source |
| Superseded-revision ledger | Re-serving a revision GridView previously stored and replaced | An older revision GridView never stored |
| `settled` staging | Silent late rewrites of stable records | Anything before settlement |

**This is the same root cause as §10.7.1** — no source recency signal exists —
and it was folded into the same decision (E5a). Three options were open:

1. **Accept the residual risk** with the mitigations above, and add monitoring
   that surfaces any reconciled overwrite for inspection rather than trusting it
   silently.
2. **Require corroboration plus review for every reconciled overwrite**, not
   only for settled records — safer, at the cost of operator load.
3. **Re-key on a source-derived signal** if one can be found, for example a
   provider-supplied revision or an ordering derivable from the data itself.

> **Decided (2026-08-21) in
> [ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md) §2:
> option 1.** The residual risk is **accepted with monitoring**. Option 2 was
> rejected as disproportionate — the ordinary case today is a first reconciled
> write with nothing stored before it, and gating those on human review would
> make routine publication depend on an operator. Option 3 is **not available**:
> neither source publishes a version, an update timestamp or a usable
> `Last-Modified`, and nothing in the payloads orders two classifications.

The mitigations that come with that acceptance are binding, not advisory
(ADR 0020 D2.1-D2.9), and each is already stated above or in §10.4.1:
two-consecutive-check corroboration before any unsettled reconciled overwrite;
the superseded-revision ledger; no ordering by fetch time, `generatedAt`,
`reconciledAt` or hash comparison; provisional never replacing reconciled;
staging rather than applying a change to a settled record; idempotent identical
payloads. Added by the decision: **every reconciled overwrite raises a safe
operational event**, and a corroborated change to a settled record raises a
**distinct** staged-review event, with the bounded, non-personal field
discipline in §10.4.1.

**Nothing here should be read as an assurance that reconciled writes are
correctly ordered.** They are ordered on a best-effort basis with a documented
residual failure mode, and the failure mode above is **not** closed by the
decision: a persistently stale replica may still return an older revision that
GridView never previously stored, and neither corroboration nor the ledger can
prove that it is current. The withdrawn absolute assurance — that stale or
superseded reconciled data can never replace newer data — stays withdrawn and
must not reappear in any document, test name or exit criterion.

**Identical payloads are a no-op.** When `incoming.contentRevision` equals the
stored one, nothing is written; only the confirmation time is refreshed. This
keeps re-checks idempotent and keeps `reconciledAt` meaningful as "last
confirmed".

**Settled records.** `settled` marks a resource whose value has stopped moving,
under the settling predicate specified in §10.4.1 — three consecutive checks
returning the published revision, never evaluated before the +24h check. The
behaviour here is fixed regardless: a settled record **never** accepts a change
automatically. A corroborated, non-superseded change
to a settled resource is **staged** — retained, published snapshot unchanged, and
an operational signal raised. The path must exist, because results are corrected
weeks later on occasion, and I4 requires the ingestion route that feeds it to
survive settlement.

**The `stored is absent` case must come first, and it is not a formality.**
Without it the predicate rejects the very first write for a session, because
every other branch needs something stored to compare against. That would mean a
new session — or a whole new season — could never publish its first result. It
is also the **normal** case today: with the OpenF1 path locked (§10.2), every
result arrives as a first reconciled write with nothing stored before it. An
implementation that evaluates the later branches against absent `stored` state
would also dereference nothing.

A provisional write against a reconciled record is **rejected and logged**, not
merged. This composes with the existing `SnapshotConflict.decide` rule rather
than replacing it.

| # | Conflict | Rule |
|---|---|---|
| 1 | **Mismatched driver identifier** | Join on `driver_number` scoped to the season. If no Jolpica driver matches, **fail validation for that resource** and do not write. Never invent an identifier (Backend Scheme §8.1). |
| 2 | **Mismatched constructor identifier** | Resolve through the curated mapping registry (M1). An unmapped constructor name **fails validation** and raises an operational signal; it does not fall back to string matching. |
| 3 | **Penalty or post-session classification change** | Jolpica is authoritative. A reconciled write replaces provisional positions, points and status wholesale for that session — never field-by-field, which could leave a record internally inconsistent. |
| 4 | **Disqualification** | Same as 3. OpenF1's `dsq` boolean produces a provisional disqualification; Jolpica's `positionText` and `status` are authoritative on reconciliation. A provisional record must never *remove* a disqualification a reconciled record asserted. |
| 5 | **Corrected championship totals** | Jolpica standings are authoritative. OpenF1 `points_current` is provisional and is replaced, not merged. A *reconciled* correction of a previously reconciled total is subject to the corroboration rule above, so a single transient stale read cannot regress a total — but a **persistently** stale source serving a total GridView never stored can, per §10.9.1. Where the two sources disagree at reconciliation time, the disagreement is recorded in `conflictOutcome` before the reconciled value is written. |
| 6 | **Missing sprint or qualifying data** | Absence is never written as an empty result. The resource stays at its previous state and is retried on the §10.4 cadence. A session with no result yet is *unavailable*, which is distinct from *empty* — the same distinction the Home module already enforces via materialization rather than row count. |
| 7 | **One provider updates before the other** | Expected and normal; it is the whole design. Provisional data may lead reconciled data by up to 24 hours. The reverse — Jolpica reconciling before OpenF1 has been fetched at all — simply skips the provisional write; §10.9's governing rule already forbids a later provisional write from overwriting it. |
| 8 | **Beta championship endpoint returns nothing** (M3) | Treated as case 6: no write, retry on cadence, reconcile from Jolpica. A beta endpoint going silent must degrade to *slower*, never to *wrong*. |

### 10.10 Independent adapters

`OpenF1Provider` and `JolpicaProvider` are separate implementations of the
existing `FormulaOneProvider` seam. Neither knows about the other. Reconciliation
is a **coordinator** concern, above both adapters, not a cross-adapter
dependency.

Consequence: **either source can be removed without changing the Flutter-facing
API contract.** If OpenF1 becomes unusable, GridView loses 30-60 minute
freshness and falls back to Jolpica-only reconciliation. If Jolpica becomes
unusable, GridView loses reconciliation and historical depth. In neither case
does the public v1 contract change, and in neither case does the app need a
release.

This requires the interface work recorded as G4 in Appendix D: the existing
single-call `fetchSeasonSource(season, jobs)` cannot express two sources with
different roles and different per-job failure outcomes.

> **The coordination mechanism was implemented in Phase 9B-4**
> ([ADR 0023](../adr/0023-multi-source-provider-coordination.md)), closing G4.
> Each source is an independent port asked for one resource at a time; the
> coordinator above them is the only component that knows both, owns role and
> capability policy, and selects by declared role alone. **Neither adapter
> exists yet**, so nothing consumes the seam: it is dormant, and no provider
> request is possible. Removing either source still requires no public v1
> contract change — that property is now structural rather than aspirational,
> because no adapter is able to depend on the other's existence.

---

## 11. Expected request volume

### 11.1 Cost per polled session

Neither source supports conditional requests (§8.6), so every attempt is a full
fetch.

| Session type | OpenF1 per attempt | Jolpica per check |
|---|---|---|
| Qualifying / Sprint Qualifying | `sessions` 1 + `session_result` 1 = **2** (+1 `drivers` on the first attempt only) | `qualifying` 1 = **1** |
| Sprint | `sessions` 1 + `session_result` 1 + `championship_drivers` 1 + `championship_teams` 1 = **4** (+1 `drivers` once) | `sprint` 1 + `driverstandings` 1 + `constructorstandings` 1 = **3** |
| Race | same as Sprint = **4** (+1 `drivers` once) | `results` 1 + `driverstandings` 1 + `constructorstandings` 1 = **3** |

Worst case, all attempts and checks exhausted:

| Session type | OpenF1 (4 attempts) | Jolpica (4 checks) | Total |
|---|---:|---:|---:|
| Qualifying | 4x2 + 1 = 9 | 4x1 = 4 | **13** |
| Sprint | 4x4 + 1 = 17 | 4x3 = 12 | **29** |
| Race | 4x4 + 1 = 17 | 4x3 = 12 | **29** |

Expected case, first attempt and first check succeed:

| Session type | OpenF1 | Jolpica | Total |
|---|---:|---:|---:|
| Qualifying | 3 | 1 | **4** |
| Sprint / Race | 5 | 3 | **8** |

**The Jolpica column of the expected-case table does not apply to
reconciliation.** OpenF1 stops early (§10.3); Jolpica does not — the dense
sequence always runs all four checks, because settling needs three consecutive
confirmations and is never evaluated before +24h (§10.4.1). Jolpica's ordinary
per-session cost is therefore the **4-check** figure in the worst-case table
above. See §11.3.1.

> **A publication run rereads every accepted round (owner decision O-3,
> 2026-09-27).** The tables above model a Jolpica race check as 3 requests.
> The coordinated runtime has no per-resource carry-over: season assembly
> publishes one snapshot built from one run. So a publication run reads the
> six season-level requests (calendar 1, circuits 1, participants 2, both
> standings 2), every round with an accepted classification (`k`), and every
> unaccepted round whose check is due (`d`).
>
> | Case | 3-request model | O-3 |
> |---|---:|---:|
> | One race check, first round of a season | 3 | `6 + 0 + 1` = 7 |
> | One race check, 15 rounds already accepted | 3 | `6 + 15 + 1` = **22** |
> | Dense post-race day (4 checks, `k = 15`), plus up to 4 calendar observations | 12 | up to **92** |
> | Manual reconstruction of a 23-round season | - | at most **29** |
>
> The hourly peak stays at or below 29 requests, under 6% of the 500-per-hour
> limit in §11.4. The volume against a volunteer-run source is still about
> seven times the modelled one. The reduction path is per-resource carry-over
> (decision-pack O-5 option b), and it was not taken. The weekly eight-slot
> sweep of §10.4.1 is subsumed. Every publication run rereads every settled
> round, and the weekly circuits and participants refresh makes at least one
> such run every seven days. These are modelled figures, not measurements;
> §11.6 Q3 still applies. The planner that produces them is dormant
> (Implementation Plan §14.0.31), and no request has been made.

### 11.2 Baseline, off-event

**The baseline contains no OpenF1 request.** An earlier version of this table
included a daily OpenF1 `sessions` lookup. That was a defect: it sat outside the
provisional path, so the §10.2 bound-or-skip rule did not gate it, and on an
event day it could have fired **inside OpenF1's live window**. It is removed.

Session schedules come from **Jolpica's calendar**, which already carries
`FirstPractice`, `SecondPractice`, `ThirdPractice`, `Qualifying`, `Sprint` and
`SprintQualifying` times (§8.4) and is fetched every six hours anyway (see
below). Jolpica has no live
window, so a schedule lookup there is unconditionally safe.

**Every OpenF1 request without exception belongs to the gated provisional path
of §10.2 and §10.3.** There is no other route by which GridView contacts OpenF1
— no baseline poll, no metadata refresh, no health check. That is what makes the
skip rule total rather than partial.

| Job | Source | Cadence | Requests/day |
|---|---|---|---:|
| Calendar / races, including session times | Jolpica | **every 6 hours** | 4 |
| Driver + constructor standings | Jolpica | daily, in season | 2 |
| Participants and circuits | Jolpica | weekly (3 calls) | 3/7 ≈ 0.4 |
| **Total, in season** | | | **≈ 6.4 / day** |
| **Total, off season** (standings weekly) | | | **≈ 4.7 / day** |

> **Ownership note 2026-09-23 (v1.8).** Under
> [ADR 0026](../adr/0026-season-participation-semantics-and-derivation.md) the
> participants identity refresh is `/{season}/drivers/?limit=100` and
> `/{season}/constructors/?limit=100`. Participation is derived from the race
> classifications the session reconciliation path (§10.4, §11.1) already
> fetches, so no additional result request exists. The "participants and
> circuits (3 calls)" line above is left as modelled. Before runtime wiring it
> must be reconciled so that each request is counted at its actual owning
> resource. None of these figures has been measured.

**The calendar is fetched every six hours, not daily, for two reasons.**
`GridView_Backend_Scheme.md` §25 sets a calendar-freshness target of **≤ 6
hours** outside an event, and a daily fetch would miss it by a factor of four.
More importantly, the Jolpica calendar is now the **trigger source for every
session job** (§10.4): a schedule change observed late does not merely show a
stale date, it delays or misses the result checks that hang off it. Six-hourly
polling costs three extra requests a day against a 500-per-hour limit, which is
not a meaningful cost.

### 11.3 Weekend and monthly totals

Assumptions: 24 Grands Prix per season of which 6 are sprint weekends (25%); the
season spans about 9 months, averaging 2 race weekends per calendar month.

| Scenario | Worst case | Expected case |
|---|---:|---:|
| Standard weekend (Qualifying + Race) | 13 + 29 = **42** | 4 + 8 = **12** |
| Sprint weekend (SQ + Sprint + Q + Race) | 13 + 29 + 13 + 29 = **84** | 4 + 8 + 4 + 8 = **24** |

Season month with two race weekends, one in four being a sprint weekend:

| Component | Formula | Worst case | Expected |
|---|---|---:|---:|
| Off-event baseline | `30 x 6.4` | 192 | 192 |
| Weekends | `1.5 x 42 + 0.5 x 84` / `1.5 x 12 + 0.5 x 24` | 105 | 30 |
| Subtotal | | 297 | 222 |
| Manual recovery and retry reserve (20%) | | 59 | 44 |
| **Monthly total** | | **≈ 356** | **≈ 266** |
| **With 2x safety margin** | | **≈ 712** | |

**Peak day** — the Saturday of a sprint weekend, carrying both the Sprint and
Qualifying post-session windows:

```text
baseline 6.4 + Sprint (17 + 12) + Qualifying (9 + 4) = ~48 requests/day
```

Split by source on that day: **OpenF1 ≈ 26**, **Jolpica ≈ 22** — baseline 6.4
plus Sprint 12 plus Qualifying 4, consistent with §11.3.

#### 11.3.1 What the settling design adds

> **Updated (2026-08-21).** §10.4.1 is now specified, so the reconciliation
> figures are no longer open-ended. Two corrections follow.

**The "Expected case" column overstates nothing for OpenF1 and understates
Jolpica.** OpenF1 genuinely stops early (§10.3). Jolpica does **not**: the dense
sequence always runs all four checks, because settling requires three
consecutive confirmations and is never evaluated before +24h. So Jolpica's
*ordinary* per-session cost is the **4-check** figure in the worst-case table of
§11.1, not the one-check figure.

**Continuation and post-settlement traffic are now bounded rather than
unknown:**

| Component | Bound |
|---|---|
| Dense sequence | Exactly 4 checks per polled classification resource |
| Daily continuation | 0 in the ordinary case (settlement lands at +24h); at most 13, at the `jolpica_anchor + 14 days` ceiling |
| Per-resource ceiling, **per-session cadence only** | **17 checks**. This is not a lifetime total: sweep re-reads follow settlement and are bounded by the weekly budget instead (§10.4.1) |
| Slow post-settlement sweep | A **constant 8 slots per week** (≈ 35 per month, since `8 x 52 / 12 ≈ 34.7`) for the entire settled population, independent of how many sessions have completed. One slot = one classification request |

Modelled Jolpica-only monthly totals, which is the operative case while the
OpenF1 path stays locked. Both lines assume a season month with two race
weekends, one in four of them a sprint weekend (§11.3):

| Case | Formula | Monthly | Reading |
|---|---|---:|---|
| Ordinary | `192 baseline + (1.5 x 16 + 0.5 x 32) weekends = 232`, `+20%` reserve `= 278`, `+35` sweep | **≈ 313** | **Modelled scenario**, not a bound. Every resource settles at +24h and the sweep runs at full budget |
| Pathological, every resource to the 14-day ceiling | `192 + (1.5 x 68 + 0.5 x 136) = 362`, `+20%` reserve `= 434`, `+35` sweep | **≈ 469** | **Upper bound** for a season month under these assumptions. It deliberately double-counts: a resource still on the daily continuation has not settled and so is not yet in the sweep |

Component derivations, so each figure can be checked rather than trusted:

```text
baseline      30 x 6.4/day = 192      calendar 4/day (6-hourly) + standings 2/day
                                      + participants/circuits 3/week (§11.2).
                                      All Jolpica; the baseline holds no OpenF1 request.

ordinary weekend, Jolpica, 4 dense checks per resource (§11.1 worst-case column)
  standard    qualifying 4x1 + race 4x3                       = 16
  sprint      SQ 4x1 + sprint 4x3 + qualifying 4x1 + race 4x3  = 32

ceiling weekend, 17 checks per resource instead of 4
  standard    qualifying 17x1 + race 17x3                     = 68
  sprint      17 + 51 + 17 + 51                               = 136

month         1.5 standard + 0.5 sprint weekends
sweep         8 slots/week x 52/12                            ≈ 35
reserve       +20%, the existing §11.3 manual-recovery and retry allowance
```

**No headroom claim is made from these figures, and none may be.** Jolpica
publishes a **per-second** (4) and a **per-hour** (500) limit; a monthly total
cannot demonstrate compliance with either, because it says nothing about how the
requests are distributed within any hour or second. Compliance with those
windows is the job of the explicit per-provider rate limiter (§11.4, gap G7),
not of this table. The comparison in §11.4 is against a *daily* figure and
carries its own caveats.

The combined ≈ 356 figure above is retained as the model for the day the OpenF1
path unlocks; its Jolpica component must be re-derived from this table at that
point.

**Read the §11.3 tables as a ceiling for the OpenF1 path and as the ordinary
Jolpica case only once the correction above is applied — and neither as current
traffic.** While no end bound is recorded and the skip rule applies to every
session (§10.2 rule 3), the OpenF1 column is **zero**, so the peak day would be
Jolpica's **≈ 22** requests (baseline 6.4 + Sprint 12 + Qualifying 4). The
OpenF1 numbers apply only once the provisional path is unlocked.

### 11.4 Headroom against published limits

| Source | Published limit | Peak-day use | Headroom |
|---|---|---:|---|
| OpenF1 free | 3 requests/**second** and 30 requests/**minute** | ≈ 26 requests/**day** once unlocked; **0 today** | The entire peak day fits inside one minute's allowance. The **per-second** limit is a separate matter — see the note below. |
| Jolpica unauthenticated | 4 requests/**second** and 500 requests/**hour** | ≈ 22 requests/**day** ordinary; **≈ 469/month** at the §11.3.1 ceiling | The modelled figure is ≈ 4% of a single hour's allowance spread across 24 hours. **The peak is now bounded** by §10.4.1 (at most 17 per-session-cadence checks per resource, plus a constant weekly sweep), so the remaining unknown is the other side: §9.2 records that Jolpica's limits will fall without stating by how much, so the **future headroom still cannot be established** and must be re-checked once the reduced limits are published. The per-second limit is subject to the note below. |

**On the figures available, neither source's volume looks like a constraint** —
tens of requests a day against 500 an hour leaves roughly two orders of
magnitude of room, so licensing rather than quota remains the gate.

**That conclusion is now firm on one side and unquantified on the other.** The
Jolpica volume is bounded by §11.3.1 rather than open-ended, but Jolpica has
announced its limits will fall without saying by how much (§9.2). The margin is
large enough that the limit would have to move substantially to matter, but
"large enough" is a judgement about an unknown future limit, not a calculation
— so this stays a **re-check at Phase 9B**, narrowed to the published-limit side
alone, rather than a settled headroom result.

**Serialization alone does not satisfy a per-second burst limit.** A single Race
or Sprint attempt issues five OpenF1 calls, and if responses return quickly,
more than three of them can complete inside one rolling second even though they
were issued one after another. The earlier claim that serialization keeps the
3 requests/second limit out of reach was unsafe and is withdrawn.

**Implemented in Phase 9B-2 (2026-08-23).** The limiter below now exists as a
Durable Object with one identity per real source, so pacing is one global
budget per source rather than a per-isolate or per-location approximation
([ADR 0021](../adr/0021-hardened-provider-boundary-and-durable-object-rate-limiter.md)).
It reserves across every published window at once, all-or-nothing, and defers
with a deterministic `retryAt`. **The only ports that reserve through it are the
dormant, fixture-tested Jolpica `season-calendar`, `season-circuits`,
`season-participants` and race `session-classification` ports** (v1.6, v1.7,
v1.11 and v1.12, Implementation Plan §14.0.16, §14.0.17, §14.0.21 and
§14.0.22), and only when
exercised directly by tests, so **nothing is
paced in production and no provider request is sent.** Acting on `retryAt` is
G5 event-aware scheduling, which remains open.

**Phase 9B requirement: an explicit per-provider rate limiter.** Each adapter
must pace its own outbound requests against that provider's published limits
rather than relying on the shape of the call sequence — a minimum interval
between OpenF1 requests that cannot exceed 3 per rolling second or 30 per
rolling minute, and the equivalent for Jolpica's 4 per second and 500 per hour.
The limiter belongs with the outbound-request hardening helper recorded as G7 in
Appendix D, alongside timeouts, redirect limits and Jolpica's mandatory
`User-Agent`. `Retry-After` and HTTP 429 handling remain as specified in §10.

This does not change the request-volume model in §11: the same number of
requests is made, spaced out.

### 11.5 Against the superseded model

| Model | Off-event daily | Peak daily | Monthly |
|---|---:|---:|---:|
| Superseded static scheduler (§10.5) | 415 | 415 | ≈ 12,450 |
| Adopted event-aware model, worst case | 6.4 | ≈ 48 | ≈ 356 |
| **Reduction** | **~98%** | **~88%** | **~97%** |

Those are ceilings for the OpenF1 path. The Jolpica component of the "expected
case" understates the adopted model, because reconciliation never stops at the
first successful check (§11.3.1); the corrected Jolpica-only figures are
≈ 313 per month ordinary and ≈ 469 at the §10.4.1 ceiling.
**Actual traffic today is zero**:
no complete adapter is built - only the dormant, fixture-tested Jolpica
`season-calendar`, `season-circuits`, `season-participants` and race
`session-classification` ports, which no deployed or application path reaches
(v1.6, v1.7, v1.11 and v1.12, Implementation Plan §14.0.16, §14.0.17, §14.0.21
and §14.0.22) -
production remains `PROVIDER_MODE = "none"` and
no production cron exists, so nothing fetches from either source. Once the
complete Jolpica adapter exists and while the OpenF1 path stays locked (§10.2),
the figures will be the Jolpica baseline plus reconciliation alone.

### 11.6 Assumptions that remain undecided

| # | Undecided | Effect |
|---|---|---|
| Q1 | **Production cron cadence.** `wrangler.toml` declares a cron only for staging (`17 3 * * *`, once daily); production declares none. An event-aware schedule needs a fine-grained cron (for example every 5 minutes) whose invocations mostly do nothing. | Determines whether §10.3's minute-level offsets are achievable at all. |
| Q2 | **Whether the beta championship endpoints populate for sprint sessions** (M3). | If not, sprint-day standings freshness falls back to Jolpica reconciliation. Reduces OpenF1 cost, increases latency. |
| Q3 | **How quickly Jolpica publishes results after a race.** Not measurable in this pass: the check ran during the 2026 summer break, 24 days after the last session. Round 11 was fully populated, but that proves completeness, not latency. | Determines whether C7's 24-hour objective is realistic. Must be measured against a live race weekend before being asserted. |
| Q4 | **Whether a full-season backfill is needed per rebuild, or only recent rounds.** | Bounds bootstrap cost between roughly 10 and 80 requests. |
| Q5 | **The size of Jolpica's announced rate-limit reduction** (§9.2). Unstated. | Until it is published, future headroom cannot be computed — only judged against a currently large margin. |

---

## 12. Continuity and sustainability

### 12.1 What is not claimed

**Neither project is guaranteed to be operating next year.** Both are free
community efforts. Jolpica states it is volunteer-run and donation-supported and
explicitly does not guarantee uptime, availability or correctness, with use
"entirely at your own risk". OpenF1 states it is unofficial and
community-operated. Neither offers an SLA, and neither can be held to one.

Adopting them is a decision to accept that risk in exchange for EUR 0 and to
mitigate it in architecture. The mitigations below are the substance of that
decision.

### 12.2 Observable maintenance signals

Risk indicators, **not guarantees**, as observed on 2026-08-19:

| Signal | OpenF1 (`br-g/openf1`) | Jolpica (`jolpica/jolpica-f1`) |
|---|---|---|
| Repository archived | No | No |
| Last push | 2026-07-17 (~1 month before access date) | 2026-08-14 (~5 days before access date) |
| Recent commit themes | Vendor-agnostic object storage; MQTT reconnect fix; team-radio cache | Service status endpoint (#389); fix to infer total rounds rather than hardcode; cache reduced to 10 minutes |
| Stars | 1,676 | 880 |
| Open issues | 34 | 22 |
| Code licence | Custom — repository LICENSE file is CC BY-NC-SA 4.0 | **Apache-2.0**, cleanly separated from the CC BY-NC-SA 4.0 data licence |
| Documentation currency | Endpoint reference maintained in-repo, with fields explicitly marked deprecated and dated for removal | Terms dated 27 August 2025; endpoint docs and rate-limit guide maintained in-repo |
| Issue handling | 34 open | A reported result-timing bug drew a maintainer reply the same day and was fixed |
| Data dumps | Not offered | **Offered**, free tier at 14-day delay |
| Announced limit changes | None | Rate limits explicitly stated to be heading **downward** |

**Reading.** Both are actively maintained on this evidence. Jolpica is the more
recently active, has cleaner licence separation, has a status endpoint, and
offers dumps — but has openly announced it will reduce free limits. OpenF1's
last push is a month old, which is unremarkable for a project whose season was
in summer break, but it is a signal to re-check.

### 12.3 Required continuity mitigations

These are the **availability and continuity** mitigations. The
**licence-risk** mitigations are in §14.3; the two sets overlap deliberately
(S1/M1, S3/M3, S10/M8) because independent adapters and last-known-good
snapshots protect against both a project disappearing and a licence position
changing. None of these is implemented. All are Phase 9B or later.

| # | Mitigation | Why |
|---|---|---|
| S1 | **Independent adapters** (§10.10) | Either source can be dropped without an app release or a contract change. |
| S2 | **Fixture-backed contract tests** | The public contract is pinned by 30 normalized fixtures that do not depend on any upstream being reachable. A provider disappearing cannot break the contract tests. |
| S3 | **Last-known-good public snapshots** (§10.6) | An upstream outage degrades freshness, never availability. |
| S4 | **Event-aware retry and circuit breaking** | Bounded attempts (§10.3, §10.4), no tight loops, `Retry-After` respected, and a breaker that stops calling a source that is failing rather than burning the published limit. |
| S5 | **Provider health and freshness monitoring** | Per-source last success, last failure, consecutive failures, and age of the newest reconciled record. Jolpica's new service status endpoint is a candidate input. |
| S6 | **Stale-data indicators** | The app already distinguishes unavailable from empty and surfaces staleness. Extend to make "provisional" and "not yet reconciled" legible where the contract allows. |
| S7 | **Identifier mapping isolated from public DTOs** (§10.8, T7) | Changing or dropping a source never changes a public GridView identifier. |
| S8 | **Periodic backups of source data where licensing permits** | Jolpica's free 14-day-delayed dumps are a genuine recovery path (§12.4). OpenF1 offers no equivalent; its recovery path is GridView's own retained snapshots. |
| S9 | **Documented manual recovery procedure** | An operator runbook for rebuilding a season from dumps and retained snapshots, in `docs/operations/`. Does not exist yet. |
| S10 | **Annual provider and licence review** | Terms, rate limits and maintenance signals are all explicitly changeable; Jolpica has already announced a reduction. A dated annual review with a recorded outcome. |
| S11 | **Replaceability without an app release** | Guaranteed as long as the normalized v1 contract is unchanged. This is the single most valuable property of the whole architecture and must be protected in review. |

### 12.4 Backups and dumps

Jolpica publishes database dumps in CSV. The **free tier** is available 14 days
after upload, requires no authentication and is for non-commercial use. The
**Supporter tier** offers the latest dumps immediately *and licenses them for
commercial use*, but requires payment and is excluded by C1.

A 14-day-delayed dump is a viable disaster-recovery input for historical data:
it would not restore the most recent race weekend, but it would restore
everything older. Whether GridView may **retain** such a dump — and in
particular whether it may keep it if Jolpica access later ends — is
`Not stated or ambiguous` and is asked in Appendix B.

Dump enums are documented as integer encodings whose meanings currently live
only in the project's model source. Any use of dumps carries that decoding
burden.

### 12.5 Self-hosting is a contingency to investigate, not a plan

Both projects publish server code. That does **not** mean GridView may self-host
and thereby side-step the data question.

- An open-source **code** licence grants rights to the code, not to the Formula 1
  data the code serves. Jolpica's separation is explicit: Apache-2.0 code,
  CC BY-NC-SA 4.0 data.
- Self-hosting would require GridView to source the underlying data itself,
  which reintroduces every rights question this document exists to answer, plus
  a data-acquisition problem neither project's code solves for a third party.
- Operating a scraper is excluded by
  [`GridView_Backend_Scheme.md`](GridView_Backend_Scheme.md) §2 ("No production
  scraper").

Recorded as a contingency to **investigate** if both sources become unavailable
simultaneously. **Not implemented, not planned, and not assumed viable.**

---

## 13. Official sources

All accessed **2026-08-19**. Every decisive claim traces to a row here.

| # | Project | URL | Page title | Type | Paraphrase |
|---|---|---|---|---|---|
| S1 | OpenF1 | `https://openf1.org/` | OpenF1 API \| The open source API for Formula 1 data | Explicit | Licensed CC BY-NC-SA 4.0; intended for educational, personal-learning, research and non-commercial fan-engagement use; unofficial and not associated, affiliated, endorsed or sponsored by Formula One World Championship Limited; claims no ownership of Formula 1 data, trademarks or broadcasts; Community tier free, 18 endpoints, historical sessions since 2023, **no authentication**, 3 req/s and 30 req/min; Sponsor tier EUR 9.90/month adds live data, 6 req/s and 60 req/min. **"Data is considered live from 30 minutes before a session starts until 30 minutes after it ends. Outside of this window, data is classified as historical and is free to access."** |
| S2 | OpenF1 | `https://github.com/br-g/openf1/blob/main/documentation/includes/_api_endpoints.md` | API endpoints | Explicit | Full endpoint reference. Eighteen endpoints: Car data, **Drivers championship (beta)**, **Teams championship (beta)**, Drivers, Intervals, Laps, Location, Meetings, Overtakes, Pit, Position, Race control, Sessions, Session result, Starting grid, Stints, Team radio, Weather. Championship paths are `/v1/championship_drivers` and `/v1/championship_teams`, each documented as "Only available for race sessions" with `points_start`, `points_current`, `position_start`, `position_current`. `country_code` on drivers and `pit_duration` on pit are marked deprecated for removal at the end of the 2026 season. |
| S3 | OpenF1 | `https://github.com/br-g/openf1/blob/main/LICENSE` | Attribution-NonCommercial-ShareAlike 4.0 International | Explicit | The repository's LICENSE file is the CC BY-NC-SA 4.0 legal text. |
| S4 | OpenF1 | `https://api.openf1.org/v1/sessions`, `/v1/meetings`, `/v1/drivers`, `/v1/session_result`, `/v1/championship_drivers`, `/v1/championship_teams` | (JSON API responses) | Explicit | Feasibility check, §8.3. Field inventories and row counts as recorded there. No rate-limit, `ETag`, `Cache-Control` or `Last-Modified` headers were returned. |
| S5 | Jolpica | `https://github.com/jolpica/jolpica-f1/blob/main/TERMS.md` | Jolpica-F1 API - Terms of Use (last updated 27 August 2025) | Explicit | Freely available for **non-commercial use**; data licensed CC BY-NC-SA 4.0; **commercial usage requires contacting `admin@jolpi.ca`**; the project reserves the right to change the terms; volunteer-run and donation-supported with **no guarantee of uptime, availability or correctness**; use entirely at the user's own risk. |
| S6 | Jolpica | `https://github.com/jolpica/jolpica-f1/blob/main/docs/rate_limits.md` | Rate Limits | Explicit | Unauthenticated burst 4 requests/second, sustained 500 requests/hour; HTTP 429 on breach; limits subject to change and **"will decrease"** as token access rolls out; **caching results is the first recommended mitigation**. |
| S7 | Jolpica | `https://github.com/jolpica/jolpica-f1/blob/main/docs/README.md` | jolpica-f1 Documentation | Explicit | Thirteen Ergast-compatible endpoints; shared `limit` (default 30, max 100) and `offset`; a custom identifying `User-Agent` is **required**. |
| S8 | Jolpica | `https://github.com/jolpica/jolpica-f1/blob/main/docs/endpoints/races.md` | Races | Explicit | Race objects carry season, round, raceName, Circuit with Location, date and optional UTC time, plus optional `FirstPractice`, `SecondPractice`, `ThirdPractice`, `Qualifying`, `Sprint` and `SprintQualifying`/`SprintShootout`. Historical coverage from 1950. |
| S9 | Jolpica | `https://github.com/jolpica/jolpica-f1/blob/main/docs/database_dumps.md` | Database Dumps | Explicit | CSV exports of the F1 database. **Free tier**: dumps available 14 days after upload, non-commercial, no authentication. **Supporter tier**: latest dumps immediately, **licensed for commercial use**, API key required, arranged via Ko-fi. Integer enum meanings currently live only in the project's model source. |
| S10 | Jolpica | `https://api.jolpi.ca/ergast/f1/2026/...` (races, driverstandings, constructorstandings, drivers, constructors, circuits, `2026/11/results`, `2026/2/sprint`) | (JSON API responses) | Explicit | Feasibility check, §8.4. Row counts, field inventories and cross-source agreement as recorded in §8.4 and §8.5. Response headers carry `Cache-Control: max-age=600` and a `Last-Modified` equal to `Date`; no rate-limit headers and no `ETag`. |
| S11 | Jolpica | `https://github.com/jolpica/jolpica-f1` (repository metadata, recent commits, issue 179) | jolpica/jolpica-f1 | Explicit | Not archived; last push 2026-08-14; Apache-2.0 code licence; 880 stars; 22 open issues; recent commits add a service status endpoint and fix round-count inference. Issue 179 records `/current/last` returning the previous round on a race Sunday, a same-day maintainer reply, and a later fix. |
| S12 | OpenF1 | `https://github.com/br-g/openf1` (repository metadata, recent commits) | br-g/openf1 | Explicit | Not archived; last push 2026-07-17; 1,676 stars; 34 open issues. |
| S13 | Sportmonks | `https://www.sportmonks.com/formula-one-api/`, `https://www.sportmonks.com/terms-of-service/`, `https://docs.sportmonks.com/v3/motorsport-api/endpoints-and-entities/endpoints/standings` | Sportmonks Formula 1 API; Terms of Service; Standings \| Motorsport API 3.0 | Explicit | Retained from v0.1. Commercial creations permitted; distribution, transfer and storage allowed; reselling forbidden without consent; logos and profile photos are copyright of their owners with the customer arranging IP proof and attribution. EUR 69/month with 2,000 calls/hour/endpoint on the product page against EUR 79/month with 3,000 calls/hour in the standings documentation — **an unresolved conflict**. |
| S14 | API-Sports | `https://api-sports.io/` and seven other official paths | (not retrieved) | **Unreachable** | All returned HTTP 403 to every retrieval method available on 2026-08-19. No API-Sports statement is asserted anywhere in this document. |
| S15 | Creative Commons | `https://creativecommons.org/licenses/by-nc-sa/4.0/` | Attribution-NonCommercial-ShareAlike 4.0 International (deed) | Explicit | You are free to **Share** ("copy and redistribute the material in any medium or format") and **Adapt** ("remix, transform, and build upon the material"). Under **Attribution** ("give appropriate credit, provide a link to the license, and indicate if changes were made"), **NonCommercial** ("You may not use the material for commercial purposes"), **ShareAlike** ("you must distribute your contributions under the same license") and **No additional restrictions** ("You may not apply legal terms or technological measures that legally restrict others from doing anything the license permits"). Notices: no warranties are given, and other rights such as publicity, privacy or moral rights may limit use. |
| S16 | Creative Commons | `https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode.en` | CC BY-NC-SA 4.0 legal code | Explicit | §1 defines **NonCommercial** as "not primarily intended for or directed towards commercial advantage or monetary compensation". §2(a)(1) grants the right to "reproduce and Share the Licensed Material, in whole or in part, for NonCommercial purposes only" and to "produce, reproduce, and Share Adapted Material for NonCommercial purposes only". §2(a)(5)(C) forbids additional or different terms or Effective Technological Measures that restrict exercise of the Licensed Rights. §2(b) excludes moral, publicity, privacy and personality rights, and states "Patent and trademark rights are not licensed under this Public License." §3(a) requires retaining creator identification, copyright notice, licence reference, warranty disclaimer and a URI, and to "indicate if You modified the Licensed Material and retain an indication of any previous modifications". §3(b) requires an Adapter's License that is "a Creative Commons license with the same License Elements, this version or later, or a BY-NC-SA Compatible License". §4(a) grants the right to "extract, reuse, reproduce, and Share all or a substantial portion of the database for NonCommercial purposes only"; §4(b) provides that including a substantial portion in a database in which You hold Sui Generis Database Rights makes "the database in which You have Sui Generis Database Rights (but not its individual contents)" Adapted Material; §4(c) applies §3(a) when sharing a substantial portion of database contents; and §4 "supplements and does not replace" other obligations. §5 disclaims warranties. |
| S17 | Creative Commons | `https://creativecommons.org/faq/` | Frequently Asked Questions — data and databases | Explicit | "CC licenses can be used on databases." In version 4.0, applicable sui generis database rights are licensed under the same conditions as copyright. 4.0 licences cover copyright, neighbouring rights and sui generis database rights only — not trademark, patent or personality rights. |

### 13.1 Optional clarification topics

**None of these is a gate.** GridView relies on the published licence (§0.1,
§7). The topics below are the ones where a project's own view would add
certainty if it were ever offered. Appendices A and B are optional templates for
asking; sending them is not a prerequisite for Phase 9B and no reply is awaited.

| # | Project | Topic | Why it is not blocking |
|---|---|---|---|
| X1 | OpenF1 | Whether "Personal use" on the tier label is read as narrower than "non-commercial fan engagement" in the FAQ (§7.1.1) | The licence applied to the data is CC BY-NC-SA 4.0, whose operative term is NonCommercial; GridView complies with that term via §7.6.1. |
| X2 | OpenF1 | Whether `date_end` is revised to the **actual** end after a red flag or delay, and what upper bound OpenF1 would consider safe for scheduling a first fetch | §10.2 rule 3 does not depend on an answer: without a justified upper bound GridView **skips** the provisional fetch rather than guessing. An answer would let the fetch happen more often, not more safely. |
| X3 | Both | Exactly where ShareAlike's boundary falls between application code, database structure and individual facts | §7.6.3 states no absolute claim, follows §4(b), and preserves the boundary technically so either reading remains workable. |
| X4 | Both | Preferred attribution wording | §7.6.2 satisfies the licence's own §3(a) requirements; a project preference would refine presentation, not permission. |
| X5 | Both | Whether cached historical data may be retained if access later ends | The licence is irrevocable for material already received under it; retention is exercised under P1 and P4. |
| X6 | Jolpica | Whether free 14-day-delayed database dumps may be retained as a GridView backup | Same licence and same terms as the API data; treated identically. |
| X7 | API-Sports | Everything — no current statement could be read (§6.2) | API-Sports is not used. |

---

## 14. Residual risk

### 14.1 What the public licence does not deliver

Recorded neutrally, and accepted rather than argued away.

| # | Risk |
|---|---|
| R1 | **Providers can only license rights they possess.** CC BY-NC-SA 4.0 grants only the Licensed Rights the licensor has authority to grant (§2(a)(1), N1). Neither project is a Formula 1 rights holder, and OpenF1 says so itself. |
| R2 | **The public licences do not independently establish Formula 1 competition-data clearance.** No CC licence on a dataset can supply rights its licensor never held. |
| R3 | **Formula 1 and related trademarks are not licensed.** §2(b)(2) states patent and trademark rights are not licensed under the public licence. |
| R4 | **There is no contract and no counterparty obligation.** A public licence is a standing grant to everyone who complies; it is not a negotiated agreement running in GridView's favour. |
| R5 | **Provider access, limits and future terms may change.** Jolpica reserves the right to change its terms and has stated its free rate limits **will decrease**. |
| R6 | **Neither provider supplies an SLA**, an uptime commitment or a correctness guarantee. Jolpica disclaims all three explicitly and states use is at the user's own risk. |
| R7 | **A provider may block abusive or excessive traffic**, in Jolpica's case possibly without notice. |
| R8 | **Public factual sporting data, sui generis database rights and provider-created compilations may not all have identical legal treatment**, and treatment varies by jurisdiction. GridView applies the stricter reading (§7.5.1) rather than assuming the most favourable one. |
| R9 | **The §7.1.1 interpretation is GridView's**, not a judicial or provider-specific determination. |
| R10 | **Reconciliation latency is unmeasured** (§11.6 Q3), so the C7 objective is unvalidated. |
| R11 | Both OpenF1 championship endpoints are **beta** (§8.7 M3), and the standings-freshness path depends on them. |
| R12 | **Neither source exposes quota headers** (§8.6), so requirement T1 must be met with locally modelled counters. |

### 14.2 The decision

**The product owner accepts this limited residual risk** for continued
non-commercial development and for the intended release under the published
licence.

That acceptance is explicitly **not**:

- a legal opinion;
- a data-rights certification;
- a Formula 1 rights clearance;
- an accessibility certification;
- an assertion that no dispute, objection or enforcement action can occur.

**No claim is made that a dispute or enforcement action is impossible.** If a
provider or a rights holder raises an objection, §14.3 M10 applies immediately.

### 14.3 Practical mitigations

| # | Mitigation | Status |
|---|---|---|
| M1 | **Independent provider adapters**, so either source can be removed without changing the public contract | Phase 9B (§10.10, Appendix D G4) |
| M2 | **Attribution by source**, never merged into a generic credit | Phase 9B (§7.6.2) |
| M3 | **Last-known-good snapshots** preserved through provider failure | Already enforced by an existing test (§10.6) |
| M4 | **Feature switches allowing either provider to be disabled independently** — distinct from S1: S1 makes removal possible at build time, M4 makes it possible at runtime without a deployment | Phase 9B |
| M5 | **No protected media** — the §7.6.5 exclusion list | Binding now; nothing has ever been fetched |
| M6 | **No official-affiliation language** anywhere in the product or documentation | Binding now |
| M7 | **Conservative request volumes** — ≈ 313 requests per month on the Jolpica-only path in the ordinary case and ≈ 469 at the §10.4.1 ceiling, with continuation traffic now **bounded** rather than unspecified (§11.3.1). **Headroom is still not fully established**: the size of Jolpica's announced limit reduction is unstated (Q5), so the current margin is an observation about today's published limit rather than a mitigation that holds (§11.4). | **Designed — re-check required** once the reduced limits are published |
| M8 | **Licence-version and terms monitoring**, including watching for Jolpica's announced limit reduction | Phase 9B, plus §12.3 S10 annual review |
| M9 | **A final licence-compliance review before public release**, covering §7.6.1-§7.6.5, the §10.2 live-window anchor and the §11.4 rate limiter | Release gate (§15.3) |
| M10 | **Immediate reassessment if a provider or rights holder raises an objection** — pause the affected adapter, stop the affected use, re-evaluate before resuming | Standing obligation from now |

### 14.4 Technical gaps carried into Phase 9B

Full detail in Appendix D.

| # | Gap |
|---|---|
| G-a | `ProviderMode` admits only `'mock'` and `'none'`; production is hard-configured to `'none'`. |
| G-b | **Production declares no cron trigger** (§11.6 Q1). |
| G-c | ~~`fetchSeasonSource(season, jobs)` is a single coarse call and **cannot express two sources with different roles**; partial-failure semantics are undefined.~~ **Closed in Phase 9B-4 (2026-08-26)** ([ADR 0023](../adr/0023-multi-source-provider-coordination.md)). Per-resource, per-source typed requests and outcomes; source role and capability owned above the adapters; complete partial-success and partial-failure semantics; deterministic role-based selection; exact once-per-request accounting. **Dormant: no adapter consumes it.** This closes the **mechanism**; real reconciliation additionally needs both adapters and **G9**. **Superseded 2026-09-21** (v1.6, Implementation Plan §14.0.16): a **dormant, fixture-tested Jolpica `season-calendar` port** now implements this seam's port contract, but is not registered with the seam, is absent from the runtime composition and the Worker entry point's import closure, is not selectable through `PROVIDER_MODE` and is invoked by no production coordinator, so **no production path drives the seam**. The complete adapters, real reconciliation and **G9** remain open. |
| G-d | The scheduler is not event-aware (§10.5). |
| G-e | ~~No curated identifier mapping registry exists, and §8.5 proves one is mandatory.~~ **Closed in Phase 9B-3 (2026-08-25)** ([ADR 0022](../adr/0022-curated-provider-identifier-mappings.md)). A season-qualified curated registry keyed on source, entity kind, exact provider field and exact provider value, matched by exact typed equality with no normalisation, slug minting or similarity matching. Structural **and** semantic validation (composite-key uniqueness, target existence, evidence coverage) run in `npm run validate:content`; one invalid record blocks the whole resolver. Unknown entities fail closed with a bounded operational signal. **Dormant: no adapter consumes it**, and coverage is limited to identifiers already recorded in §8. This closes the **mechanism** only; dataset coverage is tracked separately as **G-l**. **Superseded 2026-09-21** (v1.6, Implementation Plan §14.0.16): a **dormant, fixture-tested Jolpica `season-calendar` port** now resolves identities through this registry, but **only when exercised directly by tests** - it is absent from the runtime composition and the Worker entry point's import closure, is not selectable through `PROVIDER_MODE`, and is invoked by no production coordinator or event-aware scheduler, so **no deployed or application path consumes the registry**. **G-l** is unaffected. |
| G-f | ~~No outbound-request hardening helper exists.~~ **Closed in Phase 9B-2 (2026-08-23).** One hardened boundary pins both origins and path prefixes, is GET-only, rejects every 3xx, applies a 10-second whole-operation timeout and a 2 MiB streamed body cap, accepts only JSON media types, forwards no caller header or credential, and sends Jolpica's mandatory identifying `User-Agent` as a reviewed constant. |
| G-g | No provenance or provisional/reconciled state exists in the local schema. |
| G-h | ~~`providerCallCount` is untyped and would silently under-report per-source usage.~~ **Closed in Phase 9B-1 (2026-08-23).** The structural cast is removed; `FormulaOneProvider` requires a typed `sourceId` and `requestMetrics()`, and `SyncResult` carries operation-scoped and lifetime attempt counts split by source and by job category, with failed and rate-limited attempts counted. |
| G-i | **`sourceUpdatedAt` must be derived from GridView's own observation state** (§10.7.1). Neither provider publishes an update timestamp, so the published value is the snapshot-level `snapshotObservedAt`, bound to `snapshotRevision` (ADR 0020 D1.9); the resource-level `sourceObservedAt` is internal reconciliation state and is never published (D1.12). Both require the previously stored revision and are therefore coordinator and publication state, not adapter state. ~~Blocking for Phase 9B.~~ **Decided** by [ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md) §1; the remaining work is implementation (it rides on G4 and G9). **Partially implemented 2026-09-03 (Phase 9B-6, PR 1): `snapshotRevision` and its canonical input exist and are tested, with no production caller. `snapshotObservedAt` does not, and D1.10's strictly-monotonic assignment is blocked** - it must be computed pre-commit from the pair the active pointer names, two same-season publications can both reach the publisher without observing each other, and Workers KV offers no compare-and-set or cross-isolate lock to serialize them (ADR 0007, ADR 0010). `meta.sourceUpdatedAt` is unchanged. **This gap stays open in both halves.** |
| F3-F5 | ~~**Three referential rules the domain model defines and the preflight did not enforce** — driver participation-span validity, the canonical Grand Prix edition identity `{season}-{eventSlug}` and the canonical constructor season-entry identity `{season}-{constructorId}`. Raised by the final bounded review of PR #12, verified, and deferred to the adapter-registration / G4-activation gate because no current source can produce the invalid states.~~ **Closed in Phase 9B-5 (2026-09-02)** ([ADR 0024](../adr/0024-deep-normalized-contract-validation.md)) as three independent relations in the closed `seasonRelations` vocabulary. No symmetric identity relation exists for a *driver* season entry: §6.7 appends a start round for a split seat, so its identity is not a strict function of the payload. |
| G-l | **The curated mapping *dataset* is incomplete.** G-e closed the *mechanism*; this is the separate, still-open question of *coverage*. Only identifiers already recorded in §8 are curated: `Cadillac` and `Racing Bulls` have no canonical GridView constructor identity, `antonelli` / `driver_number 12` has no canonical driver identity, and no OpenF1 `circuit_key` value is recorded anywhere. Each gap is an explicit acknowledgement in `provider-evidence.development.json` and blocks the affected resource. Closing it needs curated GridView identities and more recorded provider evidence, not more mapping code. **Event-identity sub-gap closed on 2026-09-19** (§8.8): the curated event registry holds 23 curator-approved `eventSlug` identities, and all 23 Jolpica event locators observed for 2026 have a reviewed mapping and an evidence-corpus entry. That coverage is a point-in-time observation; a later calendar change fails closed until another reviewed update. **Circuit sub-gap closed on 2026-09-20** (§8.8.1): five mappings were added on 2026-09-19 for the observed `circuitId`s whose canonical GridView circuit already existed, and on 2026-09-20 a curator approved a canonical identity for each of the remaining 17. Curated circuit coverage of the observed 2026 calendar is **23 of 23**, no observed 2026 `circuitId` is acknowledged as unmapped, and **circuit coverage no longer blocks a calendar adapter** - though **no Jolpica adapter exists**, so nothing consumes any of this. **Superseded 2026-09-21** (v1.6, Implementation Plan §14.0.16): a **dormant, fixture-tested Jolpica `season-calendar` port** now consumes the curated event and circuit mappings **when exercised directly by tests**, while remaining outside the runtime composition and the Worker entry point's import closure, unselectable through `PROVIDER_MODE` and invoked by no production coordinator or event-aware scheduler, so **no deployed or application path consumes any of this**. The **complete Jolpica adapter stays unimplemented**. **G-l itself stays open**: `Cadillac`, `Racing Bulls`, `antonelli` / `driver_number 12` are still acknowledged as unmapped for want of a canonical GridView identity, and no OpenF1 `circuit_key` value is recorded anywhere. The season-2026 dataset holds 53 exact mappings, 57 approved evidence identities and four acknowledgements. **2026-09-23 (v1.8):** [ADR 0026](../adr/0026-season-participation-semantics-and-derivation.md) makes every `/drivers/` and `/constructors/` row part of the required coverage, including identities that never race, so the unrecorded 29 of 31 driver and 9 of 11 constructor identifiers are now explicitly in G-l's scope. It changes no mapping or acknowledgement. **2026-09-23 (v1.9):** the constructor sub-gap is closed for 2026 (§8.9). All 11 observed Jolpica `constructorId`s are curated and mapped, the registry holds 11 constructors, and the dataset holds 62 exact mappings, 66 approved evidence identities and four acknowledgements. `Cadillac` and `Racing Bulls` now have canonical identities but stay acknowledged as unmapped for OpenF1 with the reason `no-approved-provider-mapping`. **G-l stays open** on driver identity coverage (8 identities, one Jolpica driver mapping), `antonelli` / `driver_number 12`, those two OpenF1 constructor values and the unrecorded OpenF1 `circuit_key`. **2026-09-23 (v1.10):** the driver sub-gap is closed for 2026 (§8.10). All 32 observed Jolpica `driverId`s are curated and mapped, the registry holds 33 drivers (`jack-doohan` has no Jolpica mapping), and the dataset holds 93 exact mappings, 96 approved evidence identities and three acknowledgements. `antonelli` is mapped to `andrea-kimi-antonelli`; OpenF1 `driver_number` `12` stays acknowledged as unmapped with the reason `no-approved-provider-mapping`. **G-l stays open** on the three OpenF1 values `12`, `Cadillac` and `Racing Bulls` and the unrecorded OpenF1 `circuit_key`. **2026-10-07 (v1.18):** the circuit resource has a 24th, off-calendar row, `jeddah` (§8.13). Its identity `jeddah-corniche` and mapping were proposed that day and approved by the curator on 2026-10-08, so circuit coverage is 24 of 24 circuit-resource rows (23 of 23 calendar circuits), the registry holds 24 circuits, and the dataset holds 94 exact mappings, 97 approved evidence identities and three acknowledgements. **G-l stays open** on the same three OpenF1 values and the unrecorded OpenF1 `circuit_key`. |
| G-m | ~~**No curated event identity mechanism exists.**~~ **Closed as a mechanism on 2026-09-19** ([ADR 0022 amendment](../adr/0022-curated-provider-identifier-mappings.md#amendment-2026-09-16-grand-prix-event-identity) A5), decided 2026-09-16. A curated event registry (`content/registries/events.development.json`) owns an immutable `eventSlug`; the mapping entity union is now `driver`, `constructor`, `circuit`, `event`; a Jolpica event resolves only through the complete season-scoped locator - the file's season plus `round`, exact `raceName`, exact `circuitId`, carried in one closed composite value keyed as `eventLocator` - with no subset, fuzzy or normalized matching, an injective key encoding, and fail-closed resolution on an absent, ambiguous, dangling or malformed record. Schemas and `validate:content` cover the registry, the mapping and the evidence corpus. **The mechanism is dormant and unbundled**: no runtime module outside `src/providers/mappings/` imports it and the Worker entry point cannot reach it. **The dataset half is tracked as G-l**, where the 2026 event-identity sub-gap was closed on 2026-09-19 (§8.8): 23 curated identities and 23 mapped locators. **No Jolpica adapter exists**, so every Jolpica resource that produces a `GrandPrix` or `Session` stays blocked. The mechanism work itself contacted no provider and made no request. **Superseded 2026-09-21** (v1.6, Implementation Plan §14.0.16): a **dormant, fixture-tested Jolpica `season-calendar` port** now produces `GrandPrix` and `Session` values through this registry under test, so the **season-calendar resource is no longer blocked**; it stays outside the runtime composition and the Worker entry point's import closure, unselectable through `PROVIDER_MODE` and invoked by no production coordinator or event-aware scheduler. **Every other Jolpica resource remains blocked**, the complete adapter is unimplemented, ADR 0022 amendment A7 is still open, and this change likewise contacted no provider and made no request. |
| G-k | ~~**`QuotaState` has the wrong windows** (§8.6).~~ **Closed in Phase 9B-1 (2026-08-23).** `QuotaState` is per source and holds an extensible window collection: OpenF1 per-second and per-minute, Jolpica per-second and per-hour, no daily bucket for either, mock limits marked test-only. The §16.1 thresholds are implemented against it. The **rate limiter** it feeds is G7, which was **closed separately by Phase 9B-2** (Appendix D.3). |
| G-j | ~~**The post-reconciliation cadence and the settling predicate are unspecified.**~~ **Specified** in §10.4.1 under [ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md) §3-§4: the five invariants are binding and the state machine, cadence bounds and slow sweep are recorded against them. The I3/I4 tension is resolved by a bounded settling predicate plus a fixed-budget weekly sweep. Volume figures are bounded (§11.3.1). The remaining work is **implementation**, including the operational events in §10.4.1 and §10.9.1. |

---

## 15. Decision and the Phase 9B entry gate

### 15.1 Decision

**GridView adopts the dual-source, zero-cost, post-session model, operating
under the public CC BY-NC-SA 4.0 licence that OpenF1 and Jolpica each publish.**

| Source | Role |
|---|---|
| **OpenF1** | *Provisional* post-session classification, points and championship state, fetched only outside its live window — **gated on a justified end bound, none of which is recorded today (§10.2 rule 3)** |
| **Jolpica F1** | *Complete* season metadata, calendar, participants, circuits, historical depth, and *reconciled* final results and standings |

**As things stand the OpenF1 path is specified but not unlocked**, so Jolpica is
the source for everything and the C6 objective is not met by any implemented
mechanism — nor, since only the **dormant, fixture-tested Jolpica `season-calendar`, `season-circuits`, `season-participants` and race `session-classification` ports** exist (v1.6, v1.7, v1.11 and v1.12, Implementation Plan §14.0.16, §14.0.17, §14.0.21 and §14.0.22) and no deployed or application path reaches them, is any other objective met by an implemented, running mechanism. Recording a bound is the first Phase 9B item on this path.

**Individual provider replies are not required and are not awaited.** Outreach
remains available as an optional courtesy or clarification channel (Appendices A
and B) and is never a development or release gate. No inquiry has been sent.

**This is a product risk and licence-interpretation decision**, recorded in
[ADR 0019](../adr/0019-formula-one-provider-legal-gate.md). It is not legal
advice, not a certification, and not an approval by any provider or by any
Formula 1 entity.

Sportmonks remains rejected for v1 on budget grounds only and is the named
fallback if C1 or C3 is ever relaxed (§6.1). API-Sports remains unselected and
unverified (§6.2).

### 15.2 Phase 9B entry criteria

Phase 9B may begin once Phase 9A is merged and its post-merge CI is green,
provided **all** of the following hold. Every criterion is objective and
verifiable inside this repository. **No provider email, reply or waiting period
appears among them.**

> **This table is the authoritative owner of the twelve entry-criterion
> statuses.** `GridView_Implementation_Plan.md` §14.0.3 mirrors it and must not
> diverge. Status as of **2026-08-21**, after Phase 9A merged at `b233da4` and
> the Phase 9B-0 entry-decision package recorded E5a, E5b and E6:
> **all twelve hold, and Phase 9B implementation may begin.** Entry is not
> release approval (§15.3), and the open items in §14.4 stay open — in
> particular no session-end bound is recorded, so the OpenF1 real-network path
> stays locked.

| # | Criterion | Status |
|---|---|---|
| E1 | The product remains **unmonetised** — none of the seven items in §7.6.1 is present. *(State check, verifiable now.)* | **Holds.** Verified 2026-08-21 against `pubspec.yaml`/`pubspec.lock`, the Gradle forbidden-dependency gate, `lib/`, `android/` and `services/edge-api/`: no advertising or consent SDK, no ad unit, no in-app purchase or billing dependency, no subscription, affiliate, sponsorship or data-sale mechanism. The inert production AdMob **application-ID** `meta-data` retained under [ADR 0018](../adr/0018-advertising-not-retained-for-v1.md) is an identity value with no SDK to read it. |
| E2 | **Both current licence notices are recorded** — OpenF1 (§7.1) and Jolpica (§7.2), each with its source URL and access date | **Holds.** §7.1 and §7.2, sources S1/S5/S6 in §13, accessed 2026-08-19. |
| E3 | **Attribution requirements are part of the implementation plan** — the six elements of §7.6.2 **and its conditional duties 7-11**, in the app and in the public API documentation, with attribution held as per-source data rather than hard-coded strings | **Holds.** §7.6.2; `GridView_Implementation_Plan.md` §14.2 and §14.7. Specification only — the surface is built in Phase 9B and verified at exit. |
| E4 | The **separation of provider-derived data from application source code is specified** (§7.6.3), with the artefacts on each side named. Verified in the built system at exit. | **Holds.** §7.6.3 names the artefacts on each side. |
| E5 | The normalized data output has a **documented ShareAlike strategy** (§7.6.3) | **Holds.** §7.6.3, with the boundary limits recorded in §7.3.3 and ADR 0019 §6. |
| E5a | **Both halves of the absent-recency-signal problem are decided**, because they share one root cause: (a) the `sourceUpdatedAt` conflict (§10.7.1); and (b) the residual reconciled-ordering risk (§10.9.1). These are **architecture and product decisions** that must precede Phase 9B rather than outputs of it, which is why they gate entry. Publishing fetch time under `sourceUpdatedAt` is never an option. | **Decided** 2026-08-21, [ADR 0020](../adr/0020-provider-source-observation-and-reconciliation.md) §1 and §2. (a) The observation-timestamp proxy is adopted: the snapshot-level `snapshotObservedAt`, bound to `snapshotRevision`, is published under `sourceUpdatedAt`, and the resource-level `sourceObservedAt` remains internal and unpublished (ADR 0020 D1.9, D1.12); ADR 0005 carries a qualification note and the OpenAPI description states the substituted semantics; the field stays required and the wire shape is unchanged. (b) The residual ordering risk is **accepted with monitoring** (option 1); the documented rollback failure mode stays open and no ordering guarantee is claimed. |
| E5b | The **five settling invariants in §10.4.1 are recorded and accepted as binding** on the Phase 9B design. The design *itself* was allowed to be verified at **exit** rather than entry, because requiring Phase 9B's own output at entry would be circular. | **Satisfied at entry** 2026-08-21, ADR 0020 §3: I1-I5 are binding. The design was additionally completed in this package (§10.4.1, ADR 0020 §4) because it needed no further product decision, so what remains at **exit** is that the implementation matches it and is recorded against I1-I5 individually. |
| E6 | **Live-window and rate-limit restrictions are written down as binding requirements** the adapter must meet — the §10.2 actual-end anchor with the bound-or-skip rule and re-anchor backstop; every OpenF1 request routed through that gate with no baseline, metadata or health-check exception (§11.2); Jolpica scheduled from its own always-available anchor (§10.4); an explicit per-provider rate limiter (§11.4); and Jolpica's published limits and mandatory `User-Agent`. | **Specified and binding** 2026-08-21, ADR 0020 §5 (D5.1-D5.8), which records the bound-or-skip rule and the explicit absence of exceptions. **Not implemented**, and the OpenF1 real-network path stays locked because no session-end bound is recorded — that item remains open (§10.2, §14.4). |
| E7 | **Independent per-source disablement is specified** — what may be switched off, at what granularity, and what the system must still serve with one source disabled. The switches themselves are Phase 9B work (§14.3 M4) and are **verified at exit**, not at entry. | **Holds.** §10.10 and §14.3 M1/M4. |
| E8 | The **provider-neutrality requirement for the public DTO contract is recorded** (§10.8, requirement T4). The contract is provider-neutral today and must stay so; verified against the built adapters at exit. | **Holds.** §10.8; enforced today by `test/contract/fixtures.test.ts` and `test/contract/generated-snapshots.test.ts`. ADR 0020 keeps every new provenance field internal. |
| E9 | **No protected images, logos or branding are imported** (§7.6.5). *(State check, verifiable now — nothing has ever been fetched.)* | **Holds.** Verified 2026-08-21: the authoritative `content/media/media-rights.json` register is empty and the publication gate fails closed; the only tracked raster assets are GridView's own launcher icons and the test golden baselines; `content/media/media-assets.mock.json` points at the non-routable `media.gridview.local`. No provider media has ever been fetched. |
| E10 | **No provider is described as officially approving GridView** in any surface. *(State check, verifiable now.)* | **Holds.** Verified 2026-08-21 across `lib/`, `test/`, `docs/`, `content/`, `services/edge-api/src/`, `README.md` and `privacy_policies.md`. Every match is a **disclaimer** or a statement of this requirement; the shipped Settings string states GridView is independent and not endorsed by or affiliated with Formula 1, the FIA or any team, in both locales. |

#### 15.2.1 Entry criteria are specification checks, not implementation checks

**The gate would otherwise be circular.** E5a, E5b and E6 all concern things
Phase 9B *builds*: the `sourceUpdatedAt` resolution, the settling design, the
bound-or-skip guard, the rate limiter. Requiring them to be *implemented* before
Phase 9B may begin would mean Phase 9B work must be finished before Phase 9B can
start, and `GridView_Implementation_Plan.md` §14.3 and §14.5 list them as Phase
9B implementation tasks.

So each entry criterion is one of two kinds, and the table marks which:

- a **state check** — something true of the repository *now*, such as being
  unmonetised or importing no protected media; or
- a **specification check** — whether a requirement is decided and written down
  clearly enough to build against.

Neither kind asks whether Phase 9B's own output exists yet. Any criterion phrased
in the implementation state of a deliverable is miscast and should be rewritten
as one of the two.

**The same test applies to specifications, not just to code.** A specification
that §10.4.1 assigns to Phase 9B cannot gate Phase 9B entry either — recasting
"implemented" as "specified" does not help if the *specification* is also Phase
9B's output. E5b was miscast that way and now gates only on the invariants being
accepted as binding, with the design itself verified at exit.

**That the design was in fact completed early does not change the rule.** The
Phase 9B-0 entry-decision package specified the §10.4.1 state machine because it
turned out to need no further product decision, not because entry demanded it.
E5b is still satisfied by the invariants alone; the design is a head start whose
*implementation* is still verified at exit.

By contrast E5a genuinely belongs at entry: amending an Accepted ADR and the
public contract, and choosing a posture on a known residual risk, are
architecture and product decisions that must precede the work rather than emerge
from it. Verification that it was
actually built belongs to the **Phase 9B exit criteria**
(`GridView_Implementation_Plan.md` §14.8) and to the final licence-compliance
sweep before release (§15.3).

The distinction matters most for E6. Entry needs the live-window rule specified;
**release** needs it demonstrably enforced, because that is the point at which a
mistake would put a real request inside OpenF1's paid window.

---

### 15.3 Public release remains separately gated

Phase 9B entry is not release approval. Public release remains subject to the
existing gates, unchanged by this decision:

- the Play Store requirements tracked in
  [`../release/play-store-baseline.md`](../release/play-store-baseline.md);
- the privacy requirements tracked with them;
- the media rights and publication process in
  [`GridView_Media.md`](GridView_Media.md);
- the production-environment gates in
  [`GridView_Environments.md`](GridView_Environments.md) and
  [`GridView_Backend_Operations.md`](GridView_Backend_Operations.md);
- **plus a final licence-compliance sweep** verifying §7.6.1 through §7.6.5 in
  the shipped build and the published API documentation (§14.3 M9).

### 15.4 What would reopen this decision

| Trigger | Consequence |
|---|---|
| Any monetisation is contemplated | Reopen **before** implementation; contact both projects; supersede ADR 0019 |
| A provider or rights holder raises an objection | §14.3 M10 — pause the affected use immediately and reassess |
| Either project changes its licence or terms | Re-evaluate against the new text; §12.3 S10 annual review is the routine backstop |
| Jolpica's announced rate-limit reduction lands below what §11 needs | Re-tune the schedule, or fall back per ADR 0019 |
| ShareAlike is authoritatively read to reach GridView's application code | A product decision on whether that is acceptable |
| C1 or C3 is relaxed | Sportmonks returns as the leading candidate (§6.1) |

---

## Appendix A - Optional clarification template: OpenF1

> **Status: OPTIONAL. UNSENT. NON-BLOCKING.**
>
> This is a template, not a pending action. **It has not been sent**, submitted,
> emailed or entered into any form. No account exists, no sponsorship has been
> started, and no payment method has been provided.
>
> **Phase 9B does not depend on it.** GridView relies on OpenF1's published
> CC BY-NC-SA 4.0 licence (§0.1, §7.1), not on a reply. This template exists
> only in case the product owner later wants project-specific confirmation of a
> topic in §13.1 — most plausibly the §7.1.1 wording tension. No reply is
> awaited and no waiting period applies.
>
> Some questions below are phrased as requests for permission. If the template
> is ever used, that framing should be revisited: the operative question is
> whether OpenF1 reads its own published licence the same way GridView does, not
> whether GridView may proceed.

**Recipient:** OpenF1 project (contact path in Appendix C)
**Subject:** Licence question — free non-commercial F1 app using OpenF1 historical data via its own backend

---

Hello,

Thank you for OpenF1. I would like written confirmation that my intended use is
permitted before I build anything on it.

**What GridView is.** A free Formula 1 companion application for Android,
intended for public distribution on Google Play. It has **no advertising, no
in-app purchases, no subscriptions, no sponsorship and no affiliate income**, and
it will stay that way for as long as it uses OpenF1 data. There is no revenue of
any kind.

**How I would use OpenF1.**

1. **Only after the free historical window opens — and only when I can prove
   it has.** I understand data is live from 30 minutes before a session starts
   until 30 minutes after it ends. Because that window closes 30 minutes after
   the session *actually* ends, I do not schedule from the published start time
   alone: a delayed or red-flagged session would move the boundary and I could
   call inside your live window without realising it.

   So my rule is **bound-or-skip**. I fetch only when I can justify an upper
   bound on the actual end — a value I can point to a source for and say the
   session cannot still be running by then — and I measure **+32 minutes** from
   that, leaving margin for clock skew. If I cannot justify such a bound for a
   session, **I do not fetch it at all** and wait for my other source instead.
   Where I do fetch, I make at most four attempts, at +32, +35, +45 and +60
   minutes, stopping as soon as I have a complete result.

   I would rather lose freshness on a session than make one request inside your
   paid window.
2. **No live timing and no telemetry.** I do not need and will not use car data,
   intervals, positions, laps, location, stints, team radio or weather.
3. **Server-side only.** Requests come from my own backend, never from the
   mobile app.
4. **Scheduled, not per-user.** Upstream request volume does not depend on how
   many people use the app. My estimate is roughly 30 requests on the busiest
   race weekend day and a few hundred per month.
5. **Caching and normalization.** I convert responses into my own data model and
   store them as snapshots on my backend.
6. **Retention.** I would like to keep historical snapshots of past seasons.
7. **Redistribution.** My backend serves those normalized snapshots to my own
   app through my own free, read-only public API.
8. **Endpoints I would use:** `sessions`, `meetings`, `drivers`,
   `session_result`, `championship_drivers`, `championship_teams`.

**The questions.**

1. **Is this use permitted under CC BY-NC-SA 4.0?**
2. Does a **free, unmonetised, publicly distributed app** count as
   non-commercial in your view?
3. **Is serving your data — normalized into my own model — through my own free
   public API permitted redistribution?** This is my most important question.
4. **What does ShareAlike attach to here?** Specifically: does it apply to my
   Android app's source code, my backend's source code, my normalized database,
   any dataset I might export, or only to the adapted data itself? I may
   open-source my adapter code later and want to understand the obligation
   before I do.
5. **What attribution do you require** — exact wording, and where it must appear
   (an in-app credits screen, every screen showing your data, my API responses,
   my documentation)? Is a specific licence link or notice required?
6. May I store **small derived samples** — a handful of records — in a public
   repository as fixtures for automated tests? They would exist only to verify my
   code parses correctly, not as a data source.
7. If I later stop using OpenF1, **may I retain the historical data I already
   cached**, or must it be deleted?
8. Do any **Formula 1 competition-data rights remain my responsibility** to
   clear separately? I am assuming they do — that OpenF1 does not and cannot
   grant them — but I would rather have that confirmed than assumed.
9. I will use **no images, headshots or logos**. I understand the `headshot_url`,
   `circuit_image` and `country_flag` fields point at third-party media that is
   not yours to license, and I will not fetch, store or display any of them.
   Please confirm a data-only, no-media use is acceptable.
10. If I ever wanted to **monetise** the app in future, would that require
    separate written permission or a different licence? I am not asking for that
    now — I want to know the answer before it becomes a live question.
11. For a session that is delayed or red-flagged and therefore ends later than
    scheduled: **is `date_end` revised to the actual end**, or does it stay at
    the scheduled value? And is there an upper bound you would consider safe for
    scheduling a first request — a maximum session duration, for instance?

    I ask because I do not want to guess. My current rule is that if I cannot
    justify an upper bound for a session, I **skip** the post-session fetch
    entirely and wait for my other source, rather than risk a request inside
    your live window.

I would rather ask and be told no than assume and be wrong.

Thank you for your time and for the project.

Kind regards,
Sergio Arenas
GridView

---

## Appendix B - Optional clarification template: Jolpica F1

> **Status: OPTIONAL. UNSENT. NON-BLOCKING.**
>
> This is a template, not a pending action. **It has not been sent**, submitted,
> emailed or posted. No account exists, no Ko-fi supporter tier has been taken,
> and no API key has been requested.
>
> **Phase 9B does not depend on it.** GridView relies on Jolpica's published
> CC BY-NC-SA 4.0 licence (§0.1, §7.2), not on a reply. No reply is awaited and
> no waiting period applies.
>
> Some questions below are phrased as requests for permission. If the template
> is ever used, that framing should be revisited: the operative question is
> whether Jolpica reads its own published licence the same way GridView does,
> not whether GridView may proceed. The one context in which contacting Jolpica
> becomes **mandatory** rather than optional is monetisation — its terms direct
> commercial usage to `admin@jolpi.ca`, and §7.6.1 requires that route to be
> taken **before** any monetisation is implemented.

**Recipient:** Jolpica F1 project — `admin@jolpi.ca`, or GitHub Discussions
**Subject:** Licence question — free non-commercial F1 app redistributing normalized Jolpica data via its own API

---

Hello,

Thank you for jolpica-f1, and for keeping the Ergast interface alive. Your terms
say commercial usage should be raised with you. I do not believe my use is
commercial, but I would rather ask than assume — so this is that question.

**What GridView is.** A free Formula 1 companion application for Android,
intended for public distribution on Google Play. It has **no advertising, no
in-app purchases, no subscriptions, no sponsorship and no affiliate income**, and
it will stay that way for as long as it uses Jolpica data. There is no revenue of
any kind.

**How I would use the API.**

1. **Server-side only, on a schedule.** Requests come from my own backend, never
   from the mobile app, and volume does not depend on how many people use it. My
   estimate is roughly 20 requests on the busiest race weekend day and a few
   hundred per month — a small fraction of the 500/hour public limit.
2. **A custom `User-Agent`** identifying the app and version, as you require.
3. **Caching**, as your rate-limit guide recommends. I address resources
   explicitly by `season/round` rather than `last`/`next`, and I pass `limit`
   explicitly rather than relying on the default.
4. **Endpoints I would use:** `races`, `results`, `sprint`, `qualifying`,
   `driverstandings`, `constructorstandings`, `drivers`, `constructors`,
   `circuits`.
5. **Normalization.** I convert responses into my own data model, mapping your
   identifiers to my own, and store the result as snapshots.
6. **Retention.** I would like to keep historical snapshots of past seasons.
7. **Redistribution.** My backend serves those normalized snapshots to my own
   app through my own free, read-only public API.
8. **No live timing.** I use your data for complete season metadata and for
   final, reconciled results and standings after a session.

**The questions.**

1. **Is this use permitted under CC BY-NC-SA 4.0 and your Terms of Use?**
2. Does a **free, unmonetised, publicly distributed app** count as
   non-commercial in your view, or would you consider it commercial usage
   requiring the route in your terms?
3. **Is serving your data — normalized into my own model — through my own free
   public API permitted redistribution?** This is my most important question.
4. **What does ShareAlike attach to here?** Specifically: my Android app's source
   code, my backend's source code, my normalized database, any dataset I might
   export, or only the adapted data itself? I note your code is Apache-2.0 while
   the data is CC BY-NC-SA 4.0, so I want to be sure which obligation reaches
   which artefact. I may open-source my adapter code later.
5. **What attribution do you require** — exact wording, and where it must appear
   (an in-app credits screen, every screen showing your data, my API responses,
   my documentation)? Is a specific licence link or notice required?
6. May I store **small derived samples** — a handful of records — in a public
   repository as fixtures for automated tests?
7. If I later lose access, or the project stops, **may I retain the historical
   data I already cached**?
8. Regarding your **free database dumps** (14-day delayed, non-commercial): may I
   download and retain them as a backup for disaster recovery, and does that
   retention survive if my API access later ends?
9. Do any **Formula 1 competition-data rights remain my responsibility** to
   clear separately? I am assuming they do and that jolpica-f1 does not grant
   them; please correct me if that is wrong.
10. If I ever wanted to **monetise** the app in future, I take it that would need
    separate written permission from you — is that right, and is the Supporter
    tier the intended route?
11. You have noted that public rate limits **will decrease** as token access
    rolls out. Is there anything about my usage pattern above that you would
    want changed ahead of that?

I would rather ask and be told no than assume and be wrong.

Thank you for your time and for the project.

Kind regards,
Sergio Arenas
GridView

---

## Appendix C - Official contact paths

**No form was submitted, no email was sent, no discussion was posted, and no
account was created.** These paths are recorded for two purposes only: the
optional clarification templates in Appendices A and B, and the **mandatory**
route that monetisation would require under §7.6.1. Neither is a Phase 9B
prerequisite.

| Project | Contact path | Source |
|---|---|---|
| **OpenF1** | The site directs use cases beyond the stated non-commercial scope to contact the project to discuss appropriate licensing. The repository `br-g/openf1` carries community and support guidance, including a `_community_and_support.md` documentation section. | S1, S12 |
| **Jolpica F1** | **`admin@jolpi.ca`** for commercial usage, per the Terms of Use. GitHub Discussions at `https://github.com/jolpica/jolpica-f1/discussions` for support, feedback and rate-limit questions; the project also references a Discord invite and a Ko-fi page for supporters. | S5, S6, S9 |
| Sportmonks | Support and commercial contact reachable from `https://www.sportmonks.com/`. Retained for reference; rejected under C1. | S13 |
| API-Sports | **Not established.** No official page could be retrieved (§6.2). Must be read from the site by a person. | S14 |

**Contact addresses above are the projects' own published contact points.** They
are published business contact details, not credentials and not personal data of
any GridView user, and they are recorded here for that reason.

---

## Appendix D - Code architecture audit

Read-only. Nothing in `services/edge-api/` was modified.

### D.1 Seams that exist

| Element | Location |
|---|---|
| Provider interface | `services/edge-api/src/providers/formula-one-provider.ts` — `FormulaOneProvider`, with `ProviderSeasonSource`, `ProviderStatus`, `ProviderError`, `ProviderRateLimitedError` |
| Mock provider | `services/edge-api/src/providers/mock/mock-provider.ts` — `MockFormulaOneProvider` |
| Factory seam | `services/edge-api/src/providers/factory.ts` — `resolveProvider(env, config, clock)`, with a test-only `env.__PROVIDER` override |
| Configuration switch | `services/edge-api/src/config/environment.ts` — `resolveProviderMode`, `ProviderMode = 'mock' \| 'none'` |
| Secret names anticipated | `FORMULA_ONE_PROVIDER_API_KEY`, `ADMIN_SYNC_SECRET` (Backend Scheme §23.1). **Neither exists in code, and neither proposed source needs one.** The only implemented secret is `ADMIN_TOKEN`. |
| Normalized domain boundary | `services/edge-api/src/contract/types.ts` — the provider interface returns contract types, so normalization happens inside the adapter |
| Snapshot-writing path | `sync/sync-service.ts` -> `snapshots/generator.ts` -> `publication/publisher.ts` -> `storage/kv.ts` |
| Contract fixtures | `services/edge-api/test/fixtures/api/v1/**` — 30 normalized fixtures, validated by `test/contract/fixtures.test.ts` and `scripts/validate-fixtures.mjs` |

### D.2 Tests a future adapter must satisfy

| Test | Requirement enforced |
|---|---|
| `test/sync/synchronization.test.ts` — "performs no provider call when no scheduled job is due" | Due-calculation gates every upstream call |
| `test/sync/synchronization.test.ts` — "preserves the active snapshot after provider failure" | T2, §10.6 |
| `test/sync/synchronization.test.ts` — "public reads consume no provider quota" | T3 |
| `test/sync/synchronization.test.ts` — "records rate limiting and avoids an immediate retry" | `Retry-After` handling and backoff |
| `test/sync/synchronization.test.ts` — "skips low-priority jobs when quota is high" | T8 |
| `test/sync/synchronization.test.ts` — "runs manual sync through the same orchestration as scheduled sync" | One orchestration path |
| `test/environment.test.ts` — "does not make mock mode a production default", "requires staging to select the provider mode explicitly" | Provider-mode safety |
| `test/config/wrangler-config.test.ts` | Pins the literal `PROVIDER_MODE` values in `wrangler.toml`; **widening the mode union will require updating this test** |
| `test/contract/fixtures.test.ts`, `test/contract/generated-snapshots.test.ts` | T4, §10.8 |

### D.3 Missing seams that would block a clean implementation

Recorded as **Phase 9B** work. None is implemented.

| # | Gap | Detail |
|---|---|---|
| G1 | **No live provider mode** | `validProviderModes` is `['mock', 'none']`. The dual-source model needs at least one live value, and the production guard must be inverted so production selects it rather than `'none'`. `test/config/wrangler-config.test.ts` and `test/environment.test.ts` both pin the current values. |
| G2 | **No credential binding** | Not needed by either proposed source, which is a simplification worth recording: the documented `FORMULA_ONE_PROVIDER_API_KEY` stays unused, and the "no secret in the app" property (Backend Scheme §5.5) becomes trivially true because no secret exists. |
| G3 | **No production cron** | `wrangler.toml` declares `crons` only under `[env.staging.triggers]`. §10.3 needs fine-grained invocation in production (Q1). **Prerequisite, recorded 2026-09-03: production operational runbooks.** A production cron makes the Worker act on its own against live data, so the procedures an operator needs when it misbehaves - triggering and interpreting a manual synchronization, reading publication and quota state, rolling back, purging the cache, and the escalation path for each - must exist **before** the trigger is declared, not after the first incident. [`../operations/GridView_Staging_Edge_Runbook.md`](../operations/GridView_Staging_Edge_Runbook.md) is staging-scoped and does not satisfy this. The prerequisite is deliberately recorded here rather than in a release checklist, because G3 is the gap that would otherwise be closed by a two-line configuration change. |
| G4 | ~~**The provider interface cannot express two sources**~~ **Closed in Phase 9B-4 (2026-08-26)** | `fetchSeasonSource(season, jobs)` demanded a whole season from one call and defined no partial-success or per-job failure result. A typed multi-source coordination seam now supersedes it ([ADR 0023](../adr/0023-multi-source-provider-coordination.md)): independent per-source resource ports, a closed union of per-resource requests, source role and capability policy above the adapters, a closed outcome taxonomy separating not-attempted from attempted from coordination failures, deterministic selection by declared role, exact once-per-transport-request accounting, bounded cancellation and concurrency, and a guarded at-most-once bridge to the unchanged publisher. **The mechanism is closed; the dormancy is not an oversight.** No adapter consumes it, so no reconciliation happens and none is claimed. The deep normalized-contract validation gate recorded beside it (ADR 0023 D14) was closed as a mechanism by **Phase 9B-5** ([ADR 0024](../adr/0024-deep-normalized-contract-validation.md)); adapter registration still depends on per-source normalization evidence. |
| G5 | **No event-window awareness** | `scheduler.ts` intervals are constants. §10.3 and §10.4 need offsets relative to session end. |
| G6 | ~~**Untyped call counting**~~ **Implemented (Phase 9B-1, 2026-08-23)** | The cast to `{ callCount?: unknown }` is gone. `FormulaOneProvider` requires `readonly sourceId: ProviderSourceId`, `readonly quotaPolicy` and `requestMetrics(): ProviderRequestMetrics`, so an adapter without telemetry does not compile and no fallback to `0` exists. `SyncResult.providerCallCount` keeps its lifetime-total meaning for the existing internal admin responses, and `SyncResult.providerRequests` adds operation-scoped and lifetime counts by canonical source and by job category, separating successful, failed and rate-limited attempts. |
| G7 | ~~**No HTTP hardening helper and no rate limiter**~~ **Implemented (Phase 9B-2, 2026-08-23)** | One hardened outbound boundary (`src/providers/http/provider-http-client.ts`) supplies every §23.3 control: pinned HTTPS origins and documented path prefixes, GET only, `redirect: "manual"` with every 3xx rejected, a 10-second whole-operation timeout, JSON-only content types, a 2 MiB decoded cap enforced by both `Content-Length` and bounded streaming, no automatic retry, no caller header or credential forwarded, Jolpica's identifying `User-Agent` as a reviewed constant, and logs that never carry a body, URL, query string, header or raw exception. The **per-provider rate limiter** is a Durable Object with one identity per real source, performing exact sliding-window reservations across every published window atomically ([ADR 0021](../adr/0021-hardened-provider-boundary-and-durable-object-rate-limiter.md)). **No adapter exists and no provider request is sent.** **Superseded 2026-09-21** (v1.6, Implementation Plan §14.0.16): a **dormant, fixture-tested Jolpica `season-calendar` port** now reserves through the limiter and uses this boundary's transport type, but **only when exercised directly by tests against fixtures**; it is absent from the runtime composition and the Worker entry point's import closure, is not selectable through `PROVIDER_MODE` and is invoked by no production coordinator, so **no provider request is sent** and the complete adapter remains unimplemented. |
| G8 | ~~**No provider-ID mapping registry**~~ **Closed in Phase 9B-3 (2026-08-25)** | Backend Scheme §8.1 required one and §8.5 proved it mandatory: 4 of 11 constructor names differ between sources. A curated, season-qualified, exactly-matched registry now exists with a fail-closed immutable resolver ([ADR 0022](../adr/0022-curated-provider-identifier-mappings.md)). It is **dormant** until an adapter exists, and it seeds only identifiers already recorded in §8 — `Cadillac` and `Racing Bulls` stay unmapped because no canonical GridView constructor identity exists for them, and no OpenF1 `circuit_key` value is recorded anywhere. **This closes the mechanism, not the dataset**: coverage remains incomplete and is tracked as **G-l**. **Superseded 2026-09-21** (v1.6, Implementation Plan §14.0.16): a **dormant, fixture-tested Jolpica `season-calendar` port** now resolves through this registry **when exercised directly by tests**, while staying outside the runtime composition and the Worker entry point's import closure, unselectable through `PROVIDER_MODE` and invoked by no production coordinator, so **no deployed or application path resolves through it**. The registry's dormancy, the dataset gap and **G-l** are unchanged. |
| G9 | **No provenance or provisional/reconciled state** | §10.7 fields do not exist in the local schema, and nothing distinguishes a provisional record from a reconciled one. A schema change is implied — the first since v2. |
| G10 | ~~**No locally-modelled quota state**~~ **Implemented (Phase 9B-1, 2026-08-23)** | `QuotaState` is keyed by canonical source and holds an extensible collection of the windows that source publishes, with GridView-local usage and remaining counts, window start/reset, a bounded burst-saturation streak, last provider success and failure, `Retry-After`, usage by job category and a derived warning level. Persisted under `quota:provider:<sourceId>` in both the memory and KV implementations, with a narrow mock-only fallback to the legacy `quota:provider` record whose daily and per-minute figures are discarded rather than reinterpreted. |

**None of G1-G10 was implemented, scaffolded or stubbed in the Phase 9A pass.**
No provider client, provider DTO, authentication code, secret name, environment
variable, Worker route, provider-specific mapping, cron trigger, network test or
production configuration was added or changed by it.

**Phase 9B-1 (2026-08-23) subsequently implemented G6 and G10 only.** G1-G5 and
G7-G9 remain open, and no provider client, provider DTO, outbound request
helper, credential, cron trigger, network test, Cloudflare resource or
production configuration was added by that pass either. Naming `jolpica` and
`openf1` as canonical internal source identifiers, and recording their published
rate-limit windows, is quota modelling: it creates no adapter and does not
unlock the OpenF1 path, which stays fail-closed under ADR 0020 §5.

**Phase 9B-2 subsequently closed G7, Phase 9B-3 closed G8 and Phase 9B-4 closed
G4** — each as a mechanism, each dormant. **Phase 9B-5 (2026-09-02) closed
the remaining ADR 0023 D14 activation gate, deep normalized-contract
validation**, also as a dormant mechanism, together with the deferred F3, F4
and F5 referential findings
([ADR 0024](../adr/0024-deep-normalized-contract-validation.md)). Registering a
real adapter is still gated on that adapter's own per-source normalization
being correct, which needs recorded evidence rather than more validation code.
**G1, G3, G5, G9 and G-l remain open.** None of those passes added a provider adapter, a provider DTO, a
credential, a cron trigger, a network test, a Cloudflare resource or a
production configuration, and none unlocked the OpenF1 path, which still has no
recorded maximum-session-duration bound.
