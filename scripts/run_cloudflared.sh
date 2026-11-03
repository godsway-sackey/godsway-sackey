#!/usr/bin/env bash
# ==============================================================================
# Godsway Sackey Portfolio - Local Web Showcase & Tunnel Runner
# ==============================================================================
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PORT=8080

echo "=================================================="
echo " Godsway Sackey Applications - Local Host Runner"
echo " Repo Root: ${REPO_ROOT}"
echo " Port: ${PORT}"
echo "=================================================="

echo ""
echo ">>> Building and verifying public profile-first site..." 
python3 "${REPO_ROOT}/scripts/build_pages.py"
python3 "${REPO_ROOT}/scripts/verify_pages.py"
echo ">>> Starting local HTTP server on port ${PORT}..."
echo ">>> Serving directory: ${REPO_ROOT}/dist (generated; never raw site/ source)"
echo "    - Consultant Profile:    http://localhost:${PORT}/"
echo "    - Applications:         http://localhost:${PORT}/applications/"
echo "    - Church Intro:          http://localhost:${PORT}/church/"
echo "    - Store Intro:           http://localhost:${PORT}/store/"
echo "    - QualiCode Intro:       http://localhost:${PORT}/qualicode/"
echo "    - Extract Intro:         http://localhost:${PORT}/extract/"
echo "    - EMR Intro:             http://localhost:${PORT}/emr/"
echo "    - Principles:            http://localhost:${PORT}/manifesto/"
echo ""

cd "${REPO_ROOT}/dist"
python3 -m http.server ${PORT} &
SERVER_PID=$!

cleanup() {
  echo ""
  echo ">>> Shutting down local web server (PID: ${SERVER_PID})..."
  kill "${SERVER_PID}" 2>/dev/null || true
  exit 0
}
trap cleanup SIGINT SIGTERM EXIT

if command -v cloudflared &> /dev/null; then
  echo ">>> [OK] cloudflared CLI found: $(cloudflared --version)"
  if [ -f "${REPO_ROOT}/backend/cloudflare/config.yml" ]; then
    echo ">>> Running cloudflared tunnel using backend/cloudflare/config.yml..."
    cloudflared tunnel --config "${REPO_ROOT}/backend/cloudflare/config.yml" run
  elif [ -f "${REPO_ROOT}/backend/config.yml" ]; then
    echo ">>> Running cloudflared tunnel using backend/config.yml..."
    cloudflared tunnel --config "${REPO_ROOT}/backend/config.yml" run
  else
    echo ">>> [INFO] No backend/cloudflare/config.yml found. Using local server only."
    echo ">>> To tunnel, copy backend/cloudflare/config.yml.example to backend/cloudflare/config.yml."
    wait "${SERVER_PID}"
  fi
else
  echo ">>> [INFO] cloudflared not found. Running local-only mode."
  wait "${SERVER_PID}"
fi
