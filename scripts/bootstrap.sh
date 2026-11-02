#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if ! command -v flutter >/dev/null 2>&1; then
  echo "Flutter SDK is not installed/on PATH. Install Flutter first." >&2
  exit 1
fi
CHURCH_DIR="$ROOT/apps/church"
cd "$CHURCH_DIR"
flutter pub get
cd "$ROOT/packages/gs_ui" && flutter pub get
cd "$ROOT/packages/gs_brand" && flutter pub get
cd "$ROOT/packages/gs_admin" && flutter pub get
cd "$ROOT/packages/gs_app_contracts" && flutter pub get
cd "$CHURCH_DIR"
flutter analyze
flutter test
printf '\nGodsway Sackey Portfolio: Flutter environment bootstrapped successfully.\n'
