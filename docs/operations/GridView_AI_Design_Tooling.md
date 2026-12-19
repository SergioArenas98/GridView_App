# GridView AI design and Flutter tooling inventory

Verified on 2026-12-03 in the GridView Windows workspace. This record covers local setup for future design experiments. The setup checks used a disposable Dart source file and MCP protocol requests. They did not open, audit, or generate a GridView screen.

## Environment and scope

| Item | Observed setup |
| --- | --- |
| Agent | OpenAI Codex with local CLI `0.173.0`. Claude Code CLI `2.1.333` is present on the workstation. Installs in this record target Codex. |
| Platform | Windows x64, build `26300`, Windows PowerShell `5.1`. |
| Tools on PATH | Node.js `24.9.0`, npm `11.6.1`, Git `2.53.0.windows.2`, Python `3.13.7`, FVM `4.1.2`. |
| Flutter pin | `.fvmrc` selects Flutter `3.44.0` with Dart `3.12.0`. `fvm flutter --version` confirmed the pin. The SDK paths are under `%USERPROFILE%/fvm/versions/3.44.0`. |
| Agent configuration | The existing user config at `%USERPROFILE%/.codex/config.toml` already registered the official Flutter plugin and Stitch. The project already had Codex trust. Local additions are `.agents/skills/` and `.codex/config.toml`. |

The new skills are individually selectable with `$skill-name` or the `/skills` picker. No global instruction file, automatic design hook, marketplace update job, or alternate MCP registration was added. The local project tooling folders are untracked. The application, SDK pin, package manifests, CI, backend and production configuration were untouched. Neither design exercise has started.

## Installed design skills

