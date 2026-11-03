#!/usr/bin/env bash
# Build and verify the complete nine-app test hub, never the old app-per-project layout.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
python3 scripts/deploy_gs_app_hub.py build
python3 scripts/deploy_gs_app_hub.py verify
echo "All nine GS web apps staged and verified in dist-gs-apps/"
