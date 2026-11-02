#!/usr/bin/env bash
# DEPRECATED: Multi-project deployment is retired.
# Canonical tool: bash scripts/deploy_gs_app_hub.sh
set -euo pipefail
echo "NOTE: deploy_cloudflare.sh is deprecated. Invoking canonical deployment: scripts/deploy_gs_app_hub.sh"
exec "$(dirname "${BASH_SOURCE[0]}")/deploy_gs_app_hub.sh" "$@"
