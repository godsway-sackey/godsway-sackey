#!/usr/bin/env bash
# Read-only source-of-truth audit for the GS monorepo migration.
# Never moves, deletes, commits, copies, deploys, or prints secrets.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
echo "==== Target working directory ===="
printf "Path: %s\n" "$ROOT"
printf "Git root: "; git rev-parse --show-toplevel
printf "Branch: "; git branch --show-current
git remote -v | sed -n "1,8p"
echo "==== Local modifications (do not overwrite) ===="
git status --short | sed -n "1,100p"
echo "==== Canonical source directories: present / currently ignored? ===="
for d in apps packages services cloudflare contracts functions scripts website profile docs; do
  if [[ -d "$d" ]]; then
    printf "%-16s present " "$d"
    if git check-ignore -q "$d" 2>/dev/null; then echo "WHOLE DIRECTORY IGNORED"; else echo "not ignored as a whole"; fi
  else printf "%-16s absent\n" "$d"; fi
done
echo "==== Common source entries: tracked / excluded? ===="
for p in apps/HealthOS/pubspec.yaml apps/myHealth/pubspec.yaml apps/church/pubspec.yaml packages/gs_ui/pubspec.yaml services/gs-api/wrangler.toml scripts/deploy_gs_app_hub.py AGENTS.md GEMINI.md; do
  if [[ -e "$p" ]]; then
    if git ls-files --error-unmatch "$p" >/dev/null 2>&1; then state=TRACKED;
    elif git check-ignore -q "$p" 2>/dev/null; then state=IGNORED;
    else state=UNTRACKED; fi
    printf "%-58s %s\n" "$p" "$state"
  fi
done
echo "==== Cloudflare/Functions/Services/Contracts inventories (file paths only) ===="
for d in cloudflare functions services contracts; do
  [[ -d "$d" ]] || continue
  echo "-- $d --"
  find "$d" -maxdepth 3 \( -name node_modules -o -name .wrangler -o -name build -o -name dist \) -prune -o -type f -print | sort | sed -n "1,45p"
done
echo "==== Backend and deployment configuration locations ===="
find . -maxdepth 6 \( -name .git -o -name node_modules -o -name .dart_tool -o -name build -o -name dist -o -name dist-gs-apps \) -prune -o -type f \( -name wrangler.toml -o -name wrangler.json -o -name wrangler.jsonc -o -name firebase.json -o -name apps.json -o -name _routes.json \) -print | sort
echo "==== Separate gs-app-platform clone (if present) ===="
OTHER="$(cd "$ROOT/.." && pwd)/gs-app-platform"
if [[ -d "$OTHER/.git" ]]; then
  printf "Found: %s\n" "$OTHER"
  git -C "$OTHER" remote -v | sed -n "1,5p"
  git -C "$OTHER" status --short | sed -n "1,80p"
  echo "Do not delete this folder until all its work and branches are reconciled."
else echo "No sibling git clone detected (or it is a linked worktree)."; fi
echo "==== Audit complete: no source or data changed ===="
