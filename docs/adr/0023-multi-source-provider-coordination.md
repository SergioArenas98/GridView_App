# 0023 - Multi-source provider coordination

- Status: Accepted
- Date: 2026-08-26
- Phase: 9B-4
- Closes: gap **G4** (Provider Evaluation Appendix D.3 **G4**, §10.10) —
  **the coordination mechanism only.** No adapter consumes it, so no real
  reconciliation happens and none is claimed.
- Related: [0019](0019-formula-one-provider-legal-gate.md),
  [0020](0020-provider-source-observation-and-reconciliation.md),
  [0021](0021-hardened-provider-boundary-and-durable-object-rate-limiter.md),
  [0022](0022-curated-provider-identifier-mappings.md),
  [0007](0007-versioned-kv-publication-active-pointer.md)
- Amended: [A1](#amendment-a1---ordered-attempts-and-interrupted-executions)
  (2026-09-24) - ordered multi-request attempts and the `interrupted` outcome
- Amended: [A2](#amendment-a2---jolpica-race-result-normalization)
  (2026-09-26) - Jolpica race-result normalization and curator decisions C-1
  to C-9
- Amended: [A3](#amendment-a3---jolpica-standings-normalization)
  (2026-09-27) - Jolpica driver and constructor standings normalization and
  curator decisions S-1 to S-13
- Amended: [A4](#amendment-a4---operator-run-season-batches)
  (2026-10-13) - operator-run, reviewed season batches as the only path for
  Jolpica data to reach staging, and their attribution (DP-9, O-9)

## Context

The provider seam GridView has carried since Phase 2 is a single call:

```ts
fetchSeasonSource(season: number, jobs: SyncJobCategory[]): Promise<ProviderSeasonSource>
```

It demands a **whole season from one source in one call** and defines no
partial-success result, no per-resource failure and no notion of a source role.
[ADR 0019](0019-formula-one-provider-legal-gate.md) adopted a **two-source**
model — Jolpica for complete and reconciled data, OpenF1 for provisional
post-session data — and
[GridView_Provider_Evaluation.md](../technical/GridView_Provider_Evaluation.md)
§10.10 requires the two adapters to be **independent**, with reconciliation
living in a coordinator above them.

That is impossible against the single-call seam. A two-source adapter would
have to know about its peer, and a one-source adapter would have to manufacture
a complete season out of the fraction it can actually serve. Appendix D.3
records this as **G4** and calls it "the largest single piece of Phase 9B
work".

G4 also blocked itself on identity, which is why it was sequenced last of the
mechanism gaps: G7 supplied the hardened outbound boundary and the rate limiter
([ADR 0021](0021-hardened-provider-boundary-and-durable-object-rate-limiter.md)),
and G8 supplied the fail-closed identifier registry
([ADR 0022](0022-curated-provider-identifier-mappings.md)).

## Decision

Introduce a **typed, deterministic, fail-closed multi-source coordination
seam**: independent per-source resource ports, a plan of logical resources, a
closed outcome taxonomy, role-based selection, exact accounting and a guarded
bridge to the unchanged publication boundary.

### D1 - Adapters are independent ports, and know nothing of each other

A port is asked for **one resource at a time** and answers with **one typed
outcome**. It receives the source identity, the resource identity and the
caller's cancellation signal — nothing else. It never sees the plan, never sees
another source's outcome, never decides which source wins and never publishes.

This is what makes §10.10's promise structural rather than aspirational:
either source can be removed without changing the public v1 contract, because
no adapter has ever been able to depend on the other's existence.

### D2 - Coordination sits above the adapters, and is the only thing that knows both

One module owns source role and source capability, and one component drives the
ports. Nothing below it can reach the policy, and nothing above it needs to.

`mock` is deliberately **not** a coordinated source. It is a whole-season
deterministic double with a `testOnly` quota policy; it owns no role in the
reconciled/provisional model, and giving it one would let a test fixture be
presented as source policy. The mock provider and the existing synchronization
path are untouched.

### D3 - Requests are per resource and per source, not per season

The unit of work is a **logical resource**: the season calendar, the season
participants, the season circuits, one event's schedule, one session's
classification, the driver standings, the constructor standings. Each carries
its season, and its round and session scope where it genuinely has one, as a
closed discriminated union — so an event-scoped request without a round, or a
season-scoped request carrying one, is a compile error rather than an ignored
field.

The job category used for accounting is **derived** from the resource kind by a
total function, never supplied by the caller, so attribution is exact by
construction. **No resource kind maps to `home-rebuild`**: rebuilding a derived
GridView document is not a provider request and can never become one.

### D4 - Source capability and role are policy, owned above the adapters

| Source  | Role          | May be asked for                                                                   |
| ------- | ------------- | ---------------------------------------------------------------------------------- |
| Jolpica | `reconciled`  | every coordinated resource                                                         |
| OpenF1  | `provisional` | session classification, driver standings, constructor standings — and nothing else |

The provisional capability set is exactly the documented post-session result
and championship resources. There is deliberately **no** capability for
telemetry, live timing, media, a baseline metadata refresh or a health check:
[ADR 0020](0020-provider-source-observation-and-reconciliation.md) D5.2 admits
no exception at all, and an ungated schedule or discovery lookup could itself
fire inside the live window.

A request outside a source's capability is skipped with a bounded typed reason
**before** the adapter is called, so it can never reserve capacity, reach
transport or produce an attempt.

### D5 - The provisional source stays locked, bound-or-skip

OpenF1 remains locked closed. Eligibility is an **already-decided input**, not
a calculation: the coordinator consumes a recorded maximum-session-duration
bound and never derives one, because D5.3 and D5.4 forbid deriving it from a
scheduled start or end time.

Absence, `null`, a bare number, a wrong discriminant, a non-integer, a
non-positive value, an absurd value and an object carrying an extra property
**all mean locked**. Nothing is read as permission by default. "An extra
property" means an extra property of any kind, and the two declared fields must
be the record's own data properties — see _The plan and the attempt are runtime
boundaries too_ under D6, which closes this gate with the same mechanism as the
rest of the boundary.

**No bound is recorded.** The production policy constant is `null`, so every
production wiring is locked, and the lock is checked before capability
resolution ever reaches transport. The only unlocked path is a test fixture
that is explicitly labelled as not being a recorded bound, exactly as D5.5
permits for fixture testing.

### D6 - A closed result taxonomy, with "not attempted" unrepresentable as an attempt

Outcomes separate three things that are routinely conflated:

| Class                | Members                                                                                                                  | Counted as a provider request |
| -------------------- | ------------------------------------------------------------------------------------------------------------------------ | ----------------------------- |
| Not attempted        | `source-locked`, `source-unavailable`, `resource-unsupported`, `rate-limit-deferred`, `limiter-unavailable`, `cancelled` | **No**                        |
| Attempted failure    | `provider-rate-limited`, `provider-unavailable`, `invalid-payload`                                                       | **Yes**                       |
| Coordination failure | `malformed-outcome`, `adapter-error`, `mapping-unresolved`, `coordination-invariant`                                     | See below                     |

The `not-attempted` outcome variant **carries no attempt field at all**, so
counting one as a provider request is structurally impossible rather than
merely forbidden.

**That claim is enforced at runtime, not only in the type.** An adapter is an
input boundary, so a compile-time union proves nothing about the object that
actually arrives: a validator that merely recognises enough fields to enter a
branch would accept `not-attempted` carrying a real `attempt`, classify the
operation as skipped and lose the request from accounting entirely. The union
is therefore validated as a **closed discriminated union**. One centralized,
discriminator-keyed table states each variant's required, permitted-optional
and consequently forbidden properties, and an outcome is admitted only when it
carries exactly the properties its own variant declares:

| Variant           | Required (besides `outcome`) | Optional     |
| ----------------- | ---------------------------- | ------------ |
| `candidate`       | `attempt`, `payload`         | —            |
| `not-attempted`   | `reason`                     | `retryAt`    |
| `failed`          | `attempt`, `reason`          | `retryAfter` |
| `mapping-failure` | `attempt`                    | —            |

Presence is decided **structurally, never by value**: an own `attempt` property
holding `undefined` is still an attempt-bearing outcome and is rejected, as is
one reachable only through the prototype chain. A property another variant
declares — `retryAt` on `failed`, `payload` on `mapping-failure` — is rejected
rather than silently ignored. Nothing on a rejected outcome is read afterwards,
so a malformed answer can neither hide a request from accounting nor
contribute one, and a hostile accessor or proxy trap is contained by the same
bounded attribution boundary that contains a throwing adapter.

**A malformed shape never becomes accounting data.** It takes the existing
`malformed-outcome` contribution reason, stays `attempted: false`, registers no
transport, is not selected, assembled or published, and leaves the lifetime
total at zero. The embedded attempt is not re-read as trustworthy accounting
data: its containing outcome is malformed, so under-reporting is preferred to
inventing a request from an unusable answer — and the Durable Object
reservation ledger remains the pacing authority, exactly as it does for
`adapter-error`.

A `429` remains an attempted, source-attributed, rate-limited request; a
limiter deferral remains not attempted and may carry `retryAt` as **data
only** — nothing in this phase schedules on it, because that is G5.

**A reason and its attempt outcome are two statements about one request, so
they must agree.** One total table decides which pairings describe a request
that could actually have happened, and an outcome that contradicts itself is
rejected as `malformed-outcome` rather than believed in either direction:

| Outcome / reason                   | Allowed `attempt.outcome`    |
| ---------------------------------- | ---------------------------- |
| `candidate`                        | `successful`                 |
| `mapping-failure`                  | `successful`                 |
| `failed` + `provider-rate-limited` | `rate-limited`               |
| `failed` + `invalid-payload`       | `successful`                 |
| `failed` + `provider-unavailable`  | `failed` **or** `successful` |

`provider-unavailable` is deliberately the one reason with two allowed endings,
because it genuinely covers two. `timeout`, `network`, `redirect-rejected` and
`provider-http-error` are transports that never completed usefully; but
`invalid-content-type`, `response-too-large` and `malformed-json` are
GridView's own policy rejecting a response that **arrived**, with a status,
after a request that left and was answered — the hardened boundary records
`requestAttempted: true` for exactly those
([ADR 0021](0021-hardened-provider-boundary-and-durable-object-rate-limiter.md)).
Forcing `failed` on them would make coordination contradict the transport layer
and under-report a real answered request. It still never admits `rate-limited`:
a `429` has its own reason, so that pairing remains a contradiction.

A contradictory pairing is a **coordination** failure, not an attempted one. It
is not selected, not assembled, not published, and **no request activity is
derived from it**: an outcome whose shape is self-contradictory makes its own
attempt record unusable, so counting it would write a provider failure
timestamp on the strength of a claim already known to be false. This
under-reports for the same reason `adapter-error` does, and the Durable Object
reservation ledger remains the pacing authority.

A `mapping-unresolved` failure follows a request that _was_ sent and _was_
answered, so its transport attempt still counts while the resource contribution
fails. An `adapter-error` — a port that threw instead of answering — is
deliberately **not** counted: a throw is evidence of an adapter defect, not
evidence that a request left GridView, and inventing an attempt would write a
provider failure timestamp for something the provider may never have seen. This
under-reports rather than over-reports, which is safe because pacing authority
belongs to the Durable Object reservation ledger
([ADR 0021](0021-hardened-provider-boundary-and-durable-object-rate-limiter.md)) —
it already holds any slot a real request consumed — and these counts are
reporting, not admission control.

> **Amended 2026-09-24 by
> [A1](#amendment-a1---ordered-attempts-and-interrupted-executions).** The
> singular `attempt` field in the shape and pairing tables above is now an
> ordered, non-empty `attempts` collection, and a fifth variant,
> `interrupted`, records an execution that stopped after one or more requests.
> The pairing table still decides the **final** attempt of a `failed`
> outcome; every earlier attempt must be `successful`. The text above is
> retained for the record.

#### The plan and the attempt are runtime boundaries too

The result taxonomy above is only closed if the values entering and leaving it
are. Two of them were still admitted on weaker evidence than the outcome
variant itself, and both are now checked with the same mechanism.

**A plan is untrusted input, not a typed value.** `CoordinationPlan` proves
nothing at runtime: a caller can hand over a proxy whose `ownKeys` trap throws,
an object whose `season` getter throws, a `resources` that is not an array, or
an entry carrying a symbol-keyed, non-enumerable or prototype-borne field.
Validation now closes the plan's own root shape, bounds its season to the
supported domain, requires `resources` to be an actual array, reads it by index
rather than through a caller-reachable iterator, and performs every reflection
and property access inside containment. Every malformed or hostile plan becomes
a bounded `plan-rejected` result with **no port call, no transport
registration, no accounting and no hostile detail in any log line**. A plan
whose season could never be read reports `season: 0`, which is outside the
supported domain and therefore unambiguous.

Resource identities are closed with the **same** key-inspection principle the
outcome boundary uses — `Reflect.ownKeys`, `Object.hasOwn` and `in` rather than
an `Object.keys` count, which sees neither a symbol-keyed nor a non-enumerable
nor a prototype-borne field — and shape is decided before any value is read, so
a throwing accessor on a scope field never fires from a shape decision. A
validated identity is copied into a plain frozen object whose declared fields
were each read once, and the coordinator executes **that** copy: an accessor
cannot answer differently on a second read, so a plan cannot pass duplicate
detection and then expand into two different requests.

**The provisional eligibility record is closed the same way, and one step
further.** It is the only value that can unlock a policy-locked source —
`sourceSelectable` is `unlockedByPolicy || eligibility.eligible`, so for OpenF1
the decoded bound is the sole gate — and it too was admitted on a property
count, which sees neither the names of the properties it counts nor where they
live. Its own keys are now exactly `kind` and `boundSeconds`, both must be own
**data** properties, and an accessor for either is refused rather than
executed: a getter on the value that decides whether a locked source may be
driven never runs at all, so it can neither throw from a shape decision nor
answer differently on a second call. A throwing `ownKeys` or
`getOwnPropertyDescriptor` trap is contained and returns the ordinary locked
result, because a gate whose whole purpose is to fail closed must not answer
with an exception. The numeric domain is unchanged, nothing is coerced, and
**no bound is recorded** — the production constant is still `null`.

**A transport attempt is shape-closed.** It is the value the run's whole
accounting is keyed by — two outcomes sharing one reference are counted once,
and a reference claiming two endings fails the run closed — so admitting it on
two readable fields would let an adapter hang a URL, a body or a provider
identifier on the one object the coordinator retains and compares. Its own keys
are now exactly `reference` and `outcome`, nothing is coerced, a required field
inherited from a prototype is not an attempt, and a throwing accessor is
contained rather than escaping into attribution. The reference bound is decided
from the UTF-16 length before the string is walked, so an adapter-supplied
value cannot decide how much work the boundary performs.

**A candidate payload must be a plain object before anything asks what it
contains.** `typeof null === 'object'` and `typeof [] === 'object'` are both
true, so neither was refused at the outcome boundary. Both are now rejected as
a precondition; the payload's actual contract is still decided in one place, by
`payloadMatchesResource`.

#### The coordinator owns a detached snapshot of every accepted payload

Closing the shape of an answer decides what the value _was_ when it was
inspected. It does not decide what the value _is_ afterwards, and the
coordinator retains a candidate payload for the whole rest of the run:
selection reads it, season assembly copies it, and snapshot generation derives
every public document from it.

Retaining the adapter's own object made resource binding a statement about a
value that could still change. Three concrete ways it could:

- **A retained reference.** The adapter still holds the object it returned and
  mutates it after the contribution was classified.
- **A reused buffer.** One adapter fills a single object or nested array for
  each request in turn, so a later request rewrites an answer that was already
  given.
- **A stateful accessor.** A getter answers a valid, in-season value on one
  read and a different-season value on the next.

In each case a 2026 standings payload could pass `payloadMatchesResource()` and
become a 2025 payload before assembly copied its rows — and nothing below can
catch it: assembly copies a selected collection verbatim, and the snapshot
validator checks each entry against its own schema rather than against the
season it is being published under. It is an aliasing and
time-of-check/time-of-use defect, present since the initial coordination
commit.

**The decision is that the coordinator owns the value, not that the adapter
promises to behave.** Aliasing is a property of the boundary, not of any one
implementation on the far side of it, and an adapter obligation cannot be
enforced by the component that would be harmed by breaking it. So the payload
of every answered outcome is **detached the instant the outcome crosses the
boundary** — before shape closure, before resource binding, and before the next
operation in the plan can run. Resource binding is then evaluated against that
detached snapshot, and _the same snapshot_ is what is stored in the
contribution, selected, assembled and published. The adapter-owned original is
never stored and never published.

The ordering is deliberate and the weaker one is explicitly rejected:
validating the adapter's object and copying it afterwards would leave the copy
free to be taken from a value the check never saw. Detaching on arrival also
closes the reused-buffer case, which detaching at classification time could
not: attribution deliberately runs after the whole plan has executed, so a
buffer refilled for a later request would already have rewritten the earlier
answer before anything looked at it.

The mechanism is `structuredClone`, the platform's own deep-detachment
primitive, supported by both the Workers runtime and the Node test runtime. A
JSON round trip was rejected: it is a _normalization_, not a copy — it drops
`undefined` members, coerces through `toJSON` and turns unsupported values into
silently different data, which is exactly the kind of quiet rewriting this
boundary exists to prevent. Every normalized contract payload is JSON-like —
plain objects, arrays, strings, numbers, booleans and `null`, with no date,
map, set, typed array, class instance, function, symbol or prototype anywhere —
so structured cloning preserves each one exactly, including nested arrays,
`null` values, numeric zero and empty strings, and every generated public
document is byte-identical for an ordinary input.

**A payload that cannot be detached fails closed in the existing vocabulary.**
A function-valued field, a hostile proxy or any other non-cloneable value is
not usable data, so it becomes the ordinary bounded `malformed-outcome`
contribution — no new public failure reason, no exception out of `coordinate()`
and nothing about the thrown value or the payload in any log line. **Accounting
is unaffected**: the request behind the outcome really left GridView, is
registered as the single attempt it was, and the contribution stays
`attempted`. A clone failure is not a transport-reference contradiction and
does not taint the run; a healthy fallback candidate for the same resource is
still selected under the ordinary role precedence, and the affected resource
simply becomes unavailable if there is none.

Exactly one clone is taken per accepted candidate. Selection, fallback
evaluation and assembly all read that single snapshot, so the cost is bounded
by one coordination plan and is not multiplied by either.

**This is not deep normalized-contract validation, and does not stand in for
it.** It guarantees that the value which passed the coordinator's own binding
check is the value that is published — nothing about whether that value
satisfies the public contract field by field. That remains an adapter
responsibility and an explicit activation gate (D14).

**Freezing the returned run was considered and deliberately not added.** The
snapshot is coordinator-owned and unreachable from the adapter, and the only
callers of a `CoordinationRun` are inside the coordination package itself — the
seam is dormant, and a test asserts that no runtime module outside
`src/providers/coordination/` consumes the coordinator. Detachment closes the
reported defect; recursive freezing would add a second traversal of every
payload to defend against a caller that does not exist, and would change the
type contract of values the public documents are derived from. If the run ever
becomes reachable by an external caller, that is the point at which ownership
past the return needs its own decision.

#### The whole outcome is parsed once, not validated and re-read

Detaching the payload closed aliasing for the payload alone. It left every
other declared field a **reference into the adapter's object**, checked at one
moment and consumed at another — and those two moments are far apart, because
attribution deliberately runs after the whole plan has executed. Three vectors
followed from that, all reproduced against the previous head:

- **A reused object.** An adapter that refills one `attempt` record — or one
  whole outcome — for each request in turn has rewritten the earlier answer
  before attribution reads it. Two genuine requests were then counted as one:
  a real provider request concealed by another request's reference.
- **Mutation after answering.** An adapter that rewrites its first answer while
  serving the second turned a `candidate` into a `failed` contribution, flipped
  the attempt outcome in the run's accounting, and made the resource
  unavailable — none of which had happened.
- **A stateful accessor.** An `attempt` getter answering `successful` to
  validation and `failed`, a different reference, or an unbounded string with
  an unknown attempt outcome to `registerTransport` produced a _selected_
  candidate whose request the ledger simultaneously recorded as failed or
  rate-limited — exactly the candidate/transport contradiction
  `isSuccessfulAttempt` exists to prevent. The same shape applied to `retryAt`
  and `retryAfter` put an arbitrary provider-controlled string — a URL, a
  token, 120 characters of anything — into `providerRetryAt` /
  `providerRetryAfter` in a structured log line, breaking the bounded-logging
  rule that no provider-controlled string may occupy a logged field.

**The decision is that the coordinator parses the answer into a value it owns,
rather than validating a value someone else owns.** `readProviderOutcome`
replaces the `isWellFormedOutcome` predicate at the boundary and returns a
`NormalizedProviderOutcome`: the variant, the attempt's reference and outcome,
the failure reason, the resolved retry hints and the detached payload snapshot,
every one of them copied out. `isWellFormedOutcome` remains, as a thin view over
the parser, so the predicate and the parser cannot disagree about what the
boundary accepts.

The parsing model is fixed, and each step is a precondition for the next:

1. A non-null, non-array object.
2. The discriminant, taken as an **own data property** — the only field read
   before shape closure, and read the same way as every other, because a
   getter-backed discriminant could otherwise select one shape and then be a
   different variant.
3. Shape closure: exactly the own keys the variant declares, every required one
   present, and no key another variant declares reachable even through the
   prototype. `Reflect.ownKeys` sees symbol-keyed and non-enumerable own
   properties; `in` sees planted prototype fields.
4. Each declared field taken **once**, through
   `Object.getOwnPropertyDescriptor`. An inherited or accessor-backed declared
   field is not this variant either, so it is refused rather than invoked.
5. Value validation of **what was taken** — never of a second read.
6. Internal consistency, unchanged: a `candidate` and a `mapping-failure`
   require a `successful` attempt, and an attempted failure must pair its reason
   with an attempt outcome `attemptOutcomesForFailureReason` allows.
7. Detachment of the payload, so the value bound to the resource is the value
   published.

**Cloning the whole outcome was considered and rejected.** Structured cloning
discards symbol-keyed and non-enumerable properties, which is precisely what the
`Reflect.ownKeys` closure exists to _see_: a malformed answer carrying a hidden
property would have been laundered into a clean one and then accepted. Shape
closure must inspect the object the adapter actually returned; only the values
that survive it are copied.

**Accounting semantics are preserved exactly, and the distinction matters.** An
answer whose _shape_ cannot be trusted supports no claim at all, including any
attempt it appeared to carry, so it is a `malformed-outcome` contribution with
`attempted: false` and nothing counted. An answer whose outcome and attempt are
valid but whose _payload_ cannot be detached is a different fact: the request
really left GridView and its attempt has already been validated, so payload
detachment keeps its own containment, the contribution stays `attempted`, and
the request is counted exactly once. A clone failure is still not a
transport-reference contradiction, still does not taint the run, and still
leaves a healthy fallback selectable under ordinary role precedence. No new
public reason was introduced for any of this.

**One adapter obligation remains, and only above the default.** The copy is
taken the instant the port's promise resolves, which closes reuse between
_sequential_ requests completely — the default pool is one. An object shared
between requests that are **simultaneously in flight** has aliased two live
answers before either could be observed, and nothing on this side of the
boundary can recover what distinguished them. That is stated on
`fetchResource`: an adapter answering concurrent requests must give each its own
object. What the coordinator still guarantees at any permitted pool size is that
nothing it reports is internally contradictory and that two contributions never
share one payload object.

### D7 - One transport request is counted exactly once

An outcome carries a bounded **transport reference** identifying the single
physical request it was derived from. One response legitimately serving several
derived resources reports the same reference from each, and the coordinator —
never the adapter — counts it once while crediting every job category it
served. The same reference claiming a _different attempt outcome_ cannot
describe one request, so the later claim is rejected immediately as a
`coordination-invariant` violation — **and the contradiction taints the whole
run**. The two claims purport to describe one physical request and cannot both
be true, so the run's own request accounting is already unusable; the run is
marked `invariant-violated`, no season source may be assembled as complete, and
neither generation nor publication runs. Nothing is repaired, no claim is
chosen over the other, and no other source may mask it. Accounting established
before the contradiction is preserved as it stood, the reference is not counted
twice, and no request activity is invented from the rejected claim. Diagnostics
name the invariant category and the source; the reference itself is never
logged.

This is deliberately narrow. It applies only to a same-source, same-reference
contradiction. An ordinary `provider-unavailable`, `provider-rate-limited`,
`invalid-payload`, mapping failure, missing resource or legitimate cross-source
disagreement is **not** a run-level violation, and a healthy fallback remains
exactly the right answer for those.

A reference is scoped to **its source**. It is a token one adapter mints for
itself, and by D1 the adapters are independent — neither imports, calls or
knows about the other — so they share no namespace and cannot agree to avoid
each other's tokens. The same string arriving from both sources is a
coincidence, never evidence about one request: the two are never deduplicated
against each other, never treated as a conflict, and each is counted and
attributed in full. Scoping the reference is what keeps D8 true, because
otherwise one source's choice of token could discard the other's candidate.

The reference is never logged. It is a correlation token, bounded at 64 code
points, and it exists only inside one run.

> **Amended 2026-09-24 by
> [A1](#amendment-a1---ordered-attempts-and-interrupted-executions).** An
> outcome may now carry several references, one per real request in
> transport order, each unique within the outcome. Every one is registered
> under this section's rules, all or nothing: an outcome that conflicts
> anywhere registers none of its attempts.

### D8 - Selection is decided by declared role, and by nothing else

`reconciled` outranks `provisional`. That single precedence table is the whole
of the decision.

Arrival time, completion order, plan order, payload size, truthiness,
display-name similarity and string comparison are all **unreachable** from
selection by construction. A provisional payload therefore never overwrites a
reconciled one — not because of an ordering accident, but because the role
table says so.

A provisional candidate is returned **only** for a resource the provisional
source is capable of serving, and it is never relabelled as reconciled.

### D9 - Partial success is a first-class result

Each resource carries its own selection and the full list of what every
considered source contributed, including diagnostic outcomes for sources that
lost. One failing resource never blocks an independent one, and a failure stays
attached to its exact resource and source.

**A healthy subset cannot restore publishability after a coordination-invariant
violation.** Partial success is first-class for provider failures, where the
worst case is missing data; it is not a way to recover from a run whose account
of its own requests is impossible. So a fallback candidate may still be
_selected_ for the affected resource — attribution stays exact — but the run is
`invariant-violated` and withheld regardless of how complete the selection
looks. This is what makes "a healthy subset never conceals a coordination
invariant violation" true in the published output rather than only in the
diagnostics, and it settles the tension with D7: D7 rejects the contradictory
contribution, and D9 refuses to let anything else compensate for it.

A duplicate logical resource in a plan is **rejected fail-closed as a whole**
rather than canonicalized: a duplicate is a caller defect, and collapsing it
silently would hide the defect while quietly changing what was asked for.
Rejection happens before any expansion, so nothing is reserved, nothing is
called and nothing is counted. There is no last-entry-wins behaviour anywhere.

Duplicates are decided on **semantic identity**, which is why an identity is
validated as a closed shape: a resource carrying a scope its kind does not have
names the same logical resource as the same identity without it, so it is
rejected as invalid rather than admitted as a second identity for one resource.
Each class of plan violation is also decided over the whole plan before the
next is considered, so the reported problem depends on the plan's contents and
a fixed precedence, never on the order the entries arrived in.

### D10 - Mapping stays a separate fail-closed boundary

Identity resolution belongs to the adapter, which is the component that holds
provider identifiers, and the Phase 9B-3 registry raises its own bounded
signal there. The coordinator receives only a bounded `mapping-failure` marker
and contains it to the affected source contribution; it never re-reports the
mapping payload, never infers, normalizes or mints an identity, and never
imports the registry.

An invalid registry makes every contribution routed through it unavailable
while unrelated resources continue.

### D11 - Publication stays exactly where it was

Adapters never publish. The coordinator never writes an active pointer, never
touches storage and never generates a snapshot.

One guarded step bridges a **completed** run to the existing publisher: it
assembles a complete `ProviderSeasonSource` or explains precisely why it
cannot, and calls `SnapshotPublisher.publish` at most once, from one call site,
with no loop and no retry. The publisher remains the sole publication
authority, the active pointer remains its final write, and
[ADR 0007](0007-versioned-kv-publication-active-pointer.md) is unchanged.

> **Amended 2026-09-27: coordinated publication uses the guarded sequencer**
> (Implementation Plan §14.0.27;
> [ADR 0026](0026-season-participation-semantics-and-derivation.md) D14-D16,
> D12 items 10, 12 and 13). The bridge no longer calls
> `SnapshotPublisher.publish`. `CoordinatedSeasonPublication` holds a
> `GuardedPublicationCommands` and calls
> `SequencedPublicationService.publishGuarded` at most once, from the same
> single call site, with no loop and no retry. That call runs the D14/D15
> comparison against the authoritative release, the expected-predecessor
> `prepare`, the candidate write and `finalize`. The sequencer's `finalize`
> is the commit point, not a KV pointer write
> ([ADR 0025](0025-season-publication-authority-and-rollback-republication.md)
> D2, D9).
>
> - **No legacy fallback.** The bridge cannot receive a `SnapshotPublisher`,
>   because its option type is the guarded interface, which the legacy
>   authority does not implement.
> - **Fail closed without sequencer authority.** A season that is not
>   `active` in the sequencer (legacy-only, uninitialized or seeded) fails as
>   `guard-authority-not-sequenced`. The decision comes from the authority
>   read alone, before any write. An unreachable sequencer fails as
>   `sequencer-authority-unavailable`.
> - **Other callers are unchanged.** Ordinary synchronization and admin
>   publication keep their existing fallback.
> - **Outcomes use the existing model.** `published` still means that
>   publication was reached. A committed release is `published` with
>   `applied`. A refused or failed guarded publication is `published` with its
>   bounded `status` and `reason`, and the authoritative release keeps
>   serving. The bridge never repairs a candidate from the predecessor.
> - **Coordination stays dormant and unwired.** Nothing under `src/`
>   constructs or invokes the bridge. No provider is registered, no scheduler
>   runs it, and `PROVIDER_MODE` still admits only `mock` and `none`.
>
> The paragraph above, and the `SnapshotPublisher` step list and containment
> discussion below, describe the legacy authority's own guarantees. They are
> retained for the record and no longer describe the coordinated path.

**Only `completed` rounds require a race classification.** Completeness is
decided per event by a pure, total predicate over the closed status union, and
by nothing else:

| Event status  | Race result required |
| ------------- | -------------------- |
| `scheduled`   | no                   |
| `upcoming`    | no                   |
| `in_progress` | no                   |
| `completed`   | **yes**              |
| `postponed`   | no                   |
| `cancelled`   | no                   |
| `unknown`     | no                   |

Only `completed` establishes that a race was run and therefore that a
classification must exist. `in_progress` is excluded because a race under way
has no stable result yet, and `unknown` because it establishes nothing —
inventing a requirement from it would block an entire season on a value the
enum contract defines as merely "not recognised". Both choices fail towards
**not fabricating data**, which is the direction the result contract already
takes: the Grand Prix results resource returns the race classification _when
available_, and an unavailable future result must be a meaningful absence
rather than a fabricated empty classification (GridView_Backend_Scheme.md
§10.5). The generator honours that by emitting a results document only when one
exists, so a non-completed round simply has none, and an ordinary in-season
snapshot — some rounds raced, the rest still ahead — publishes normally. A
`completed` round whose classification is genuinely missing still withholds the
whole snapshot and preserves last-known-good.

**A completed round needs an actual classification, not merely a document.**
Every round carries a race-result resource, because a not-yet-run session must
answer with a meaningful absence rather than a fabricated empty classification,
so the presence of a document proves nothing. Two sets are therefore kept
apart: the _selected race-result resources_, which are what gets published, and
the _classified rounds_, which are what proves completeness. Only `final` and
`provisional` enter the second; `unavailable`, `unknown` and any unrecognised
value do not. A completed round whose result is an absence document withholds
the whole candidate and preserves last-known-good, while a non-completed round
keeps publishing that same absence document exactly as before. The
`unavailable` contribution is never discarded to force completeness, and
`hasResults` is never rewritten.

> **Amended 2026-09-16 (decision only, not implemented)** by
> [ADR 0022, amendment A7](0022-curated-provider-identifier-mappings.md#a7---hasresults-is-owned-by-season-assembly).
> For coordinated season assembly, a calendar contribution's `hasResults` is a
> provisional `false` that is evidence in neither direction, and assembly
> **derives** the final value — `true` exactly when the round has a selected
> race classification carrying `final` or `provisional`. Deriving it is not
> repairing it: nothing is fabricated or discarded. Until that implementation
> lands, the code still behaves as this section describes. The text above is
> retained for the record.

> **Annotated 2026-09-23 (decision only, not implemented)** by
> [ADR 0026](0026-season-participation-semantics-and-derivation.md#d11---ownership).
> For coordinated season assembly, **participation spans are owned by
> assembly**. The participants contribution supplies identities and
> constructor season entries only. Assembly derives every `DriverSeasonEntry`
> from the exact race classifications it selected for publication, so
> published participation and published results come from the same rows.
> A round left unaccounted before the latest classified round withholds the
> candidate, and last-known-good stays live. Two new closed integrity
> relations are also required: every selected classification row lies in
> exactly one matching span, and every span is supported by a row. Like A7,
> this is a derivation, not a repair, and until it is implemented the code
> behaves as this section describes.

> **Implemented 2026-09-26** (Implementation Plan §14.0.24). Season assembly
> derives every `DriverSeasonEntry` from the race classifications it
> selected. It also withholds the season as `missing-round-classification`
> when a calendar round at or before the latest selected classified race
> round has no classification, whatever that round's status says, because
> deriving across it would bridge an unobserved round. The participants
> contribution's `driverEntries` is empty, and the two relations are
> `result-entry-span` and `driver-entry-support` (§14.0.23). The A7
> `hasResults` derivation is still not implemented, and the coordination
> path stays dormant.

> **Amended 2026-09-26: A7 implemented** (Implementation Plan §14.0.25). For
> coordinated season assembly, "`hasResults` is never rewritten" no longer
> describes the code. Assembly **derives** each event's flag from the race
> classifications it selected: `true` exactly when the round's selected race
> classification is `final` or `provisional`. The calendar contribution's
> value is never read. Deriving the flag is not repairing a provider value.
> The `unavailable` contribution is still never discarded, no classification
> is fabricated or altered, and a `completed` round without a classification
> still withholds the whole candidate. `event-has-results` is unchanged and
> remains the guard against an assembly defect. The text above is retained
> for the record.

**This is publication completeness, not scheduling.** The predicate reads one
field of data the source supplied. No clock, event offset, session duration,
cadence or due-job calculation is involved, and G5 remains untouched. A
classification supplied for a non-completed event is governed by the existing
result contract and is not specially rejected here.

**Only a race classification is publishable.** The public resource
`/v1/seasons/{season}/grand-prix/{round}/results` is defined as the race
classification, and the generator selects its document by round alone, so any
non-race classification left in the assembled `results` could be published in
the race's place. Assembly therefore admits `sessionType: 'race'` only. A
qualifying or sprint classification remains a valid _coordination_ result and
stays visible in the run; this phase simply has no public document to carry it,
and no session-scoped result document is added, because that would widen the v1
contract. A non-race classification consequently cannot satisfy a round's
race-result completeness either.

**Referential integrity is settled before generation.** Every resource is
selected independently, so nothing upstream compares a calendar event against
the circuits collection or a standing against the driver profiles. Two
individually valid candidates can be mutually inconsistent, and generation
assumes those references resolve in two ways that are both unacceptable here:
it **throws** on a missing driver, constructor or circuit — which would escape
the publication boundary as a rejected promise rather than the bounded outcome
it promises — and it **publishes the dangling identifier** for standings and
classification entries, which are copied through verbatim.

One preflight therefore re-states the generator's lookup assumptions as a
closed set of named relations and reports which of them do not hold. One broken
relation withholds the whole candidate as `inconsistent-references`; nothing is
resolved, repaired, normalized or dropped, no partial subset is published, and
the diagnostic carries relation names only, never an identifier. Two relations
are deliberately excluded because requiring them would reject correct data: a
circuit's `lapRecord` is an optional historical fact whose driver need not be
on this season's grid, and one driver may legitimately hold several season
entries, because mid-season participation is modelled as split spans
(GridView_Domain_Model.md §6.7, decision M6).

**A session is bound to the calendar event it is filed under.** Most identities
in the contract are opaque slugs. A session's is not: the domain model defines
it as `{grandPrixId}-{sessionType}` (GridView_Domain_Model.md §6), so the
identity itself carries the parent relationship and can therefore contradict
it. Nothing upstream could catch that. An `event-schedule` resource names only a
season and a round, so the coordinator's payload boundary has no event id to
check the sessions against; assembly then replaces that round's sessions
**wholesale**, by design, because a refreshed schedule supersedes the calendar's
own list. A schedule declaring the right round while carrying another Grand
Prix's sessions was therefore published under the wrong event.

Duplicate detection did not cover it, and could not: it answers a different
question. Sessions borrowed from an event that is _also_ in the calendar collide
on `sessions.id` and are caught as a duplicate primary key — but sessions
borrowed from an event that is not in the calendar are unique, collide with
nothing, and were accepted. Parent identity and stored-row uniqueness are two
independent checks, and the season now runs both.

The relation is enforced in the preflight, where the event and its sessions are
finally both in hand, as exact equality against the identity a single shared
constructor builds (`canonicalSessionId`, which the mock provider now also uses,
so the rule has one implementation rather than one per site). Deliberately not a
prefix test: a prefix would accept `{event}-race-2` and would accept a
`qualifying`-suffixed identity on a `race` session, and the contract defines an
identity, not a namespace. Nothing is rewritten, re-derived or dropped — a
mismatch withholds the whole candidate as `inconsistent-references` with the
bounded relation name `session-event`, exactly like every other broken relation,
and generation and publication are never reached.

**A classification is bound to the session it is filed under.** The same
argument applies one level down, and for the same structural reason. A race
result's identity is `{grandPrixId}-{sessionType}-results`
(GridView_Domain_Model.md §4.2, §6.11), so it too carries its parent
relationship and can contradict it. A `session-classification` resource names a
season, a round and a session type, so the coordinator's payload boundary can
check those three and has no event identity to check the `id` against; assembly
then carries the result through verbatim. A classification with the requested
season, round, Grand Prix and session type but an arbitrary unique `id` was
therefore accepted and published.

Neither neighbouring check covers it. `result-event` compares `grandPrixId`
against the event at that round, which a mis-identified result satisfies
perfectly. Duplicate detection needs a collision, and two results carrying two
_different_ arbitrary ids collide with nothing at all while both being wrong.
The cost is concrete downstream: the local database keys results by this `id`
while enforcing `UNIQUE(grandPrixId, sessionType)`, so an arbitrary id and a
later corrected arbitrary id are two primary keys for one unique session, and
the refresh transaction that tries to hold both fails.

The relation is enforced in the preflight, where the result, its parent Grand
Prix and the assembled season are all in hand, as exact equality against the
identity one shared constructor builds (`canonicalRaceResultId`, which the mock
provider now also uses, so the rule has one implementation rather than one per
site). It is expressed as the session identity plus the `-results` suffix, so
the two derived identities cannot disagree about the session-type segment.
Deliberately not a prefix or suffix test: the contract defines an identity, not
a namespace, so `{gp}-race-results-2` and `{gp}-race-result` are both wrong. It
is a distinct member of the closed relation vocabulary, `result-identity`, kept
separate from `result-event`, `duplicate-identity` and `session-event`; nothing
is rewritten, coerced, repaired or dropped, and no provider-controlled
identifier reaches public or structured failure output. `payloadMatchesResource`
is deliberately unchanged: widening it would mean inventing an event identity
the resource does not have.

Neither this correction nor the inventory boundary above activates **G4** or
closes deep normalized-contract validation. Both remain exactly where the
activation ledger already records them.

**A version's contents are recorded, not reconstructed.** Every version stores
the sorted, deduplicated set of document names generation actually produced, as
internal metadata under its own snapshot prefix. Nothing about a version is
inferred from its collection documents any more.

Reconstruction was wrong, and provably so against the shipped content. The
`circuits`, `drivers` and `constructors` collections are derived from the
calendar and from the season entry lists, while the matching detail documents
are generated from the registries — so a circuit with no calendar event, or a
registry driver with no season entry, is generated and stored while appearing
in no collection at all. The curated content already contains one such circuit.
Reconstruction therefore under-reported what a version holds, which silently
accepted an incomplete rollback target and silently skipped that document's
public route during invalidation.

Completeness is now decided over the exact inventory: every inventoried
document must exist, every required season-level document must be inventoried,
every calendar event must have its detail document, and every event advertising
`hasResults: true` must have its results document. Because the cross-resource
preflight binds `hasResults` to `final` or `provisional`, a completed
classified round still cannot evade results-document verification — its own
flag is what demands the document — while an event advertising no
classification does not make a results document mandatory merely by appearing
in the calendar. A generated optional absence document _is_ inventoried and so
must exist; a classification generation never produced is never inventoried, so
an ordinary active-season release stays a valid rollback target both explicitly
and through the previous pointer. Nothing is fabricated into an inventory.

A version carrying **no** inventory fails closed as a rollback target with
`missing-version-inventory`. Falling back to the collection heuristic is not
available, because that heuristic is exactly what was proven to under-report.
No deployed coordinated snapshot depends on this compatibility path.

**A stored inventory is deserialized data, and is validated at one boundary.**
The storage signature declares `SnapshotDocumentName[] | null`, but that
describes a correct _write_; a read returns whatever JSON the key holds, so a
truncated write or a hand-edited entry can deserialize to a number, a string, an
object or an array carrying a non-string. Every consumer downstream assumes an
array of strings — the route mapper calls `startsWith` per entry, the purge
builders spread the list, the completeness check iterates it — and none of those
throws is inside the guarded purge-adapter call.

`src/publication/version-inventory.ts` is therefore the single point at which a
persisted inventory is validated, and every reader passes through it: the
replaced-version read, the outgoing-current-season alias read, both rollback
reads, the operator purge read and the completeness check. It duplicates no
route knowledge — it accepts an array of strings and stops there, because an
unrecognised document name maps to no canonical path and no alias and is inert,
while a non-string is exactly what throws. It returns a four-valued result
(`documents`, `absent`, `malformed`, `unreadable`) rather than "an array or
nothing", because only the calling phase knows which bounded outcome each maps
to.

The phase decides, and the commit point is the dividing line. A malformed
inventory found **before** a commit rejects the operation with
`missing-version-inventory` and leaves both pointers untouched; found **after**
one it degrades only the purge, reporting the established `applied` with
`cachePurge: 'failed'`, because a post-commit fact can never make a committed
publication not have happened. The operator purge, which moves nothing, returns
its bounded failure representation rather than throwing. `absent` keeps its
established meanings unchanged. No public status or reason was added: the
existing vocabulary already represents every one of these paths.

**Target completeness and cache invalidation are two different sets.** They
answer two different questions over the same exact inventories, and are
deliberately not derived from one another:

| Set                   | Question                                                                                          | Rule                                                                                             |
| --------------------- | ------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------ |
| Target completeness   | Which documents must the target contain to be a legal rollback target?                            | The target's own exact inventory, plus the calendar-derived requirements above.                  |
| Rollback invalidation | Which public routes may still serve the outgoing version's representation once the pointer moves? | The **union** of both versions' exact inventories mapped to routes, never gated on `hasResults`. |

Using the completeness set for both left a real gap: a target advertising
`hasResults: false` for a round — whether it stores an `unavailable` absence
document or no results document at all — excluded that round's public results
URL from the purge, so a **final classification cached from the newer version
kept being served** after the pointer had rolled back to the meaningful
absence.

Rollback therefore purges the union of the **currently active** version's and
the **target** version's exact inventories mapped to public routes, plus the
season-wide routes whose representation depends on the active pointer: every
event's detail _and_ results URL for every round present in either version
regardless of either version's `hasResults` flag, and every driver, constructor
and circuit route either version carries — including an orphan profile no
collection names. A route present in only one of the two versions is still
invalidated, in both directions. The union is deduplicated and sorted
deterministically, and one rollback issues exactly one purge request. An
outgoing active version carrying no inventory contributes nothing to the union
rather than blocking the recovery it is being rolled back from.

The same exact inventory and the same route expansion serve
`POST /internal/admin/cache/purge` for the **active** version, so an operator
purge covers the whole active release rather than a hand-maintained subset. It
moves no pointer and writes nothing; with no active version, or with an
inventory that is missing, malformed or unreadable, it returns a bounded result.

**A complete purge is not a complete set of numeric-season URLs.** Mapping each
document to one canonical `?season={season}` or `/v1/seasons/{season}` URL was
complete over _documents_ and incomplete over _cache entries_. A CDN keys on the
request URL, and the public router serves the same document under several: the
canonical numeric season, an explicit `season=current`, an **omitted** `season`
that `params.ts` defaults to `current`, and the path form `/v1/seasons/current`.
Purging only the canonical one left `/v1/bootstrap`, `/v1/home?season=current`,
`/v1/seasons/current` and every profile alias serving the withdrawn release for
the whole of their TTL - an hour for a profile route - while the purge reported
success. The defect predates this ADR's branch; it is corrected here because
this is where the strengthened purge guarantee lives.

The correction expands the **invalidation aliases**. It deliberately does not
normalize CDN cache keys, rewrite or redirect `current` URLs, or change how the
router resolves `current`: the public API, its route acceptance, its cache TTLs
and its OpenAPI behaviour are all unchanged, and the fix stays inside cache
invalidation. Numeric-season URLs remain canonical and the `current` and
omitted-season forms remain fully supported.

One expansion mechanism serves publication, rollback and the operator purge, so
none of the three can drift into a narrower rule. The alias set is derived from
the route table rather than hand-maintained: `/v1/bootstrap`, `/v1/home` and the
three profile routes each gain an omitted form and an explicit `current` form;
`season` gains `/v1/seasons/current`; `/v1/content/manifest` carries no season
and needs none; and the calendar, collection, standings and event routes accept
no query and no `current` segment, so they keep exactly one URL each. There is
no `/v1/seasons/current/calendar` - that segment is parsed with the four-digit
season pattern and rejected - so purging one would be inventing an alias.

Aliases are expanded only when the affected season is the current one, decided
from the stored pointer rather than a clock. A season known to be historical
keeps numeric-only invalidation, because its aliases belong to whatever season
_is_ current. An unreadable or unset pointer expands them anyway: over-
invalidating costs one cache miss, under-invalidating serves a withdrawn
release. A publication that moves the current-season pointer also invalidates
the aliases the outgoing season was served through, from that season's own
inventory and aliases only, which covers a profile the outgoing season carried
and the incoming one drops; when that inventory cannot be read the purge reports
`cachePurge: 'failed'` rather than a success it cannot stand behind. All of it
remains post-commit, so no purge outcome moves or reverts a pointer.

**A replacement release withdraws routes, and only the version it replaces can
name them.** Publication mapped the **incoming** version's inventory alone. That
covers every route the new release still carries and misses every route the
outgoing release carried and the new one drops - a driver who left the grid, a
cancelled round, results reclassified as absent. The origin stops answering
those URLs the moment `setActiveVersion` moves, while the CDN keeps the
withdrawn body for the rest of its TTL: for the current season that is the
canonical numeric URL **and** both of its aliases. Rollback already avoided this
by unioning both inventories; publication did not, and the gap predates this
ADR's branch exactly as the alias gap did. It is corrected in the same place and
for the same reason.

Replacing a version therefore purges the union of the **incoming** version's
inventory, the **replaced** version's exact inventory and the season-wide routes
derived from the active pointer. The union is passed through the one shared
route expansion, so withdrawn routes gain current-season aliases by the same
rule as retained ones and a historical season keeps numeric-only invalidation.
The ten base documents cannot be withdrawn: a version missing one of them is
`incomplete` and is rejected before the commit point, so the withdrawable
families are exactly the profile and event routes.

This is not the cross-season case and is deliberately typed apart from it. A
season that stops being current keeps its own active version, so only its
`current` aliases go stale and only those are purged; a season whose active
version is replaced has every dropped route go stale, canonical URLs included.
The replaced version's inventory is read **before** the commit block, while that
version is still the one serving. A season with no active version has withdrawn
nothing and is an ordinary first publication; an existing version whose
inventory is missing, malformed or unreadable is not the same fact, and is
reported as `cachePurge: 'failed'` rather than read as an empty surface that
would turn a still-serving withdrawn release into a reported success.

None of this unlocks a provider, activates G4 or changes API routing semantics.

This is intentionally conservative. Purging a results URL whose new
representation is a meaningful absence, or which has no document at all, costs
one cache miss; leaving the newer version's classification cached contradicts
the pointer the rollback just restored. Validation still runs before the
pointer moves, a completeness rejection moves no pointer and purges nothing,
`setActiveVersion` remains the commit point, and the purge remains
**post-commit**: it cannot un-move the pointer, so a purge that fails, throws
or rejects is reported as `applied` with `cachePurge: 'failed'` and never
reverts the rollback. Explicit-target and `previous:{season}` rollback behave
identically, and publication reaches the same containment through the same
shared purge: a widened set changes which URLs are invalidated, never which
phase is allowed to fail a release.

**Publication is a phase transition with one irreversible point.** KV offers
ordered writes, not a transaction, and the design says so rather than
pretending otherwise:

1. active-version read;
2. idempotency and completed-version reads, over the active version's own
   recorded inventory;
3. active-source-updated-at read;
4. snapshot-set contract validation;
5. inactive version writes;
6. exact-inventory write, completion check and metadata writes;
7. **`setActiveVersion` — the commit point, and deliberately the final storage
   write that decides what serves**;
8. post-commit previous-pointer maintenance;
9. post-commit cache purge.

Before step 7 the new release is not serving; after it, it is.
`SnapshotPublisher` is the only component that knows which side of that line a
run ended on, so it is where expected operational failures are converted into
bounded `PublicationResult` values instead of rejected promises. Every failure
in steps 1–7 returns `failed` (or `rejected` for a contract violation),
preserves **both** pointers, leaves any partial version inactive and performs
no purge. If the compensating `deleteUnpublishedVersion` also fails, its
rejection is contained and the **original** failure classification is
preserved: the caller needs the phase that actually failed, not the cleanup.
Neither raw error is read, returned or logged.

**The previous pointer is maintained after the commit, never before it.**
Writing it first made a failed commit overwrite the one version a default
rollback can reach with the version that was still serving: the release had not
changed, but the recovery path from it was destroyed — and a rollback whose
target was already active did the same thing while reporting a transition that
never happened. So `previous` is written in step 8, and an already-active
rollback is an explicit bounded no-op (`skipped`, reason `idempotent`) that
writes no pointer, purges nothing and preserves the existing rollback target.

Steps 8 and 9 are post-commit and cannot un-move the pointer, so each reports
its own bounded disposition alongside a truthful `applied`:
`pointerMaintenance: 'failed'` for the maintenance write and
`cachePurge: 'failed'` for the purge. Maintenance failure does not skip the
purge — the release is serving and its stale routes still have to go. The
single `reason` field reports the maintenance failure first when both occurred,
because a stale `previous` silently removes the recovery path while a stale
cache is visible and self-correcting.

**Rollback is contained the same way.** It is the operation an operator reaches
for during an outage, so every expected storage or purge failure returns a
bounded result naming the phase — `storage-read` before the commit,
`storage-write` at it, `applied` with a degraded disposition after it — rather
than a rejected promise the caller cannot classify. No raw storage message
reaches a response or a log line.

The purge runs only after the commit point, so it cannot un-publish anything.
A purge that throws or rejects therefore returns **`applied` with a bounded
`cachePurge: 'failed'`** — never `withheld`, never a failure implying the old
release still serves, and with no rollback. `cachePurge` is a closed internal
domain (`not-required | succeeded | failed`) so a caller switches over a value
rather than parsing a warning string, and the publication reason vocabulary is
likewise closed, so an adapter's own category string can never become the
published reason. Nothing about the public v1 contract changes.

**A broken validator and a rejected candidate are different facts.** A
validator that _returns issues_ has examined the documents and found them
wanting: that is a genuine `rejected`, and the candidate is declined. A
validator that _throws_ has examined nothing — it is a broken dependency, like
any other operational failure, and returns `failed`. Collapsing the two would
be more than imprecise: `SynchronizationService` diverts only `failed`
publications to its failure path, so a thrown validator reported as `rejected`
would record a completed run and mark every due job successful while nothing
was published, suppressing retries until the next cadence and hiding the
breakage. Neither branch exposes the exception.

The guarantee is deliberately stated as **expected operational failures are
contained**, not as "nothing can throw". An arbitrary programmer defect is not
claimed to be impossible, because the only honest report for one would have to
say whether publication committed — and nothing outside the publisher can know
that. `CoordinatedSeasonPublication` therefore does not wrap the publisher in a
catch that would have to guess; it returns the publisher's truthful result,
and a committed release whose purge failed stays `published`.

**`hasResults` is an exact cross-resource assertion, not a local flag.** The
calendar states whether a round's classification is available and the client
acts on it: with nothing cached, a `false` flag means the classification is
never requested at all. The flag must therefore equal, exactly, whether that
round has a selected race result carrying an actual classification. Availability
means `final` or `provisional`; `unavailable` is the contract's meaningful
absence for a session that has not run, and `unknown` establishes nothing, so
neither asserts availability — the same fail-towards-not-fabricating rule the
event-status table uses. Both mismatch directions fail closed: a classification
published under a `false` flag would be invisible, and a `true` flag with no
classification advertises data that does not exist. No flag is rewritten and no
result is fabricated or discarded to repair the disagreement.

> **Amended 2026-09-16 (decision only, not implemented)** by
> [ADR 0022, amendment A7](0022-curated-provider-identifier-mappings.md#a7---hasresults-is-owned-by-season-assembly).
> The calendar no longer asserts availability: assembly derives `hasResults`
> from the selected, classified race results before this preflight runs, so
> the exact cross-resource assertion above holds by construction and
> `event-has-results` remains unchanged as the guard against an assembly
> defect. The text above is retained for the record.

> **Implemented 2026-09-26** (Implementation Plan §14.0.25). The preflight is
> unchanged. It still rejects an assembled candidate whose flag is broken in
> either direction, and the tests prove that on a mutated assembled
> candidate.

**Grand Prix round and Grand Prix id are independently unique.** The local
database keys `grand_prix` on `id` _and_ carries `UNIQUE(season, round)`, so
they are two separate constraints and both are checked. Two rounds sharing one
id would silently overwrite each other on write and the stored season would
lose a round.

Duplicate detection is one mechanism over a closed set of identity categories —
driver, constructor, circuit, event, event round, session, race result, race
result round, race result entry, driver standing, constructor standing, driver
season entry and constructor season entry — each one an identity the domain
model defines and persistence keys a single row on. Documented multiplicity is
preserved rather than outlawed: a driver may hold several `driverEntries` rows,
because mid-season participation is modelled as split spans keyed by their own
`id` (GridView_Domain_Model.md §6.7, decision M6), so the _entry ids_ are
checked and the driver ids are not; and a circuit's `lapRecord` may name a
driver outside the current grid, so it is not an identity of this season at all.

**A season entry has two independent stored identities, and both are checked.**
`constructor_season_entries` keys rows on the entry's own `id` and additionally
carries `UNIQUE(season, constructorId)`. Only the second was checked, so two
entries naming different constructors under one entry `id` satisfied the UNIQUE
constraint while still colliding on the primary key — the exact collision the
driver side already rejected, because `driver-season-entry` was keyed on
`entry.id`. Both entry collections are now checked on both of their own
identities, symmetrically, and the documented multiplicities are unaffected: a
driver may still hold several entry rows for split participation spans, and a
circuit's `lapRecord` may still name a driver outside the current grid.

**Generation itself is contained.** Preflight settles every reference, but
generation also derives values from caller inputs it cannot vouch for, so the
call is guarded and an unexpected defect becomes a bounded `generation-failed`
withheld outcome. The thrown value is never read or logged, the publisher is
never reached, no pointer moves and the prior active release keeps serving. The
guard is around generation only: once the publisher has been reached, its own
result is returned unchanged and never reinterpreted.

**The all-or-nothing publication contract is not weakened.** The generator
derives every document from one whole season, so a partial run simply does not
publish: it is represented explicitly and withheld with a bounded gap reason.
A cancelled run, a rejected plan, an unavailable planned resource, a missing
required resource, a calendar round without a race classification, an
inconsistent set of references and a failed generation are all distinct, and
none of them reaches the publisher. A publisher failure is
returned as-is — nothing compensates, rolls forward or republishes — so the
prior active release keeps serving.

Publication metadata (`contentVersion`, `mediaVersion`, `attributionVersion`,
`sourceUpdatedAt`, the season label), the generation timestamp and the release
version are **inputs**, not derivations. See D13.

**A rejected publication is not automatically a successful synchronization.**
`publish` returns four statuses, and only `failed` used to take the failure
path. Everything else — including a candidate refused for failing contract
validation, and an active version that read back incomplete — was recorded as a
completed run: `lastCompletedAt` advanced, every due job was marked successful
and one `sync.completed` line was emitted, so the next cadence saw nothing due
and a season that could not be published looked healthy until an operator read
the publication status by hand.

Exactly one rejection is benign:

| Publication rejection                       | Synchronization consequence                                   |
| ------------------------------------------- | ------------------------------------------------------------- |
| `older-source-updated-at`                   | Benign completed no-op                                        |
| `contract-validation`                       | Failed synchronization                                        |
| `active-version-incomplete`                 | Failed synchronization                                        |
| Any integrity or malformed-snapshot refusal | Failed synchronization                                        |
| Any future rejection reason                 | Must be classified explicitly; there is no permissive default |

A candidate older than what is already serving is the pacing system working:
nothing needed publishing, completion advances under the existing documented
semantics, due jobs are marked successful and no `sync.failed` line is emitted.

An integrity refusal fails the run: the overall status is `failed`,
`lastCompletedAt` does not advance, no due job is marked successful, one
`sync.failed` line is emitted instead of `sync.completed`, and the publisher's
own precise bounded reason is preserved. Last-known-good is untouched — nothing
published — and the publication's own status stays `rejected` in the result and
in stored sync state, because a declined candidate and a broken dependency are
different facts.

The mapping is a single exhaustive switch over `PublicationReason` with **no
default**, so a new reason is a compile error rather than something that
silently takes the success path. An absent reason fails closed.

An `applied` publication whose post-commit `previous` maintenance failed is
still a completed run — the release is serving — and the run's
`sync.completed` line carries the bounded `pointerMaintenance` disposition so
the degraded rollback path is visible without reading storage.

### D12 - Cancellation contains, and never publishes

A pre-cancelled run performs no reservation, no adapter call, no accounting
write and no publication. A mid-run cancellation stops **scheduling** further
operations; work already in flight is owned by the hardened HTTP boundary,
which received the same signal, and a reservation already granted is not
returned — keeping it is the conservative choice and avoids a release race.

Cancellation and timeout stay distinguishable: `cancelled` is not attempted,
a timeout is `provider-unavailable` and is. A cancelled run is never reported
as `completed`, so a caller cannot read it as a success.

Independent operations may overlap only through an explicit bounded pool with a
hard ceiling. The default is **sequential**, matching the current
synchronization service exactly. There is no `Promise.all` over a plan.

### D13 - G5 and G9 boundaries are respected, not implemented around

**G5 (event-aware scheduling) is untouched.** Scheduling decides what is due;
the coordinator executes an explicit plan. It computes no event offset, no
session-relative window and no recurring cadence, and a test asserts the
coordination modules contain none of the scheduler's primitives.

**G9 (persisted provenance and provisional/reconciled state) is untouched.**
No source role, provenance value or reconciliation state is persisted, and no
schema changes. In particular, `sourceUpdatedAt` for the adopted sources is
GridView's own observation timestamp bound to a stored snapshot revision
([ADR 0020](0020-provider-source-observation-and-reconciliation.md) §1, D1.9),
which requires persisted reconciliation state. Deriving it inside assembly
would implement G9 implicitly, so it is supplied by the caller exactly as the
mock provider supplies it today.

### D14 - The seam is dormant, and stays dormant

No Jolpica adapter and no OpenF1 adapter exists, so **no port is registered
anywhere in production wiring**, and a test asserts that no runtime module
outside `src/providers/coordination/` consumes the coordinator.

`SynchronizationService` is deliberately **not** rewired. Wiring it today would
mean adding a branch that can only ever be empty — no adapter can register a
port, and the mock is not a coordinated source — which is a dead duplicate
orchestration path contradicting the service that actually runs. Activation
waits for a real adapter, and full reconciled operation additionally waits for
G9.

`PROVIDER_MODE` still admits exactly `mock` and `none`; staging is `mock`,
production is `none`.

> **Status 2026-09-24.** Three dormant, fixture-tested Jolpica ports now
> implement the port - `season-calendar`, `season-circuits` and
> `season-participants` (Implementation Plan §14.0.16, §14.0.17, §14.0.21).
> None is registered with a coordinator, none is reachable from the Worker
> entry point, and `SynchronizationService` is still not rewired. The first
> paragraph above is retained for the record.

> **Status 2026-09-26.** A fourth dormant, fixture-tested Jolpica port now
> implements the port: the race `session-classification` port
> ([A2](#amendment-a2---jolpica-race-result-normalization), Implementation
> Plan §14.0.22). Like the other three, it is registered with no coordinator
> and unreachable from the Worker entry point. The notes above are retained
> for the record.

> **Status 2026-09-27.** The coordinated-publication bridge now depends on
> sequenced publication (D11 amendment; Implementation Plan §14.0.27). That
> dependency points one way only. The Worker bundle contains the sequenced
> service and no coordination module. No runtime module outside the
> coordination package and the dormant ports imports it. Nothing constructs
> the bridge or calls its guarded entry point. The notes above are retained
> for the record.

> **Status 2026-09-27 (A3).** A fifth dormant, fixture-tested Jolpica port now
> implements the port: `driver-standings` and `constructor-standings`, in one
> port ([A3](#amendment-a3---jolpica-standings-normalization), Implementation
> Plan §14.0.28). Like the others, it is registered with no coordinator and
> unreachable from the Worker entry point. The notes above are retained for
> the record.

> **Status 2026-09-27 (dormant composition).** The coordinated runtime
> composition exists and is **reachable** from the Worker entry point
> (Implementation Plan §14.0.29). It is still dormant: it is not enabled
> anywhere, and no provider request is possible. The earlier "unreachable
> from the Worker entry point" statements above no longer hold. They are
> replaced by an **exact import allow-list**:
> `src/sync/coordinated/composition.ts` is the only runtime module outside
> this package and `src/providers/jolpica/` that imports either one.
>
> - A single `JolpicaResourcePort` routes the six Jolpica resources to the
>   five ports. It is the one registration for source `jolpica`.
>   `event-schedule` and every non-race classification are refused as
>   `resource-unsupported` before any reservation. No OpenF1 port is
>   registered and no provisional bound is passed.
> - One composition builds one pacer (at least 260 ms between reservations,
>   no re-ask after a deferral), one hardened client, one coordinator at
>   concurrency 1, and the D11 bridge. The bridge is built over the guarded
>   sequenced publication, with no legacy fallback.
> - `PROVIDER_MODE` now admits `coordinated`, in staging and production only.
>   Admitting the value activates nothing. No committed environment selects
>   it: staging is `mock` and production is `none`. In `mock` and `none` the
>   composition is never reached.
> - Where `coordinated` is selected, the composition first checks the limiter,
>   a sequencer authority, a purge origin and the G9 reconciliation ledger.
>   The ledger is an unbound interface, so every run ends as
>   `coordinated-runtime-unavailable` / `ledger-unbound` before any transport,
>   client or port exists.
>
> `SynchronizationService` is unchanged and still serves `mock` and `none`.
> Still open: the G5 planner and the G9 ledger, round coherence, protection
> against an empty standings table replacing a non-empty one, attribution,
> the no-change gate, activation decisions O-3 to O-16, provisioning and
> deployment. The notes above are retained for the record.

#### Deep normalized-contract validation is an activation gate

> **Amended by [ADR 0024](0024-deep-normalized-contract-validation.md)
> (Phase 9B-5, 2026-09-02).** The gate described below is now closed as a
> mechanism. The authoritative per-field validator exists
> (`src/contract/normalized/`) and runs at the **coordination boundary**, on the
> detached snapshot, before a payload can become a candidate; a failure is the
> existing `invalid-payload` contribution. The division of labour is refined
> rather than reversed: an adapter still **normalizes** its own source, and the
> coordinator now **verifies** the result, exactly as it already declines to
> take an adapter's word on outcome shape, attempt accounting or payload
> ownership. `RuntimeSnapshotValidator` keeps the structural scope described
> here, unchanged. What remains gated on registering a real adapter is that
> adapter's own per-source normalization being correct, which needs recorded
> evidence rather than more validation code. The rest of this section describes
> the state before that amendment and is retained for the record.

`SnapshotValidator` is **not** a deep per-field OpenAPI validator, and nothing
here should be read as claiming that it is. What `RuntimeSnapshotValidator`
enforces today is:

- snapshot **metadata** validity, against the `SeasonSnapshotMeta` /
  `SnapshotMeta` schema;
- required **top-level shape** of each document — a collection document must be
  an array, any document body must be an object or an array;
- **provider neutrality** — no provider identifier may appear anywhere in a
  document body.

That is structural. It does not check a driver's fields, a standing's points, a
session's timestamps or any other per-field contract detail, and it is not a
substitute for one.

**Deep normalized-contract validation is an adapter responsibility.** The
adapter is the component that normalizes provider data into the public contract
types, so it is the only place with both the provider payload and the
normalization in hand. The coordinator's own containment checks — closed
resource identities, closed outcome and attempt shapes,
`payloadMatchesResource` binding a payload's identity fields to the resource it
answers, and the detached snapshot that makes the value it bound the value that
is published — prevent selecting a payload that does not belong to the request,
and prevent it from turning into another one afterwards. They do not, and are
not intended to, prove the payload satisfies the public contract field by
field.

This is therefore recorded as a **gate on adapter registration and on G4
activation**, not as evidence of reconciliation running today:

- A real Jolpica or OpenF1 adapter **must not be registered or enabled** until
  its normalized outputs pass the authoritative contract validators.
- Until then G4 stays dormant: no port is registered, `SynchronizationService`
  is not rewired, and the mock provider continues to serve the synchronization
  path unchanged.
- The gate belongs to **G1** (live provider mode) and to the adapter work, and
  is open alongside them.

## Amendment A1 - Ordered attempts and interrupted executions

- Date: 2026-09-24
- Status: Accepted and implemented in the dormant seam
- Amends: D6 (outcome shapes, allowed pairings), D7 (what is registered per
  outcome)

### Why

D6 and D7 assumed that one resource execution makes **exactly one**
provider request. The Jolpica `season-participants` resource does not: under
[ADR 0026](0026-season-participation-semantics-and-derivation.md) D2 and D13 it
needs `GET /ergast/f1/{season}/drivers/?limit=100` **and**
`GET /ergast/f1/{season}/constructors/?limit=100`. A singular `attempt` field can
report only one of them. Every alternative that kept it was wrong in a
different way. Reporting only the last request under-counts a request that
really left GridView. Folding two requests into one reference hides the
second. Reporting a `failed` attempt for a request that was never sent because
the limiter deferred it invents a provider request. Returning `not-attempted`
after the first request succeeded loses that request from accounting. This
amendment makes every real request representable, exactly once, in transport
order, without adding a provider request class or changing any public
contract.

### A1.1 - Ordered attempts

`candidate`, `failed`, `mapping-failure` and the new `interrupted` outcome
carry `attempts`, an **ordered, non-empty** collection, in place of the
singular `attempt`.

- Every element is one real transport request: it left GridView through the
  hardened boundary and was answered, refused with a `429` or failed in
  transport.
- Order is transport order. The first element is the first request sent.
- Every reference is unique within the outcome, and a reference remains scoped
  to its source (D7).
- A reservation or step that never reached transport is **not** an attempt and
  never appears: a limiter deferral, a limiter that could not answer, a
  cancellation, a capability refusal or a request the adapter chose not to
  send.
- No request is omitted because a later request decided the outcome.
- The collection is bounded at 8 elements. That bound limits the work the
  boundary does, and says nothing about any provider.

The TypeScript type is a non-empty tuple, `readonly [ProviderTransportAttempt,
...ProviderTransportAttempt[]]`, so a candidate with no attempts is a compile
error as well as a runtime rejection.

### A1.2 - Accounting classification

**The per-attempt `outcome` is the classification.** Every attempt already
carries its own `ProviderAttemptOutcome` (`successful`, `failed` or
`rate-limited`). The coordinator counts each attempt under exactly that value.
It infers nothing from the outer outcome and duplicates nothing, so no two
coordinator paths can classify the same request differently. The outer
outcome only constrains which per-attempt values describe a possible
fail-fast sequential execution:

| Outcome / reason                   | Every attempt but the last | Last attempt                 |
| ---------------------------------- | -------------------------- | ---------------------------- |
| `candidate`                        | `successful`               | `successful`                 |
| `mapping-failure`                  | `successful`               | `successful`                 |
| `interrupted`                      | `successful`               | `successful`                 |
| `failed` + `provider-rate-limited` | `successful`               | `rate-limited`               |
| `failed` + `invalid-payload`       | `successful`               | `successful`                 |
| `failed` + `provider-unavailable`  | `successful`               | `failed` **or** `successful` |

The final-attempt column is D6's existing pairing table, unchanged. A response
that arrived and was then refused by GridView's own validation or content
policy is still a `successful` transport attempt, as D6 already records. So a
single-request resource keeps exactly the totals it had before this amendment.
An outcome whose attempts contradict this table is `malformed-outcome` and
counts nothing (D6).

A mapping failure is still a separate coordination failure
(`mapping-unresolved`). Its requests are counted as the successful requests
they were.

### A1.3 - `not-attempted` stays zero requests

`not-attempted` still means that **zero** requests left GridView. It carries no
`attempts` property. An outcome declaring one, even an empty one, is
malformed. `resource-unsupported`, cancellation before the first request, and
a limiter deferral or unavailability for the first request all remain
`not-attempted`.

### A1.4 - The `interrupted` outcome

`interrupted` describes an execution that made **one or more** requests and
then stopped **before** sending the next one, for a reason that is not a
provider answer:

| Field      | Rule                                                                           |
| ---------- | ------------------------------------------------------------------------------ |
| `attempts` | Required, non-empty, every element `successful`                                |
| `reason`   | Required: exactly `cancelled`, `rate-limit-deferred` or `limiter-unavailable`  |
| `retryAt`  | Optional validated UTC instant, carried as data only, as for `not-attempted`   |
| `payload`  | **Forbidden**                                                                  |

- It is attributed as an `interrupted` contribution with `attempted: true`.
  Its reason is the refused step.
- It carries no payload, so it is **never selectable** and never assembled or
  published. The resource falls back to another source's candidate or becomes
  `unavailable`, and last-known-good is preserved (D9, D11).
- The port does not retry the refused step. Pacing and scheduling stay with G5.
- The earlier attempts are recorded exactly once. The refused step is recorded
  nowhere and increments no provider-request counter.
- A request that reached transport and failed is **not** an interruption. It is
  `failed` with every attempt recorded. An adapter or provider error is never
  an interruption.
- A zero-attempt interruption does not exist. Refusing it keeps
  `not-attempted` the only way to say that nothing was sent.

### A1.5 - Runtime validation

The closed-shape parser (`readProviderOutcome`) now refuses all of the
following as `malformed-outcome`:

- an empty or oversized collection;
- a value that is not a real array;
- a collection with a hole, an extra own property, or a symbol-keyed or
  accessor-backed element;
- an element inherited from the prototype;
- a malformed or undeclared-field attempt;
- a duplicate reference;
- `attempts` on `not-attempted`;
- the legacy singular `attempt` key on any variant;
- an interruption with zero attempts, a payload, a non-successful attempt, an
  unsupported reason or an invalid `retryAt`;
- any per-attempt value the table in A1.2 does not admit.

Every check is bounded and deterministic. The length is decided before
anything is walked, and each element is taken once as an own data property.
The coordinator keeps its own detached copy, in the given order, so an adapter
that reorders or extends its array after answering changes nothing.

**Registration is all or nothing per outcome.** Every attempt is checked
against the run's already-registered transports before any is registered. If
any attempt conflicts (D7), none of the outcome's attempts is registered, the
contribution is `coordination-invariant` and the run is `invariant-violated`.
That matches the single-attempt behaviour exactly. A reference shared with an
earlier outcome from the same source with the same ending is still counted
once (D7).

### A1.6 - What does not change

- Role selection, source capability policy, mapping policy, publication rules,
  normalized-payload validation, source ordering, source IDs and retry policy.
- The public API, OpenAPI, the normalized domain DTOs and the Flutter client.
- `ProviderRequestMetrics`: the same `successful`, `failed` and `rate-limited`
  counters, fed one attempt at a time.
- Dormancy (D14). The coordination package and every Jolpica port remain
  unreachable from the Worker entry point.

### Implementation status (2026-09-24)

Implemented in `src/providers/coordination/port.ts` and `coordinator.ts`,
together with the `interrupted` contribution status in `outcome.ts`. The
single-request `season-calendar` and `season-circuits` ports now report a
one-element collection, and their normalized payloads are unchanged. The
dormant Jolpica `season-participants` port (Implementation Plan §14.0.21) is
the first multi-request producer. Direct accounting tests cover every row of A1.2 and every rejection
in A1.5. Nothing is registered with a coordinator in production, and no
provider was contacted.

## Amendment A2 - Jolpica race-result normalization

- Date: 2026-09-26
- Status: Accepted and implemented in a dormant port
- Amends: nothing in D1-D14 or A1. It records the curator decisions C-1 to
  C-9 that a `session-classification` adapter needs and that no accepted
  document settled, and the adapter rules that follow from them.

### Why

The coordinated `session-classification` resource and its `RaceResult`
payload already existed (D3, `coordination/resource.ts`), but nothing decided
how a Jolpica race classification becomes one. A private capture of the 2026
rounds 1-14 race results (A2.2) showed that the provider's rows are not
self-explanatory. A `Lapped` row can display `R`. A retirement can keep a
numeric position with an empty time. The `+x` time text on a lapped row is the
car's own total minus the winner's, over fewer laps, so it is not a gap. The
fastest-lap time exists only as text. Each needed an explicit curator decision
before an adapter could normalize it without guessing.

### A2.1 - Resource and request

- **Scope.** `session-classification` with `sessionType: 'race'` only. Every
  other resource, and `qualifying`, `sprint` and `sprint_qualifying`, is
  `not-attempted` / `resource-unsupported` before any reservation, request or
  attempt.
- **Request.** Exactly one
  `GET /ergast/f1/{season}/{round}/results/?limit=100` through the hardened
  boundary and the Jolpica limiter. Cancellation is checked before
  reservation. One attempt, no retry and no second page. A1 applies
  unchanged: the outcome carries a one-element `attempts`.
- **Structure.** `limit`, `offset` and `total` are strict integer strings,
  `offset` is 0, the echoed limit is 100, and `total` - which counts **result
  rows** on this endpoint - equals the returned row count. The table's season
  and round and the race's own season and round must equal the request.
  Exactly one race is required when a result exists.
- **Identity.** The event is resolved from the response's own locator
  `(round, raceName, circuitId)` through the curated `eventLocator` mapping.
  Every `driverId` and `constructorId` is resolved through the curated
  mappings only. An unresolved identity is `mapping-failure` for the whole
  resource, and no row is dropped (ADR 0022 D10).

### A2.2 - Evidence

Jolpica F1 data is used under its published CC BY-NC-SA 4.0 licence, with the
attribution [ADR 0019](0019-formula-one-provider-legal-gate.md) already
requires. The provider was contacted only by the separately authorised capture
below, and **not** while this port was implemented.

On 2026-09-24, 14 sequential
`GET https://api.jolpi.ca/ergast/f1/2026/{round}/results/?limit=100` requests,
one per round 1-14 (the rounds whose scheduled race start preceded the
capture), ran from 19:52:18.561Z to 19:53:04.407Z. Every one returned HTTP 200
with exactly one race, `limit "100"`, `offset "0"`, `total "22"` and 22 rows.
No retry and no redirect occurred. The raw responses are preserved privately
and are **not** committed. They are cited by SHA-256 only:

| Round | Bytes | SHA-256 |
|---|---|---|
| 1 | 12845 | `5633e5f50de5ed38b1e3d1b757e3c9b7d6e1327a40b2db1ade1e837b049ecef1` |
| 2 | 12691 | `063cefbd1ee60f5c85bf2ff2abde072f2df49eeaa6931162417812ea301774d4` |
| 3 | 13161 | `2851253f571e453fed5fbc85c0b1c31df8427972438eb46165e32dc398ecd1aa` |
| 4 | 13058 | `ef7c159114513a28e46ea1e2cfe3ba65b8624d35d40f04ee8f28a9924befeeb1` |
| 5 | 12898 | `9cfd5a9078a3c6af7d95daa2f561a7ade6f01992fa109773de812af69b2295f6` |
| 6 | 12886 | `ff00d2cf93c775c0c92bfbe0a0db6d563767b9cd47e813fad4eafe66de7e27f6` |
| 7 | 12996 | `b109d06a18ce974a4a5c041951ebebe6bd5ade37d11495aaa74185650f76e607` |
| 8 | 12971 | `bc199c5a9cb2a2eb8a3411133b6a04c8fb6248f03722e1eb77bce85f5288c23b` |
| 9 | 13126 | `8c0cb08ef31b197211cd987da1c63e03730255b18855a36aa45a314b9a32db0b` |
| 10 | 13067 | `1fba41b73988b0f5bbfd1d0d99bdac07ab5628b58930044283c94bdc79629380` |
| 11 | 13081 | `8cb0c878f0deea5b49c5a0b9e6f930fbc13e533d2e2fb13757dc5dcb9516bc82` |
| 12 | 12875 | `36260f0c1d851b43268dbe347ec69be0664a07f033123fde5f4c0f5fd1a5cbd2` |
| 13 | 13046 | `504a8776105f5309721ef3bd9071c473fff248408628f8dca45776160257fbf4` |
| 14 | 13030 | `7056dbc4a7411a3f9e479ecb58d4aa8db7665a1b95de53890536aa977f33e911` |

The capture's private record set is `00-EVIDENCE.md`
(`ecfa8033bff7eb081c92901ac15fed7680b59bee3922d2f867da608cb69e73f9`),
`capture-manifest.json`
(`e762b92961e133228a26a9894266dcb611eeb5a053e47d4183e30e06127c491c`),
`analysis-report.md`
(`e1b125c748ca0f8aa7f5b8fea73eb96eeadb96bd161b3d3d64a8f259a162067e`) and
`decision-pack.md`
(`c8068c9f94093d6c04fb1e1a40664b79ca6620086ff0c9fd88ad4a5ad4b562a4`).

The 308 rows name 23 distinct drivers and 11 distinct constructors. Every one
resolves through the committed curated mappings, and every round's locator
resolves to exactly one curated event. The observed `status` / `positionText`
pairs are exactly the six in A2.4. What this evidence means for participation
is recorded in
[ADR 0026](0026-season-participation-semantics-and-derivation.md) (evidence
note 2026-09-26).

### A2.3 - Curator decisions

| # | Decision |
|---|---|
| C-1 | A correctly decoded Jolpica race classification is normalized with the existing `final` status. This rests on Jolpica's accepted reconciled role (D4). The payload carries **no** legal finality marker, and later corrections are not claimed to be impossible. `provisional` is never used merely to avoid `hasResults` integrity checks. |
| C-2 | The structured `status` governs over presentation tokens such as `positionText`. A `Lapped` row displayed as `R` is classified and `lapped`, keeps its valid numeric `position`, and is never normalized as retired. The display token is not copied into the contract. |
| C-3 | `lapsBehind` already exists, so it is `winnerLaps - laps` for classified lapped rows only, and must be a positive integer. An incoherent difference invalidates the payload. No contract field is added, and a car's elapsed time is never converted into a gap. |
| C-4 | A retirement that the provider still classifies keeps its position and its `dnf` status, with time and gap `null`, and stays a participation fact. |
| C-5 | The status table is closed to the pairs observed in rounds 1-14 (A2.4). An unobserved or unapproved code - disqualified, excluded, did-not-qualify or not-classified, should one appear - is `invalid-payload` for the whole resource. Nothing is guessed and no row is dropped. |
| C-6 | A DNS row stays in the classification and in participation (ADR 0026 D3). A positive provider grid slot is preserved. `0`, an empty string or an absent value is `null`, which is not read as a pit-lane start, and no slot is invented. |
| C-7 | A present fastest-lap time is parsed strictly by the one observed grammar, `m:ss.sss` (one minute digit, seconds below 60, three millisecond digits), and converted to exact milliseconds without rounding. No existing parser enforced exactly this rule, so a new one was added. A present but malformed time is `invalid-payload`. A `FastestLap` block without a time keeps its lap and driver with `timeMillis: null`. |
| C-8 | Every temporal gap to the leader is `null`. The `Time` text is never copied, no gap is derived for lapped rows, and a total time over fewer laps is never converted into a difference from the winner. `gapText` is `null`. |
| C-9 | A structurally valid response with no race - an empty race list with `total "0"` - produces no classification. The outcome is `failed` / `provider-unavailable` over one `successful` attempt: no result ID is invented, no empty candidate is published and no outcome type is added. A race listed with no rows is `invalid-payload`. |

### A2.4 - The closed status table

| `status` | `positionText` | Rows in R1-14 | Normalized `status` | `position` |
|---|---|---|---|---|
| `Finished` | numeric, equal to `position` | 143 | `finished` | the position |
| `Lapped` | numeric, equal to `position` | 99 | `lapped` | the position |
| `Lapped` | `R` (C-2) | 2 | `lapped` | the numeric `position` |
| `Retired` | numeric, equal to `position` (C-4) | 6 | `dnf` | the position |
| `Retired` | `R` | 51 | `dnf` | `null` |
| `Did not start` | `W` | 7 | `dns` | `null` |

Any other pair fails the whole resource (C-5).

### A2.5 - Field rules

- `id` is `canonicalRaceResultId(canonicalGrandPrixId(season, eventSlug), 'race')`,
  and `season`, `round` and `sessionType` restate the request.
- `points` is the provider's non-negative decimal (fractions are valid
  contract values). `laps` is its non-negative integer.
- `elapsedTimeMillis` is the winner's `Time.millis` only. Every other row is
  `null` (C-3, C-4, C-8), as in the mock provider's convention.
- Row `fastestLap` is `true` for the rank-1 block only. It is `false` for the
  other rows when the document carries any `FastestLap` block, and `null` when
  it carries none. The result-level `fastestLap` is the rank-1 driver, lap and
  C-7 time, or `null`.
- `dnfReason` and `gapText` are always `null`. The car number and every
  descriptive provider field are never read.
- Cross-row contradictions fail the whole resource: a repeated driver,
  position or fastest-lap rank; positions that are not exactly `1..n`; a
  classified row ranked below an unclassified one; a winner that is not a
  timed `finished` row; a `finished` row off the winner's lap count; a lapped
  row on or beyond it; any row beyond it; a `Time` block on an unclassified
  row; a `FastestLap` block on a DNS row or on a lap beyond the row's laps;
  fastest-lap blocks with no rank-1 lap; and two provider drivers resolving
  to one canonical driver.

### A2.6 - What does not change

- The coordination contract, the outcome shapes, the normalized contract,
  OpenAPI, the public schemas, `content/`, mappings, evidence and registries,
  season assembly, the coordinator, `src/index.ts`, `wrangler.toml`,
  `PROVIDER_MODE` and Flutter.
- The port produces **no** participation span, `DriverSeasonEntry` or
  `ConstructorSeasonEntry`, and derives no `hasResults`. Span derivation
  (ADR 0026 D3-D7, D11), the A7 `hasResults` correction, the ADR 0026 D12
  publication prerequisites 1-13 and the D14-D16 guards remain unimplemented.
- Dormancy (D14): the port is registered with no coordinator and is absent
  from the Worker bundle.

### Implementation status (2026-09-26)

Implemented as the dormant `JolpicaResultsPort`
(`src/providers/jolpica/results-port.ts`, `results-payload.ts` and
`results-normalizer.ts`; Implementation Plan §14.0.22). Its tests use small
synthetic fixtures whose shapes are traceable to the capture. No captured
response or row is committed. Every candidate passes the production
validators. Nothing is registered with a coordinator in production, and no
provider was contacted during implementation.

## Amendment A3 - Jolpica standings normalization

- Date: 2026-09-27
- Status: Accepted and implemented in a dormant port
- Amends: nothing in D1-D14, A1 or A2. It records the curator decisions S-1
  to S-13 that a `driver-standings` or `constructor-standings` adapter needs
  and that no accepted document settled, and the adapter rules that follow
  from them.

### Why

The coordinated `driver-standings` and `constructor-standings` resources and
their payloads already existed (D3, `coordination/resource.ts`), and season
assembly already requires both before a season can publish. Nothing decided
how a Jolpica standings table becomes one. A private capture of both 2026
tables (A3.2) showed four things the provider does not settle:

- the provider chooses the round a table is bound to;
- a driver who changed teams lists two constructors beside one season total;
- no finality field exists;
- no podium field exists.

Each needed an explicit curator decision before an adapter could normalize a
table without guessing.

### A3.1 - Resource and request

- **Scope.** `driver-standings` and `constructor-standings` only, both served
  by one port. Every other resource is `not-attempted` /
  `resource-unsupported` before any reservation, request or attempt.
- **Request.** Exactly one request per call, chosen by the requested kind:
  `GET /ergast/f1/{season}/driverstandings/?limit=100` or
  `GET /ergast/f1/{season}/constructorstandings/?limit=100`. Both go through
  the hardened boundary and the Jolpica limiter. Cancellation is checked
  before reservation. One attempt, no retry and no second page. A1 applies
  unchanged: the outcome carries a one-element `attempts`. One port per
  source (D2) still holds, so a future runtime needs a dispatching Jolpica
  port; this amendment adds none.
- **Structure.** `limit`, `offset` and `total` are strict integer strings,
  `offset` is 0, the echoed limit is 100, and `total` - which counts
  **standing rows** on these endpoints - equals the returned row count. The
  table's season and its one standings list's season must equal the request.
- **Identity.** Every `driverId` and `constructorId`, including every
  constructor a driver row lists, is resolved through the curated mappings
  only. An unresolved identity is `mapping-failure` for the whole resource,
  and no row is dropped (ADR 0022 D10).

### A3.2 - Evidence

Jolpica F1 data is used under its published CC BY-NC-SA 4.0 licence, with the
attribution [ADR 0019](0019-formula-one-provider-legal-gate.md) already
requires. The provider was contacted only by the separately authorised capture
below, and **not** while this port was implemented.

On 2026-09-27, exactly two sequential requests ran from 15:15:44.040Z to
15:15:47.880Z, 3,611 ms apart. Both returned HTTP 200 with one complete page.
No retry, redirect, pagination or discovery request occurred. The raw
responses are preserved privately and are **not** committed. They are cited
by SHA-256 only:

| Request | Rows | Bytes | SHA-256 |
|---|---|---|---|
| `GET https://api.jolpi.ca/ergast/f1/2026/driverstandings/?limit=100` | 23 | 10111 | `8419b9172728dff556105679f1dc99a886bfb2c4468ec6e45fc78ea1e8cd0450` |
| `GET https://api.jolpi.ca/ergast/f1/2026/constructorstandings/?limit=100` | 11 | 2500 | `167a0c14d3d5e092d5804ce890cab11d2795127cd35d7a4df4cd423f150daa4a` |

The capture's private record set is `capture-manifest.json`, `analysis-data.json`
(`ef8c5d00962f75bd0faeb4807410c1931372720f500917f639860c3ccff1db04`) and
`standings-audit-and-decision-pack.md`
(`c5e6d55e6bae9bd9cf09a73ef33b4879321a8caf3dd384b129115bb17900b871`).

Both tables are bound to round `"15"`, stated on the table and on its one list.
Every driver, and every constructor listed in a driver row or in the
constructor table, resolves through the committed curated mappings: 23 of 23
drivers, 24 of 24 driver-row constructor references and 11 of 11 constructors.
There are no duplicate provider identities and no duplicate canonical targets.
Exactly one driver row lists two constructors: `liam-lawson`, listing
`racing-bulls` and then `red-bull`, with one season total. `positionText`
always equals `position`, and equal points still carry distinct positions.
Neither response has a finality or podium field.

### A3.3 - Curator decisions

| # | Decision |
|---|---|
| S-1 | Standing rows use the existing `(season, driverId)` and `(season, constructorId)` identities. No standing ID and no public field is created. |
| S-2 | The season and the round of each response are validated, including agreement between the outer table and its standings list. Both rounds must be strict positive integer strings. The round is then **omitted** from every normalized standing. Since 2026-09-28 it is carried **internally**, beside the table on the coordinated payload, so that season assembly can apply the round-coherence rule (A3.5 item 1). No public field carries it. |
| S-3 | Every constructor a driver standing references must map. Exactly one listed constructor becomes its canonical ID. More than one becomes `constructorId: null`. The current team is never inferred from list order, points or race results. |
| S-4 | The driver's season points total is kept as supplied and never allocated between constructors. A driver standing with no constructor reference is refused. |
| S-5 | `position` is a strict positive integer string, and `positionText` must equal it byte for byte. Positions are unique and strictly increasing in response order. Contiguity is **not** required: nothing in the evidence establishes it. |
| S-6 | Points are strict non-negative decimal text parsed into the contract's number type. Malformed, non-finite, unsafe (beyond `Number.MAX_SAFE_INTEGER`) and digit-losing conversions are refused: the parsed number must restate the text exactly, up to trailing fractional zeros. Nothing is rounded. |
| S-7 | `wins` is the supplied non-negative integer. Driver `podiums` is `null` and is never derived. |
| S-8 | `provisional` is `false`, as an explicit curator policy for Jolpica's reconciled standings role, consistent with C-1. **The responses contain no finality field, and this value is not provider evidence.** A finality-looking field that appears is not read. |
| S-9 | An empty table is accepted only as one exact shape: no standings list, a complete page and `total "0"`. This shape is **unobserved**. With no list, the table round may be absent; if present it must still be a strict positive integer string. A standings list present with no rows is refused. |
| S-10 | A duplicate provider ID, a duplicate canonical target or a duplicate position fails the whole resource. This includes two provider constructors in one driver row that resolve to one canonical constructor. |
| S-11 | An unmapped identity or a malformed row fails the whole resource. No row is ever omitted. Only the contract's `constructorId` (S-3) and driver `podiums` (S-7) may be `null`. |
| S-12 | Provider display names, codes, numbers, birth dates, nationalities and URLs are ignored. Identities are resolved through curated mappings and registries only. |
| S-13 | Jolpica attribution is a prerequisite to any public release of standings (ADR 0019). **This amendment authorizes neither release nor deployment.** |

### A3.4 - Field rules and failure outcomes

- `DriverStanding` is `{season, driverId, constructorId, position, points,
  wins, podiums: null, provisional: false}`. `ConstructorStanding` is
  `{season, constructorId, position, points, wins, provisional: false}`.
  `season` restates the request. Rows keep the provider's order, which
  `snapshots/generator.ts` relies on for the Home leaders.
- An unmapped driver or constructor is `mapping-failure`. A structural,
  pagination, season, round, position, points, wins or duplicate defect is
  `invalid-payload` with a bounded closed code. Each reports the one
  `successful` attempt. Logs carry only the closed code, the season and the
  bounded resource kind.
- The port refuses a driver standings body served for a constructor request,
  because the list collection it reads is kind-specific.

### A3.5 - Standings publication rules

A3 as first accepted settled normalization only and left two publication
questions open. The captured standings are bound to round 15, while the
preserved classifications cover rounds 1-14, so a coordinated run could have
published standings after round N beside classifications selected through a
different round M. And an empty table (S-9) is a valid candidate, so something
had to keep it from replacing a non-empty one.

Item 1 was **decided and implemented, dormant, on 2026-09-28**. Item 2 follows
from item 1 and the existing D14 guard, **under the condition stated in it**.

1. **Round coherence (decided).** A candidate season may include driver and
   constructor standings only when **both** tables describe the latest
   selected, classified race round.

   - **The round travels internally.** The `driver-standings` and
     `constructor-standings` coordinated payloads carry `round`
     (`CoordinatedStandingsRound`, `number | null`) beside `standings`. For a
     table with rows it is the round of the standings list, which S-2 already
     requires to equal the table's. For the S-9 empty answer it is the table's
     round when one is stated, and `null` when none is. An absent round is
     carried as absent and is never replaced by a value. The payload contract
     admits `null` or a strictly positive safe integer. The round never
     reaches a `DriverStanding`, a `ConstructorStanding`, a snapshot, the
     OpenAPI or Flutter, and no public round value is derived from it.
   - **The horizon** is the latest round with a selected race classification
     whose status is `final` or `provisional`, the same set that drives
     `hasResults` (ADR 0022 A7). Any classified race selected from a source
     other than Jolpica is already withheld as `result-entry-span` (ADR 0026
     D3), so the horizon is always the latest classified Jolpica race round.
   - **The rule.** With a horizon, both tables must have rows and both rounds
     must equal it exactly. With no classified race at all, both tables must be
     empty and both must state no round. Anything else withholds the **whole**
     candidate as the assembly gap `standings-round-incoherent`, with no
     missing resources and no relations. That covers a table ahead of the
     horizon, a table behind it, two tables that disagree, a table with rows
     but no round, an empty table once a race is classified, and a table with
     rows, or an empty one naming a round, before any race is. No table is
     dropped, trimmed or replaced by an earlier one, no partial season is
     published, and the release already active keeps serving.
   - **The delay is deliberate.** Standings that already reflect a sprint or
     a later race, while the race classification for that round has not been
     selected, are withheld until it is. Then the same tables publish. No lag
     is tolerated in either direction: a tolerance would break the implication
     item 2 relies on.
   - **The pre-season shape is unobserved.** No preserved capture contains an
     empty standings response (A3.2 is after round 15), so the S-9 shape is
     still unverified. Assembly admits pre-season tables only as the empty
     answer with **no** stated round. If Jolpica's real pre-season response
     states a round, the candidate is withheld until round 1's race is
     classified. That fails closed. Changing it needs captured evidence and an
     owner decision, not a guessed round.
   - **Precedence.** The rule is checked after run completion, planned and
     required resources, missing round classifications, the non-Jolpica
     classification refusal and span derivation, and before the reference
     preflight. A season with a missing classification is still reported as
     `missing-round-classification`.

2. **Empty replacement (follows from item 1 and D14, conditionally).** No
   independent predecessor-standings guard is added. The argument:
   - under item 1, a candidate with empty standings has no classified race
     round;
   - D14 (ADR 0026) refuses any candidate that lacks a classified round of the
     authoritative predecessor, as `guard-round-coverage-regression`;
   - so an empty-standings candidate can replace only a predecessor with no
     classified round.

   That is the same as "never replaces non-empty standings" **only if the
   predecessor is itself coherent**, meaning its standings tables are non-empty
   exactly when it has a classified race round. A predecessor with non-empty
   standings and no classified round - a release not produced by coordinated
   assembly under this rule, such as a seeded or mock-derived one - would let
   an empty candidate pass D14 vacuously. The guarded bridge is the only
   coordinated publication path (D11 as amended), so D14 is always applied.
   Rollback republication republishes an existing release and is outside this
   argument.

   **Staging precondition (not implemented here).** Before any staging
   activation, a separate read-only operational gate must read the active
   release and verify its classified race rounds and both standings tables:
   both present, and non-empty exactly when a classified round exists. The
   release carries no standings round, so the gate can establish that
   correspondence, not the round a published table was bound to. If the gate
   fails, or cannot read the release, activation stops for an owner decision.
   An unknown predecessor is **never** treated as empty.

   *(Since 2026-09-29 the gate is implemented, read-only, and has never been
   run. See "Implementation status - A3.5 staging predecessor gate
   (2026-09-29)" below.)*

A table that loses its **last** row, with `total` lowered to match, is still
indistinguishable from a genuine shorter table. No port-level rule can detect
it, and contiguity (declined in S-5) would not detect it either. Round
coherence does not change that.

### A3.6 - What does not change

- The coordination contract, the outcome shapes, the normalized contract,
  OpenAPI, the public schemas, `content/`, mappings, evidence and registries,
  season assembly, the coordinator, `src/index.ts`, `wrangler.toml`,
  `PROVIDER_MODE` and Flutter. (Since 2026-09-28, A3.5 item 1 adds the
  internal standings round to the coordination payload and one assembly gap.
  The public contract, OpenAPI and Flutter are still unchanged.)
- The port produces no participation span, no season entry, no public round
  and no per-constructor points. Standings never create, extend or close a
  span (ADR 0026 D1).
- Dormancy (D14): the port is registered with no coordinator and is absent
  from the Worker bundle. No routing port, scheduler, ledger or coordinated
  provider mode exists. (True when A3 was accepted. Since the coordinated
  runtime composition, Implementation Plan §14.0.29, the port is routed by
  `JolpicaResourcePort` and is in the Worker bundle, but it is constructed in
  no committed configuration and has made no provider request.)

### Implementation status (2026-09-27)

Implemented as the dormant `JolpicaStandingsPort`
(`src/providers/jolpica/standings-port.ts`, `standings-payload.ts` and
`standings-normalizer.ts`; Implementation Plan §14.0.28). Its tests use small
synthetic fixtures whose shapes are traceable to the capture. No captured
response or row is committed. Every candidate passes the production
validators. Run privately against both preserved responses, the port produced
23 valid driver standings and 11 valid constructor standings, with
`liam-lawson` at `constructorId: null` and provider `audi` resolved to
canonical `sauber`. Nothing is registered with a coordinator in production,
and no provider was contacted during implementation.

### Implementation status - A3.5 (2026-09-28)

Round coherence (A3.5 item 1) is implemented and **dormant** (Implementation
Plan §14.0.33). The decoder returns the validated round, the port carries it
on the coordinated payload, and `assembleSeasonSource` applies the rule as
`standings-round-incoherent`. Tests cover:

- equal rounds, each table ahead and behind, and disagreement;
- a table with rows and no round, and empty tables after a race;
- pre-season empty tables, and pre-season tables with rows or a stated round;
- withheld standings publishing once the matching race arrives;
- the multi-constructor `constructorId: null` row carried unchanged;
- at publication, over both sequencer transports: an incoherent candidate is
  never handed over, and a coherent pre-season candidate is refused by D14 as
  `guard-round-coverage-regression`. In both cases the active release is
  left intact.

The Jolpica normalizer and the Lawson rule (S-3) are unchanged. The staging
predecessor gate in item 2 is **not** implemented, and runtime activation and
O-9 remain open. No provider was contacted.

### Implementation status - A3.5 staging predecessor gate (2026-09-29)

The item 2 staging precondition is implemented as a **read-only** check
(Implementation Plan §14.0.36). It has **not been run** against staging or any
other deployment, and the staging Worker does not yet contain it.

- **What it reads.** `checkStandingsPredecessor`
  (`src/publication/guard/standings-predecessor.ts`) asks the sequencer for
  the season. Only a season that is `active` **and** authoritative is
  examined. It reads that release's inventory, its classified race rounds
  through `readPredecessorGuard` (the read D14 uses, so "classified" means a
  `race` result that is `final` or `provisional`), and both
  `standings:drivers` and `standings:constructors`. Each table must carry a
  valid envelope, be a list of at most 100 rows, pass the normalized
  `DriverStanding` or `ConstructorStanding` contract row by row, name only
  this season, and list no driver or constructor twice. It then reads the
  authority again **before any verdict**, a refusal as much as a pass. If the
  active version moved, or the season stopped being authoritative, the answer
  is `authority-changed`, never a defect of the superseded release; if the
  authority cannot answer, it is `authority-unavailable`.
- **The rule.** The two tables must agree, and both must be non-empty
  **exactly when** at least one race round is classified.
- **Closed refusals.** `authority-not-sequenced` (the Worker runs the legacy
  authority; the legacy `active:{season}` pointer is never read),
  `authority-unavailable`, `authority-not-active` (uninitialized, seeded or
  not authoritative), `release-unavailable` (an inventory or document read
  failed or read as absent, never an empty table), `release-invalid`,
  `standings-missing`, `standings-invalid`, `standings-tables-disagree`,
  `standings-without-classified-round`, `classified-round-without-standings`
  and `authority-changed`.
- **Surface.** One `ADMIN_TOKEN`-protected route,
  `GET /internal/admin/publication/standings-predecessor?season=YYYY`. It
  answers `200` with `coherent`, the season, the active version and two
  closed values (`classifiedRace` `present`/`absent`, `standings`
  `non-empty`/`empty`), or `409` with the season and one closed reason. It
  writes one log line with only the season, the version and the reason. No
  row, identity or document content leaves the check. The season must be
  named in the query and is never inferred.
- **The limit.** A published standings table carries no round, so the gate
  **cannot** establish which round an existing table describes. A non-empty
  table bound to another round beside a classified race round passes. It
  checks the emptiness correspondence item 2 needs, and nothing more. A pass
  is a fact about one version at one moment: it does not keep a later
  release coherent. It does not observe Jolpica's real pre-season shape, and
  it does not detect a table that lost its last row.
- **What it does not do.** It never repairs, rewrites, rolls back or
  republishes the active release, and it changes no publication path, D14-D16
  rule, binding, provider mode, cron, ledger resolver or attribution status.
  It is not called by any scheduled or publication code.

Running it, and the decision it gates, are separately authorized operator
steps (staging runbook, "A3.5 standings predecessor gate"). O-9, O-15, O-16
and runtime activation remain open. No provider or Cloudflare resource was
contacted.

## Amendment A4 - Operator-run season batches

- Date: 2026-10-13
- Status: Accepted when merged (decision pack "Real Jolpica data in a test APK
  at zero cost", 2026-10-07, DP-9; attribution O-9 / DP-7)
- Amends: D11 and D14 as they apply to Jolpica data reaching a Worker. Nothing
  in D1-D13, A1, A2 or A3 changes for the coordinated runtime.

### Why

D14 keeps the coordinated seam dormant in the Worker, and the ledger binding
the coordinated runtime needs (Stage B) is parked under the owner's no-cost
requirement (Implementation Plan §14.0.45). The curated
batch path runs the **same** ports, coordinator and assembly, but offline, over
recorded responses, and publishes the result through a separate guarded
staging ingest (Implementation Plan §14.0.46, §14.0.51). D11 says publication
stays exactly where it was and D14 that no port runs in the Worker; neither
anticipated a second, operator-run route by which coordinated output reaches
publication. This amendment records it and its limits.

### A4.1 - Where coordination runs

- The five Jolpica ports, the coordinator and `assembleSeasonSource` run only
  in the offline generator (`npm run season-batch:generate`), at the commit the
  manifest records, over a capture made under ADR 0021 A1. Its only transport
  replays the recorded responses into the hardened client; `fetch` is disabled.
- In the Worker the seam stays as D14 and its status notes describe it: no
  committed environment selects `coordinated`, and no port runs there.
- The ledger-backed checks a single capture cannot have (settling
  confirmations, staged corrections, review locks) are replaced by the owner's
  review of the manifest. The D14-D16 publication guard still applies.

### A4.2 - How a batch reaches publication

| Rule | |
|---|---|
| Route | `POST /internal/admin/season/ingest`, admin-authenticated, disabled unless `SEASON_BATCH_INGEST` names the season. No committed environment sets it. |
| Environment | Staging only. Production refuses (`environment-not-permitted`) whatever is set. |
| Exclusivity | Refused under `PROVIDER_MODE = coordinated` (`provider-mode-coordinated`), so a batch and the coordinated runtime never both publish a season or share Jolpica's budget (ADR 0021 A1.4). |
| Authority | Guarded only: `publishGuarded` through the sequencer, with `expectedActiveVersion`, the D14/D15 guard and the `prepare` CAS. No legacy path, no break-glass. |
| What is published | Never the submitted documents. The Worker re-verifies the batch and regenerates the documents from its `source` at its own clock. |
| Cadence | Manual and separately authorized each time (DP-3), outside the nightly cron window (staging runbook §6). A standing cadence (DP-10) is not decided here. |

### A4.3 - Attribution

- A batch is credited under the attribution record its generator bundled; the
  ingest refuses any other record version (`attribution-mismatch`), and refuses
  every batch while the Worker's own record does not call the source `active`
  (`attribution-not-active`).
- O-9 is taken by `data-sources-v2`, which changes Jolpica's status alone from
  `dormant` to `active`; the owner accepted this meaning on 2026-10-13.
  `active` here means Jolpica-derived data is **eligible for publication only
  through these batches**. It does not mean that a Worker retrieves Jolpica
  data: the app's credit and the API notice both say that none does
  automatically. Nor does it mean that the release being served contains
  Jolpica data; that release's `attributionVersion` says so (below).
- **Truthful before the first batch.** A Worker that can accept a batch must
  already bundle the `active` record, and it serves the mock dataset until the
  first batch commits. No surface may therefore claim that Jolpica data is
  being shown. The app's credit is conditional ("any data from it that
  GridView shows ..."). The API notice points at the per-release signal: a
  release carries Jolpica-derived data only when its content manifest's
  `attributionVersion` is the record's version (`data-sources-v2` or later). The
  mock dataset's `1` carries none.
- The ADR 0019 obligations (non-commercial use, per-source attribution,
  modification and unofficial notices, ShareAlike) become live at the first
  committed batch, because staging is publicly reachable.

### A4.4 - What does not change

D1-D13, A1-A3, the D14 dormancy of the Worker's coordinated seam, G5 and G9
(open), and the activation decisions O-3 to O-8 and O-10 to O-16 for the
coordinated runtime. Selecting `coordinated` anywhere needs a new decision that
retires or re-bounds this path, and new attribution wording.

### Implementation status (2026-10-13)

The generator (§14.0.46) and the ingest (§14.0.51) are merged. The ingest is
disabled in every committed environment, and no deployed Worker contains it.
`data-sources-v2` is committed, not deployed. No capture, deployment or
submission was made for this amendment.

## Consequences

### What this delivers

- The single-call whole-season assumption is superseded by a boundary that
  expresses individual resource operations and independent outcomes, without
  requiring any adapter to manufacture a complete season.
- Source role and capability are decided, centralized and closed.
- Partial success, partial failure and "no usable candidate" are typed,
  attributed and inspectable.
- Selection between a reconciled and a provisional candidate is deterministic
  and depends on declared role alone.
- Provider request accounting is exact: never inflated by work GridView
  declined to send, never doubled for one request serving several consumers.
- An answered outcome is the coordinator's own normalized copy: shape closed,
  every declared field taken once as an own data property, values validated as
  taken, and the payload detached. The value that passed resource binding is the
  value that is selected, assembled and published, and the reference, attempt
  outcome, reason and retry hints that drive accounting, classification and
  logging cannot change after they were validated — whatever the adapter does
  with its own object afterwards.
- A session published under a calendar event carries that event's own canonical
  identity for its session type, so a schedule refresh can never file another
  Grand Prix's sessions under it.
- Every established guarantee is preserved: atomic publication, last-known-good
  on every failure combination, provider neutrality of the public contract,
  no provider work on a public read, and bounded logs.

### What stays dormant

No adapter, no provider DTO, no live provider mode, no provider request, no
cron trigger, no Cloudflare resource, no binding, no deployment, no credential
and no schema change follows from this decision. Nothing was fetched and no
provider was contacted.

### Still open

**G5 remains open** — no event-aware scheduling or cadence calculation.
**G9 remains open** — no persisted provenance and no provisional/reconciled
record state. **G-l remains open** — the mapping dataset is still limited to
identifiers already recorded in Provider Evaluation §8, though its 2026 event
and circuit sub-gaps are now closed. **G1 and G3 remain
open** — no live provider mode and no production cron. **Deep
normalized-contract validation for a real adapter remains open** and is an
activation gate on registering one (D14); the coordinator-owned normalized
outcome is an aliasing and time-of-check/time-of-use guarantee, and the
session-to-event relation is one declared identity rule, so neither closes it.
Both adapters remain unimplemented,
OpenF1 remains fail-closed pending a justified maximum-session-duration bound,
and nothing here authorizes production synchronization, deployment or public
release. Every EUR 0 budget,
non-commercial, licensing, attribution and ShareAlike conclusion of
[ADR 0019](0019-formula-one-provider-legal-gate.md) is unchanged.

**G4 is closed as a dormant coordination mechanism, not as working
reconciliation.** Real multi-source synchronization is not operating, has never
run, and cannot run until an adapter exists.

## Alternatives considered

| Alternative                                                                | Why rejected                                                                                                                                                                       |
| -------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Keep `fetchSeasonSource` and let one adapter merge both sources internally | Makes the adapters mutually dependent, which §10.10 forbids, and hides the selection decision inside the component least able to justify it                                        |
| Let each adapter declare its own role or authority                         | Role is a property of the source, decided by ADR 0019. An adapter that could declare itself reconciled could overwrite reconciled data with provisional data                       |
| Publish whatever subset coordination produced                              | Weakens the all-or-nothing publication contract and can replace a complete active release with an incomplete one. Partial coordination is represented instead, and simply withheld |
| Count an attempt per derived consumer                                      | Inflates modelled quota usage for one physical request and would make the accounting unusable for cost reasoning                                                                   |
| Canonicalize a duplicate plan entry                                        | Hides a caller defect and silently changes what was asked for. Rejecting the plan fails closed with nothing attempted                                                              |
| Wire the coordinator into `SynchronizationService` now                     | Every branch would be unreachable — no adapter can register a port — producing a dead duplicate orchestration path beside the service that actually runs                           |
| Derive `sourceUpdatedAt` during assembly                                   | That is the observation state ADR 0020 §1 defines, which requires persistence. Implementing it here would be G9 by stealth                                                         |
| Make payload stability an adapter obligation                               | An obligation on the far side of the boundary cannot be enforced by the component it protects. Aliasing and time-of-check/time-of-use integrity belong to the coordinator          |
| Validate the adapter's payload and clone it afterwards                     | The clone could be taken from a value the check never saw — an accessor or a reused buffer answering differently the second time. Detaching first is what makes the check binding  |
| Detach with `JSON.parse(JSON.stringify(...))`                              | A JSON round trip normalizes rather than copies: dropped `undefined` members, `toJSON` coercion and silently different unsupported values. Silent normalization is not a snapshot  |
| Recursively freeze the returned run                                        | Defends against a caller that does not exist — the seam is dormant and only the coordination package consumes a run — at the cost of a second traversal of every published payload |
| Structured-clone the whole outcome instead of parsing it                   | Cloning discards symbol-keyed and non-enumerable properties, which is exactly what shape closure exists to see. A malformed answer would be laundered into a clean one             |
| Keep validating the raw outcome and read its fields when needed            | Validation and use are different moments: attribution runs after the whole plan. A reused object, a post-return mutation or an accessor changes what a checked answer says         |
| Enforce the session-to-event relation in `payloadMatchesResource`          | An `event-schedule` resource names only a season and a round. The event id does not exist at that boundary, and inventing one would expand the resource contract                   |
| Rewrite, re-derive or drop a mis-bound session identity                    | That would repair a provider defect into published data. The preflight resolves nothing and repairs nothing: one broken relation withholds the whole candidate                     |

## References

- [`../technical/GridView_Provider_Evaluation.md`](../technical/GridView_Provider_Evaluation.md) §10.2, §10.9, §10.10, §11.1, Appendix D.3
- [`../technical/GridView_Backend_Scheme.md`](../technical/GridView_Backend_Scheme.md) §8.1, §15, §16, §23.3
- [`../technical/GridView_Implementation_Plan.md`](../technical/GridView_Implementation_Plan.md) §14.0.8, §14.3
- [`0020-provider-source-observation-and-reconciliation.md`](0020-provider-source-observation-and-reconciliation.md) §5 (D5.1-D5.8), implementation obligations 5 and 7
- [`0021-hardened-provider-boundary-and-durable-object-rate-limiter.md`](0021-hardened-provider-boundary-and-durable-object-rate-limiter.md) — the reservation and transport authority this seam sits above
- [`0022-curated-provider-identifier-mappings.md`](0022-curated-provider-identifier-mappings.md) — the fail-closed identity boundary this seam contains

## U0 amendment - 2026-11-13

Status: Accepted architecture; implementation and activation pending separate approval.

[ADR 0030](0030-provider-driver-inventory-and-required-identity-closure.md) supplements D10/D11 with explicit private driver-inventory accounting and assembly-owned required-driver profile closure from one pinned catalog. The adapter still resolves exact provider keys, and the coordinator never guesses identities. Only valid unmapped inventory-only driver observations are optional after the separately gated U9/U10 implementation; constructor inventory and required race/standings identities remain strict.

A1 actual request accounting, A2 classification normalization, A3 standings coherence, selection/source preference, completed-run assembly and guarded D11 publication remain authoritative. No predecessor resource repairs a current candidate. A4's offline batch path gains future v2 catalog provenance and restricted v1 admission under [ADR 0031](0031-identity-review-authority-and-catalog-cutover.md) D4; capture review, completeness and publication fencing remain required. No batch schema changes in U0.

## Note 2026-12-19: C-8 and S-3 unchanged for v1 (ADR 0033)

The owner decided on 2026-12-19
([ADR 0033](0033-published-curated-content.md) D7, D8):

- **C-8 is not amended.** Every temporal gap stays `null`, and from the next
  Play release (2.1.0 on `master`) the app hides the GAP column.
  - Same-lap gaps from the per-row `Time.millis` are **future work**. They need
    their own amendment to A2.3/A2.5.
  - They also need an e2e rehearsal proving whether a normalizer change to
    settled classifications counts as a correction after settlement. If it
    does, it withholds the whole season (O-5(a)).
- **S-3 is unchanged.** A driver standing listing more than one constructor
  keeps `constructorId: null`. The app shows the team from the driver's season
  entry whose ADR 0026 span covers the latest classified round, and the
  backend infers nothing.
