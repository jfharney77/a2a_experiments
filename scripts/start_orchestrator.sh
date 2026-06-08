#!/usr/bin/env bash
# Start all three orchestrator workers (ports 9101–9103) and wait until their cards are reachable.
# Implementation per agent is controlled by .env:
#   RESEARCHER_IMPL=a2a|langgraph
#   ANALYST_IMPL=a2a|langgraph
#   WRITER_IMPL=a2a|langgraph
# In another terminal, run:  ./scripts/run_orchestrator.sh "Your company or topic"
set -euo pipefail
cd "$(dirname "$0")/.."
[ -f .env ] && { set -a; source .env; set +a; }

if [ ! -d .venv ]; then
  echo "creating venv and installing dependencies..."
  uv venv .venv
  uv pip install -r requirements.txt --python .venv/bin/python
fi
source .venv/bin/activate
export PYTHONPATH="${PWD}:${PYTHONPATH:-}"

if [ -z "${ANTHROPIC_API_KEY:-}" ]; then
  echo "ANTHROPIC_API_KEY is not set. Add it to .env or export it first."
  exit 1
fi

resolve_module() {
  local pkg="$1" role="$2" impl="$3"
  case "$impl" in
    a2a)       echo "${pkg}.agentic_mesh.${role}.a2a.${role}" ;;
    langgraph)  echo "${pkg}.agentic_mesh.${role}.langgraph.${role}" ;;
    *) echo "Unknown impl '${impl}' for ${role} -- use 'a2a' or 'langgraph'" >&2; exit 1 ;;
  esac
}

RESEARCHER_MOD=$(resolve_module orchestrator researcher "${RESEARCHER_IMPL:-a2a}")
ANALYST_MOD=$(resolve_module    orchestrator analyst    "${ANALYST_IMPL:-a2a}")
WRITER_MOD=$(resolve_module     orchestrator writer     "${WRITER_IMPL:-a2a}")

echo "starting orchestrator workers:"
echo "  researcher -> ${RESEARCHER_MOD}"
echo "  analyst    -> ${ANALYST_MOD}"
echo "  writer     -> ${WRITER_MOD}"

pids=()
cleanup() { echo; echo "stopping orchestrator workers..."; kill "${pids[@]}" 2>/dev/null || true; }
trap cleanup EXIT INT TERM

python -m "$RESEARCHER_MOD" & pids+=($!)
python -m "$ANALYST_MOD"    & pids+=($!)
python -m "$WRITER_MOD"     & pids+=($!)

echo "waiting for orchestrator workers to come online..."
for i in $(seq 1 20); do
  up=0
  for p in 9101 9102 9103; do
    curl -s -o /dev/null "http://127.0.0.1:$p/.well-known/agent-card.json" && up=$((up+1)) || true
  done
  if [ "$up" -eq 3 ]; then
    echo "all 3 orchestrator workers up (ports 9101–9103)"
    echo "run the pipeline:  ./scripts/run_orchestrator.sh \"Acme Corp\""
    break
  fi
  sleep 1
done

wait
