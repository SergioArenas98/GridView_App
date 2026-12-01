# GridView illustration production plan v1

Phase 19 · 28 November 2026 · `design/visual-evolution-v1` at `ba2f089`.

## Golden baseline review

Compared the seven working PNGs with their `HEAD` versions at 1170 × 2532. The redesign warrants a new baseline for each test. The block text is the expected Ahem test font. Use the pinned Flutter 3.44.0 Linux renderer for eventual adoption. [Golden policy](../testing/README.md#canonical-goldens-primer-v2) · [Detail review and stabilization](../../design-exploration/ui-north-star/flutter-pilots/integration-review-v1/STABILIZATION.md)

| PNG | Screen and test | Intentional change | Recommendation |
| --- | --- | --- | --- |
| `circuit_detail_complete.png` | Spa, Dark · `golden: circuit detail complete` | Compact identity without a map, separate facts panel, reflowed lap record and related event. | Accept the redesign for Linux baseline replacement. |
| `circuit_detail_partial.png` | Monza, Dark · `golden: circuit detail partial` | Compact identity and omission of unavailable facts, record and event. | Hold this PNG. The partial notice lost its help glyph. |
| `driver_detail_complete.png` | Max Verstappen, Dark · `golden: driver detail complete` | Compact team-tinted hero without a portrait, reflowed identity and championship panel. | Hold this PNG. Its circular participation arrow predates the shared tinted chevron. |
| `driver_detail_partial.png` | Max Verstappen, Dark · `golden: driver detail partial` | Compact hero and participation retained, with unavailable detail sections omitted. | Hold this PNG. The help glyph is missing and the participation arrow is the older one. |
| `light_circuit_detail.png` | Spa, Light · `golden: circuit detail light` | Light surfaces and borders on the same compact identity and separate facts panels as Dark. | Accept the redesign for Linux baseline replacement. |
| `team_detail_complete.png` | Alpine, Dark · `golden: team detail complete` | Compact hero without a car, championship panel, and individual driver cards with tinted chevrons. | Accept the redesign for Linux baseline replacement. |
| `team_detail_partial.png` | Alpine, Dark · `golden: team detail partial` | Compact neutral hero and omission of unavailable detail sections. | Hold this PNG. The partial notice lost its help glyph. |

The first six Dark cases live in `screen_golden_test.dart` and the Light case lives in `light_theme_golden_test.dart`. All three partial captures retain the notice text and leave its icon area blank. `GvPrimerNotice` still paints the help glyph for incomplete data, and current Driver Detail uses `HomeChevron` for the constructor link. Verify those controls on the targeted Linux captures before replacing the four held files. [Dark tests](../../test/screens/screen_golden_test.dart#L585) · [Light test](../../test/screens/light_theme_golden_test.dart#L90) · [Notice widget](../../lib/core/widgets/gv_primer_notice.dart) · [Driver participation row](../../lib/features/drivers/presentation/widgets/driver_stint_row.dart)

## 2026 coverage

**25 driver portraits, 11 constructor car illustrations, 23 circuit illustrations.** Counts are one master per displayed entity for initial coverage. The checked-in registries and 2026 identity mappings supply the stable IDs and display names. On 28 November, GridView production and the staging feed used in the checkpoint agreed on 28 driver participation rows across 25 people, the same 25 drivers in standings, 11 constructors, and 23 distinct calendar circuits. Both report dataset `2026.11.22.1`. The published `mediaVersion` is `null` and the authoritative rights register has zero entries. [2026 mappings](../../content/seasons/2026/provider-mappings.development.json) · [Checkpoint data source](../../design-exploration/ui-north-star/flutter-pilots/integration-review-v1/README.md) · [Drivers](https://gridview-api-production.sejuma18.workers.dev/v1/seasons/2026/drivers) · [Constructors](https://gridview-api-production.sejuma18.workers.dev/v1/seasons/2026/constructors) · [Calendar](https://gridview-api-production.sejuma18.workers.dev/v1/seasons/2026/calendar) · [Circuits](https://gridview-api-production.sejuma18.workers.dev/v1/seasons/2026/circuits) · [Content manifest](https://gridview-api-production.sejuma18.workers.dev/v1/content/manifest) · [Media rights register](../../content/media/media-rights.json)

### Drivers · Faceted Minimalism

Team IDs and spans come from the published 2026 participation rows. An open start or end is left open in the app data. Every row still needs a publication-ready portrait. Four have internal artwork and 21 need a first portrait. Use a neutral racing suit when a stable driver-owned portrait will appear outside a verified team context. For Lawson, one neutral portrait covers the initial count. Any team-specific alternatives need separate approval for the Racing Bulls and Red Bull spans. [Driver guide](Driver_Portrait_Style_Guide.md) · [Review portrait inputs](../../tool/primer_review/capture_drivers_v1_test.dart)

| Stable ID | Display name | 2026 constructor ID and observed bounds | Internal review portrait | Missing for publication |
| --- | --- | --- | --- | --- |
| `alexander-albon` | Alexander Albon | `williams` | None | New master |
| `andrea-kimi-antonelli` | Andrea Kimi Antonelli | `mercedes` | None | New master |
| `arvid-lindblad` | Arvid Lindblad | `racing-bulls` | None | New master |
| `carlos-sainz` | Carlos Sainz | `williams` | None | New master |
| `charles-leclerc` | Charles Leclerc | `ferrari` | None | New master |
| `esteban-ocon` | Esteban Ocon | `haas` through R18 | None | New master |
| `fernando-alonso` | Fernando Alonso | `aston-martin` | Canonical opaque reference and separate review cutout | Transparent production master matched to canonical face |
| `franco-colapinto` | Franco Colapinto | `alpine` | None | New master |
| `gabriel-bortoleto` | Gabriel Bortoleto | `sauber` (Audi) | None | New master |
| `george-russell` | George Russell | `mercedes` | None | New master |
| `isack-hadjar` | Isack Hadjar | `red-bull` through R11 and from R15 | None | New master |
| `lance-stroll` | Lance Stroll | `aston-martin` | None | New master |
| `lando-norris` | Lando Norris | `mclaren` | Orange-suit trial | Production master with clean alpha and verified uniform treatment |
| `lewis-hamilton` | Lewis Hamilton | `ferrari` | Red-suit trial | Production master with clean alpha and verified uniform treatment |
| `liam-lawson` | Liam Lawson | `racing-bulls` through R11, `red-bull` R12–14, `racing-bulls` from R15 | None | New neutral master |
| `max-verstappen` | Max Verstappen | `red-bull` | Navy-suit trial | Production master with clean alpha and verified uniform treatment |
| `nico-hulkenberg` | Nico Hülkenberg | `sauber` (Audi) | None | New master |
| `oliver-bearman` | Oliver Bearman | `haas` | None | New master |
| `oscar-piastri` | Oscar Piastri | `mclaren` | None | New master |
| `pierre-gasly` | Pierre Gasly | `alpine` | None | New master |
| `rafael-camara` | Rafael Câmara | `haas` from R20 | None | New master |
| `ryo-hirakawa` | Ryo Hirakawa | `haas` in R19 | None | New master |
| `sergio-perez` | Sergio Pérez | `cadillac` | None | New master |
| `valtteri-bottas` | Valtteri Bottas | `cadillac` | None | New master |
| `yuki-tsunoda` | Yuki Tsunoda | `racing-bulls` R12–14 | None | New master |

The 2026 identity inventory also contains Ayumu Iwasa, Colton Herta, Dino Beganovic, Frederik Vesti, Jak Crawford, Leonardo Fornaroli, Luke Browning and Paul Aron. They have no published participation in this snapshot. Jack Doohan appears in mock season entries only. Revisit coverage if the app publishes a participation for any of them. [Driver identity evidence](../technical/GridView_Provider_Evaluation.md#810-2026-driver-identity-observation-and-the-curated-driver-dataset-2026-09-23) · [Mock entries](../../content/seasons/2026/driver-entries.mock.json)

### Constructors · Faceted Realism

Each displayed constructor needs one verified 2026 car and a cleared master. The two internal concepts have visually identifiable team treatments and matching review keys. Their actual model years, bodywork and applicability to the 2026 team presentation are unverified. Audi uses the stable `sauber` ID. [Car guide](Car_Illustration_Style_Guide.md) · [Constructor review inputs](../../design-exploration/ui-north-star/flutter-pilots/constructor-detail-v1/README.md)

| Stable ID | Display name | Season | Existing concept | Model year and team applicability | Missing |
| --- | --- | --- | --- | --- | --- |
| `alpine` | Alpine | 2026 | None | Evidence needed | Source and master |
| `aston-martin` | Aston Martin | 2026 | Green composite panel and `aston-martin-concept.png` | Unverified for 2026 | Verified source and new master |
| `sauber` | Audi | 2026 | None | Evidence needed | Source and master |
| `cadillac` | Cadillac | 2026 | None | Evidence needed | Source and master |
| `ferrari` | Ferrari | 2026 | Red composite panel and `ferrari-concept.png` | Unverified for 2026 | Verified source and new master |
| `haas` | Haas | 2026 | None | Evidence needed | Source and master |
| `mclaren` | McLaren | 2026 | None | Evidence needed | Source and master |
| `mercedes` | Mercedes | 2026 | None | Evidence needed | Source and master |
| `racing-bulls` | Racing Bulls | 2026 | None | Evidence needed | Source and master |
| `red-bull` | Red Bull | 2026 | None | Evidence needed | Source and master |
| `williams` | Williams | 2026 | None | Evidence needed | Source and master |

### Circuits · Faceted Track Map

The Explore collection is derived from season events. The five circuits in the Explore V2 review collection are already included below. The registry's extra `jeddah-corniche` record is off-calendar for 2026. Round numbers below are the published GridView round numbers. The Bahrain edition points to Sepang in this dataset. Verify the event and specific layout before drawing it. [Explore selection](../../lib/core/database/daos/calendar_dao.dart#L270) · [Explore review fixtures](../../tool/primer_review/capture_explore_v2_test.dart#L132) · [Off-calendar evidence](../technical/GridView_Provider_Evaluation.md#813-2026-circuit-resource-observation-and-the-off-calendar-circuit-2026-10-07)

| Stable ID | Circuit | Published 2026 event | Verified geometry | Existing illustration and gap |
| --- | --- | --- | --- | --- |
| `albert-park` | Albert Park Circuit | R1 Australian GP | None found | Needs source path and map |
| `shanghai` | Shanghai International Circuit | R2 Chinese GP | None found | Needs source path and map |
| `suzuka` | Suzuka International Racing Course | R3 Japanese GP | None found | Needs source path and map |
| `miami` | Miami International Autodrome | R4 Miami GP | None found | Needs source path and map |
| `gilles-villeneuve` | Circuit Gilles Villeneuve | R5 Canadian GP | None found | Needs source path and map |
| `monaco` | Circuit de Monaco | R6 Monaco GP | None found | Needs source path and map |
| `barcelona-catalunya` | Circuit de Barcelona-Catalunya | R7 Barcelona-Catalunya GP | None found | Style sketch has an unverified outline. Needs verified path and new map. |
| `spielberg` | Red Bull Ring | R8 Austrian GP | None found | Needs source path and map |
| `silverstone` | Silverstone Circuit | R9 British GP | None found | Needs source path and map |
| `spa-francorchamps` | Circuit de Spa-Francorchamps | R10 Belgian GP | 2026 F1 main layout, OSM relation `284560` v23, checked against FIA map v4 | Transparent 640 × 376 review PNG. Needs production-size export, a confirmed R10 association and ODbL review. |
| `hungaroring` | Hungaroring | R11 Hungarian GP | None found | Needs source path and map |
| `zandvoort` | Circuit Zandvoort | R12 Dutch GP | None found | Needs source path and map |
| `monza` | Autodromo Nazionale Monza | R13 Italian GP | None found | Needs source path and map. Existing media JSON is a mock placeholder. |
| `madrid` | Madring | R14 Spanish GP | None found | Needs event-edition route confirmation, source path and map |
| `baku` | Baku City Circuit | R15 Azerbaijan GP | None found | Needs source path and map |
| `sepang` | Sepang International Circuit | R16 Bahrain GP | None found | Needs confirmation of the Sepang event layout, source path and map |
| `marina-bay` | Marina Bay Street Circuit | R17 Singapore GP | None found | Needs source path and map |
| `circuit-of-the-americas` | Circuit of the Americas | R18 United States GP | None found | Needs source path and map |
| `hermanos-rodriguez` | Autódromo Hermanos Rodríguez | R19 Mexico City GP | None found | Needs source path and map |
| `jose-carlos-pace` | Autódromo José Carlos Pace | R20 São Paulo GP | None found | Needs source path and map |
| `las-vegas-strip` | Las Vegas Strip Circuit | R21 Las Vegas GP | None found | Needs source path and map |
| `lusail` | Lusail International Circuit | R22 Qatar GP | None found | Needs source path and map |
| `yas-marina` | Yas Marina Circuit | R23 Abu Dhabi GP | None found | Needs source path and map |

Use the simple raised track ribbon as the provisional style reference. Verify each edition against a permissioned centerline and an independent map, including direction, corner sequence, proportions and start/finish. Trace that path and keep it as an editable source. Leave an unverified layout without artwork. Spa's pilot key is `(2026, 13, spa-francorchamps)` because the review harness uses a fixture. Its verified geometry is useful for 2026 Belgian GP production after matching the published edition. [Circuit guide](Circuit_Illustration_Style_Guide.md) · [Spa verification, source checksum and attribution](../../design-exploration/ui-north-star/flutter-pilots/home-refinement-v1/README.md#spa-francorchamps-geometry-and-rights)

## References and first batch

| Family | Reference to use |
| --- | --- |
| Drivers | `driver_alonso_canonical_visual.png` anchors face and abstract eyes. Hamilton, Norris and Verstappen trials establish collection consistency. The separate `alonso-concept-cutout.png` is a review derivative. |
| Constructors | `cars_first_approved_composite.png`, specifically the Aston Martin and Ferrari panels, is the selected style reference. The individual PNGs are internal UI concepts. |
| Circuits | `circuit_simple_approved_layout.png` supplies the provisional visual treatment. `spa-2026-faceted-layout.png` is the verified geometry-based review example. |

Start with **Alonso, Hamilton and Norris**. Use three pose directions to establish consistent face treatment, suit restraint and alpha across contrasting palettes. Then produce **one Ferrari car** once the model and team evidence are verified, and **one Spa map** from the verified centerline once the edition and rights path are confirmed. Expand next to Verstappen, current standings and Explore coverage, the remaining constructors, and the other maps as verified geometry becomes available. Keep applying the approved visual treatment as each family scales. [Canonical reference manifest](../../design-exploration/art-direction/references/REFERENCE_MANIFEST.md) · [Local review assets](../../design-exploration/ui-north-star/README.md#local-review-images)

## Production workflow and approval

1. **Choose references.** Pin the stable ID and published season, participation or event edition. Record the source URL, creator or rights holder, retrieval date, file checksum, permission basis and intended use. Capture the car model or the circuit route revision and confirmation source. Keep source evidence in controlled custody.
2. **Create one master per subject.** Use the exact canonical style reference and the relevant guide. Log the generator, prompt, date and edits, or retain editable artwork if drawn by hand. Use a verified vector path for track rendering. Keep labels and UI out of the image and omit marks unless cleared.
3. **Get human visual approval.** Check identity and deliberately abstract eyes for portraits, believable season-correct bodywork for cars, and a route overlay for maps. Compare on dark and light cards at list and hero sizes. Review portraits side by side at 64 and 250 px. Inspect small maps around 150 px. Record approval against the specific master revision.
4. **Verify the export.** Use sRGB PNG RGBA with 5–10% safe margins. Target about 1536 × 1536 for portraits, at least 1600 px wide for full cars, and a landscape or square map master sized for its intended variant. Keep the editable map path alongside the master. Check decoded alpha is zero outside the silhouette, between car parts and inside track cutouts. Inspect the edges for halos and the subject for unintended translucency against light, dark and colored surfaces. Repeat on delivery variants.
5. **Clear publication rights independently.** Record decisions for source adaptation and distribution, commercial scope, territory, expiry, driver likeness and implied endorsement, marks and livery, and any attribution or share-alike obligations. AI transformation can leave those obligations in place. Review ODbL obligations for the Spa geometry and record the FIA map as verification evidence. The current publisher supports central credits and rejects licences requiring adjacent credits. Record real permission in `media-rights.json` using the existing schema, with a reference to privately retained evidence.
6. **Use the existing pipeline.** Once cleared, use `media:dry-run` to inspect the deterministic variants, byte sizes, alpha, dimensions, hashes and manifest fragment. The processor strips metadata, preserves aspect ratio and skips upscaling. The target widths are 160 / 480 / 960 / 1440 px for thumbnail / card / detail / hero. Portraits and cars use WebP, maps use PNG. Use the existing snapshot publication path and Flutter `MediaSlotPolicy`, `MediaVariantSelector` and `GvRemoteImage`/cache where those slots consume published media. Verify exact matching, present artwork, missing artwork and failed or offline loading with focused Flutter checks before release. [Media workflow](../technical/GridView_Media.md#15-rights-register-and-the-publication-gate)

**Naming and matching.** Use source names `driver_<driver-id>_<season-or-era>_<pose>_v01.png`, `car_<constructor-id>_<season>_<view>_v01.png`, `circuit_<circuit-id>_<layout-version>_<view>_v01.png`. Keep source filenames separate from schema identifiers. A rights record uses `assetId` (e.g. `ferrari-car-2026-v1`), `entityType`, `entityId`, `category` (`portrait`, `car`, `circuit_layout` respectively), `version` (`v1`, `v2`), source and rights fields. The processor emits `media/<owner-segment>/<stable-id>/<version>/<variant>.<ext>`. Assign a new version for different bytes or a different work under the same owner path. [Rights schema](../../content/schemas/media-rights.schema.json) · [Object keys](../../services/edge-api/scripts/media/object-keys.ts)

Keep pose, model year, team stint, event edition and route revision in the review record. Review providers use exact `(season, driverId, constructorId)`, `(season, constructorId)` and `(season, round, circuitId)` matching. The production media contract is owner-scoped and carries no season or layout version. Use a context-safe portrait where owner-scoped data is consumed. Season-specific car and map placements that currently rely on review providers need an approved exact match before release. Keep their existing fallbacks available. [Standings review keys](../../lib/features/standings/presentation/standings_screen.dart#L166) · [Calendar review key](../../lib/features/calendar/presentation/calendar_screen.dart#L151) · [Media contract](../technical/GridView_Media.md#2-what-the-contract-actually-carries)

**Approval checklist**

- [ ] Reference provenance and exact entity, season and layout match are recorded.
- [ ] Human visual approval is recorded for the master and real slot sizes.
- [ ] Transparent alpha, optimized derivatives and Flutter fallbacks are verified.
- [ ] Independent publication clearance and attribution are recorded, and the existing delivery path is ready.

Publication is blocked by the empty rights register and the media architecture's documented lack of an R2 delivery bucket. Ferrari and Aston Martin still need 2026 model references. Twenty-two circuits still need verified geometry, and Spa needs a release-size export and rights clearance. [Operational blockers](../technical/GridView_Media.md#19-operational-blockers)
