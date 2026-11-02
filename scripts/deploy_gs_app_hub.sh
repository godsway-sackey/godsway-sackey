#!/usr/bin/env bash
# Publish the previously built and verified eight-app Pages bundle.
# Does not create the Pages project or change DNS/Access configuration.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
python3 scripts/deploy_gs_app_hub.py verify
python3 scripts/deploy_gs_app_hub.py deploy --skip-build
