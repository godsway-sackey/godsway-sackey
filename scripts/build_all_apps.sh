#!/usr/bin/env bash
# DEPRECATED: Multi-project deployment is retired.
# Canonical tool: bash scripts/build_gs_app_hub.sh
set -euo pipefail
echo "NOTE: build_all_apps.sh is deprecated. Invoking canonical build: scripts/build_gs_app_hub.sh"
exec "$(dirname "${BASH_SOURCE[0]}")/build_gs_app_hub.sh" "$@"
