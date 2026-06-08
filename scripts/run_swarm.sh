#!/usr/bin/env bash
# Run the peer-to-peer swarm pipeline against a topic.
# Agents must already be running (start_swarm.sh in another terminal).
#
# Usage:  ./scripts/run_swarm.sh "Acme Corp, a mid-size industrial robotics manufacturer"
set -euo pipefail
cd "$(dirname "$0")/.."
[ -f .env ] && { set -a; source .env; set +a; }

if [ ! -d .venv ]; then
  echo "venv not found — run ./scripts/start_swarm.sh first to create it."
  exit 1
fi
source .venv/bin/activate
export PYTHONPATH="${PWD}:${PYTHONPATH:-}"

TOPIC="${*:-Acme Corp, a mid-size industrial robotics manufacturer}"
python -m swarm.swarm "$TOPIC"
