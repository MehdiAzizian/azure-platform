"""Tests. They need a PostgreSQL in DATABASE_URL, plus: pip install pytest httpx2"""

import pytest
from fastapi.testclient import TestClient

from main import app


@pytest.fixture
def client():
    with TestClient(app, follow_redirects=False) as c:
        yield c


def test_healthz(client):
    assert client.get("/healthz").status_code == 200


def test_create_and_follow_link(client):
    created = client.post("/links", json={"url": "https://example.com/page"})
    assert created.status_code == 201
    response = client.get("/" + created.json()["code"])
    assert response.status_code == 307
    assert response.headers["location"] == "https://example.com/page"


def test_unknown_code(client):
    assert client.get("/missing").status_code == 404


def test_bad_url(client):
    assert client.post("/links", json={"url": "not-a-url"}).status_code == 422
