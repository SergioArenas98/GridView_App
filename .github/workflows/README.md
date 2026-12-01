# CI workflows

GitHub Actions pipelines for GridView.

Workflows (see `../../docs/technical/GridView_TRD.md` section 34):

- `automation-monitor.yml` - production outside-in monitoring, hourly at
  `47 * * * *` UTC from default branch `master`, plus manual dispatch for
  staging or production. Scheduled runs require the heartbeat and do not
  simulate failure. It reads three public resources without secrets or
  provider traffic; failures use GitHub email notifications (ADR 0028 D9).
  See [current operations](../../docs/technical/GridView_Backend_Operations.md).
- `jolpica-proxy.yml` - offline proxy quality and compatibility checks.
- `jolpica-egress-measure.yml` - bounded manual egress diagnostics, not the
  automatic race-update scheduler; dispatch requires the existing operational
  authorization and consumes provider budget.
- `pull_request.yml` (active) - runs on pull requests and pushes to master:
  Flutter format/analyze/test + dev debug APK, edge API
  typecheck/lint/format/test, and a gitleaks secret scan. Uses no private
  secrets and builds only debug artifacts with standard debug signing.
  The canonical golden freshness job checks all six suites for zero drift.
- `render-canonical-goldens.yml` - manual Linux rendering of the canonical
  baselines, with a downloadable artifact for visual review.
  See the [golden policy](../../docs/testing/README.md#canonical-goldens-primer-v2).
- `main.yml` (planned) - staging artifacts.
- `release_candidate.yml` (planned) - production configuration validation
  and signed AAB build.

## Code scanning

GitHub manages CodeQL through the repository's default setup. It analyzes
GitHub Actions and JavaScript/TypeScript with the default query suite. The
Visual Evolution V1 archive removed the repository's Python prototypes, so
Python analysis was removed from the repository setting in PR #127.

## Pinned toolchains

Both toolchains are pinned to an exact version, and the pin applies to the
executable that actually runs - not to descriptive metadata.

- **Flutter**: read from `.fvmrc` and passed to `subosito/flutter-action`, so
  CI and developer machines resolve the same SDK from one source.
- **npm** (edge API job): `node-version: 22` pins Node but says nothing about
  npm, and the npm bundled with Node 22 moved 10.9.4 -> 10.9.7 -> 10.9.8 across
  its patch releases. The job therefore installs **npm 10.9.9** globally after
  Node setup and asserts `npm --version` before `npm ci`, failing the job if the
  assertion does not hold. 10.9.9 was the latest published npm 10 release when
  this pin was established on 2026-08-13, and it is the exact version
  `services/edge-api/package-lock.json` was resolved under, so the resolver that
  writes the lockfile and the one that installs it are the same.

Regenerate `services/edge-api/package-lock.json` only with that same version
(`npx --yes npm@10.9.9 install --package-lock-only`). npm 11 computes different
hoisting and, on Windows, prunes optional platform-transitive dependencies Linux
needs; `npm ci` still succeeds locally with the resulting lockfile, so the
breakage only surfaces on CI. That is how master broke once already, repaired in
`f2183ba`.
