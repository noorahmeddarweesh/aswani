"""
tests/test_places_reports.py
────────────────────────────
Section 8 (Places): place reports + GET /places/{id} extras.
Runs against whatever DATABASE_URL points to (use a throwaway SQLite file).
"""
from __future__ import annotations

import uuid

import pytest
from fastapi.testclient import TestClient

from main import app
from app.core.limiter import limiter
from app.core.points import POINTS_PLACE_REPORT
from app.db.models import Place
from app.db.session import Base, SessionLocal, engine
from scripts.seed import seed

client = TestClient(app, raise_server_exceptions=True)

PASSWORD = "ValidPassword123"


@pytest.fixture(scope="module", autouse=True)
def prepared_db():
    """Make sure tables and seed data exist, without wiping other tests' data."""
    previous = limiter.enabled
    limiter.enabled = False
    Base.metadata.create_all(bind=engine)
    with SessionLocal() as db:
        has_places = db.query(Place).first() is not None
    if not has_places:
        seed()
    yield
    limiter.enabled = previous


@pytest.fixture(scope="module")
def place_id(prepared_db) -> str:
    with SessionLocal() as db:
        place = db.query(Place).first()
        assert place is not None, "seed() did not create any place"
        return place.id


@pytest.fixture(scope="module")
def auth_headers(prepared_db) -> dict:
    identifier = f"places-test-{uuid.uuid4().hex[:8]}@example.com"
    resp = client.post(
        "/api/auth/register",
        json={"full_name": "Places Tester", "identifier": identifier, "password": PASSWORD},
    )
    assert resp.status_code == 201, resp.text
    token = resp.json()["data"]["access_token"]
    return {"Authorization": f"Bearer {token}"}


def _post_report(headers: dict, **fields):
    return client.post("/api/place-reports", data=fields, headers=headers)


def _items_of(body: dict) -> list:
    data = body["data"]
    return data["items"] if isinstance(data, dict) and "items" in data else data


# ─── POST /place-reports ──────────────────────────────────────────────────────

def test_report_unknown_place_returns_404(auth_headers):
    r = _post_report(auth_headers, place_id="no-such-place", reason="other", details="test")
    assert r.status_code == 404
    assert r.json()["error"]["code"] == "PLACE_NOT_FOUND"


def test_report_missing_details_returns_required(auth_headers, place_id):
    r = _post_report(auth_headers, place_id=place_id, reason="other")
    assert r.status_code == 422
    err = r.json()["error"]
    assert err["code"] == "VALIDATION_ERROR"
    assert err["details"]["details"] == "REQUIRED"


def test_report_whitespace_only_details_returns_required(auth_headers, place_id):
    r = _post_report(auth_headers, place_id=place_id, reason="other", details="   ")
    assert r.status_code == 422
    assert r.json()["error"]["details"]["details"] == "REQUIRED"


def test_report_invalid_reason_returns_422(auth_headers, place_id):
    r = _post_report(auth_headers, place_id=place_id, reason="nope", details="test")
    assert r.status_code == 422
    assert "reason" in r.json()["error"]["details"]


def test_report_requires_token(place_id):
    r = client.post(
        "/api/place-reports",
        data={"place_id": place_id, "reason": "other", "details": "test"},
    )
    assert r.status_code == 401


def test_report_created_and_listed_in_mine(auth_headers, place_id):
    r = _post_report(
        auth_headers, place_id=place_id, reason="permanently_closed", details="Closed since last year"
    )
    assert r.status_code == 201, r.text
    created = r.json()["data"]
    assert created["status"] == "pending"
    assert created["points_pending"] == POINTS_PLACE_REPORT

    mine = client.get("/api/place-reports/mine", headers=auth_headers)
    assert mine.status_code == 200
    items = _items_of(mine.json())
    mine_item = next((i for i in items if i["id"] == created["id"]), None)
    assert mine_item is not None
    assert mine_item["status"] == "pending"
    assert mine_item["points_awarded"] == 0
    assert mine_item["place"]["id"] == place_id


# ─── GET /places/{id} ─────────────────────────────────────────────────────────

def test_place_details_include_extras(place_id):
    r = client.get(f"/api/places/{place_id}")
    assert r.status_code == 200
    data = r.json()["data"]
    for key in ("location_en", "location_ar", "about_en", "about_ar", "images", "facts"):
        assert key in data, f"missing {key}"
    assert isinstance(data["images"], list) and len(data["images"]) <= 6
    assert isinstance(data["facts"], list)


def test_place_details_unknown_id_returns_404():
    r = client.get("/api/places/no-such-place")
    assert r.status_code == 404
    assert r.json()["error"]["code"] == "PLACE_NOT_FOUND"