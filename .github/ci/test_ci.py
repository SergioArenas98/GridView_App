import os
import subprocess
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import canonical_goldens
import ci_gate
import edge_reports


CANDIDATE = "a" * 40
TREE = "b" * 40


class RoutingTest(unittest.TestCase):
    def test_explicit_and_shared_paths(self):
        examples = {
            "README.md": {"secret-scan"},
            "lib/features/home/home_screen.dart": ci_gate.FLUTTER_LANES | {"secret-scan"},
            "android/app/build.gradle": ci_gate.FLUTTER_LANES | {"android", "secret-scan"},
            "services/edge-api/src/logging/redaction.ts": {"edge-api", "secret-scan"},
            "services/jolpica-proxy/src/server.mjs": {"proxy", "edge-api", "secret-scan"},
        }
        for path, lanes in examples.items():
            with self.subTest(path=path):
                self.assertEqual(ci_gate.select_lanes([path]), lanes)
        for path in (
            "docs/api/gridview-api-v1.yaml",
            "docs/operations/identity-seed-p0/seed.json",
            "services/edge-api/test/fixtures/api/v1/home/example.json",
            "services/edge-api/package-lock.json",
            "assets/dev_fixtures/snapshot.json",
            "pubspec.lock",
            ".github/workflows/pull_request.yml",
            "some-new-directory/a.md",
        ):
            with self.subTest(path=path):
                self.assertEqual(ci_gate.select_lanes(["README.md", path]), ci_gate.FULL_LANES)

    @patch("ci_gate.candidate_changes", return_value=["README.md"])
    def test_fast_needs_both_explicit_activation_and_a_draft(self, _):
        event = {"pull_request": {"draft": True}}
        self.assertEqual(ci_gate.make_plan("pull_request", event, CANDIDATE)[0], "full")
        self.assertEqual(ci_gate.make_plan(
            "pull_request", event, CANDIDATE, allow_draft_fast=True
        )[:2], ("fast", {"secret-scan"}))
        event["pull_request"]["draft"] = False
        self.assertEqual(ci_gate.make_plan(
            "pull_request", event, CANDIDATE, allow_draft_fast=True
        )[0], "full")

    def test_invalid_or_unsupported_events_run_full(self):
        for name, event in (("pull_request", {"pull_request": None}),
                            ("push", {"after": CANDIDATE, "forced": True}),
                            ("merge_group", {})):
            with self.subTest(name=name):
                self.assertEqual(ci_gate.make_plan(
                    name, event, CANDIDATE, allow_draft_fast=True
                ), ("full", ci_gate.FULL_LANES, ci_gate.FULL_LANES))


class AggregateTest(unittest.TestCase):
    def setUp(self):
        self.outputs = dict(mode="full", candidate=CANDIDATE, tree=TREE)
        self.outputs.update({name: "true" for name in ci_gate.LANES})
        self.needs = {name: {"result": "success"} for name in ci_gate.LANES}
        self.needs["plan"] = {"result": "success", "outputs": self.outputs}

    def test_full_candidate(self):
        self.assertEqual(ci_gate.require_full(self.needs, CANDIDATE), TREE)

    def test_unsuccessful_or_missing_jobs_block(self):
        for failure in ("failure", "cancelled", "skipped"):
            self.needs["edge-api"]["result"] = failure
            with self.subTest(failure=failure), self.assertRaises(ValueError):
                ci_gate.require_full(self.needs, CANDIDATE)
        del self.needs["edge-api"]
        with self.assertRaises(ValueError):
            ci_gate.require_full(self.needs, CANDIDATE)

    def test_fast_and_a_different_candidate_block(self):
        with self.assertRaises(ValueError):
            ci_gate.require_full(self.needs, TREE)
        self.outputs["mode"] = "fast"
        with self.assertRaises(ValueError):
            ci_gate.require_full(self.needs, CANDIDATE)


class EdgeEvidenceTest(unittest.TestCase):
    def setUp(self):
        self.reports = [
            {"shard": 1, "candidate": CANDIDATE, "files": ["test/a.test.ts"], "cases": 1},
            {"shard": 2, "candidate": CANDIDATE, "files": ["test/b.test.ts"], "cases": 1},
        ]
        self.files = {"test/a.test.ts", "test/b.test.ts"}

    def test_complete_disjoint_shards(self):
        edge_reports.verify_reports(self.reports, self.files, CANDIDATE)

    def test_missing_stale_and_duplicate_shards_block(self):
        with self.assertRaises(ValueError):
            edge_reports.verify_reports(self.reports[:1], self.files, CANDIDATE)
        with self.assertRaises(ValueError):
            edge_reports.verify_reports(self.reports, self.files, TREE)
        self.reports[1]["files"] = self.reports[0]["files"]
        with self.assertRaises(ValueError):
            edge_reports.verify_reports(self.reports, self.files, CANDIDATE)

    def test_failed_or_vacuous_vitest_report_cannot_be_recorded(self):
        for success in (True, False):
            with self.subTest(success=success), self.assertRaises(ValueError):
                edge_reports.summarize(
                    {"success": success, "testResults": [], "numTotalTests": 0}, Path.cwd()
                )


