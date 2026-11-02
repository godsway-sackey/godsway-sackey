#!/usr/bin/env bash
# Rebuild a single app from current source without publishing tracked artifacts.
# Usage: bash scripts/preview_app.sh church|store|qualicode|extract|emr|wealth [build|serve]
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_KEY="${1:-}"
MODE="${2:-serve}"
case "$APP_KEY" in
  church|openchurch) SOURCE="apps/church"; NAME="church";;
  store|openshop) SOURCE="apps/store"; NAME="store";;
  qualicode|openqual) SOURCE="apps/qualicode"; NAME="qualicode";;
  extract|openextract) SOURCE="apps/extract"; NAME="extract";;
  emr|openhealth|emra) SOURCE="apps/emr"; NAME="emr";;
  wealth|pension|susu) SOURCE="apps/wealth"; NAME="wealth";;
  *) echo "Usage: bash scripts/preview_app.sh church|store|qualicode|extract|emr|wealth [build|serve]" >&2
     exit 2;;
esac
if [[ "$MODE" != "build" && "$MODE" != "serve" ]]; then
  echo "Second argument must be build or serve." >&2
  exit 2
fi
command -v flutter >/dev/null || { echo "Flutter SDK missing on PATH" >&2; exit 1; }
test -f "$ROOT/$SOURCE/pubspec.yaml" || { echo "Missing $SOURCE/pubspec.yaml" >&2; exit 1; }
PREVIEW="$ROOT/.local-preview/$NAME"
cd "$ROOT/$SOURCE"
flutter pub get
flutter analyze
flutter test
flutter build web --release --base-href /
mkdir -p "$ROOT/.local-preview"
rm -rf "$PREVIEW"
mkdir -p "$PREVIEW"
cp -R build/web/. "$PREVIEW/"

if [[ "$MODE" == "serve" ]]; then
  echo "Serving $NAME preview on http://localhost:8080..."
  python3 -m http.server 8080 --directory "$PREVIEW"
else
  echo "Built preview for $NAME in $PREVIEW"
fi
