from fastapi.testclient import TestClient

from deployiq_ai.main import app


def test_liveness_returns_200() -> None:
    client = TestClient(app)

    response = client.get("/health/live")

    assert response.status_code == 200
    assert response.json() == {"status": "live"}
