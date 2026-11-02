#!/usr/bin/env bash
# Produce a single CURRENT-SOURCE review build; never publish to tracked production paths.
# Usage: bash scripts/build_selected_app.sh church|store|qualicode|extract|emr|wealth web|android
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP="${1:-}"
TARGET="${2:-}"
case "$APP" in
  church|openchurch) PROJECT="apps/church"; APP="church";;
  store|openshop) PROJECT="apps/store"; APP="store";;
  qualicode|openqual) PROJECT="apps/qualicode"; APP="qualicode";;
  extract|openextract) PROJECT="apps/extract"; APP="extract";;
  emr|openhealth|emra) PROJECT="apps/emr"; APP="emr";;
  wealth|pension|susu) PROJECT="apps/wealth"; APP="wealth";;
  *) echo "Usage: bash scripts/build_selected_app.sh church|store|qualicode|extract|emr|wealth web|android" >&2
     exit 2;;
esac
case "$TARGET" in web|android) ;; 
  *) echo "Target must be web or android (testing artifacts only)." >&2; exit 2;;
esac
command -v flutter >/dev/null 2>&1 || { echo "Flutter SDK not on PATH" >&2; exit 1; }
test -f "$ROOT/$PROJECT/pubspec.yaml" || { echo "Missing $PROJECT/pubspec.yaml" >&2; exit 1; }
if [[ "$TARGET" == "android" ]]; then
  test -d "$ROOT/$PROJECT/android" || { echo "Missing Android project for $APP" >&2; exit 1; }
fi

cd "$ROOT/$PROJECT"
echo "::group::Flutter package resolution"
flutter pub get
echo "::endgroup::"
echo "::group::Flutter static analysis"
flutter analyze
echo "::endgroup::"
echo "::group::Flutter unit/widget tests"
flutter test
echo "::endgroup::"

OUT="$ROOT/.local-preview/$APP/$TARGET"
mkdir -p "$ROOT/.local-preview/$APP"
rm -rf "$OUT"
mkdir -p "$OUT"
case "$TARGET" in
  web)
    flutter build web --release --base-href /
    cp -R build/web/. "$OUT/"
    ;;
  android)
    flutter build apk --debug
    cp build/app/outputs/flutter-apk/app-debug.apk "$OUT/$APP-debug.apk"
    ;;
esac

{
  echo "Godsway Sackey Development Preview"
  echo "App: $APP"
  echo "Target: $TARGET"
  echo "Source directory: $PROJECT"
  echo "Git revision: $(git -C "$ROOT" rev-parse HEAD)"
  echo "Generated (UTC): $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "Validation: Flutter pub get, analyze, test, and target compilation completed."
  echo "Publisher: Godsway Sackey (https://godsway-sackey.org)"
} > "$OUT/BUILD_INFO.txt"
echo "Preview artifact at: $OUT"
