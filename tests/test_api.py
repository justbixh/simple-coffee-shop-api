"""Tests run against the real MySQL from docker-compose. Start it first: docker compose up -d"""
import pytest
from fastapi.testclient import TestClient

from app.main import app

LATTE = {"name": "Test Latte", "category": "coffee", "price": "4.80", "available": True}


@pytest.fixture
def client():
    with TestClient(app) as c:  # the `with` runs startup (opens the DB pool)
        yield c


def test_health(client):
    r = client.get("/health")
    assert r.status_code == 200
    assert len(r.headers["X-Request-ID"]) == 8


def test_create_read_update_delete(client):
    created = client.post("/menu", json=LATTE)
    assert created.status_code == 201
    item = created.json()
    assert item["price"] == "4.80" and item["available"] is True
    url = f"/menu/{item['id']}"

    assert client.get(url).json()["name"] == "Test Latte"
    # Saving identical values twice must not 404 (see FOUND_ROWS in db.py).
    assert client.put(url, json=LATTE).status_code == 200
    assert client.put(url, json={**LATTE, "available": False}).json()["available"] is False

    assert client.delete(url).status_code == 204
    assert client.get(url).status_code == 404
    assert client.delete(url).status_code == 404


def test_filter_by_category(client):
    items = client.get("/menu", params={"category": "tea"}).json()
    assert items and all(i["category"] == "tea" for i in items)


@pytest.mark.parametrize("bad", [{**LATTE, "price": "-1"}, {**LATTE, "category": "juice"}, {"name": "x"}])
def test_bad_input_is_rejected(client, bad):
    assert client.post("/menu", json=bad).status_code == 422
