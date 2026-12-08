from fastapi.testclient import TestClient

from app.main import app

client = TestClient(app)


def test_health():
    body = client.get("/health").json()
    assert body["status"] == "ok"
    assert body["cities"] > 0


def test_city_lookup():
    assert client.get("/cities/hanoi").json()["country"] == "VN"
    assert client.get("/cities/atlantis").status_code == 404
