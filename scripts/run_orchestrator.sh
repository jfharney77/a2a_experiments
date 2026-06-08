#!/usr/bin/env bash
# Run the hub-and-spoke orchestrator pipeline against a topic.
# Workers must already be running (start_orchestrator.sh in another terminal).
#
# Usage:  ./scripts/run_orchestrator.sh "Acme Corp, a mid-size industrial robotics manufacturer"
set -euo pipefail
cd "$(dirname "$0")/.."
[ -f .env ] && { set -a; source .env; set +a; }

if [ ! -d .venv ]; then
  echo "venv not found — run ./scripts/start_orchestrator.sh first to create it."
  exit 1
fi
source .venv/bin/activate
export PYTHONPATH="${PWD}:${PYTHONPATH:-}"

TOPIC="${*:-Acme Corp, a mid-size industrial robotics manufacturer}"
python -m orchestrator.hub "$TOPIC"
