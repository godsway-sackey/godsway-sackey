#!/usr/bin/env python3
"""Read-only comparison of old GS clone with the canonical local source tree.

Purpose: determine whether it is safe to retire the second clone after syncing.
This script does not change, stage, commit, deploy or delete anything.
"""
from __future__ import annotations

from collections import Counter
from pathlib import Path
import argparse
import hashlib
import subprocess

ROOT = Path(__file__).resolve().parents[1]
OTHER = ROOT.parent / "gs-app-platform"


def tracked(repo: Path) -> list[str]:
    raw = subprocess.check_output(
        ["git", "-C", str(repo), "ls-files", "--cached", "-z"]
    )
    return sorted({x.decode("utf-8", errors="replace") for x in raw.split(b"\0") if x})


def digest(path: Path) -> bytes:
    h = hashlib.sha256()
    with path.open("rb") as fd:
        for chunk in iter(lambda: fd.read(1024 * 256), b""):
            h.update(chunk)
    return h.digest()


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--strict", action="store_true",
                        help="fail when app, package or backend source is missing")
    args = parser.parse_args()
    if not (ROOT / ".git").exists() or not (OTHER / ".git").exists():
        raise SystemExit("Cannot find the two expected local Git clones.")
    missing: list[str] = []
    different: list[str] = []
    same = 0
    for rel in tracked(OTHER):
        if rel.startswith("ideas/"):
            continue  # Local-only and never part of migration
        old = OTHER / rel
        new = ROOT / rel
        if not new.exists() and not new.is_symlink():
            missing.append(rel)
        elif old.is_file() and new.is_file():
            if old.stat().st_size == new.stat().st_size and digest(old) == digest(new):
                same += 1
            else:
                different.append(rel)
        else:
            different.append(rel)
    print("OLD CLONE VS CANONICAL GS SOURCE — READ-ONLY")
    print("Identical files:", same)
    print("Missing from canonical:", len(missing))
    print("Present but different:", len(different))
    for label, items in [("MISSING", missing), ("DIFFERENT", different)]:
        print(f"\n{label} by top-level directory:")
        counts = Counter(p.split("/", 1)[0] for p in items)
        for key, value in sorted(counts.items(), key=lambda x: (-x[1], x[0])):
            print(f"  {key:20} {value}")
        for rel in items[:60]:
            print(" ", rel)
        if len(items) > 60:
            print("  ...", len(items) - 60, "more filenames")
    print("\nFiles that differ are not necessarily stale: Gemini may have newer local code.")
    print("Review missing source files and source differences before deleting the old clone.")
    critical = tuple(("apps/", "packages/", "services/", "scripts/", "contracts/"))
    if args.strict and any(p.startswith(critical) for p in missing):
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
