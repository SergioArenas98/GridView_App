# GridView Project Instructions

Use the [README documentation index](README.md#documentation) to find the
current product and engineering references. The Flutter app lives at the
repository root and the Cloudflare Worker lives under services/edge-api.
Follow the [PRD](docs/product/GridView_PRD.md) for product scope and the
[implementation plan](docs/technical/GridView_Implementation_Plan.md) for
delivery phases and acceptance criteria.

## Google Play continuity - Non-negotiable requirements

The reconstructed application must be published as an update to the existing
GridView application.

- The production Android application ID must remain:
  `com.sejuma.gridview`

- Do not create a new Google Play application or introduce a different
  production package name.

- Do not replace or regenerate the Android project configuration blindly.
  The Flutter source code and project structure may be rebuilt, but the
  production application identity must be preserved.

- Keep the production signing configuration compatible with the existing app.

- Release signing credentials must be loaded from ignored local files or CI
  secrets. Never commit `.jks`, `.keystore`, `key.properties`, passwords or
  private certificates.

- Do not invent the next production `versionCode`. Before preparing a release,
  obtain the highest version code currently registered in Google Play Console
  and use a greater value.

- Do not change Firebase, AdMob or certificate fingerprints without first
  reviewing their relationship with the existing production application.

- Before making release-related Android changes, report:
  - Current `applicationId`
  - Current namespace
  - Current version name and version code
  - Signing configuration files used
  - Any proposed change that could affect update compatibility

## Design and media

- Start design work from the implemented Flutter app, its tests and the
  [current design system](docs/technical/GridView_Design_System.md). Visual
  Evolution V1 is complete ([PR #122](https://github.com/SergioArenas98/GridView_App/pull/122)).
- The current appearance and motion describe the implementation. Future work
  may reconsider composition, typography, colour, hierarchy, navigation
  presentation and motion while meeting product scope, accessibility,
  data integrity, performance, localization and licensing requirements.
- Historical explorations are optional research for a specific question.
  Start with the app and current references for any new design work.
- The [media guide](docs/technical/GridView_Media.md#22-season-media-status-and-local-review)
  documents the external workspace and local capture procedure.
  Third-party candidates and captures that contain them stay in
  GRIDVIEW_MEDIA_WORKSPACE. Pending rights prohibit committing, bundling or
  uploading them.