| Tool and official source | Version and license | Scope, path and installation method | Dependencies, verification and future role |
| --- | --- | --- | --- |
| [Impeccable](https://impeccable.style/) · [source and manual installation](https://github.com/pbakaus/impeccable) | Skill `4.13.1`, commit `69b9fe284c5f6566bb6766bb6c87e6ee12ea0ce5`, Apache-2.0. Bundled `LICENSE` and `NOTICE.md` preserve third-party attribution, including MIT Android/iOS material. | Project `.agents/skills/impeccable/`. Copied the official Codex build from the pinned checkout by the documented manual method. Engine `0.1.35` is in the standard user cache `%USERPROFILE%/.impeccable/bin/0.1.35/impeccable.exe`. Invoke `$impeccable`. | **Installed and verified.** Codex discovered it. The engine's SHA-256 matched the pinned upstream manifest and the Windows launcher returned `4.13.1`. Native Android guidance explicitly covers Flutter and Material 3. Use for art direction, hierarchy, typography or a standalone critique. Browser live editing and web checks do not inspect native Flutter widgets. No live tooling, hooks, browser packages, or Impeccable MCP were enabled. |
| [Flutter Design Engineer](https://github.com/musabekisakov-imj/flutter-design-engineer) | Commit `9355c1ab90ed870250fb3ba979321456ff7addda`, MIT. License copied with each skill. | Project `.agents/skills/<skill-name>/`. Ran the reviewed upstream Python installer with exactly the seven skills listed below. | **Installed and verified.** The upstream repository validator passed and Codex discovered each skill. The skills need no package install. Their native implementation and QA guidance uses the pinned Flutter SDK, with a device or emulator and screenshots when visual evidence is required. The suite overlaps with Impeccable on critique and with the official Flutter plugin on implementation and QA. |
| [Unslop](https://github.com/heydamir/unslop) | Commit `620163eedb3529d9cd23a3994ed8d287d06f760d`, CC BY 4.0. Credit Damir Sokolovsky (`@heydamir`) and preserve the upstream license in copies or adaptations. | Reused the user installation at `%USERPROFILE%/.codex/skills/unslop/`. Its contents matched the audited revision. Added the upstream license file to that copy. Invoke `$unslop`. | **Installed and verified.** Codex discovered the existing copy. The written critique needs no browser dependency. The optional snapshot and story scripts target web pages and may require Node, Playwright and FFmpeg. Use its transferable critique criteria on native screenshots in a separate review. Its browser tooling was not run. |
| [Flutter Improve Design](https://flutterskills.md/) · [source](https://github.com/kamranbekirovyz/skills) | Commit `4ef7fe2c61ed3073e6164d4991c0422d7b4e070d`. No explicit license was found in the repository or skill at that revision. The author documents local skill installation. Keep this copy local and obtain permission before redistributing it. | Project `.agents/skills/flutter-improve-design/` via the Codex skill installer. The local instructions read the bundled `DETAILS.md` first and use an immutable URL at the same commit as a fallback. Invoke `$flutter-improve-design`. | **Installed and verified.** Codex discovered the skill and the complete catalog and plan template are present. Its reviewed files contain instructions and reference text only. Use for a separate code-based Flutter polish audit and proposals. It writes review documents when invoked and overlaps with `$flutter-audit`. It was not invoked against GridView. |

The Flutter Design Engineer inventory at the pinned revision matches the requested suite.

| Skill | Future use |
| --- | --- |
| `$flutter-design` | Design intent and Flutter-specific proposals. |
| `$flutter-audit` | Evidence-based review of an existing Flutter interface. |
| `$flutter-design-system` | Material 3 tokens, component rules and theme guidance. |
| `$flutter-implementation` | Translate an approved design into Flutter widgets and states. |
| `$flutter-motion` | Audit and specify native Flutter motion. |
| `$flutter-accessibility` | Semantics, interaction, text scaling and accessible motion. |
| `$flutter-visual-qa` | Plan and verify device captures, goldens and responsive states. |

## Agent plugins and MCP

### Official Dart and Flutter tooling

**Installed and verified.** The existing official `dart-flutter@dart-flutter` Codex marketplace plugin is `1.0.8` at commit `ff6d472ee66dbed566c4500edee460c94fde0a02`. Its license is BSD-3-Clause. It lives in `%USERPROFILE%/.codex/plugins/cache/dart-flutter/dart-flutter/1.0.8/` and includes 15 Dart skills, 10 Flutter skills and the `dart mcp-server` STDIO definition. Codex discovered all 25 skills. The Dart MCP server from the pinned SDK reported version `0.1.4`, listed its tools and returned `No errors` for analysis of a disposable Dart file after registering that file's temporary directory as a root.

Invoke tasks through their namespaced skills, for example `$dart-flutter:dart-run-static-analysis`, or ask Codex to use the Dart MCP analyzer. The plugin also exposes package discovery, project and runtime tooling according to the host's available tool set. Flutter runtime capabilities such as widget inspection and hot reload need a running compatible debug target. The plugin is the default for SDK and source tooling. Marionette adds a separate Flutter app interaction path. The current marketplace installation was reused without reinstallation, rule changes or SDK updates. [Official setup](https://docs.flutter.dev/ai/get-started) · [plugin source and license](https://github.com/flutter/agent-plugins) · [MCP capabilities](https://docs.flutter.dev/ai/tools)

### Marionette MCP

**Agent-side installed and verified. GridView runtime integration deferred pending approval.** The official `marionette_mcp` package `0.7.0` is Apache-2.0 and requires Dart `>=3.6.0 <4.0.0`. The release archive matched the pub.dev SHA-256 `b24c595b2e9f195c9e86cbdead507d583c8d5699e0b2cc9cfe7b488d5d0ca36a`. The pinned Dart SDK activated the package in `%LOCALAPPDATA%/Pub/Cache/global_packages/marionette_mcp/`. The version command and STDIO `initialize` and `tools/list` requests passed. The server advertised 20 tools, including connection, control discovery, tapping and screenshots. FFmpeg is an optional dependency for video recording and was not installed. Basic screenshots use the Flutter app integration.

The trusted project `.codex/config.toml` registers `marionette` using the pinned SDK's absolute `dart.exe` path and `args = ["pub", "global", "run", "marionette_mcp"]`. This starts STDIO, with no SSE listener configured. A fresh Codex project session discovered all 20 tools through that registration. Open a new local Codex session in the project if an already-running session does not list it. [Marionette documentation](https://marionette.leancode.co/docs/) · [source](https://github.com/leancodepl/marionette_mcp) · [published package](https://pub.dev/packages/marionette_mcp/versions/0.7.0)

Connecting to GridView and capturing screenshots requires application-side instrumentation. If approved in a separate task, first prove the integration with a disposable Flutter harness. For GridView, review startup and use a separate debug target with the compatible `marionette_flutter` package and `MarionetteBinding.ensureInitialized()` before another binding initializes. Gate the instrumentation with `kDebugMode`, keep the ordinary release entry point and binding, and verify that the release target excludes the integration. Connect to the local authenticated Dart VM service over loopback or normal device forwarding. Custom controls may need existing semantics identifiers or a debug-only recognition adapter. No dependency, initialization, binding or build change was made here, so app interaction remains unverified.

### Google Stitch

**Partially configured.** The free standalone `$enhance-prompt` skill was installed from the official Stitch skills repository at `347cd50212b2a293fadb84f106f5f5b79fabf4d8` under `.agents/skills/enhance-prompt/`. Apache-2.0 license included. Codex discovered it. It only needs ordinary agent read/write capability and its reference material to work on prompts. It does not need a generation request. The rest of the upstream plugins cover cloud design, project utilities and primarily web or React-oriented exports. They were reviewed but are outside the installed set.

The existing user Codex `stitch` registration points to `https://stitch.googleapis.com/mcp` with a configured API-key header. The desktop tool returned `Authentication required` on a read-only project-list check. The local endpoint exposed MCP tools, but a direct read-only project list with the existing credential returned HTTP `401`. The registration was preserved. No account data was exported, no second server was added and no generation, subscription or billing action was performed.

To finish setup, sign in at Stitch with the intended Google account, open **Settings → API Keys**, then create or recover a Stitch key if available within the account's free access. Update the existing Codex `stitch` entry privately, following the upstream `STITCH_API_KEY` environment-header example if switching away from the inline header. Start a new Codex session and retry `list_projects` with a one-item limit. Verify the account's current free allowance before any design generation. If the account requires billing, a subscription or a paid quota, leave remote generation unused. Use Stitch for concept exploration only if authenticated and within confirmed free access. Its exports are design references for Flutter, and its generation and native Flutter outputs were not tested. [Stitch](https://stitch.withgoogle.com/) · [official skills and Codex authentication instructions](https://github.com/google-labs-code/stitch-skills)

## Optional experimental tools

| Tool and official source | Audit and decision |
| --- | --- |
| [Taste Skill](https://github.com/Leonxlnx/taste-skill) | **Excluded due to incompatibility with the native Flutter workflow.** Reviewed `2.5.1`, commit `952435f63acece7d2fcb4b4d3c1786c1c43603e0`. MIT for the skill and separate credit/license requirements for bundled photography. The standalone skill is free and can be installed in Codex, but the workflow builds HTML/CSS company sites, stages photographic assets and needs Node `22+` and Chromium for its checks. FFmpeg is optional. No installation, browser task, or asset copy was needed. |
| [ThinkUI Anti-Slop](https://github.com/Dionisselami/thinkui-anti-slop) | **Partially configured as an isolated reference.** Version `1.0.0`, commit `ec3b48d1b745f5b9482b886f8d8e95ef93bf6796`, MIT. `SKILL.md` and `LICENSE` are staged in `%LOCALAPPDATA%/GridView/design-tooling/optional/thinkui-anti-slop/`, outside Codex and Claude discovery. The standalone finish checklist works without a token or dependencies. Read the local file explicitly for an optional second opinion. Its evidence feature requires the separate ThinkUI service, which was not registered or used. |
| [Uizze](https://github.com/uizze/uizze) | **Excluded from active installation due to overlap and stack fit.** Reviewed commit `63e3b0903250dcbefbd13dbcd212afadafc52850`. The standalone `anti-ui-slop` and `ui-design` skills are free, Apache-2.0 with retained MIT notices where applicable. Other repository components use MIT as listed in `LICENSING.md`. The free critique skill requires no runtime dependency and can be loaded explicitly if needed. The supplied implementation defaults and examples emphasize web and iOS, with substantial overlap with Impeccable and Unslop. The paid MCP, finish-gate integration and starter were not installed. |

## Running the two future exercises

- For an independent proposal, start a separate workspace or session with a neutral brief covering the required functionality, constraints and target device. Keep the existing repo, screenshots, design tokens, design documents and production UI outside that workspace. If using a project-scoped skill there, copy only the chosen pinned skill and its notices into the isolated workspace. Choose one primary skill per run so results can be compared.
- For an audit of the current production interface, start a separate GridView session after reading the canonical visual decisions. Choose one Flutter audit or critique skill per pass. Use the existing Flutter inspection workflow or an explicitly approved debug-only Marionette integration to collect evidence.

These are setup checks. No paid service, additional package plan, browser automation package, billing account, or newly purchased usage was required. Stitch remote use remains subject to authentication and confirmed free availability. A fresh Codex discovery pass reported all ten project skills, the existing Unslop skill and the official plugin skills, with zero skill parse errors.
