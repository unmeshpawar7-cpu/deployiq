# DeployIQ AI service

Python/FastAPI service for triage, retrieval and investigation agents. It proposes actions and
returns them to the core API; it holds no write credentials and never executes an action.

Sprint 1 ships only a liveness endpoint so CI can prove the toolchain works. See
[the architecture](../../docs/architecture.md) for what this service becomes.

```bash
python -m venv .venv && . .venv/bin/activate
pip install -e ".[dev]"
ruff check . && ruff format --check .
pytest
uvicorn deployiq_ai.main:app --port 8000
```
