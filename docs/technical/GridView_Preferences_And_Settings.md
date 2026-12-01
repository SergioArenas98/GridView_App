# GridView — Preferences, theming, time display and Settings (Phase 8A)

Source of truth for the user-preference domain, the two themes, the
presentation-time policy and the Settings information architecture delivered in
**Phase 8A**.

Phase 8 was split during execution:

| Sub-phase | Scope | State |
|---|---|---|
| **8A** | Preferences, theming, localization, time display, Settings | **Implemented and merged** |
| **8B** | Media selection, loading, disk cache, rights register, R2 pipeline | **Implemented and merged** (PR #1). Live publication is blocked externally — see below |
| **8C** | Observability boundary, broad accessibility/performance hardening, Phase 8 documentation and closure | **8C-1 implemented and merged** (PR #4); **8C-2 externally verified in Firebase Console and merged** (PR #5); **8C-3 implementation and evidence collection complete** on the working branch, awaiting review and merge — automated accessibility hardening is implemented and retained, one populated TalkBack review was executed with human-heard confirmation, and the final reports are delivered; screen-reader polish findings are documented and unfixed, representative mid-range and real-media performance acceptance are deferred to Phase 10, and Phase 8 closure remains open pending merge and green post-merge CI |

**Phase 8 as a whole is not complete.** This document closes 8A only; for the
current observability status see `GridView_Observability.md` §9.

Related: `GridView_Design_System.md` (tokens), `GridView_Navigation.md`
(routing), `GridView_Environments.md` (flavors, Firebase, advertising),
`GridView_Synchronization.md` (data and freshness),
`GridView_Legacy_Migration.md` (how the legacy app's language and theme are
carried into these keys on upgrade).

---

## 1. The typed preference domain

Three preferences, one domain, one owner
(`lib/core/preferences/`).

| Preference | Type | Values | Default |
|---|---|---|---|
| Language | `AppLanguagePreference` | `system`, `english`, `spanish` | `system` |
| Theme | `AppThemePreference` | `system`, `dark`, `light` | `dark` |
| Time display | `TimeDisplayPreference` | `device`, `event`, `both` | `device` |

`AppPreferences` is an immutable snapshot of all three. The **whole snapshot is
replaced** on every change, so a widget can `select` exactly the field it needs
and no preference is ever half-applied.

One repository (`AppPreferencesRepository`) owns all three. A preference never
gets its own repository or controller, and **no widget ever touches
`SharedPreferences`**.

### 1.1 Persisted keys and stable wire tokens

| Preference | Key | Tokens |
|---|---|---|
| Language | `gv.preference.language` | `system` \| `english` \| `spanish` |
| Theme | `gv.preference.theme` | `system` \| `dark` \| `light` |
| Time display | `gv.preference.time_display` | `device` \| `event` \| `both` |

Every value persists a **stable wire token** — never a localized label and never
an enum index. Reordering an enum or translating a label must not be able to
change what a user previously chose. Renaming a key would silently reset a
user's choice, so the keys are frozen.

A wire token is **never shown as display copy**: `PreferenceLabels` maps each
value to localized text, and `settings_widget_test.dart` asserts that the rows
show localized copy rather than tokens.

### 1.2 Defaults

The documented safe defaults are `AppLanguagePreference.fallback = system`,
`AppThemePreference.fallback = dark` and `TimeDisplayPreference.fallback =
device`. Dark is the flagship GridView theme and stays the default; the light
theme is opt-in.

`AppPreferences.defaults` is the state a first launch — or a completely
unreadable store — renders with.

### 1.3 Corrupted, read-failure and write-failure behaviour

Persistence is a narrow seam (`PreferenceStore`) with **synchronous reads**, so
the shell resolves theme and locale in the same frame it is built and there is
no wrong-theme flash.

| Situation | Behaviour |
|---|---|
| Key absent | Normal first launch. Default applied. **No** diagnostic. |
| Key holds an unknown/corrupted token | Default applied; `corruptedValue` diagnostic carrying **only the key**; repaired on the next successful write. |
| Value stored under another type | Reported as absent (`read` swallows the type error), then repaired on the next write. |
| Store cannot be opened at all | **Not a launch failure.** Falls back to an in-memory store, renders documented defaults, raises `storeUnavailable`. |
| Write fails | `writeFailure` diagnostic; the visible value for **that key only** reverts to the last persisted value, so visible and stored state never diverge silently. An unrelated preference selected meanwhile is never erased. |

`PreferenceDiagnostic` carries the preference **key and never the stored text**,
so a corrupted value can never be echoed into a report or onto a screen.

**It is now consumed in production.** `runBootstrap` supplies
`observedPreferenceFailure` as the diagnostic sink, backed by the same installed
`ErrorReporter` the global error handlers use, so these three faults reach the
production Crashlytics adapter through the platform-neutral observability
boundary — application code still depends on `ErrorReporter`, never on Firebase.
The raw key is **not** reported: `observedPreferenceFailure` collapses it through
`ObservedPreference.fromKey`, so the report carries a bounded enum
(`theme` / `language` / `timeDisplay` / `other`) and never an arbitrary key or
value. Phase 8C-2 observed exactly one such controlled non-fatal in Firebase
Console — `localPreferenceFailure | settings | preferenceWrite | timeDisplay`,
with the expected normalized context. See `GridView_Observability.md` §7 and §9.

Writes apply to the visible snapshot immediately and persist through a **single
serialized lane** with a per-key generation counter. Overlapping writes to the
same preference coalesce so the **latest user selection wins**
(`PreferenceWriteOutcome.superseded` is a success, not a failure).

### 1.4 Bootstrap ordering

`bootstrap()` (`lib/app/bootstrap.dart`) awaits exactly two local, bounded
things before `runApp`:

1. `ensureTimeZonesInitialized()` — the IANA database, so session times can
   render in event-local time before any refresh completes;
2. `AppPreferencesRepository.open()` — so the **first frame already has the
   right theme and language** instead of flashing defaults and correcting
   itself.

No network client, advertising or backend dependency is initialized here, and
**nothing Firebase-related is awaited**. Since Phase 8C-1, `runBootstrap` does
install the global error handlers synchronously and *start* Firebase activation
before these two steps — but that activation is never awaited, so it cannot delay
the first frame (`GridView_Observability.md` §6). The repository is injected into
the `ProviderScope` as an override of
`appPreferencesRepositoryProvider`, which is why `AppPreferencesController` can
return a full snapshot synchronously with no loading state.

`AppSyncLifecycleScope` is mounted at the same composition root and still
schedules its startup run **after the first frame** (ADR 0015 is unchanged).

### 1.5 A preference change is not a data event

`GridViewApp` watches only `language` and `themeMode`, so a preference change
rebuilds **only the root widget**. The router, the database and the
synchronization owner below it are untouched: navigation, scroll position and
cached content survive, and **no remote request is issued**
(`settings_navigation_test.dart`).

---

## 2. Language resolution

`resolveAppLocale(preference, platformLocales, supportedLocales)` is a **pure
function** — every rule is testable without a `MaterialApp`.

- An explicit `english`/`spanish` **pins** that language and ignores every later
  platform locale change.
- `system` resolves to Spanish **only** when a supported platform locale
  resolves to Spanish, and otherwise falls back to English.
- Only the **language subtag** is matched, so `es_419`, `es_MX` and `en_GB`
  resolve to their supported base language rather than falling through.
- The first supported entry of an ordered platform list wins.
- Resolution is **total**: no input throws, and every result is a supported
  locale. `kFallbackLocale = en` (the source ARB locale, always complete).

`GridViewApp` passes the pinned locale to `MaterialApp.locale` *and* the same
rule to `localeListResolutionCallback`, so the pinned case and the
follow-the-platform case cannot disagree.

**EN/ES parity is a CI gate**: `test/l10n/arb_parity_test.dart` fails if the two
ARB files diverge in keys or placeholders.

---

## 3. Theming

### 3.1 system / dark / light

`AppThemePreference.themeMode` maps directly onto `ThemeMode`. Both themes are
produced by **one builder from one component configuration**
(`_buildTheme(brightness, colors, text)`), so they cannot drift apart
structurally — only the palette differs.

Two theme extensions carry the whole design language:

- `GvSemanticColors` — every role a widget needs (surfaces, text, dividers,
  accents, status, hero scrim, on-accent foregrounds);
- `GvTextStyles` — the typographic scale, resolved per theme.

Widgets read `context.gvColors` / `context.gvText`. **No feature widget branches
on `Brightness`.** The dark instances are identical value for value to the
constants they replaced, which is why every unrelated dark golden stayed
byte-identical when the light theme landed.

The light palette uses cool off-white and light-neutral surfaces rather than
large areas of pure white (pure white is reserved for small elevated cards,
where it reads as elevation), keeps the same hierarchy and the same restrained
red emphasis, darkens the accents that cannot reach contrast on a light surface,
and inverts the system status/navigation bar icon brightness.

> **Testing note.** `ThemeMode.system` **cannot** be pinned from `MaterialApp`'s
> `builder:`. MaterialApp resolves system brightness from the MediaQuery *above*
> itself, so an override installed in `builder:` never reaches theme selection
> and every test silently resolves against the host default. Pin it on
> `tester.platformDispatcher.platformBrightnessTestValue` and clear it on
> teardown. This is a real defect that was fixed in `f4038ed`; before it, a
> system-theme assertion could pass for the wrong reason.

### 3.2 The intentional primary-button contrast change

The decorative red `GvColors.accentPrimary` (`#FF3B30`) measures **3.55:1**
against white — enough for the 3:1 required of a non-text UI component, but
**below AA** for the filled primary button's 15px label.

A dedicated role was therefore introduced:

```
GvColors.accentPrimaryStrong      = #DC2626   // 4.83:1 with white
GvColorsLight.accentPrimaryStrong = accentPrimary (#C62719, already 5.7:1)
```

`accentPrimaryStrong` is used **only** as `ElevatedButton.backgroundColor`.
The decorative red is untouched everywhere else — navigation selection, bars,
icons, chips and selection indicators all keep `accentPrimary`.

**This intentionally changed 11 pre-existing dark goldens.** They were
regenerated in `2d0d3c2` and re-verified pixel by pixel at closure: in every one
of them the changed pixels form a single band the height of one button, the
maximum per-channel delta anywhere in the image is exactly `0x23` (the R-channel
distance from `#FF3B30` to `#DC2626`), and the decorative red still occupies its
usual pixels. See §8.

Consequence to state plainly: **the final Phase 8A dark goldens are not
byte-identical to the Phase 7 baseline `e285ea1`.** Eleven of them differ, on
purpose, for accessibility.

### 3.3 Hero scrim semantic roles

`GvHeroCard` fades its background image toward the page background so hero text
always has a readable base. Both gradient stops used to be hardcoded dark
literals — correct for dark, wrong for light, where the scrim darkened the
bottom of the image exactly where near-black text is drawn.

They are now theme-owned roles:

| Role | Dark | Light |
|---|---|---|
| `heroScrimTop` | `0x33000000` | `0x33FFFFFF` |
| `heroScrimBottom` | `0xCC0B0D12` | `0xCCF1F4F9` |

The bottom stop is the theme background at 80%, which is what makes the fade
read as running *into the page* rather than as a grey wash over the image.

**The dark values are the previous literals, unchanged.** `4506a8d` therefore
touched no PNG at all, and every dark golden is byte-identical across that
commit. That is a statement about `4506a8d` only — it does **not** mean the
final Phase 8A dark goldens match the Phase 7 baseline, because the earlier
accessibility correction in §3.2 intentionally changed eleven of them.

### 3.4 Contrast methodology

`test/design_system/theme_contrast_test.dart` asserts WCAG 2.x relative-luminance
contrast ratios deterministically, for **both** palettes, from the semantic
tokens themselves (not from rendered pixels):

- `textPrimary` and `textSecondary` ≥ **4.5:1** on all four surfaces;
- `textMuted` ≥ **4.5:1** on the three main surfaces;
- status/emphasis accents used as text (`accentPrimary`, `accentSecondary`,
  `success`, `warning`, `info`, `stale`) ≥ **4.5:1** on `surfaceElevated`,
  because they carry small text;
- on-accent foregrounds ≥ 4.5:1 on their fill.

**Decorative team colours are deliberately exempt** from text contrast: they are
never the sole carrier of meaning. What *is* required is that any text placed on
a team accent goes through `GvTeamAccent.foregroundOn`, which measures both
candidate foregrounds against pure black/white and keeps the better one. The
previous implementation compared luminance against a fixed `0.45` threshold and
returned the wrong side for mid-luminance liveries (a saturated orange scored
2.35:1); that was fixed in `2d0d3c2`.

---

## 4. Presentation-time policy (Device / Event / Both)

`SessionTimePresenter` (`lib/core/time/session_time.dart`) is the **one**
presentation-time policy in the application. Widgets never convert instants
themselves.

| Preference | Behaviour |
|---|---|
| `device` | The device clock, always. |
| `event` | The event's **declared IANA zone**. A zone is never inferred from a country; a missing or unresolvable zone falls back to the device clock **and is labelled as the device clock**, so an event-zone value is never claimed that was not computed. |
| `both` | Event clock led, device clock as a second line — collapsing to a single value when the two coincide or when the event zone is unavailable, because identical output in two clocks is one fact, not two. |

`PresentedTime.crossesDay` keeps the full date visible on both lines when a
conversion moves a session into the previous or next day, so a day boundary is
never hidden.

Calendar-only dates are formatted from their **date components with no timezone
conversion at all**, so they never shift. A null instant stays null: a missing
time never becomes midnight. Time-of-day formatting uses `DateFormat.Hm`, which
follows the locale's own 12/24-hour convention — which is why there is no
separate 12/24-hour preference.

### 4.1 Every live surface that uses the policy

Session **instants** — all go through `sessionTimePresenterOf(context, ref)`,
which reads locale from `context` and preference + device zone from providers:

| Surface | Path |
|---|---|
| Home — next/live session block | `home_session_block.dart` → `SessionList`, and `HomeFormatter.time` (wired at `home_screen.dart:590`) |
| Grand Prix detail — session schedule | `grand_prix_detail_screen.dart:130` → `SessionList` |
| Shared session list | `shared/presentation/widgets/session_list.dart` |

Calendar-only **dates** — these construct a bare `SessionTimePresenter` for
`formatDateRange` only, which takes no preference and performs no conversion, so
they are preference-independent by construction:

| Surface | Path |
|---|---|
| Calendar event card | `calendar_event_card.dart` |
| Grand Prix hero | `grand_prix_hero.dart` |
| Grand Prix event info | `grand_prix_event_info.dart` |

---

## 5. Settings

### 5.1 Route hierarchy and origin restoration

Settings and **every** sub-screen live on the **root navigator**, above the
shell. Settings is therefore never a shell branch: opening it does not change
the active bottom-navigation branch, and Android back walks down through the
Settings stack and returns to the exact origin — including its scroll position —
rather than to a default tab. **Settings remains a secondary screen.**

```
/settings
├── /settings/language          language selection
├── /settings/theme             theme selection
├── /settings/time              time-display selection
├── /settings/whats-new         release history (read-only, offline)
└── /settings/about             application information and credits (read-only)
```

The root lists **Preferences** (Language, Theme, Time display) and
**Application** (What's new, App information, Privacy policy). Privacy policy is
an action, not a route: it hands the hosted policy URL to the browser (§5.4).
The retired `/settings/data`, `/settings/acknowledgements` and `/settings/privacy`
paths are kept as redirects (to What's new, App information and Settings) so an
old link never lands on the not-found page. Send feedback and the standalone Data
and updates, Acknowledgements and Privacy and legal screens were removed in the
Settings simplification; GridView is an independent enthusiast project and the
hosted privacy policy carries the legal detail.

Each preference row shows its own current value in localized copy and pushes a
focused selection screen. Selection screens expose **radio-group semantics**, so
the selected option is not conveyed by colour alone.

> `go_router`'s `routeInformationProvider.value.uri` does **not** update on an
> imperative `push`, so Settings navigation tests assert on rendered screens
> rather than on the URL, and a branch below an opaque pushed route is offstage
> (`skipOffstage: false`).

### 5.2 Safe `PackageInfo` access

`AppInfoReader` is an injected seam; `PackageAppInfoReader` wraps
`package_info_plus`. `appInfoProvider` catches **any** failure and resolves to
`AppInfo.unknown`, whose `version`/`buildNumber` are empty strings. The About
screen then renders the field **empty rather than guessed**: a stale literal
version is worse than none, because it is confidently wrong. A failing platform
channel never breaks the Settings screen, and no test touches a real channel.

### 5.3 Development/staging vs production configuration visibility

One predicate governs both call sites:

```dart
bool showsConfigurationStatus(AppEnvironment e) => !e.isProduction;
```

Outside production, a missing policy URL or contact address is useful to whoever
is building the app, so a **localized, non-technical** status is shown — never a
build-define key or an internal configuration name
(`settings_widget_test.dart`: *"a non-production status note names no build
define"*).

In production it is not shown at all: a user cannot act on it, a row that
explains its own absence reads as a fault, and a tappable action that cannot
open anything is worse. The affordance is **omitted entirely**. The absence
itself is a release blocker tracked here (§7), not a runtime message.

Either way there is never a tappable control that cannot open anything.

The Developer section (component catalogue) exists only outside production.

### 5.4 Privacy policy

The Settings root has one **Privacy policy** row that opens the hosted policy
(`PRIVACY_POLICY_URL`) in the device's default browser through the shared
`ExternalLinkLauncher`. A launch failure is reported through the localized
snackbar, never the URL. There is no in-app privacy screen: the hosted policy,
the Google Play privacy-policy link and the Data safety declaration are the
legal disclosures, and the in-app copy that restated the diagnostics
configuration was removed because it duplicated them and could drift.

| Environment | Policy configured | Rendered |
|---|---|---|
| dev / staging | yes | "Privacy policy" external-link row |
| dev / staging | no | Static, localized status row |
| production | yes | "Privacy policy" external-link row |
| production | no | **Nothing** — no row, no status |

`PRIVACY_POLICY_URL` has **no default**, because inventing one would be a false
claim that a policy is hosted.

**A production build without a policy URL is a release blocker**, not a quiet
omission: the row is hidden only so a user never sees a dead control, and
`test/release/production_defines_test.dart` fails if
`config/dart_defines/production.json` lacks a valid HTTPS `PRIVACY_POLICY_URL`.

`ExternalLink` is an **allow-list by construction**: a link is either a validated
`https` URL (non-empty host, no embedded credentials, never cleartext `http`) or
a validated `mailto` address, and nothing else can be launched. **No URL that
arrives in API content is ever opened.**

### 5.5 What's new

An offline, vertically scrolling release history, newest first, read from the
repository-owned `lib/features/settings/domain/release_history.dart` (English and
Spanish written together). Only genuinely public releases are listed; a drafted
`upcoming` entry has no version or date and is shown **outside production only**,
labelled as a draft. `test/settings/release_history_test.dart` is its schema.
Updating it is part of every public release (`docs/release/play-store-baseline.md`,
"Rules").

### 5.6 App information

The installed version (never guessed), the independence statement and a compact
attribution section. Data-source credit is rendered from the repository-owned
record `content/attribution/data-sources.json` (name and link, licence and link,
modification notice, non-endorsement, supplied notices, terms link) with no
description of ingestion, publication or refresh. Media credits are a conditional
**Images** section shown only when the locally persisted metadata holds any:
deduplicated across size variants, an asset with no attribution never appears, and
a withdrawn asset stops appearing once its metadata is gone. A pure read: no
request, so it works offline.

---

## 6. Platform decisions

### 6.1 Advertising — disabled for v1

- No `google_mobile_ads`, no consent SDK, **no ads dependency at all**.
- No ad unit IDs anywhere.
- The production **AdMob application ID** is preserved as a manifest
  `meta-data` entry in `android/app/src/production/AndroidManifest.xml` for the
  published app identity only. It is an identifier, not an SDK: nothing reads it
  and no advertisement is requested in any flavor. Dev and staging manifests do
  not carry it.
- `GvAdContainer` exists in the design system but is referenced **only** from
  the development component catalogue; it is unreachable from every live screen.
- No post-Phase-7 approval to ship advertising exists anywhere in the
  repository, so the default applies: **not retained for v1.**
- The Privacy screen therefore reports advertising as *disabled*, truthfully.

### 6.2 Firebase — activated in production only (Phase 8C-1)

- `android/app/src/production/google-services.json` is committed and genuine:
  project `gridview-fb20f`, android package `com.sejuma.gridview` — which
  matches the real production `applicationId` exactly, so the configuration is
  owned rather than fabricated. It declares only `appinvite_service`. The
  embedded key is an Android Firebase key (shipped in every APK by design), so
  its presence is **not** a secret leak. **Phase 8C-1 left it byte-identical.**
- There is still **no** dev or staging `google-services.json` and no
  `firebase_options.dart`. The Google services Gradle plugin is applied to every
  variant; only its `process<Variant>GoogleServices` task is enabled, for the
  production flavor alone.
- **Phase 8C-1 added the FlutterFire dependencies** (`firebase_core`,
  `firebase_crashlytics`, `firebase_performance`) behind a single application
  boundary. The **native components are packaged in every flavor** — Dart
  dependencies are not flavor-scoped — so it is wrong to say no Firebase SDK is
  initialized outside production. What is true: collection starts off by
  manifest default on a fresh installation of any flavor, only an eligible
  production build turns it on at runtime, and only production initializes the
  Dart adapters.
- **The runtime opt-in persists across launches.** The platform SDKs store it at
  a higher priority than the manifest, so a production installation that has
  activated once begins later launches with native collection already on, before
  Dart runs. Dev and staging cannot be affected: different application IDs, no
  Firebase configuration, and the production activation never runs for them.
- The Privacy screen no longer hardcodes these statuses, no longer derives them
  from build eligibility, and no longer presents activation as a collection
  state. The crash and performance rows disclose the build's `DiagnosticsPolicy`
  (Disabled outside production, Configured in production); one further row
  reports `ObservabilityActivation` strictly as this session's own reporting
  (Starting / Active / Not confirmed) and is hidden when there is nothing to
  report. A failed activation reads **Not confirmed**, never Disabled — it
  proves only that this process's adapters were unavailable, not that a
  persisted native override is off.
- **Crashlytics and Performance Monitoring delivery is proven. Phase 8C-2 is
  complete (2026-08-16).** A production **debug** pass observed a controlled fatal,
  a controlled non-fatal and a `gv_sync_run` sample **in Firebase Console**, and a
  **release-like** pass from a signed, R8-minified, non-debuggable production
  release APK added a Console-confirmed controlled fatal — correct five owned keys
  — and a Console-confirmed `gv_sync_run` at ≈ 9.71 s. Keep the evidence levels
  apart — produced locally, accepted by ingestion, observed in Console — and note
  that `outcome=success` on that trace rests on retained SDK evidence rather than
  Console display, and that a controlled event proves that path at that moment,
  not Play-distributed behaviour, future availability or every device condition.
  See `GridView_Observability.md` §9.

### 6.3 `package_info_plus` compatibility decision

Pinned to **`^10.2.1`**. Version 9.0.1 does **not** compile in this project: it
applies its own Kotlin Gradle Plugin and analysis of `PackageInfoPlugin.kt`
fails with `source must not be null`. **Do not downgrade.**

### 6.4 Dependencies added in Phase 8A

| Package | Used by 8A? | Note |
|---|---|---|
| `shared_preferences: ^2.5.5` | yes | The only preference persistence mechanism. Preferences never use Drift. |
| `package_info_plus: ^10.2.1` | yes | Real package metadata for About. See §6.3. |
| `url_launcher: ^6.3.2` | yes | Allow-listed `https`/`mailto` only. |
| `flutter_cache_manager: ^3.4.1` | not by 8A | Declared by 8A ahead of use, and **now in use**: Phase 8B built the media byte cache on it. `FlutterCacheManagerMediaCache` (`lib/core/media/media_cache.dart`) is the single owner and is installed once in `lib/app/app.dart`; widgets never construct a `CacheManager`. The earlier note that it had "zero call sites" described 8A only and is obsolete. |

---

## 7. External blockers (cannot be closed from this repository)

1. **Firebase dev/staging projects** do not exist. Creating them requires
   account access and approval. Until then, observability cannot be activated
   outside production and crash/performance reporting is reported as off there.
   Production observability is implemented (Phase 8C-1) and **operationally
   verified — Phase 8C-2 is complete**. A production debug pass had a controlled
   fatal, a controlled non-fatal and a `gv_sync_run` sample observed in Firebase
   Console, and a **release-like** pass from a signed, R8-minified, non-debuggable
   production release APK added a Console-confirmed controlled fatal and
   `gv_sync_run`. A green test suite is still not evidence of delivery, and neither
   is an accepted HTTP batch — only a Console record is.
2. **Privacy policy URL** is supplied for release builds since 2026-10-20:
   `config/dart_defines/production.json` sets `PRIVACY_POLICY_URL` to
   https://gridview.netlify.app, the URL already on the Play listing. A build
   without that define still shows no policy affordance at all. The remaining
   **release blocker** is the page's content: the policy covering 1.x and
   2.0.0 (PR #82) must be published there (release plan gate P2).
3. **Advertising** — no longer an open item. The decision is recorded:
   advertising is **not retained for v1**
   ([ADR 0018](../adr/0018-advertising-not-retained-for-v1.md)). No approval to
   ship advertising was ever granted, the Implementation Plan §25 deadline
   passed without one, and the PRD makes advertising optional rather than
   mandatory. §6.1 below describes the shipped state.

---

## 8. Visual coverage

Phase 8A added **25** golden images and modified **11** pre-existing ones. No
golden was deleted.

| Group | Count | Theme |
|---|---|---|
| Light-theme screen goldens | 8 | light |
| Settings goldens | 16 | 13 dark, 1 light, 2 dark at 200% text |
| Light component sheet | 1 | light |
| **Added total** | **25** | |
| Pre-existing goldens modified by the button-contrast change | 11 | dark |

Every input to every image is pinned: theme preference, platform brightness,
locale, surface size, text scale, clock, device time zone, data-source mode,
package metadata, external-link configuration and synchronization metadata, with
animations disabled so no frame is captured mid-transition.

Media renders as placeholders in these goldens, and that is the **correct**
outcome rather than a gap in the media architecture. Phase 8B implemented
variant selection, the URL policy, the shared bounded disk cache, the image
loader and `GvRemoteImage`. A placeholder is what that architecture is specified
to render when there is no image to show — and there is none, because **no
Formula 1 media rights have been approved (the rights inventory is empty) and no
R2 bucket is provisioned, so nothing has been published**. Both are external
operational prerequisites, not missing code. See `GridView_Media.md`.

**Baselines are authored on Linux.** After Phase 8A the whole golden corpus was
canonicalized on the CI platform: `07efdd5` changed a visible line break without
regenerating the affected baselines, and the 2% execution tolerance was large
enough to hide that ~1.7% drift locally until cross-platform variance exposed it
in CI. A Linux-only **canonical golden freshness** gate now requires zero drift,
and the **Render canonical goldens** workflow lets any developer author a baseline
without installing Linux. See `docs/testing/README.md`.

**The `flutter_test` font draws no real glyphs.** These images therefore verify
layout, colour, hierarchy, wrapping and clipping only. Visible copy — that a
preference value is localized rather than a wire token, that the Data screen
names no URL or token, that a status note names no build define, that the
"Sample data" banner appears only when the build really reads fixtures — is
asserted by widget and semantics matchers in `settings_widget_test.dart`, not by
goldens.

---

## 9. Phase 8A status, and what the later sub-phases did with it

**Phase 8A: implemented and merged.** Ten commits on `master`.
**Phase 8 as a whole is not closed.**

Delivered: typed persisted preferences; light theme and the two theme
extensions; language preference and total locale resolution; the single
presentation-time policy; the Settings information architecture with seven
sub-routes; the EN/ES ARB parity gate; light-theme, Settings, theme and locale
visual and behavioural coverage.

### What Phase 8B did with the 8A hand-off — delivered

This section was written as a hand-off *to* 8B. Phase 8B is implemented and
merged (PR #1), so it now records the outcome. Each 8A hand-off item and what
became of it:

- **The placeholder is no longer the only thing that can render.**
  `GvRemoteImage` renders a real image when one exists and falls back to
  `GvImagePlaceholder` when one does not. `GvImagePlaceholder` is still proven
  visible on **both** palettes — the light component sheet still pins exactly
  that — and the goldens still show placeholders, because no image has been
  published (§8).
- **`flutter_cache_manager` is in use**, as intended. `FlutterCacheManagerMediaCache`
  is the single owner of the media byte cache and is installed once in
  `lib/app/app.dart`. **Image bytes never entered Drift**, and the rule stands.
- **`MediaAttribution` and `mediaAttributionsProvider` were populated, not
  replaced.** The Acknowledgements read path is the one 8A built; 8B fed it from
  the rights register.
- **The `ExternalLink` URL policy was applied to image URLs**: `https` only,
  non-empty host, no embedded credentials.

What remains open is **not** architecture. No Formula 1 media rights are
approved and no R2 bucket is provisioned, so the approved inventory is empty and
nothing has been published. Both are external operational prerequisites for
media *publication*; neither is a defect, and neither blocks Phase 8 engineering
closure. See `GridView_Media.md`.

### Phase 8C (observability, hardening, closure) — observability delivered

The observability half of this hand-off is **done**; what follows records the
outcome so nothing here directs future work to rebuild it.

- `PreferenceDiagnostic` was the ready-made, PII-free seam, and it is the one the
  boundary uses — no second diagnostic channel was invented. `runBootstrap` wires
  it to the installed reporter (§1.3).
- **The boundary is platform-neutral, and remains so.** Application code depends
  on `ErrorReporter` and `PerformanceTracer`; exactly one file
  (`lib/core/observability/firebase/firebase_observability.dart`) imports
  `firebase_*`, and a test enforces that. **Do not import Firebase into domain,
  application or widget code** — the adapter stays isolated behind the boundary.
- **Firebase observability is structurally production-only.** Eligibility is
  `production` alone, dev and staging own no configuration, and the earlier note
  that Firebase "cannot be activated" is obsolete: **Phase 8C-1 implemented the
  Crashlytics and Performance integration**, and **Phase 8C-2 externally verified
  the controlled signals** in Firebase Console from a production-debug build and
  from a release-like production release APK. See `GridView_Observability.md` §9
  and §6.2 above.
- **Phase 8C-3 implementation and evidence collection are complete** on a working
  branch, awaiting review and merge. Automated accessibility hardening beyond
  Settings is implemented and retained there — loading, error, empty and offline
  state announcements; keyboard and D-pad operability of the primary navigation
  controls; reduced motion; complete settings-row and button names; and a
  cross-screen accessibility suite covering reading order, identifier
  suppression, semantic flags and a bounded 200%-text matrix. It proves the
  **Flutter semantics and interaction layer only**.
- **One populated TalkBack review was executed** on a dedicated emulator with
  human-heard confirmation, and the final accessibility and performance reports
  are delivered ([GridView_Accessibility.md](GridView_Accessibility.md),
  [GridView_Performance.md](GridView_Performance.md)). That review confirmed
  screen-reader polish findings that are **documented and unfixed**, including a
  redundant selected-state announcement on the Settings preference options.
- Still open, and genuinely so: **Switch Access verification; exhaustive keyboard
  testing; representative mid-range performance acceptance and real-media
  measurements (deferred to Phase 10 and the media-publication owner); and Phase
  8 closure, which requires merge and green post-merge CI.** Nothing in this
  document should be read as claiming any of them, and **no accessibility
  certification is claimed.**
- The advertising decision is **closed**: not retained for v1
  ([ADR 0018](../adr/0018-advertising-not-retained-for-v1.md)).
- The known cleanup is **done**.
  `lib/features/shared/presentation/placeholder/placeholder_content.dart` and
  its only two consumers, `widgets/event_row.dart` and `widgets/event_status.dart`,
  were dead after Phase 7C replaced the drivers/teams/circuits list screens with
  `ExploreScreen(category:)`. They were deleted in Phase 8C-3 along with the
  `eventStateCurrent` string that existed solely for them. The invariant this
  document used to assert — "no live screen imports `placeholder_content.dart`"
  — is now vacuously true: the file no longer exists. See
  `GridView_Navigation.md` §8.
