"""FastAPI entry point.

Sprint 1 exposes only liveness. Ingestion, retrieval and investigations arrive in Sprints 3 and 4
(see docs/sprints in the repository root).
"""

from fastapi import FastAPI

from deployiq_ai import __version__

app = FastAPI(title="DeployIQ AI service", version=__version__)


@app.get("/health/live")
def liveness() -> dict[str, str]:
    """Report that the process is up. Readiness checks come with real dependencies."""
    return {"status": "live"}
