"""Temporary sharding and equivalence tools for the hosted Phase 4 experiment."""
import argparse
import collections
import csv
import json
import statistics
import subprocess
from pathlib import Path

EDGE = "services/edge-api/"
PATTERNS = {
    "edge": (f"{EDGE}test/*.test.ts", f"{EDGE}test/*.test.mjs"),
    "flutter": ("test/*_test.dart",),
}
TIMINGS = Path("docs/testing/baseline-runtime-linux/timings.csv")


def tracked_files(suite):
    tracked = subprocess.check_output(["git", "ls-files", "-z", "--", *PATTERNS[suite]])
    return set(tracked.decode().split("\0")[:-1])


def partition(suite):
    files = tracked_files(suite)
    assert len(files) >= 2
    column = "after_file_span_ms" if suite == "edge" else "after_case_sum_ms"
    with TIMINGS.open(encoding="utf-8", newline="") as fp:
        weights = {
            row["path"]: max(1, int(row[column]))
            for row in csv.DictReader(fp)
            if row["suite"] == suite and row[column]
        }
    fallback = statistics.median(weights.values())
    bins = [[], []]
    totals = [0, 0]
    for path in sorted(files, key=lambda p: (-weights.get(p, fallback), p)):
        index = min(range(2), key=lambda k: (totals[k], len(bins[k]), k))
        bins[index].append(path)
        totals[index] += weights.get(path, fallback)
    assert all(bins) and sum(map(len, bins)) == len(files)
    return bins


def edge_report(path):
    report = json.loads(path.read_text(encoding="utf-8"))
    if report["success"] is not True:
        raise ValueError(f"{path}: unsuccessful report")
    files = set()
    cases = collections.Counter()
    for module in report["testResults"]:
        file = EDGE + Path(module["name"]).relative_to(Path.cwd() / EDGE).as_posix()
        if file in files or not module["assertionResults"]:
            raise ValueError(f"{path}: repeated or empty file {file}")
        files.add(file)
        for case in module["assertionResults"]:
            status = case["status"]
            if status not in {"passed", "pending", "skipped"}:
                raise ValueError(f"{path}: unsuccessful case {case['fullName']}")
            cases[file, case["fullName"], "skipped" if status == "pending" else status] += 1
    if not cases or sum(cases.values()) != report["numTotalTests"]:
        raise ValueError(f"{path}: case counts differ")
    return files, cases


def edge_pair(root, method):
    a, b = [edge_report(root / f"edge-{method}-{i}" / "edge.json") for i in (1, 2)]
    if not a[0] or not b[0] or a[0] & b[0] or a[0] | b[0] != tracked_files("edge"):
        raise ValueError(f"{method}: absent, overlapping or incomplete file assignments")
    if method == "weighted" and [a[0], b[0]] != list(map(set, partition("edge"))):
        raise ValueError("Weighted execution differs from the planned files")
    return a[1] + b[1]


def verify_edge(root):
    native = edge_pair(root, "shard")
    weighted = edge_pair(root, "weighted")
    if native != weighted:
        raise ValueError("Native and weighted case identities, outcomes or multiplicities differ")
    print(f"Native and weighted runs match across {len(tracked_files('edge'))} files and {sum(native.values())} cases")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    plan = commands.add_parser("plan")
    plan.add_argument("suite", choices=PATTERNS)
    plan.add_argument("shard", type=int, choices=(1, 2))
    verify = commands.add_parser("verify-edge")
    verify.add_argument("reports", type=Path)
    args = parser.parse_args()
    if args.command == "plan":
        for path in partition(args.suite)[args.shard - 1]:
            print(path.removeprefix(EDGE) if args.suite == "edge" else path)
    else:
        verify_edge(args.reports)


if __name__ == "__main__":
    main()