class CheckoutTest(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        previous = Path.cwd()
        os.chdir(temporary.name)
        self.addCleanup(os.chdir, previous)
        ci_gate.git("init", "--quiet", "-b", "master")

    def commit(self, message):
        ci_gate.git("add", "--all")
        self.git_commit("commit", "--quiet", "-m", message)
        return ci_gate.git("rev-parse", "HEAD").decode().strip()

    def git_commit(self, *args):
        return ci_gate.git("-c", "user.name=CI test", "-c", "user.email=ci@example.invalid",
                           "-c", "commit.gpgsign=false", *args)

    def write(self, name, content="example"):
        path = Path(name)
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(content, encoding="utf-8")
        return path

    def test_pr_merge_tree_includes_both_sides_of_rename_and_all_pr_commits(self):
        self.write("README.md")
        old = self.write("content/source.json")
        self.commit("base")
        ci_gate.git("switch", "--quiet", "-c", "feature")
        self.write("lib/new.dart")
        self.commit("first change")
        old.rename("retired.md")
        head = self.commit("rename shared data")
        ci_gate.git("switch", "--quiet", "master")
        self.write("README.md", "updated base")
        base = self.commit("master advanced")
        self.git_commit("merge", "--quiet", "--no-ff", "feature", "-m", "candidate")
        merge = ci_gate.git("rev-parse", "HEAD").decode().strip()
        event = {"pull_request": {"head": {"sha": head}, "base": {"sha": base}}}
        changed = ci_gate.candidate_changes("pull_request", event, merge)
        self.assertCountEqual(changed, ["content/source.json", "lib/new.dart", "retired.md"])
        self.assertEqual(ci_gate.select_lanes(changed), ci_gate.FULL_LANES)
        with self.assertRaises(ValueError):
            ci_gate.candidate_changes("pull_request", event, head)

    def test_push_covers_complete_range_and_detects_deletion(self):
        doomed = self.write("assets/branding/logo.png")
        base = self.commit("base")
        self.write("lib/new.dart")
        self.commit("first change")
        doomed.unlink()
        head = self.commit("delete branding")
        changed = ci_gate.candidate_changes(
            "push", {"before": base, "after": head, "forced": False}, head
        )
        self.assertCountEqual(changed, ["assets/branding/logo.png", "lib/new.dart"])

    def test_freshness_detects_new_generated_files(self):
        self.write(".gitignore", ".dart_tool/\n")
        self.write("lib/l10n/current.dart")
        self.commit("base")
        self.write(".dart_tool/cache.data")
        ci_gate.ensure_clean()
        self.write("lib/l10n/new.dart")
        with self.assertRaisesRegex(ValueError, "lib/l10n/new.dart"):
            ci_gate.ensure_clean()

    def test_golden_render_discovers_new_suite_and_exposes_orphans_and_new_outputs(self):
        self.write("test/screens/new_golden_test.dart", "matchesGoldenFile('goldens/new.png')")
        orphan = self.write("test/screens/goldens/orphan.png")
        self.commit("old baseline")

        def fake_flutter(args, *, check):
            self.assertTrue(check)
            self.assertIn("test/screens/new_golden_test.dart", args)
            self.assertFalse(orphan.exists())
            self.write("test/screens/goldens/new.png", "rendered")

        with patch("canonical_goldens.subprocess") as runner:
            runner.run.side_effect = fake_flutter
            expected, actual = canonical_goldens.render()
        with self.assertRaisesRegex(ValueError, "Missing or orphaned"):
            canonical_goldens.verify(expected, actual)
        self.assertEqual(expected, {orphan})
        self.assertEqual(actual, {Path("test/screens/goldens/new.png")})

    def test_golden_freshness_rejects_changed_bytes(self):
        png = self.write("test/goldens/current.png")
        self.commit("canonical")
        canonical_goldens.verify({png}, {png})
        self.write(png, "different pixels")
        with self.assertRaisesRegex(ValueError, "current.png"):
            canonical_goldens.verify({png}, {png})

    def test_golden_freshness_rejects_empty_render(self):
        self.write("test/new_golden_test.dart", "matchesGoldenFile('goldens/current.png')")
        self.write("test/goldens/current.png")
        self.commit("canonical")
        with patch("canonical_goldens.subprocess"), self.assertRaisesRegex(ValueError, "empty"):
            canonical_goldens.render()


if __name__ == "__main__":
    unittest.main()
