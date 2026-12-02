"""Verify that the successful Edge shards cover the complete test file set."""

import argparse
import json
import os
import sys
from pathlib import Path

from ci_gate import checked_sha, git


EDGE = Path("services/edge-api")
SHARDS = (1, 2)


def read_json(path):
    return json.loads(path.read_text(encoding="utf-8"))


def summarize(report, root):
    if report["success"] is not True:
        raise ValueError("Vitest did not report success")
    files = set()
    cases = 0
    for result in report["testResults"]:
        path = Path(result["name"]).resolve().relative_to(root).as_posix()
        if path in files:
            raise ValueError(f"File repeated within a shard: {path}")
        files.add(path)
        assertions = result["assertionResults"]
        if not assertions or any(a["status"] not in {"passed", "skipped", "pending"} for a in assertions):
            raise ValueError(f"Missing or unsuccessful case results in {path}")
        cases += len(assertions)
    if not cases or cases != report["numTotalTests"]:
        raise ValueError("Vitest case totals are empty or inconsistent")
    return sorted(files), cases


def verify_reports(reports, expected, candidate):
    if not expected or [report["shard"] for report in reports] != list(SHARDS):
        raise ValueError("Expected reports from every configured Edge shard")
    actual = set()
    for report in reports:
        if report["candidate"] != candidate or report["cases"] <= 0:
            raise ValueError("Edge shard evidence is empty or for a different candidate")
        files = set(report["files"])
        if not files or len(files) != len(report["files"]) or actual & files:
            raise ValueError("Edge shard file sets are empty or overlap")
        actual.update(files)
    if actual != expected:
        raise ValueError(
            f"Edge shard file coverage differs: "
            f"missing={sorted(expected - actual)}, extra={sorted(actual - expected)}"
        )
    print(f"Edge shards covered {len(actual)} files and {sum(r['cases'] for r in reports)} cases")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    record = commands.add_parser("record")
    record.add_argument("shard", type=int, choices=SHARDS)
    record.add_argument("report", type=Path)
    record.add_argument("manifest", type=Path)
    verify = commands.add_parser("verify")
    verify.add_argument("directory", type=Path)
    args = parser.parse_args()
    try:
        candidate = checked_sha(os.environ["GITHUB_SHA"])
        if args.command == "record":
            files, cases = summarize(read_json(args.report), EDGE.resolve())
            manifest = dict(shard=args.shard, candidate=candidate, files=files, cases=cases)
            args.manifest.write_text(json.dumps(manifest), encoding="utf-8")
        else:
            directories = [f"edge-shard-{shard}" for shard in SHARDS]
            if {path.name for path in args.directory.iterdir()} != set(directories):
                raise ValueError("Missing or unexpected Edge shard artifacts")
            tracked = git(
                "ls-files", "-z", "--", f"{EDGE.as_posix()}/test/*.test.ts",
                f"{EDGE.as_posix()}/test/*.test.mjs",
            )
            expected = {
                Path(path).relative_to(EDGE).as_posix()
                for path in tracked.decode("utf-8").split("\0")[:-1]
            }
            reports = [
                read_json(args.directory / directory / "manifest.json")
                for directory in directories
            ]
            verify_reports(reports, expected, candidate)
    except (KeyError, OSError, TypeError, ValueError) as error:
        print(error, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
