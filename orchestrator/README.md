# A2A Orchestrator Pattern - Hub and Spoke

This package runs the same three-role workflow (research -> analysis -> writing)
but with a central orchestrator hub instead of peer-to-peer handoffs.

Flow:

client -> hub -> researcher worker
client <- hub <- researcher worker
client -> hub -> analyst worker
client <- hub <- analyst worker
client -> hub -> writer worker
client <- hub <- writer worker

## Setup

Install dependencies once from the swarm package:

```bash
pip install -r swarm/requirements.txt
export ANTHROPIC_API_KEY=sk-ant-...
```

## Run

Terminal 1 - start workers:

```bash
./orchestrator/run_workers.sh
```

Terminal 2 - run the hub:

```bash
python -m orchestrator.hub "Acme Corp, a mid-size industrial robotics manufacturer"
```

## Files

- `orchestrator/hub.py`: central coordinator that discovers workers and dispatches each stage
- `orchestrator/server.py`: worker A2A server factory
- `orchestrator/researcher.py`: research worker
- `orchestrator/analyst.py`: analysis worker
- `orchestrator/writer.py`: writer worker
- `orchestrator/brain.py`: shared Anthropic wrapper
- `orchestrator/run_workers.sh`: starts worker servers and waits for readiness
