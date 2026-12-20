"""
tests/test_sprint2_smoke.py
───────────────────────────
Section 14 (Final Smoke & Security Checks):
Complements `tests/test_sprint2_protected.py` (which already covers 401 on all 37
protected Sprint 2 routes) by verifying:
  • Public / optional-auth endpoints work without a token and return expected envelopes.
  • Invalid/malformed Bearer tokens are rejected with 401 UNAUTHORIZED on key routes.
  • Key Sprint 2 endpoints never leak `password_hash` or `token_hash` in responses.
"""
from __future__ import annotations

import uuid

import pytest
from fastapi.testclient import TestClient

from main import app
from app.core.limiter import limiter
from app.db.session import Base, engine

client = TestClient(app, raise_server_exceptions=True)

PASSWORD = "ValidPassword123"
BAD_HEADERS = {"Authorization": "Bearer not-a-valid-jwt"}


@pytest.fixture(scope="module", autouse=True)
def prepared_db():
    previous = limiter.enabled
    limiter.enabled = False
    Base.metadata.create_all(bind=engine)
    yield
    limiter.enabled = previous


@pytest.fixture(scope="module")
def auth_headers() -> dict:
    identifier = f"smoke-{uuid.uuid4().hex[:8]}@example.com"
    r = client.post(
        "/api/auth/register",
        json={"full_name": "Smoke Tester", "identifier": identifier, "password": PASSWORD},
    )
    assert r.status_code == 201, r.text
    return {"Authorization": f"Bearer {r.json()['data']['access_token']}"}


def test_public_and_optional_auth_smoke():
    r_health = client.get("/api/health")
    assert r_health.status_code == 200
    assert r_health.json()["data"]["status"] == "ok"

    r_culture = client.get("/api/culture/home")
    assert r_culture.status_code == 200
    assert {"featured", "themes", "selected_reads"} <= set(r_culture.json()["data"].keys())

    r_stories = client.get("/api/culture/stories")
    assert r_stories.status_code == 200
    assert "meta" in r_stories.json()

    r_place_404 = client.get("/api/places/nonexistent-place-id")
    assert r_place_404.status_code == 404
    assert r_place_404.json()["error"]["code"] == "PLACE_NOT_FOUND"


@pytest.mark.parametrize(
    "method,path",
    [
        ("get", "/api/culture/saved"),
        ("post", "/api/culture/stories/some-id/save"),
        ("get", "/api/contributions/mine"),
        ("post", "/api/contributions"),
        ("get", "/api/users/me/profile"),
        ("get", "/api/saved"),
        ("get", "/api/users/settings"),
        ("patch", "/api/users/settings"),
        ("post", "/api/auth/change-password"),
    ],
)
def test_invalid_bearer_token_returns_401(method, path):
    r = getattr(client, method)(path, headers=BAD_HEADERS)
    assert r.status_code == 401
    assert r.json()["error"]["code"] == "UNAUTHORIZED"


def test_responses_do_not_leak_sensitive_fields(auth_headers):
    endpoints = [
        "/api/users/me",
        "/api/users/me/profile",
        "/api/users/settings",
        "/api/users/preferences",
        "/api/saved",
        "/api/contributions/mine",
        "/api/culture/saved",
        "/api/guides",
        "/api/community/posts",
    ]
    for path in endpoints:
        r = client.get(path, headers=auth_headers)
        assert r.status_code == 200, f"{path} returned {r.status_code}: {r.text}"
        body_text = r.text
        assert "password_hash" not in body_text
        assert "token_hash" not in body_text
