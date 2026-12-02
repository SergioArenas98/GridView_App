# CI workflows

GitHub Actions pipelines for GridView.

Workflows (see `../../docs/technical/GridView_TRD.md` section 34):

- `automation-monitor.yml` - production outside-in monitoring, hourly at
  `47 * * * *` UTC from default branch `master`, plus manual dispatch for
  staging or production. Scheduled runs require the heartbeat and do not
  simulate failure. It reads three public resources without secrets or
  provider traffic; failures use GitHub email notifications (ADR 0028 D9).
  See [current operations](../../docs/technical/GridView_Backend_Operations.md).
- `jolpica-proxy.yml` - reusable offline proxy quality and compatibility
  checks called by Full CI.
- `jolpica-egress-measure.yml` - bounded manual egress diagnostics, not the
  automatic race-update scheduler; dispatch requires the existing operational
  authorization and consumes provider budget.
- `pull_request.yml` - Full CI on pull requests, pushes to master, and
  merge-group candidates. Runs Flutter static checks, Flutter tests, the
  Android debug build and policies, canonical golden freshness, both Edge
  test shards and validators, proxy checks and secret scan. The **Full CI**
  check requires successful lanes and complete Edge shard evidence. See
  the [Phase 2 measurements](../../docs/testing/GridView_CI_Phase_2.md).
- `render-canonical-goldens.yml` - manual rendering and review of the
  Linux canonical golden corpus using the same discovery as the freshness job.
- `main.yml` (planned) - staging artifacts.
- `release_candidate.yml` (planned) - production configuration validation
  and signed AAB build.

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
