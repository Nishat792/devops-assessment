
from fastapi.testclient import TestClient

from app.main import app

client = TestClient(app)


# Test 1: Home endpoint
def test_home_endpoint():
    response = client.get("/")

    assert response.status_code == 200

    data = response.json()

    assert data["message"] == "Hello from DevOps Task!"
    assert data["status"] == "running"
    assert data["application"] == "DevOps Assessment API"
    assert data["version"] == "1.0.0"


# Test 2: Health endpoint
def test_health_endpoint():
    response = client.get("/health")

    assert response.status_code == 200

    data = response.json()

    assert data["status"] == "healthy"


# Test 3: Metrics endpoint
def test_metrics_endpoint():
    response = client.get("/metrics")

    assert response.status_code == 200

    assert "app_requests_total" in response.text
    assert "app_errors_total" in response.text
    assert "app_request_latency_seconds" in response.text
