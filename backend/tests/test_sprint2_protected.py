"""
tests/test_sprint2_protected.py
───────────────────────────────
Every new Sprint 2 endpoint that needs a Bearer token (D13) must answer 401
without one. Paths come from section 14.2 of the Sprint 2 guide.

Intentionally NOT in this list (optional auth, D13): GET /places/{id} and /culture/*
except GET /culture/saved.
Runs against whatever DATABASE_URL points to (use a throwaway SQLite file).
"""
from __future__ import annotations

import pytest
from fastapi.testclient import TestClient

from main import app
from app.core.limiter import limiter
from app.db.session import Base, engine

client = TestClient(app, raise_server_exceptions=True)

PROTECTED = [
    ("get", "/api/guides"),
    ("get", "/api/guides/some-id"),
    ("post", "/api/guide-requests"),
    ("get", "/api/guide-requests/mine"),
    ("post", "/api/guide-applications"),
    ("post", "/api/place-reports"),
    ("get", "/api/place-reports/mine"),
    ("get", "/api/community/stories"),
    ("get", "/api/community/posts"),
    ("post", "/api/community/posts"),
    ("get", "/api/community/posts/mine"),
    ("get", "/api/community/posts/some-id"),
    ("delete", "/api/community/posts/some-id"),
    ("post", "/api/community/posts/some-id/like"),
    ("delete", "/api/community/posts/some-id/like"),
    ("post", "/api/community/posts/some-id/bookmark"),
    ("delete", "/api/community/posts/some-id/bookmark"),
    ("get", "/api/community/posts/some-id/likes"),
    ("get", "/api/community/posts/some-id/comments"),
    ("post", "/api/community/posts/some-id/comments"),
    ("delete", "/api/community/comments/some-id"),
    ("post", "/api/culture/stories/some-id/save"),
    ("delete", "/api/culture/stories/some-id/save"),
    ("get", "/api/culture/saved"),
    ("post", "/api/contributions"),
    ("get", "/api/contributions/mine"),
    ("get", "/api/contributions/some-id"),
    ("patch", "/api/contributions/some-id"),
    ("get", "/api/users/me/profile"),
    ("patch", "/api/users/me"),
    ("put", "/api/users/me/avatar"),
    ("get", "/api/saved"),
    ("get", "/api/users/settings"),
    ("patch", "/api/users/settings"),
    ("get", "/api/users/preferences"),
    ("post", "/api/auth/change-password"),
    ("post", "/api/users/me/deletion-request"),
]


@pytest.fixture(scope="module", autouse=True)
def prepared_app():
    previous = limiter.enabled
    limiter.enabled = False
    Base.metadata.create_all(bind=engine)
    yield
    limiter.enabled = previous


@pytest.mark.parametrize("method,path", PROTECTED)
def test_endpoint_requires_token(method, path):
    r = getattr(client, method)(path)
    assert r.status_code == 401, f"{method.upper()} {path} answered {r.status_code}, expected 401"
    assert r.json()["error"]["code"] == "UNAUTHORIZED"


def test_unknown_api_path_returns_not_found_shape():
    r = client.get("/api/xyz")
    assert r.status_code == 404
    assert r.json()["error"]["code"] == "NOT_FOUND"