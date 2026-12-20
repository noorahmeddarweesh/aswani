"""
tests/test_guides.py
────────────────────
Section 7 (Guides): list/details, guide requests, guide applications.
Runs against whatever DATABASE_URL points to (use a throwaway SQLite file).

Not covered here on purpose:
  * GET /guides?specialty=<valid>  (JSONB containment, PostgreSQL only; use curl)
  * guide application with a photo (needs Supabase Storage)
"""
from __future__ import annotations

import uuid
from datetime import timedelta

import pytest
from fastapi.testclient import TestClient

from main import app
from app.core.limiter import limiter
from app.core.timeutil import cairo_today
from app.db.models import Guide
from app.db.session import Base, SessionLocal, engine

client = TestClient(app, raise_server_exceptions=True)

PASSWORD = "ValidPassword123"
GUIDE_ID = "test-guide-tests"
GUIDE_NAME = "Zzz Test Guide Tests"


@pytest.fixture(scope="module", autouse=True)
def prepared_db():
    """Make sure tables exist and one test guide is there, without wiping other tests' data."""
    previous = limiter.enabled
    limiter.enabled = False
    Base.metadata.create_all(bind=engine)
    with SessionLocal() as db:
        if db.get(Guide, GUIDE_ID) is None:
            db.add(Guide(
                id=GUIDE_ID, full_name=GUIDE_NAME, city="Aswan", tagline="Tests",
                languages=["ar", "en"], specialties=["nile"], durations=["one_day"],
                bio="Test bio", is_featured=False, is_verified=False,
            ))
            db.commit()
    yield
    limiter.enabled = previous


def _new_user_headers() -> dict:
    identifier = f"guides-test-{uuid.uuid4().hex[:8]}@example.com"
    resp = client.post(
        "/api/auth/register",
        json={"full_name": "Guides Tester", "identifier": identifier, "password": PASSWORD},
    )
    assert resp.status_code == 201, resp.text
    return {"Authorization": f"Bearer {resp.json()['data']['access_token']}"}


@pytest.fixture(scope="module")
def auth_headers(prepared_db) -> dict:
    return _new_user_headers()


def _request_body(**over) -> dict:
    body = {
        "guide_id": GUIDE_ID,
        "date": (cairo_today() + timedelta(days=30)).isoformat(),
        "duration": "one_day",
        "start_time": "09:00",
        "group_size": 4,
        "language": "en",
        "interests": ["nile", "nile"],  # duplicate on purpose: must be de-duped
    }
    body.update(over)
    return body


def _application(**over) -> dict:
    form = {
        "full_name": "Ahmed Test", "languages": ["ar", "en"], "specialties": ["nile"],
        "durations": ["one_day"], "bio": "I love Aswan", "contact": "01012345678",
    }
    form.update(over)
    return form


def _err(r) -> dict:
    return r.json()["error"]


# ─── GET /guides ──────────────────────────────────────────────────────────────

def test_guides_require_token():
    r = client.get("/api/guides")
    assert r.status_code == 401
    assert _err(r)["code"] == "UNAUTHORIZED"


def test_guides_limit_out_of_range(auth_headers):
    r = client.get("/api/guides?limit=51", headers=auth_headers)
    assert r.status_code == 422
    assert _err(r)["details"]["limit"] == "OUT_OF_RANGE"


def test_guides_invalid_specialty(auth_headers):
    r = client.get("/api/guides?specialty=wrong", headers=auth_headers)
    assert r.status_code == 422
    assert _err(r)["details"]["specialty"] == "INVALID_VALUE"


def test_guides_search_finds_test_guide(auth_headers):
    r = client.get("/api/guides", params={"q": GUIDE_NAME}, headers=auth_headers)
    assert r.status_code == 200
    body = r.json()
    assert "meta" in body
    g = next((i for i in body["data"] if i["id"] == GUIDE_ID), None)
    assert g is not None
    assert g["full_name"] == GUIDE_NAME
    assert g["is_verified"] is False
    assert "languages" in g and "specialties" in g


# ─── GET /guides/{id} ─────────────────────────────────────────────────────────

def test_guide_details(auth_headers):
    r = client.get(f"/api/guides/{GUIDE_ID}", headers=auth_headers)
    assert r.status_code == 200
    assert r.json()["data"]["id"] == GUIDE_ID


def test_guide_details_unknown_returns_404(auth_headers):
    r = client.get("/api/guides/abc", headers=auth_headers)
    assert r.status_code == 404
    assert _err(r)["code"] == "GUIDE_NOT_FOUND"


# ─── POST /guide-requests ─────────────────────────────────────────────────────

def test_request_past_date_returns_date_in_past(auth_headers):
    r = client.post("/api/guide-requests", json=_request_body(date="2020-01-01"), headers=auth_headers)
    assert r.status_code == 422
    assert _err(r)["details"]["date"] == "DATE_IN_PAST"


def test_request_custom_without_hours_returns_required(auth_headers):
    r = client.post("/api/guide-requests", json=_request_body(duration="custom"), headers=auth_headers)
    assert r.status_code == 422
    assert _err(r)["details"]["duration_hours"] == "REQUIRED"


def test_request_unknown_guide_returns_404(auth_headers):
    r = client.post("/api/guide-requests", json=_request_body(guide_id="nope"), headers=auth_headers)
    assert r.status_code == 404
    assert _err(r)["code"] == "GUIDE_NOT_FOUND"


def test_request_created_and_listed_in_mine(auth_headers):
    body = _request_body()
    r = client.post("/api/guide-requests", json=body, headers=auth_headers)
    assert r.status_code == 201, r.text
    created = r.json()["data"]
    assert created["status"] == "pending"

    mine = client.get("/api/guide-requests/mine", headers=auth_headers)
    assert mine.status_code == 200
    row = next((i for i in mine.json()["data"] if i["id"] == created["id"]), None)
    assert row is not None
    assert row["date"] == body["date"]  # plain YYYY-MM-DD string
    assert row["guide"]["id"] == GUIDE_ID
    assert row["interests"] == ["nile"]  # duplicates removed


# ─── POST /guide-applications ─────────────────────────────────────────────────

def test_application_bad_contact_returns_invalid(auth_headers):
    r = client.post("/api/guide-applications", data=_application(contact="123"), headers=auth_headers)
    assert r.status_code == 422
    assert _err(r)["details"]["contact"] == "INVALID"


def test_application_twice_returns_409():
    headers = _new_user_headers()  # fresh user so the first application is really the first
    first = client.post("/api/guide-applications", data=_application(), headers=headers)
    assert first.status_code == 201, first.text
    assert first.json()["data"]["status"] == "pending"

    second = client.post("/api/guide-applications", data=_application(), headers=headers)
    assert second.status_code == 409
    assert _err(second)["code"] == "ALREADY_APPLIED"