# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Setup

```bash
pip install -r requirements.txt       # pinned — see SDK note below
export ANTHROPIC_API_KEY=sk-ant-...
export SWARM_MODEL=claude-sonnet-4-5-20250929   # optional override (default in brain.py)
```

## Running

All launch scripts live in `scripts/` and must be run from the project root (they `cd` there automatically).

**Swarm (peer-to-peer, ports 9001–9003)**
```bash
# Terminal 1 — start agents (blocks, Ctrl-C to stop)
./scripts/start_swarm.sh

# Terminal 2 — run the pipeline
./scripts/run_swarm.sh "Acme Corp, a mid-size industrial robotics manufacturer"
```

**Orchestrator (hub-and-spoke, ports 9101–9103)**
```bash
# Terminal 1 — start workers (blocks, Ctrl-C to stop)
./scripts/start_orchestrator.sh

# Terminal 2 — run the pipeline
./scripts/run_orchestrator.sh "Acme Corp, a mid-size industrial robotics manufacturer"
```

The `start_*.sh` scripts wait up to 20 seconds for all agent cards to become reachable, then idle until Ctrl-C (which kills all background agent processes cleanly).

## Architecture

### Shared plumbing (identical in both packages)

Every agent is built from two shared modules:

- **`brain.py`** — `think(system_prompt, user_text) -> str`: single synchronous Anthropic call. Model is read from `SWARM_MODEL` env var; client is lazily initialized and reused.
- **`server.py`** — `run_agent(...)`: factory that constructs an `AgentCard`, wraps `think()` in a `RoleExecutor(AgentExecutor)`, wires it into `DefaultRequestHandler + InMemoryTaskStore`, and calls `uvicorn.run()`.

Each role file (`researcher.py`, `analyst.py`, `writer.py`) defines:
- `SKILL`: an `AgentSkill` with an `id` string (e.g. `"research"`) that clients validate against
- `SYSTEM_PROMPT`: the role's LLM instructions
- `__main__` block that calls `run_agent()` with those values

Running `python -m <package>.<role>` starts that agent's HTTP server.

### What each running agent exposes

- `GET /.well-known/agent-card.json` — the agent's public contract (name, skills, capabilities, endpoint URL)
- `POST /` — JSON-RPC 2.0 `message/send` endpoint

### Client-side A2A flow (same in both swarm.py and hub.py)

```
1. DISCOVER  — A2ACardResolver.get_agent_card() fetches the card over HTTP
2. INSPECT   — validate card.skills contains the expected skill id
3. SEND      — A2AClient.send_message() dispatches work, yields Message or (Task, update) events
```

Result extraction from `send_message` events: check `isinstance(event, Message)` first; fall through to `task.artifacts` for task-based responses.

### Swarm vs. Orchestrator distinction

| | Swarm (`swarm/`) | Orchestrator (`orchestrator/`) |
|---|---|---|
| Ports | 9001, 9002, 9003 | 9101, 9102, 9103 |
| Entry point | `swarm.swarm` | `orchestrator.hub` |
| Topology | Hardcoded in `PEERS` dict; client chains calls sequentially | Hardcoded in `WORKERS` dict; hub dispatches each stage |
| Conceptual difference | Client is a dumb driver; peers are autonomous | Hub is explicitly the orchestrator; workers are spokes |

The code is structurally identical — the distinction is architectural intent.

### Root-level agent files

`brain.py`, `server.py`, `researcher.py`, `analyst.py`, `writer.py`, and `run_agents.sh` at the project root expect an `agents/` package (`python -m agents.researcher`). That package directory does not currently exist. Use the `swarm/` package instead, or create `agents/__init__.py` and move these files there.

## SDK version note

Pinned to **`a2a-sdk==0.3.7`**. The 1.x line is a protobuf-based rewrite — types come from `a2a_pb2` instead of Pydantic, and the import paths change. Do not bump the major version without expecting significant porting work.
