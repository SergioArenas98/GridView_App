# GridView media architecture (Phase 8B)

Status: **implemented and merged** (PR #1); **operational media publication is
blocked externally.** No Formula 1 media rights have been cleared for GridView,
and no R2 media bucket is provisioned in any environment. Everything below is
implemented and tested; nothing below has published a real image. Those two
gaps are external operator prerequisites for *publication*, not missing
architecture, and they do not block Phase 8 engineering closure — see
`GridView_Implementation_Plan.md` §13.9.

**Season-aware direction (accepted; backend implemented through M4).**
[ADR 0032](../adr/0032-season-media-catalog.md), accepted on 2026-11-29,
establishes a season media catalog: a separate season resource that associates
existing `MediaAsset`s with season, driver, team and Grand Prix context. It also
sets out the M3-M11 roadmap that builds it. M3 defined the contract, curated
schemas, validation and DTOs. M4 generates, publishes and serves the season
`media` document (`GET /v1/seasons/{season}/media`), with rollback
carry-forward, curated republication and the drift report; the curated
inventories are still empty, so every season publishes the empty catalog. The
app does not persist or synchronize the catalog yet (M5-M6).

> **Current status (2026-11-30): media infrastructure development is paused
> here.** M5-M10 are done: Android sync and persistence, catalog-driven slots
> (M7), importer and R2 delivery (M8+M9), and a staging end-to-end demonstration
> with *synthetic* images (M10, staging media bucket). The 2026 Formula 1
> candidates are selected (identity only) and **no rights are approved**:
> production and staging publish no real image. §22 is the hand-off for the
> visual redesign: where the local candidate media lives and how to capture the
> screens with it. Where this note disagrees with older paragraphs, this note wins.

This document describes the system as it exists. Statements that the ADR will
change are marked where they appear (§2, §5, §19, §21).

## 1. The rule everything else follows

> **Domain data availability is not media availability.**

A failed, missing, invalid, expired, uncached or unauthorized image must never
turn otherwise valid Home, Calendar, Explore, Grand Prix or entity-detail content
into a partial or error state. Every design decision in this document falls out
of that sentence.

The flow is one direction, with one crossing point:

```
GridView API media metadata
  -> existing repository / synchronisation (unchanged)
  -> Drift media tables            (metadata only, never bytes)
  -> media presentation read model (EntityMedia / MediaPresentation)
  -> pure variant selection        (MediaVariantSelector)
  -> shared cache + image loader   (flutter_cache_manager)
  -> data-agnostic image widget    (GvRemoteImage)
```

**Image bytes never pass through Drift.** No cache path, no download state and
no download failure is stored in a domain row.

## 2. What the contract actually carries

Audited against `docs/api/gridview-api-v1.yaml` rather than assumed.

| Schema | Carries `media` |
| --- | --- |
| `Driver`, `Constructor`, `Circuit`, `GrandPrix` | **yes** |
| `SeasonDriverSummary`, `SeasonConstructorSummary`, `CircuitSummary`, `GrandPrixSummary` | no |
| `DriverSeasonEntry`, `ConstructorSeasonEntry` | no |
| `HomeData`, `BootstrapData`, `SeasonBootstrap` | no (they carry summaries) |

Three consequences follow, and they shape the whole feature:

1. **Media reaches the device only through the four detail resources.** Bootstrap
   and the list resources deliver none, so imagery on a collection screen is
   whatever previous detail synchronisations happened to persist. Every media
   read is therefore opportunistic and local.
2. **There is no seasonal media.** `ConstructorSeasonEntry` has no media field, so
   a stable constructor asset is never presented as this season's livery, and a
   portrait is never attached to a `DriverSeasonEntry`. No seasonal media table
   was added and no field was overloaded to fake one.

   *Consequences 1 and 2 describe the current contract. ADR 0032 (accepted,
   not implemented) adds seasonal media through a separate season catalog,
   leaving these schemas unchanged; for the slots it serves, neither
   consequence will then hold. Nothing here overloads an existing field in the
   meantime.*
3. **There is no `MediaVariantName` enum on the wire.** `MediaAsset.variants` is an
   *object* keyed by `thumbnail` / `card` / `detail` / `hero`; the key is the
   name. `MediaVariantSlot` (Dart) and `MEDIA_VARIANT_SLOTS` (tooling) are the
   only places that fact is encoded.

### Content manifest

`/v1/content/manifest` is **version metadata only** — `contentVersion`,
`mediaVersion`, `supportedSeasons`, `attributionVersion`,
`minimumApiSchemaVersion`. It carries no asset inventory, and Phase 8B did not
give it one: publication tooling needs richer internal data, and that data lives
in validated repository content instead. The public contract remains
authoritative for what Flutter synchronises.

## 3. Local ownership

Schema v2, unchanged by Phase 8B. `media_assets` describes an image;
`media_variants` normalises its sizes; ownership is one FK-backed association
table per real owner (`driver_media`, `constructor_media`, `circuit_media`,
`grand_prix_media`), because SQLite cannot express one polymorphic foreign key
across four parents.

- A real asset has **at most one real owner**: `mediaId` is the primary key of
  each association table, and a write clears any prior association first, so a
  reassignment moves an asset rather than duplicating it.
- An asset's `entityType` must equal the owner table it is written under;
  a mismatch throws and rolls back.
- `placeholder` and `unknown` are **descriptors, not owners**. They never receive
  an association row, so they can never gain a foreign-key relationship.
  `EntityMedia.from` repeats the check at the presentation boundary, so a future
  caller cannot reintroduce a fabricated association.
- Variants cascade with their asset; replacing an owner's media removes obsolete
  assets, variants and associations in one transaction.

### Reads

| Method | Use |
| --- | --- |
| `MediaDao.mediaForOwner(type, id)` | one owner's media, in stored order |
| `MediaDao.mediaForOwners(type, ids)` | **batched**, for a collection screen |
| `MediaDao.readAttributions()` / `watchAttributions()` | credits for the acknowledgements screen |

`mediaForOwners` exists so a roster costs three queries rather than three per
row. It replaced `ownersWithMedia`, whose boolean answer the read models no
longer need.

## 4. Presentation read models

`MediaPresentation` describes one asset with its resolved owner;
`EntityMedia` groups everything one owner has locally.

Both carry `mediaId` and `ownerId` and both are **internal only**. They exist for
selection, caching and diagnostics. Neither is human-readable, and neither may
ever be rendered as copy or announced as a semantic label — display text comes
from localized strings and from the owning entity's own name. Initials are never
derived from an identifier.

`MediaSlotPolicy` states which categories each approved slot accepts, in order:

| Slot | Accepted categories, in order |
| --- | --- |
| Driver portrait | `portrait`, `hero`, `thumbnail` |
| Constructor mark | `logo`, `car`, `hero`, `thumbnail` |
| Circuit | `circuit_layout`, `hero`, `thumbnail` |
| Grand Prix (event) | `hero`, `thumbnail` |
| Grand Prix (circuit fallback) | `hero`, `circuit_layout`, `thumbnail` |

Every list is closed: a category not named for a slot is never rendered there, so
a logo never becomes a driver portrait. Selection lives here rather than in SQL
or in a widget, which makes adding a category a visible, testable product
decision. The DAO deliberately returns *everything* an owner has.

## 5. Live slots

| Slot | Media | Role | Semantics |
| --- | --- | --- | --- |
| Home hero | GP, else circuit | `hero` | decorative (event title adjacent) |
| Grand Prix header | GP, else circuit | `hero` | decorative, **or** informative when a circuit layout diagram is used |
| Explore driver row | driver | `thumbnail` at 40px | decorative (row is labelled) |
| Explore team row | constructor | `thumbnail` at 40px | decorative |
| Explore circuit row | circuit | `thumbnail` at 40px | decorative |
| Driver detail hero | driver | `detail` | decorative (name is the adjacent heading) |
| Team detail hero | constructor | `detail` | decorative |
| Circuit detail hero | circuit | `detail` | **informative** for a layout diagram, decorative for a photograph |
| Calendar rows | — | — | information-led by design; no media slot |
| Standings, results | — | — | dense data; no media slot |

Calendar, Standings and Results get nothing. Metadata existing is not a reason to
redesign a dense row.

*This table records the Phase 8B design and is out of date. Since Primer V2,
`EventHeroImage` is no longer referenced, so the Home and Grand Prix rows above
no longer describe live behaviour. The unmerged visual redesign
(`design/visual-evolution-v1`) adds portrait, car and layout slots to Home,
Standings, Calendar and Explore, fed only by review-only providers.
ADR 0032 D8 (accepted, implemented in M7) fills those providers, and later the
detail screens, from the season catalog. The table will be rewritten when that
work lands, not before.*

### The Grand Prix hero draws on two owners

This is the only slot allowed to. `docs/product/GridView_UI_UX_Design.md` §12.3
specifies the Grand Prix hero as a "circuit **or** event image", so the fallback
is approved rather than convenient — and it is not silent:
`EventHeroMedia.isCircuitFallback` records which owner supplied the picture,
because a circuit layout diagram used as an event hero is still a diagram and
still carries information the adjacent text does not.

Home and the Grand Prix screen share `EventHeroImage`, so they cannot show
different pictures for the same event. They differ only in what *no* media means:

- **Home** has reserved a placeholder since Phase 7D, so it keeps one.
- **The Grand Prix header is typographic by approved design** and reserves no
  image area, so with no imagery it stays exactly as Phase 7 left it rather than
  gaining an empty placeholder and a scrim carrying no information.

Neither can shift layout: `GvHeroCard` takes its height from its own minimum, not
from whether a background was supplied.

## 6. Variant selection

`MediaVariantSelector` is pure: no request, no cache read, no widget work, no
clock.

The caller states what it is drawing — a `MediaDisplayRole`, the logical size and
the device pixel ratio — and the selector derives the physical target as
`logical size × DPR` rather than assuming one density.

Order of preference:

1. Candidates with a policy-valid URL and, where the slot states one, a compatible
   aspect ratio.
2. Among those, the **smallest measured candidate adequate for the target**. This
   is what stops a 40px row from downloading a hero.
3. When nothing measured is adequate, the **largest measured candidate** — an
   undersized image still beats no image.
4. When nothing is measured at all, the unmeasured candidate closest to the role's
   own slot. Unknown dimensions are never assumed adequate; this is an explicit
   last resort, not a size judgement.
5. Otherwise `null`, which is the ordinary "show the placeholder" answer.

**A variant name never outranks a measured dimension.** The slot name breaks ties
between identically sized candidates and supplies the unmeasured fallback,
nothing more, so a variant named `hero` that is actually 100px wide loses to a
960px `detail`. Because the size comparator falls through to the slot rank, which
is unique per candidate, the ordering is total: the sequence variants happen to
be stored in cannot change the answer. Version strings are never compared, so
lexical version order is irrelevant.

Width is decisive because every media slot in the product is width-constrained.
Height is consulted only when the slot constrains it *and* the candidate reports
one: a candidate that met the width target but declares no height is not
disqualified, because its height follows from the asset's own ratio rather than
from a missing field.

### Aspect-ratio tolerance

`kAspectRatioRoundingTolerance = 2%`, **derived rather than picked**. Stored
dimensions are integers, so a stored ratio is already rounded. Variants are
bounded by **width**, not by long edge (§16), so the smallest the pipeline emits
is exactly 160px wide and only its height is rounded, by at most half a pixel:
that stays within 2% for any height of 25px or more — every framing up to about
6.4:1, well beyond the widest product slot — and is far smaller for portrait
masters, whose height exceeds their width. 2% therefore covers rounding for the
framings the product uses, while anything beyond it is a genuinely different
framing. When every
candidate fails the check the selector falls back to ratio-agnostic matching,
since a slightly wrong crop beats a placeholder over a valid image.

This number is unrelated to the golden comparator's 2% pixel tolerance. The two
coincide by arithmetic accident and are not linked.

## 7. URL security policy

`MediaUrlPolicy` is pure and synchronous, so it can be applied to every candidate
of every asset on the render path.

Staging and production accept **HTTPS only**, with a non-empty host and normal
public URL syntax. Refused: `http`, `file:`, `content:`, `data:`, `javascript:`,
`ftp:` and every other scheme, malformed URLs, relative URLs, a missing host,
embedded credentials (`user:password@host` *and* credentials smuggled into a
fragment), and control characters or whitespace — which is the shape a
header- or log-injection attempt takes; a legitimate URL arrives percent-encoded.

The single relaxation is `http` on loopback, and it must be **injected
explicitly** (`MediaUrlPolicy.developmentLoopback`). No environment inference
turns it on. Tests use a fake loader rather than relaxing the policy.

> A note on implementation: the policy tests `Uri.hasScheme`, not
> `Uri.isAbsolute`. Dart calls a URI absolute only when it has a scheme **and no
> fragment**, so `isAbsolute` reports a well-formed `https://host/a#b` as "not
> absolute" and hides the real reason it is refused.

### Diagnostics

`MediaUrlPolicy.describe` reduces a URL to scheme and host, marking the path and
dropping the query and fragment entirely. A media URL is the one place a
signed-delivery token would appear, so a failure has to be loggable without
becoming a credential leak. Rejection reasons are coarse and never carry the URL.
Nothing produced here is shown to a user.

The current contract's media URLs carry no credential-bearing query parameters,
and none is expected: published objects are immutable and public.

## 8. Cache

`flutter_cache_manager` was declared in Phase 8A with zero call sites. It is now
genuinely the implementation, and it is the **only** disk cache for image bytes.

`cached_network_image` was not added. Everything needed — persistent disk
storage, request de-duplication per key, eviction — is already in the declared
package, and a second package would mean a second store believing it owned
eviction of the same directory.

`MediaCache` is the abstraction; widgets never construct a `CacheManager`. One
shared instance, one namespace (`gridview_media`).

### Enforceable limits only

`Config` accepts `stalePeriod` and `maxNrOfCacheObjects` **and nothing else**.
There is no maximum-bytes setting in the package, so none is claimed.

| Limit | Value | Why |
| --- | --- | --- |
| `stalePeriod` | 30 days | Grand Prix weekends are roughly a fortnight apart, so 30 days keeps imagery for events a user follows warm across at least two weekends; anything untouched for a month is cheap to refetch. |
| `maxNrOfCacheObjects` | 400 | Expected v1 inventory is ~24 driver portraits, 10 team marks, 24 circuit layouts and 24 event heroes ≈ 82 assets, at up to three cached variants each ≈ 250 objects. 400 leaves headroom for a season boundary where two seasons are briefly resident. |

Total size stays bounded indirectly, through the object count and through variant
selection never fetching a hero for a row.

### Cache key

`mediaId | version | slot | url`.

Composite rather than the bare URL, so the three things that must never share an
entry are distinguished **by construction** rather than by trusting a URL to have
the right shape: the asset, its immutable version and the variant. `v1` and `v2`
of one asset therefore cannot collide, and neither can a thumbnail and a hero.
The URL is included as well, so republishing to a different URL without bumping
the version still produces a distinct entry instead of serving superseded bytes.
Nothing localized and nothing display-derived appears in a key.

### Behaviour

Cache persists across restart; an immutable version change is a distinct object;
one media failure clears nothing else; a rejected URL never enters the cache;
cancellation is not a failure; a cache read or write failure falls back to the
placeholder; no uncontrolled retry loop; **no app-wide cache clearing** exists,
and Phase 8B ships no user-facing "clear media cache" setting.

## 9. Loader boundary

`MediaImageLoader` is the single boundary between the widget and the
cache/network. One shared, data-agnostic service — not a provider per image, not
a repository per row.

It performs the HTTPS request for image bytes and **nothing else**. It never
calls `GridViewApi`, a Dio repository, `AppSyncCoordinator`, a detail refresh or a
content-manifest refresh. Media binary delivery is a separate system from
GridView JSON synchronisation, and this type is where that separation is
enforced.

It never throws: `SocketException`, `TimeoutException`, `HttpException`,
`FileSystemException` and any unclassifiable package error all become a typed
`MediaLoadOutcome`, so a package exception cannot escape into a widget build.
There is no retry beyond the underlying single request.

`MediaLoaderScope` supplies the loader. **A subtree with no scope renders
placeholders and issues no request** — so a widget test cannot accidentally reach
the network, and a forgotten scope degrades to the fallback instead of throwing.

## 10. Image component

`GvRemoteImage` accepts primitives only — a validated URL, a cache identity, a
size, a placeholder icon, a label. It knows nothing about `Driver`,
`Constructor`, `Circuit`, `GrandPrix`, `MediaAsset`, a repository, a Riverpod
`Ref`, a Drift row or a DTO.

- **Loading**: the final aspect ratio is held from the first frame, so there is no
  layout shift when bytes arrive or fail to. No blocking spinner, no infinite
  shimmer, and no repetitive "loading image" announcement.
- **Success**: decoded near the display width, so a 40px row does not retain
  detail-resolution pixels. A cached hit appears immediately and skips the fade,
  so scrolling back does not replay an animation; reduced motion skips it
  entirely.
- **Failure**: back to the stable placeholder. No broken-image icon, no error
  text, no exception, no URL and no identifier on screen; no page-level error; no
  effect on the surrounding text or navigation.

The widget tracks the cache key of the load it started, so a scroll, a theme
change or a parent `setState` cannot restart the same download. Only a genuinely
different image does.

### Fallback hierarchy

1. Suitable selected local / cached / remote media.
2. Category-specific placeholder glyph for the slot.
3. Neutral generic placeholder.

An unknown `fallbackCategory` resolves to the neutral placeholder. The wire token
is never shown, never title-cased into copy, and never turned into an
association. Placeholders work in both themes.

The three no-image states (`noMediaPlaceholderKey`, `pendingPlaceholderKey`,
`failedPlaceholderKey`) render **identically** — a user must not be able to tell a
failure from a slow load — and differ only by a key so tests can distinguish them
without changing a pixel.

## 11. Accessibility

Decided slot by slot rather than by marking every image informative.

- A driver portrait beside an already-labelled driver row → **decorative**.
  `_RowScaffold` already replaces child semantics with an explicit label naming
  the entity, so announcing the picture would repeat it.
- A team mark beside a labelled team row or heading → **decorative**.
- An event hero beside the event's own title → **decorative**.
- A **circuit layout diagram → informative**, because the shape of the track is
  information no adjacent text states. Labelled with `circuitLayoutImage`, which
  names the circuit — never an id, filename, URL or category token.
- A circuit *photograph* → decorative; it conveys nothing the name and location do
  not. The two are distinguished by the selected asset's own category rather than
  assumed.
- A diagram with no resolvable circuit name stays decorative: a labelless image
  node is worse than a decorative one.

Remote images are never focusable (they are not interactive), loading never spams
a screen reader, and the failure fallback keeps whatever the slot's semantics
were.

## 12. Freshness: metadata and bytes are separate systems

**Media metadata** follows the existing GridView synchronisation model unchanged.
No new freshness hierarchy was created. An individual resource ETag is never
fabricated from the content manifest, and media freshness is never fabricated
from image cache age.

**Image bytes** have no freshness at all in domain terms. Disk-cache age is not
GridView freshness: no "updated at" is derived from a cache file, no stale notice
comes from an old image, and no resource refresh is triggered by an expired cache
entry.

A **versioned immutable URL is the invalidation boundary**. When metadata changes
to a new version the loader naturally gets a new cache identity. Old bytes are
not purged eagerly on a new manifest; normal eviction removes them later, and in
the meantime they are simply unreachable because current metadata no longer
references them.

Nothing in the media path refreshes anything: no startup media prefetch, no
background download job, no global download queue, no second `AppSyncCoordinator`
and no additional lifecycle observer. Home's first useful render never waits on
an image.

## 13. Rights removal

A replacement snapshot makes newly published assets selectable and removes
obsolete ones transactionally, together with their variants and ownership
associations. The owning entity is untouched — removing imagery is not removing
data. Old bytes may remain physically in the disk cache until normal eviction but
are unreachable, because nothing references them. **No media rights removal
requires clearing the app database.**

The acknowledgements screen is a stream, so a credit whose asset was removed
stops being displayed on its own.

## 14. Acknowledgements

A pure local read: no request is made and none is triggered, so it works offline
as soon as media metadata has been persisted once.

The unit is the **credit**, not the asset and certainly not the size variant: one
asset in four sizes produces one line, and two assets from one rights holder
collapse into one. Genuinely distinct licences are preserved. An asset with no
attribution text contributes nothing — an absent credit is never rendered as a
credit for "unknown". Order is deterministic. The label is a localized category;
a media id, an owner id and a URL are never titles.

Three states, not two: `resolving`, `empty` and `credits`. "No attributions are
stored yet" is a statement *about stored data*, so it may only be made once the
read has answered; while it is in flight the screen renders a neutral reserved
block. A stream error is treated identically — unknown, never empty.

## 15. Rights register and the publication gate

`content/schemas/media-rights.schema.json` defines the register;
`content/media/media-rights.json` is the authoritative production inventory and
is **empty**.

Empty is the accurate state, and because the gate fails closed it means nothing
can be processed, uploaded or referenced from a manifest. That is the intended
behaviour, not a gap to work around. Automated tests use synthetic records built
in-test, never entries here.

The register records the *existence* of a permission, never its evidence: no
contract, credential or confidential document belongs in the repository, only a
reference to where the signed record is held.

### The gate refuses, absolutely, when

| Refusal | Meaning |
| --- | --- |
| `no-rights-record` | Absence is a refusal. |
| `duplicate-rights-record` | Two records are two different answers. |
| `not-approved` | Anything but `approved`. |
| `commercial-use-not-approved` | Commercial release without commercial permission. |
| `derivatives-not-permitted` | Every publication path resizes and converts. |
| `permission-expired` | Lapsed, or an expiry that cannot be parsed. |
| `attribution-missing` | Required credit absent. |
| `attribution-placement-unsupported` | See below. |
| `territory-not-permitted` | Release territory not covered. |
| `source-master-missing` / `source-master-invalid` | No usable master. |

None of these is a warning. The gate collects *every* applicable refusal rather
than stopping at the first, so an operator sees the whole problem.

**Adjacent attribution is refused outright.** GridView shows credits on a central
acknowledgements screen; treating that as satisfying a licence that requires
attribution beside the image would be a false compliance claim, so such an asset
is simply not publishable until adjacent attribution is explicitly implemented.

A list of individual countries is not a worldwide grant: a `WORLDWIDE` release
requires an explicit worldwide permission.

### Register validation

The CLI loads the register through its canonical schema
(`scripts/media/register.ts`): Ajv (JSON Schema 2020-12) with every schema under
`content/schemas`, exactly as `npm run validate:content` checks it, with
`$schema` treated as an editor hint. On top of the schema it requires every
`sourceFile` to be a safe register-relative path (§16, *Source masters*). A
malformed register is refused before anything is read, processed or written,
and the error lists every problem in a stable order.

This decides only whether the register is **well formed**. Whether a record may
be published remains the gate's decision above, with its own refusal reasons: a
structurally valid `pending` record loads, and the gate refuses it as
`not-approved`. No approval path was added.

The gate's `source-master-missing` / `source-master-invalid` input comes from a
deliberately light probe: the master must exist as a regular file within the
byte limit, and its signature bytes must match its declared extension. That lets
the gate refuse an obviously unusable master for every asset before any master
is processed. Full validation, including a decode, happens in processing.

## 16. Processing

`services/edge-api/scripts/media/`, TypeScript on the existing Node toolchain,
using `sharp` — now pinned as a direct dev dependency (previously only a
transitive optional of `miniflare`). It is imported by tooling only, never by
Worker runtime code, so the Worker bundle is unaffected.

Steps: validate the register → validate rights (with the light source probe) →
validate the input (bytes, format, animation, dimensions) → decode and normalise
orientation → strip metadata → emit only non-upscaling variants → compute
dimensions and aspect ratio → hash → build asset-scoped immutable keys → emit the
manifest fragment.

| Variant | Max width |
| --- | --- |
| thumbnail | 160 |
| card | 480 |
| detail | 960 |
| hero | 1440 |

These are **widths**. Each variant is resized to at most that width with its
aspect ratio kept (`fit: 'inside'`), so a tall master's variant can be taller
than the number: they are not long-edge bounds.

**Maximum targets, not forced outputs.** A 700px master yields a thumbnail and a
card and simply has no detail or hero; a master too small for any variant is an
error rather than an upscale. Upscaling invents detail that was never
photographed.

WebP by default. PNG is preserved only for `logo` and `circuit_layout`, where line
art and transparency justify it. **No AVIF** — a third format costs storage and
encode time on every asset, and no measurement yet shows it is worth that.

Metadata is stripped from every output. An EXIF block carries GPS coordinates,
camera serial numbers and timestamps: none belongs in a published asset, and a
timestamp would make output bytes differ between runs.

### Determinism

Encoder options are pinned explicitly rather than left to defaults that move
between `sharp` releases. Repeated runs with the same input, rights record,
toolchain and configuration are asserted to produce identical variant dimensions,
metadata, object keys, content hashes and **bytes**.

**No cross-platform byte identity is claimed, because none has been measured.**
Native image tooling can differ between platforms, so **Linux CI is the canonical
processing environment**, exactly as it is for goldens.

### Input policy

`scripts/media/input-policy.ts` is the single statement of what a master may be.
These are **provisional engineering limits** for operator-supplied masters, not
values tuned against representative media.

| Rule | Current value / behaviour |
| --- | --- |
| Formats | JPEG, PNG and WebP only. SVG, GIF, AVIF/HEIF, TIFF and everything else are refused. |
| Identification | From the content's signature bytes, never from a name or a MIME type. The `sourceFile` extension is the declaration: it must name an accepted format (`.png`, `.jpg`/`.jpeg`, `.webp`, any case) and agree with the content, and the decoder's own reading must agree too. |
| Encoded size | At most 20 MiB (20,971,520 bytes), checked before the content is parsed. |
| Decoded size | At most 40,000,000 pixels (width × height), checked from the header before any pixel is decoded, and enforced again by libvips (`limitInputPixels`). |
| Static images only | An animated WebP (more than one frame or page) and an animated PNG (an `acTL` chunk) are refused. |
| Integrity | Empty, unparseable, truncated and corrupt masters are refused. A truncated PNG or JPEG keeps a readable header, so the decisive check is the full decode processing already performs to orient the master; `failOn: 'warning'` (sharp's default) is pinned, because with `failOn: 'none'` a truncated JPEG decodes "successfully". No extra decode pass was added. |

A refusal is a `MediaProcessingError` with a stable `code` (`input-empty`,
`input-too-large`, `input-unsupported-format`, `input-format-mismatch`,
`input-animated`, `input-unreadable`, `input-too-many-pixels`,
`input-decode-failed`, and so on), raised before any variant exists. Publication
processes every master before it consults the object store, so an invalid master
stops the whole publication with no store read or write — including when other
assets in the batch are valid.

Strictness has a cost to state: a master that is otherwise valid but makes the
decoder emit a warning is refused, as it already was under sharp's default.

### Source masters

`sourceFile` is resolved **relative to the register file**, as the schema has
always stated (`scripts/media/source-files.ts`). The CLI previously resolved it
against the process working directory, so the same register meant different
files depending on where the command ran. Paths must be forward-slash relative
paths below the register's directory: no absolute or drive paths, no `.`/`..`
or empty segments, no backslashes, colons or control characters. Masters are
read only as regular files — a directory, or a symbolic link as the file itself,
is refused — and a master whose **real** path leaves the register directory
(through a linked or junctioned intermediate directory) is refused too. Reads
never go beyond the byte limit: the size is checked first, and at most one byte
over the limit is ever read. Any of these, or a file that cannot be opened, is a
typed refusal; the probe reports such a master invalid instead of failing.

Threat model: masters are local files under the operator's control. These checks
stop mistakes and accidental escapes — a wrong path, a link left in a working
directory, an oversized or swapped file — not a concurrent local attacker. Small
check-to-use windows remain and are accepted: between the real-path check and
the open, and on Windows, which has no `O_NOFOLLOW`. A file replaced between the
probe and the read is still fully validated, because processing validates and
hashes the bytes it actually read; and a different file at an already-published
key is caught by the immutable-key check.

**Masters root (M8, ADR 0032 D10).** Real masters live in the private operator
workspace, never in Git (`content/` may hold no image,
`inventory-isolation.test.ts`). `--masters <workspace>/masters` makes
`sourceFile` relative to that root instead of the register's directory; without
it, M2b behaviour is unchanged. With an external root every record must carry
`sourceSha256` (refusal `source-sha256-missing`), and a record that carries it is
verified against the bytes actually read in every mode (refusal
`source-sha256-mismatch`), before any processing.

### Transparency

Transparency survives processing. Tests decode actual pixel alpha from every
variant — not only the `hasAlpha` flag — for transparent PNG and WebP masters
into both WebP and PNG outputs: fully transparent regions stay at alpha 0, opaque
regions at 255, a 50% region within ±2 of 128, and a soft edge stays a monotonic
ramp with genuine intermediate values. Semi-transparent pixels keep their colour
rather than being darkened (premultiplication without un-premultiplication would
halve it). Lossy WebP at quality 82 does shift colour slightly (up to 14 levels
was observed at thumbnail size); alpha itself is unaffected, so the encoder
settings are unchanged. Not covered: colour bleeding from hidden transparent
pixels into an edge. Measured on a synthetic master, a non-premultiplied resize
shifts the edge pixel by about 11 levels, which is within lossy WebP's own noise,
so a sampling test cannot separate the two for WebP variants.

### Acquisition (M8)

Originals reach the masters root only through the operator importer (§18,
*Operator workflow*). Its single network path (`scripts/media/acquire/net.ts`)
enforces an allowed-host list, HTTPS only, manual redirects re-validated per hop
(limit 3), refusal of non-public addresses inside the socket's DNS lookup,
connect and read timeouts, a streaming byte cap equal to the input policy,
bounded concurrency, a per-run host stop on 403/429 with `Retry-After`, and
ETag/Last-Modified revalidation. It is not a proxy and never fetches a
user-supplied URL. Downloaded files are not assets until a rights record
approves them.

## 17. Immutable object keys

```
media/<owner>/<entity-id>/<asset-id>/<version>/<variant>.<ext>

media/drivers/max-verstappen/max-verstappen-portrait-v1/v1/card.webp
media/constructors/ferrari/ferrari-logo-v1/v1/thumbnail.png
media/circuits/monza/monza-circuit-layout-v1/v1/detail.png
media/grand-prix/2026-belgian-grand-prix/2026-belgian-grand-prix-hero-v1/v1/hero.webp
```

These are layout examples, not inventory: the rights register is empty.

**Why the asset id is in the key.** The original layout,
`media/<owner>/<stable-id>/<version>/<variant>.<ext>`, named the owner but not
the asset. Two different assets of one owner at the same version and format —
two cars of one constructor, or a driver's portrait and hero, both `v1` and both
WebP — produced the *same* keys. The pipeline accepted that plan: the store
check only compared against objects already uploaded, so the second asset's
variants were skipped as "already present" and its manifest entry pointed at the
first asset's image. Phase M2a (audit finding M-G01) added the asset segment;
nothing had been published under the old layout at that point, as far as the
repository records (§19).

**Asset identity vs version.** The asset id (`MediaAsset.id`, the rights
record's `assetId`) says *which image* this is; the version says *which revision
of that image*. Different assets always differ by asset id. The version changes
only when one asset's content changes, and is never used to tell two assets
apart. An asset id may itself end in `-v1` by convention; that is part of its
identity and does not replace the version segment.

A Grand Prix is keyed by its stable edition id, which is what
`grand_prix_media.grandPrixId` holds. The wire token is `grand_prix`; the path
segment is `grand-prix`.

Stable GridView identity only: no localized name, no display name, no provider
id, no secret, and **no timestamp acting as the version boundary** — a timestamp
would make two runs of one input produce two different keys, which is exactly
what immutability has to rule out. Entity id, asset id and version are validated
as lowercase ASCII kebab-case, so no segment can be empty, contain `/`, `\`, `.`
or `%`, or escape the prefix; the asset id is also bounded by the contract's
`GridViewId` maximum of 96 characters.

**Every planned key exactly once.** Before the store is consulted — in a dry-run
and in an upload alike — the plan is checked for any key that more than one
variant would write. Any such key blocks the publication in full, and the report
lists each key with its claiming asset ids (`keyCollisions`, sorted, so the
refusal is identical on every run). Identical bytes are no exception: two assets
claiming one key is a planning error, not something to deduplicate. With asset
ids in the key and the rights gate already refusing a duplicated asset id, this
cannot trigger for a valid register; it is a defence that does not depend on the
key format staying correct, and a test proves it is not vacuous.

An existing key whose content hash differs is a **conflict**: publication is
blocked and a version bump is required. Identical content at an existing key is a
no-op, so a re-run of the same plan is idempotent, and a version bump publishes
alongside the old objects rather than over them. The intra-batch check does not
change this: it compares a plan with itself, never with an earlier run.

**Compatibility.** The key format changed only inside the offline tooling.
`content/media/media-rights.json` is empty, the CLI offers only `dry-run`, no
media bucket is declared in `wrangler.toml`, and no Worker, contract or app code
reads the generated manifest, so the repository holds no object or manifest in
the old layout. The development mock (`content/media/media-assets.mock.json`)
uses hand-written placeholder URLs on a non-routable host that never followed
either layout, and is unchanged. Any real upload made outside this repository
under the old layout would not be migrated by this change; none is recorded.

## 18. Publication

Order is the design. Rights are decided for **every** asset first; then masters
are processed; then the plan is checked for keys claimed more than once (§17);
then every object key is checked against the store for an immutable conflict;
and only then is anything written. A conflict discovered mid-upload would leave
half a version published, so it cannot be discovered mid-upload.

**One unapproved asset blocks the publication in full** rather than being skipped:
a partial publication against an inventory an operator believed was approved is
worse than none.

- The object store is an interface, so the pipeline runs in CI against a fake
  with no bucket, no credential and no network.
- `upload` defaults to `false`. The safe mode is the one you get by forgetting to
  think about it.
- **Production is refused by default** even when an upload is explicitly
  requested; reaching it takes a separate, deliberate authorisation.
- The public media base URL is always supplied by the operator and validated with
  the same HTTPS rule the app applies. **No production host is hardcoded
  anywhere**, because a fabricated host would put URLs into a manifest that
  nothing serves.
- No credential is printed.
- The existing versioned publication / active-pointer architecture is reused. No
  second active-pointer model was created, and no new public route, endpoint or
  payload was added.

### Dry-run

```bash
cd services/edge-api
npm run media:dry-run
```

Requires no Cloudflare credential, no bucket and no network. It validates rights,
processes approved masters, generates the manifest fragment and the object
inventory with hashes, and writes them to an ignored output directory. It never
uploads, and it is the only media path ordinary pull-request CI exercises.

### Upload (M9)

`publish` uses the R2 adapter (`scripts/media/r2-store.ts`, S3 API with
Signature V4, no extra dependency). Without `--upload` it only plans: it HEADs
every planned key and reports `new`, `present` or `CONFLICT`. With `--upload`:

1. every variant and descriptor key is checked first: an existing key with other
   content blocks the whole run;
2. every published version's descriptor of the same id (found by listing
   `media/descriptors/<asset-id>/`, lower and higher) is read; a version that
   changes entity type, entity id or category blocks the run (a different subject
   needs a new id, ADR 0032 D2);
3. variants are created with `If-None-Match: *` (no concurrent overwrite),
   `Cache-Control: public, max-age=31536000, immutable`, the payload hash R2
   verifies, and a recorded `sha256`; every put is followed by a HEAD and a hash
   comparison;
4. the immutable descriptor `media/descriptors/<asset-id>/<version>.json` is
   written last, so it exists only once its objects are verified;
5. `upload-record.json` records what was verified in which bucket. Identical
   content is a no-op, so re-runs are idempotent.

Production still needs `--production-authorised`. Credentials come from
`R2_ACCOUNT_ID`, `R2_ACCESS_KEY_ID` and `R2_SECRET_ACCESS_KEY` and are never
printed.

### Operator workflow

The workspace is a directory **outside the repository** (the importer refuses
one inside it), for example `Documents\GridView-Media-Workspace`:

```text
<workspace>/
  identity/<season>.json                      GridView identity snapshot
  formula1/<season>/discovery.json            candidates
  formula1/<season>/mapping.json              proposals + operator decisions
  formula1/<season>/review.json               validation and fallback findings
  masters/formula1/<season>/<kind>/<file>.png originals (the --masters root)
  fallbacks/formula1/<season>/<file>.png      the source's generic images
  provenance.json                             URL, page, times, SHA-256, ETag
  drafts/                                     pending rights records, catalog draft
  out/                                        publication output
```

```bash
cd services/edge-api
W=~/Documents/GridView-Media-Workspace
npm run media:import -- discover --workspace $W --season 2026
npm run media:import -- map      --workspace $W --season 2026 \
  --identity-api https://<gridview api host>
# confirm identities: set "decision": "accept" or "reject" in mapping.json
npm run media:import -- download --workspace $W --season 2026 [--kind driver-portrait] [--limit 3]
npm run media:import -- review   --workspace $W --season 2026
npm run media:import -- draft    --workspace $W --season 2026
# a human records real permissions in content/media/media-rights.json
npm run media:publish -- dry-run --masters $W/masters --out $W/out \
  --base-url https://<media host>
npm run media:publish -- publish --target staging --bucket <bucket> \
  --masters $W/masters --out $W/out --base-url https://<media host> [--upload]
```

Every stage reads the previous stage's file, so any stage re-runs alone. There
is no scheduler or background service. Mapping is deterministic: drivers by the
source code (first three letters of first and last name) within the mapped
team, teams by normalized name, layouts by event name, then by the name without
"Grand Prix", then by track key or race slug against the circuit id. Anything
ambiguous stays `unresolved`, and two candidates for one catalog key both stay
unresolved. Decided entries survive a re-run. Review runs M2b's
`inspectMasterInput` and flags `fallback` (hash equal to the source's default
image), `suspect-fallback` (same dimensions), `too-small` and `invalid`. Drafts
are `pending`, with no commercial use and no derivatives, so the gate refuses
them until a human edits the authoritative register.

### Delivery

**Decision (M9): a Worker route with an R2 binding on the existing API Worker.**
`GET|HEAD /media/<key>` (`src/media/serve.ts`) serves only variant keys in the
§17 layout, from the optional `MEDIA_BUCKET` binding, with the immutable cache
policy, the object's ETag and `If-None-Match` → 304. Descriptors are not public.
Without the binding every media path answers 404 `RESOURCE_NOT_AVAILABLE`. The
media base URL is then the API origin (keys already start with `media/`).

Why not a public bucket on a custom domain: GridView has no Cloudflare zone, so it
would first need a domain. The Worker route needs nothing new: Workers Paid is
already active, the bucket binding deploys with the existing pipeline per
environment, and `r2.dev` stays unused. On `workers.dev` responses are not
edge-cached, which makes urgent withdrawal simple: deleting the R2 object takes
effect at once, and only device caches (`MediaCache`, §8) keep a copy until the
next catalog sync. Moving to a custom domain later changes every variant URL,
which means a new version of each asset (a correction of the same subject), so
decide before production media exist.

Estimated cost at GridView's scale, a few hundred objects and tens of MB per
season: R2 storage within the 10 GB free tier; uploads within 1 M Class A
operations a month; reads within 10 M Class B operations a month; egress free.
Image requests count against the 10 M requests a month included in Workers Paid,
then USD 0.30 per million. The expected incremental cost is USD 0 on top of the
existing Workers Paid plan.

Staging provisioning (M10, 2026-11-29): bucket `gridview-media-staging`
(Standard storage, location WEUR, r2.dev access disabled, no custom domain),
bound as `MEDIA_BUCKET` in `[[env.staging.r2_buckets]]`. Uploads use an R2 API
token scoped to that bucket only (Object Read & Write), held outside Git.
Production and E2E bind no media bucket and no production media exist.

**Urgent withdrawal:** republish the season catalog without the asset
(`POST /internal/admin/media/republish?season=`), then delete the asset's
objects from R2. No edge purge exists on this path. Ordinary replacements leave
old objects in place until no published season references them.

## 19. Operational blockers

Both are **external and expected**, not code defects.

1. **No approved media inventory.** `content/media/media-rights.json` is
   authoritative and empty. No Formula 1 media rights have been cleared for
   GridView.
2. **No production R2 media bucket.** Only staging binds `MEDIA_BUCKET`
   (`gridview-media-staging`, M10, §18); production declares no media bucket. The authoritative
   inventory of each environment's KV, Durable Object, variable and other
   non-media bindings is [GridView_Environments.md](GridView_Environments.md).

Consequently **no production R2 publication has been executed, and none is claimed.** Staging carries only GridView-generated synthetic assets, published from an isolated, never-merged staging build (M10).

### Future operator checklist (currently unexecuted)

1. Record real permissions in the rights register.
2. `npm run media:dry-run` — validate rights, inspect generated variants, sizes,
   object keys, hashes and the manifest.
3. Provision a staging R2 bucket, with explicit user authorisation.
4. Upload approved variants to staging.
5. Publish the staging snapshot through the existing publication mechanism.
6. Verify the exact public URLs and the staging app.
7. Test rights removal: remove an asset, confirm it disappears locally and the
   owning entity is unaffected.
8. Test immutable overwrite refusal: republish different content at an existing
   key and confirm it is blocked.

ADR 0032 (accepted, not implemented) replaces this sequence with its roadmap:
curated season catalogs bundled with the Worker and published as a season
document (M3-M4), with delivery, upload verification and a staging vertical
slice (M9-M10) preceding any real publication.

## 20. Performance

Behaviour that is tested rather than benchmarked:

- No image blocks Home's first useful render.
- No startup prefetch, no background download job, no global queue.
- A list row constructs a row-sized request; a hero file is never fetched for a
  thumbnail.
- The cache manager is shared; a rebuild does not start a duplicate download; a
  cached image does not re-download on reconstruction.
- Off-screen cancellation and disposal are safe and are not failures.
- Decode target is close to display size; no manual unlimited memory-cache
  override; no full-resolution decode retained for a small row.

**Device-level numbers now exist, but not for the media path.** Phase 8C-3
profiled Explore scrolling and repeated detail navigation on the authorized
DNP-NX9 — a **flagship-class, not representative mid-range** device — and with
**no approved media to load**, so the scrolling figures are a placeholder-only
baseline and the media-specific measurements (decode sizing, populated cache
footprint, eviction) are **blocked** rather than measured. See
[GridView_Performance.md](GridView_Performance.md). Representative mid-range
acceptance is deferred to Phase 10 and the real-media measurements to the
media-publication owner; nothing here is invented.

## 21. Phase 8C hand-off

This was written as a forward hand-off. Part of it has since been delivered, so
it is split into what is done and what remains. **Phase 8 is not closed.**

### Delivered by Phase 8C-1 and 8C-2 (both merged)

- **The platform-neutral observability boundary.** Application code depends on
  `ErrorReporter` and `PerformanceTracer`; exactly one file imports `firebase_*`,
  and a test enforces it.
- **Firebase setup and activation handling**, eligible in **production only**.
  Dev and staging own no configuration; initialization is never awaited before
  `runApp` and degrades to inert on any failure.
- **Global fatal and non-fatal capture** — every Flutter and platform-dispatcher
  error, plus a narrow allow-listed non-fatal set (ADR 0017).
- **Selected performance traces**, including `gv_sync_run`.
- **External Console verification (Phase 8C-2, 2026-08-16).** Controlled signals
  were observed in Firebase Console from a production **debug** pass and from a
  **release-like** pass built from a signed, R8-minified, non-debuggable
  production release APK. Keep the three evidence levels apart: produced
  locally, accepted by ingestion (HTTP 200), observed in Console — only the last
  is delivery. Phase 8C-2 uploaded no mapping or symbol file.

### Phase 8C-3 outcome

- **Device accessibility verification — executed once.** A populated TalkBack
  review ran on the dedicated emulator against public staging data, with
  human-heard confirmation. Switch Access certification and exhaustive keyboard
  testing were **not** performed and are deferred. Results, including the
  confirmed and **unfixed** screen-reader findings, are in
  [GridView_Accessibility.md](GridView_Accessibility.md).
- **Performance measurements — partly taken, and provisional.** The §20 protocol
  ran on the authorized HONOR DNP-NX9 in profile mode, but that device is
  **flagship-class, not representative mid-range**, and **no approved media
  existed to load**: zero bytes were fetched, zero images decoded, and both the
  `ImageCache` and the disk cache stayed empty. Decode sizing and populated
  cache/eviction behaviour are therefore **blocked**, not measured. Startup and
  app-size measurement remain Phase 10. Everything measured is recorded, with its
  classification, in [GridView_Performance.md](GridView_Performance.md).
- **The final accessibility and performance reports — delivered** as the two
  documents above.
- **Documentation consolidation — done. Phase 8 closure — pending review and
  merge**, not claimed here.

### Boundaries (unchanged)

Phase 8C must **not**: replace the media cache; move media bytes into Drift; move
media selection into widgets; alter entity/media ownership; introduce seasonal
media ownership; make media required for text usability; expand OpenAPI casually;
add provider integration; or publish unapproved media.

These boundaries bound Phase 8C. Seasonal media is now accepted deliberately,
as separate reviewed work, in ADR 0032; the other boundaries are unchanged by
it.

## 22. Status and visual-redesign hand-off (2026-11-30)

Media infrastructure development is paused here. The next work is the existing visual redesign on
`design/visual-evolution-v1` (draft PR #122, never merged into `master` without owner approval).

### What exists

- **Backend and app (merged to `master`):** season media catalog (ADR 0032), publication and
  republication with stale-bundle safeguards (M4), Drift persistence and sync (M5-M6),
  catalog-driven slots with variant selection through `requestForAsset` (M7, visual branch),
  operator importer and R2 delivery through the Worker `/media/*` route (M8+M9). Staging has a
  media bucket binding (M10). Production publishes the empty catalog.
- **2026 candidate selection (owner, 2026-11-30): identity approval, not rights approval.**
  - Accepted: 23 driver portraits, 11 cars and 23 circuit layouts. The source is formula1.com originals.
  - Logos: rejected. The source serves only 96 px logos, so the existing GridView constructor logos stay.
  - Confirmed mappings: Montréal → round 5 `gilles-villeneuve`, Madring → round 14 `madrid`,
    and round 16 "Bahrain Grand Prix in Malaysia" → `sepang`. The Sakhir layout is never used for round 16.
    Yas Marina keeps its older art style.
  - Documented gaps (do not search again): Liam Lawson · Red Bull, Yuki Tsunoda · Racing Bulls,
    Ryo Hirakawa · Haas.
- **Rights:** the importer's `draft` produced 57 rights records, all `approvalStatus: pending`
  with the holder and licence unresolved. The publication gate (§15) refuses them. Nothing third-party
  is in Git, in `assets/`, in R2 or in any build.

### External media workspace (outside Git)

The operator workspace is a directory outside the repository, named by
`GRIDVIEW_MEDIA_WORKSPACE`. It is never committed, and its third-party images are for
local review only.

```
$GRIDVIEW_MEDIA_WORKSPACE/
  formula1/2026/discovery.json   importer candidates (+ hand-added Ocon, see below)
  formula1/2026/mapping.json     identity proposals and owner decisions (accept/reject)
  formula1/2026/review.json      master validation (sizes, fallback detection)
  identity/2026.json             GridView identity snapshot (drivers, teams, calendar)
  masters/formula1/2026/<kind>/  downloaded originals
  provenance.json                source URL, reference page, ETag, sha256 per original
  fallbacks/                     source silhouette images (fallback detection)
  drafts/                        pending rights records + catalog associations (draft stage)
  evaluation/2026-collection/
    COVERAGE-2026.md             coverage report and selection record
    contact-sheets/              per-category contact sheets of the candidates
    supplemental*                driver-page discovery evidence (Ocon)
    build-local-media.ts         local evaluation build (below)
    local-media/                 variants + season-2026-media.json (host media.review.invalid)
```

**Ocon limitation:** the importer reads only the drivers, teams and race pages. It does not read
per-driver pages, where Esteban Ocon's 2026 Haas portrait is referenced. That candidate was added
to `discovery.json`, `masters/` and `provenance.json` by hand, with the same sha256 and ETag. **Re-running
`discover` rewrites `discovery.json` and drops it.** Re-add the entry from
`evaluation/2026-collection/supplemental-discovery.json` afterwards. No importer change is planned.

### Capturing the redesign with the local candidates

`evaluation/2026-collection/build-local-media.ts` runs the repository's own `processMaster`,
`manifestFragment` and `resolveSeasonMediaCatalog` on the pending drafts. It writes variants
and a contract-valid season catalog into `local-media/` and publishes nothing. Rebuild it after any
selection change (run from that directory, `<repo>` = a checkout of this repository):

```sh
node --experimental-strip-types --no-warnings build-local-media.ts <repo> "$GRIDVIEW_MEDIA_WORKSPACE"
```

The review harness consumes it from the visual branch:

```sh
export GRIDVIEW_MEDIA_WORKSPACE=<workspace dir>
flutter test --no-pub tool/primer_review/capture_local_media_2026_test.dart
```

- `tool/primer_review/local_media_collection.dart` reads the catalog through the production DTO,
  contract check and mapper into `FakeSeasonMediaRepository`. It serves only
  `https://media.review.invalid/...` URLs from the workspace.
- The harness writes 63 PNGs to `build/primer-review/local-media-2026/` (ignored by Git):
  Drivers and Constructors standings, the Calendar, and every Driver, Constructor and
  Grand Prix detail with an accepted image, in Dark (the lists also in Light).
- Points and positions are layout fixtures, not results. Without the variable, every capture is skipped.
- Screen behaviour to keep in mind: a Grand Prix layout appears only when the round has a resolved
  `Circuit`, and the Calendar shows a layout only on the relevant (next or current) round.

### Boundaries for the redesign

- Do not commit, bundle or upload the workspace images or the captures.
- Do not edit the rights register to make them publishable. Rights are an owner decision, recorded in
  `content/media/media-rights.json`.
- Do not change the media pipeline, contract or importer as part of visual work.
- Framing and layout changes belong to the redesign itself, not to the media infrastructure.
