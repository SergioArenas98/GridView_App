"""Plan CI lanes and validate the required Full CI result."""

import argparse
import json
import os
import re
import subprocess
import sys
from pathlib import Path


LANES = (
    "flutter-static", "flutter-tests", "android", "golden-freshness",
    "edge-api", "proxy", "secret-scan",
)
FULL_LANES = frozenset(LANES)
FLUTTER_LANES = frozenset(("flutter-static", "flutter-tests", "golden-freshness"))
PROSE_FILES = frozenset((
    "README.md", "docs/testing/README.md", "docs/testing/GridView_Testing_CI_Audit.md",
    "docs/testing/GridView_CI_Phase_2.md",
))
SHA = re.compile(r"[0-9a-f]{40}")


def git(*args):
    return subprocess.check_output(["git", *args])


def ensure_clean(*paths):
    changes = git("status", "--porcelain=v1", "--untracked-files=all", "--", *paths)
    if changes:
        raise ValueError(f"Unexpected repository changes:\n{changes.decode('utf-8', 'replace')}")


def checked_sha(value):
    if not isinstance(value, str) or not SHA.fullmatch(value) or value == "0" * 40:
        raise ValueError("Missing or invalid commit SHA")
    return value


def candidate_changes(event_name, event, candidate):
    if event_name == "pull_request":
        pr = event["pull_request"]
        base = checked_sha(pr["base"]["sha"])
        head = checked_sha(pr["head"]["sha"])
        parents = git("rev-list", "--parents", "-n", "1", candidate).decode().split()
        if parents != [candidate, base, head]:
            raise ValueError("Checkout does not match the event's PR merge parent pair")
    elif event_name == "push":
        if event["forced"] or checked_sha(event["after"]) != candidate:
            raise ValueError("Forced push or candidate differs from the event's after SHA")
        base = checked_sha(event["before"])
        git("merge-base", "--is-ancestor", base, candidate)
    else:
        raise ValueError(f"No selective policy for {event_name}")
    # Treat a rename as deletion plus addition so both paths must be covered.
    changed = git("diff", "--name-only", "--no-renames", "-z", base, candidate, "--")
    return changed.decode("utf-8").split("\0")[:-1]


def lanes_for_path(path):
    if path in PROSE_FILES:
        return frozenset()
    if path.startswith(("lib/", "test/", "assets/fonts/", "assets/branding/", "drift_schemas/")):
        return FLUTTER_LANES
    if path.startswith("android/"):
        return FLUTTER_LANES | {"android"}
    if path.startswith("services/jolpica-proxy/"):
        return {"edge-api", "proxy"}
    if path.startswith((
        "services/edge-api/src/cache/", "services/edge-api/src/logging/",
        "services/edge-api/test/cache/", "services/edge-api/test/logging/",
    )):
        return {"edge-api"}
    # Contracts, shared fixtures, release/operation scripts, configuration,
    # workflow changes and new or unclassified paths all route to Full.
    return FULL_LANES


def select_lanes(paths):
    if not paths:
        return FULL_LANES
    selected = {"secret-scan"}
    for path in paths:
        selected.update(lanes_for_path(path))
    return frozenset(selected)


def make_plan(event_name, event, candidate, *, allow_draft_fast=False):
    try:
        suggested = select_lanes(candidate_changes(event_name, event, candidate))
    except (KeyError, TypeError, ValueError, subprocess.CalledProcessError) as error:
        print(f"Change detection fell back to Full CI: {error}", file=sys.stderr)
        suggested = FULL_LANES
    pr = event.get("pull_request")
    is_draft = event_name == "pull_request" and isinstance(pr, dict) and pr.get("draft") is True
    fast = allow_draft_fast and is_draft and suggested != FULL_LANES
    return ("fast", suggested, suggested) if fast else ("full", FULL_LANES, suggested)


def require_full(needs, candidate):
    expected = {"plan", *FULL_LANES}
    if set(needs) != expected:
        raise ValueError(f"Full CI dependencies differ: {sorted(set(needs) ^ expected)}")
    failed = [name for name in sorted(expected) if needs[name]["result"] != "success"]
    if failed:
        raise ValueError(f"Full CI requires successful jobs: {', '.join(failed)}")
    outputs = needs["plan"]["outputs"]
    if outputs.get("mode") != "full" or outputs.get("candidate") != checked_sha(candidate):
        raise ValueError("Full CI evidence must be for the current candidate SHA")
    if any(outputs.get(lane) != "true" for lane in LANES):
        raise ValueError("Full CI requires every lane")
    return checked_sha(outputs.get("tree"))


def write_plan(allow_draft_fast):
    candidate = checked_sha(os.environ["GITHUB_SHA"])
    if git("rev-parse", "HEAD").decode().strip() != candidate:
        raise ValueError("Planner checkout does not match GITHUB_SHA")
    tree = checked_sha(git("rev-parse", "HEAD^{tree}").decode().strip())
    try:
        event = json.loads(Path(os.environ["GITHUB_EVENT_PATH"]).read_text(encoding="utf-8"))
        if not isinstance(event, dict):
            raise ValueError("The event payload must be an object")
        mode, lanes, suggested = make_plan(
            os.environ["GITHUB_EVENT_NAME"], event, candidate, allow_draft_fast=allow_draft_fast
        )
    except (KeyError, OSError, ValueError) as error:
        print(f"Cannot read event payload; using Full CI: {error}", file=sys.stderr)
        mode, lanes, suggested = "full", FULL_LANES, FULL_LANES
    print(f"Candidate {candidate}, tree {tree}, mode {mode}")
    print(f"Lanes for these paths: {', '.join(sorted(suggested))}")
    with open(os.environ["GITHUB_OUTPUT"], "a", encoding="utf-8") as output:
        print(f"mode={mode}\ncandidate={candidate}\ntree={tree}", file=output)
        for lane in LANES:
            print(f"{lane}={'true' if lane in lanes else 'false'}", file=output)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    plan = commands.add_parser("plan")
    plan.add_argument("--allow-draft-fast", action="store_true")
    commands.add_parser("require-full")
    clean = commands.add_parser("clean")
    clean.add_argument("paths", nargs="*")
    args = parser.parse_args()
    try:
        if args.command == "plan":
            write_plan(args.allow_draft_fast)
        elif args.command == "clean":
            ensure_clean(*args.paths)
        else:
            candidate = os.environ["GITHUB_SHA"]
            tree = require_full(json.loads(os.environ["CI_NEEDS"]), candidate)
            checkout = git("rev-parse", "HEAD", "HEAD^{tree}").decode().splitlines()
            if checkout != [candidate, tree]:
                raise ValueError("Full CI checkout differs from the planned candidate")
            print(f"Full CI jobs passed for {candidate} (tree {tree})")
    except (KeyError, TypeError, ValueError, subprocess.CalledProcessError) as error:
        print(error, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
