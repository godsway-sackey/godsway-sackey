#!/usr/bin/env python3
"""Read-only branch inventory against fetched main; never merge, delete or fetch."""
import argparse
import json
import subprocess
import sys
from pathlib import Path


def git(repo, *args):
    return subprocess.check_output(
        ["git", "-C", str(repo), *args], text=True, stderr=subprocess.PIPE
    ).strip()


def compare(repo, base, ref):
    behind, ahead = map(int, git(repo, "rev-list", "--left-right", "--count",
                                f"{base}...{ref}").split())
    return {"ahead": ahead, "behind": behind,
            "state": "identical" if not ahead and not behind else
                     "contained" if not ahead else
                     "ahead" if not behind else "diverged"}


def inventory(repo, base="origin/main"):
    base_sha = git(repo, "rev-parse", "--verify", f"{base}^{{commit}}")
    head = git(repo, "rev-parse", "HEAD")
    rows = []
    # Full refs avoid the origin/HEAD -> origin alias appearing as a branch.
    refs = git(repo, "for-each-ref", "--format=%(refname)\t%(symref)",
               "refs/remotes/origin")
    for line in refs.splitlines():
        ref, _, symbolic = line.partition("\t")
        if symbolic:
            continue
        sha = git(repo, "rev-parse", ref)
        row = {"ref": ref.removeprefix("refs/remotes/"), "sha": sha,
               **compare(repo, base_sha, sha)}
        row["protected"] = row["ref"] == base or row["ref"].startswith("origin/safety/")
        rows.append(row)
    return {"base": base, "base_sha": base_sha, "head_sha": head,
            "current": compare(repo, base_sha, head), "branches": rows}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo", type=Path, default=Path(__file__).resolve().parents[1])
    parser.add_argument("--base", default="origin/main")
    parser.add_argument("--json", action="store_true")
    parser.add_argument("--require-current", action="store_true",
                        help="Exit 1 when HEAD lacks commits from the base.")
    args = parser.parse_args()
    try:
        data = inventory(args.repo, args.base)
    except subprocess.CalledProcessError as exc:
        print(exc.stderr.strip(), file=sys.stderr)
        return 2
    if args.json:
        print(json.dumps(data, indent=2))
    else:
        print(f"Base {data['base']} at {data['base_sha']}")
        current = data["current"]
        print(f"HEAD: {current['ahead']} ahead, {current['behind']} behind")
        print("Fetched refs only. Ancestry is not merge approval or semantic equivalence.")
        print("state\tahead\tbehind\tprotected\tbranch")
        for row in data["branches"]:
            print(f"{row['state']}\t{row['ahead']}\t{row['behind']}\t"
                  f"{row['protected']}\t{row['ref']}")
    if args.require_current and data["current"]["behind"]:
        print("STALE BASELINE: preserve work; start app changes from freshly fetched main "
              "or reconcile the reviewed candidate first. No files or refs changed.", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
