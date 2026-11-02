#!/usr/bin/env bash
# Safely import reviewed HealthOS backend PR #2 into the authoritative local GS
# workspace. Does not stage/commit/push/delete/deploy/apply D1 migrations.
set -euo pipefail
umask 077

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OTHER="$(cd "$ROOT/.." && pwd)/gs-app-platform"
BASE="refs/remotes/origin/fix/firebase-shared-auth-geesackey-2"
FEATURE="refs/remotes/origin/feat/healthos-admin-control-plane-contract"
TARGET="git@github.com:godsway-sackey/godsway-sackey.git"
cd "$ROOT"

[[ "$(git rev-parse --show-toplevel)" == "$ROOT" ]] || {
  echo "Wrong Git working tree" >&2; exit 2;
}
[[ "$(git remote get-url origin)" == "$TARGET" ]] || {
  echo "Unexpected origin; stop and inspect remotes" >&2; exit 2;
}
[[ -d "$OTHER/.git" ]] || {
  echo "Second Git clone not found at $OTHER" >&2; exit 2;
}
grep -Eq '^/ideas/$' .gitignore || {
  echo "Add /ideas/ to .gitignore before continuing" >&2; exit 2;
}
if [[ -e ideas/new ]] && ! git check-ignore -q ideas/new; then
  echo "ideas/ is not ignored; abort" >&2; exit 2;
fi

BACKUP="${GS_MIGRATION_BACKUP:-$HOME/.gs-workspace-migration/$(date +%Y%m%d-%H%M%S)}"
mkdir -p "$BACKUP"/{original,incoming}
chmod 700 "$BACKUP"
cp .gitignore "$BACKUP/original/gitignore"
git status --short > "$BACKUP/original/main-status.txt"
git -C "$OTHER" status --short > "$BACKUP/original/second-clone-status.txt"
git -C "$OTHER" diff --cached --binary > "$BACKUP/original/second-clone-staged.patch"
if [[ -d contracts ]]; then cp -R contracts "$BACKUP/original/contracts-local"; fi

echo "Fetching reviewed HealthOS control-plane branch (without checkout)..."
git -C "$OTHER" fetch --no-tags origin \
  '+refs/heads/fix/firebase-shared-auth-geesackey-2:refs/remotes/origin/fix/firebase-shared-auth-geesackey-2' \
  '+refs/heads/feat/healthos-admin-control-plane-contract:refs/remotes/origin/feat/healthos-admin-control-plane-contract'
echo "Saving the second repository's committed refs in a local bundle..."
git -C "$OTHER" bundle create "$BACKUP/gs-app-platform-committed-refs.bundle" --all >/dev/null

TEMP="$(mktemp -d "${TMPDIR:-/tmp/}gs-source-merge.XXXXXXXX")"
trap 'rm -rf "$TEMP"' EXIT
mkdir -p "$TEMP/incoming" "$TEMP/merged"

NEW_FILES=(
  ".github/workflows/healthos-admin-api.yml"
  "contracts/HEALTHOS_ADMIN_CONTROL_PLANE_V1.md"
  "scripts/audit_healthos_authority.py"
  "scripts/test_audit_healthos_authority.py"
  "services/gs-api/HEALTHOS_ADMIN_INTEGRATION.md"
  "services/gs-api/migrations/0002_healthos_admin.sql"
  "services/gs-api/src/healthos_admin.ts"
  "services/gs-api/test/healthos.test.mjs"
)
MODIFIED_FILES=(
  "services/gs-api/src/app.ts"
  "services/gs-api/src/cors.ts"
)
errors=0
for rel in "${NEW_FILES[@]}"; do
  mkdir -p "$TEMP/incoming/$(dirname "$rel")"
  git -C "$OTHER" show "$FEATURE:$rel" > "$TEMP/incoming/$rel"
  if [[ -e "$ROOT/$rel" ]] && ! cmp -s "$ROOT/$rel" "$TEMP/incoming/$rel"; then
    mkdir -p "$BACKUP/incoming/$(dirname "$rel")"
    cp "$TEMP/incoming/$rel" "$BACKUP/incoming/$rel"
    if [[ "$rel" == "contracts/HEALTHOS_ADMIN_CONTROL_PLANE_V1.md" ]]; then
      printf 'CONTRACT DIFF: preserving local; newer incoming saved for review: %s\n' "$rel"
    else
      printf 'CONFLICT (not overwriting): %s\n' "$rel"
      errors=$((errors+1))
    fi
  fi
done
for rel in "${MODIFIED_FILES[@]}"; do
  if [[ ! -f "$ROOT/$rel" ]]; then
    printf 'MISSING CURRENT SOURCE: %s\n' "$rel"
    errors=$((errors+1))
    continue
  fi
  mkdir -p "$TEMP/merged/$(dirname "$rel")" "$TEMP/base/$(dirname "$rel")"
  git -C "$OTHER" show "$BASE:$rel" > "$TEMP/base/$rel"
  git -C "$OTHER" show "$FEATURE:$rel" > "$TEMP/incoming/$rel"
  if ! git merge-file -p "$ROOT/$rel" "$TEMP/base/$rel" "$TEMP/incoming/$rel" > "$TEMP/merged/$rel"; then
    mkdir -p "$BACKUP/incoming/$(dirname "$rel")"
    cp "$TEMP/merged/$rel" "$BACKUP/incoming/$rel.conflict"
    printf 'THREE-WAY MERGE CONFLICT: %s\n' "$rel"
    errors=$((errors+1))
  fi
done
if (( errors )); then
  echo "Stopped without modifying application/backend source: $errors reconciliation issue(s)."
  echo "Incoming versions/conflicts: $BACKUP/incoming"
  exit 3
fi

echo "Importing ONLY reviewed HealthOS backend files (not apps or ideas)..."
for rel in "${MODIFIED_FILES[@]}"; do
  mkdir -p "$BACKUP/original/$(dirname "$rel")"
  cp "$ROOT/$rel" "$BACKUP/original/$rel"
  cp "$TEMP/merged/$rel" "$ROOT/$rel"
done
for rel in "${NEW_FILES[@]}"; do
  mkdir -p "$ROOT/$(dirname "$rel")"
  if [[ ! -e "$ROOT/$rel" ]]; then cp "$TEMP/incoming/$rel" "$ROOT/$rel"; fi
done

echo "Backend source integration completed; no Git stage/commit/push performed."
echo "Source backup (outside repo): $BACKUP"
echo "Local-only ideas preserved at: $ROOT/ideas"
echo "Pending Git source paths:"
git status --short | sed -n '1,75p'
echo
echo "NEXT: review changes, run backend tests and app/site builds, inspect secret risks."
echo "Do NOT delete the second repository, deploy the Worker or apply remote D1 migrations yet."
