#!/usr/bin/env python3
"""Read-only preview of files newly eligible for a single GS source repository.

Run from the canonical repo: python3 scripts/preview_source_import.py
Never modifies, copies, stages, commits or reads the contents of files.
"""
from __future__ import annotations

from collections import Counter
from pathlib import Path
import os
import re
import subprocess

ROOT = Path(__file__).resolve().parents[1]
SUSPECT = re.compile(
    r"(^|[/._-])(secret|private|password|credential|service.?account|"
    r"patient|clinical.?export|apikey|api.?key|tokens?)([/._-]|$)",
    re.I,
)
EXPECTED = {
    "apps", "packages", "services", "cloudflare", "functions", "contracts",
    "scripts", "docs", "website", "profile", "ideas"
}
PRUNE = {".git", "node_modules", ".dart_tool", ".wrangler", "build", "dist",
         "dist-gs-apps", ".gradle", "Pods", "__pycache__", ".firebase"}


def git_bytes(*args: str) -> bytes:
    return subprocess.check_output(["git", "-C", str(ROOT), *args])


def main() -> None:
    git_root = Path(git_bytes("rev-parse", "--show-toplevel").decode().strip()).resolve()
    if git_root != ROOT.resolve():
        raise SystemExit("Unexpected Git root; refusing to audit this directory.")
    candidates = [
        name.decode("utf-8", errors="replace")
        for name in git_bytes("ls-files", "--others", "--exclude-standard", "-z").split(b"\x00")
        if name
    ]
    counts: Counter[str] = Counter()
    sizes: Counter[str] = Counter()
    large: list[tuple[int, str]] = []
    suspects: list[str] = []
    outside_links: list[str] = []
    errors: list[str] = []

    for name in candidates:
        p = ROOT / name
        group = name.split("/", 1)[0]
        counts[group] += 1
        try:
            if p.is_symlink():
                resolved = p.resolve()
                if not resolved.is_relative_to(ROOT.resolve()):
                    outside_links.append(name)
                continue
            if p.is_file():
                bytes_count = p.stat().st_size
                sizes[group] += bytes_count
                if bytes_count >= 5_000_000:
                    large.append((bytes_count, name))
        except OSError:
            errors.append(name)
        if SUSPECT.search(name):
            suspects.append(name)

    print("READ-ONLY SOURCE IMPORT PREVIEW")
    print("Git root:", ROOT)
    print("Newly trackable paths:", len(candidates))
    print("Newly trackable source groups (files / approximate size):")
    for group, count in sorted(counts.items(), key=lambda x: (-x[1], x[0])):
        print(f"  {group:22} {count:>6} files  {sizes[group]/1_000_000:>8.1f} MB")
    print("Large candidates (>= 5 MB; review before any staging):")
    for size, name in sorted(large, reverse=True)[:30]:
        print(f"  {size/1_000_000:.1f} MB  {name}")
    print("Paths whose names suggest sensitive data (review locally; contents never printed):")
    for name in suspects[:35]:
        print(" ", name)
    if len(suspects) > 35:
        print(f"  ... {len(suspects)-35} additional names not shown")
    print("Symlinks pointing outside this workspace:", len(outside_links))
    for name in outside_links[:20]:
        print(" ", name)
    for name in errors[:15]:
        print("Unreadable:", name)
    if counts.get("dist") or counts.get("dist-gs-apps") or counts.get("node_modules"):
        print("WARNING: generated output is not fully ignored")
    print("Expected source folders without any newly trackable files:",
          ", ".join(sorted(EXPECTED - set(counts))))
    print("IMPORTANT: no files added to Git. Manually review paths and ignore rules before staging.")


if __name__ == "__main__":
    main()
