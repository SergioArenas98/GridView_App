"""Re-render the canonical corpus on a disposable Linux Actions checkout."""

import argparse
import os
import shutil
import subprocess
import sys
from pathlib import Path

from ci_gate import ensure_clean, git


def golden_paths():
    return {
        p for p in Path("test").rglob("*.png")
        if "goldens" in p.parts
    }


def discover_suites():
    matches = git("grep", "-l", "-z", "-w", "matchesGoldenFile", "--", "test/*.dart")
    suites = matches.decode("utf-8").split("\0")[:-1]
    if not suites or any(not path.endswith("_test.dart") for path in suites):
        raise ValueError("Golden assertions must be discoverable in executable test files")
    return suites


def verify_inventory(expected, actual):
    if not expected or expected != actual:
        missing = "\n".join(map(str, sorted(expected - actual)))
        extra = "\n".join(map(str, sorted(actual - expected)))
        raise ValueError(f"Golden inventory differs.\nMissing or orphaned:\n{missing}\nNew:\n{extra}")


def render():
    ensure_clean("test")
    suites = discover_suites()
    tracked = git("ls-files", "-z", "--", "test/*.png").decode("utf-8").split("\0")[:-1]
    expected = {Path(path) for path in tracked if "goldens" in Path(path).parts}
    verify_inventory(expected, golden_paths())
    before = set(Path("test").rglob("*.png")) - expected
    # Remove the old outputs so only paths actually touched by the test run
    # count towards corpus completeness. CI always starts from a clean checkout.
    for path in expected:
        if path.is_symlink() or not path.resolve().is_relative_to(Path("test").resolve()):
            raise ValueError(f"Unexpected golden path: {path}")
    for path in expected:
        path.unlink()
    subprocess.run(["flutter", "test", "--no-pub", "--update-goldens", *suites], check=True)
    actual = golden_paths()
    if not actual or (set(Path("test").rglob("*.png")) - actual) != before:
        raise ValueError("Golden render was empty or changed PNG paths outside golden directories")
    print(f"Rendered {len(actual)} baseline paths from {len(suites)} suites")
    return expected, actual


def verify(expected, actual):
    verify_inventory(expected, actual)
    ensure_clean("test")
    sample = min(actual)
    original = sample.read_bytes()
    try:
        sample.write_bytes(original + b"drift")
        try:
            ensure_clean("test")
        except ValueError:
            print(f"Freshness detected deliberate drift in {sample}")
        else:
            raise ValueError("Freshness accepted deliberately changed golden bytes")
    finally:
        sample.write_bytes(original)
    ensure_clean("test")


def export(actual, output):
    for path in sorted(actual):
        destination = output / path
        destination.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(path, destination)
    status = git("status", "--porcelain=v1", "--untracked-files=all", "--", "test")
    report = b"=== commit rendered ===\n" + git("rev-parse", "HEAD")
    report += b"\n=== changes to review (D = remove orphaned baseline) ===\n" + status
    (output / "canonical-goldens-report.txt").write_bytes(report)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--export", type=Path)
    args = parser.parse_args()
    if sys.platform != "linux" or os.environ.get("GITHUB_ACTIONS") != "true":
        parser.error("Use a disposable Linux Actions checkout")
    try:
        expected, actual = render()
        if args.export:
            export(actual, args.export)
        else:
            verify(expected, actual)
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        print(error, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
