"""
tests/test_contributions.py
───────────────────────────
Section 11 (Contributions): create, mine, get detail, update, ownership & validation.
"""
from __future__ import annotations

import uuid

import pytest
from fastapi.testclient import TestClient

from main import app
from app.core.limiter import limiter
from app.db.models import Contribution
from app.db.session import Base, SessionLocal, engine

client = TestClient(app, raise_server_exceptions=True)

PASSWORD = "ValidPassword123"


@pytest.fixture(scope="module", autouse=True)
def prepared_db():
    previous = limiter.enabled
    limiter.enabled = False
    Base.metadata.create_all(bind=engine)
    yield
    limiter.enabled = previous


def _new_user() -> tuple[dict, str]:
    identifier = f"contrib-test-{uuid.uuid4().hex[:8]}@example.com"
    r = client.post(
        "/api/auth/register",
        json={"full_name": "Contrib Tester", "identifier": identifier, "password": PASSWORD},
    )
    assert r.status_code == 201, r.text
    headers = {"Authorization": f"Bearer {r.json()['data']['access_token']}"}
    me = client.get("/api/users/me", headers=headers)
    assert me.status_code == 200, me.text
    return headers, me.json()["data"]["id"]


@pytest.fixture(scope="module")
def alice():
    return _new_user()


@pytest.fixture(scope="module")
def bob():
    return _new_user()


def test_create_contribution_and_phone_validation(alice):
    headers, _ = alice

    r_bad_phone = client.post(
        "/api/contributions",
        data={
            "category": "cafe",
            "name": "Nile Cafe",
            "description": "Tea by the river in Aswan",
            "address": "Corniche El Nil, Aswan",
            "contact_number": "12345",
        },
        headers=headers,
    )
    assert r_bad_phone.status_code == 422
    assert r_bad_phone.json()["error"]["details"]["contact_number"] == "INVALID_PHONE"

    r = client.post(
        "/api/contributions",
        data={
            "category": "cafe",
            "name": "Nile Cafe",
            "description": "Tea by the river in Aswan",
            "address": "Corniche El Nil, Aswan",
            "contact_number": "01012345678",
        },
        headers=headers,
    )
    assert r.status_code == 201, r.text
    data = r.json()["data"]
    assert data["status"] == "pending"
    cid = data["id"]

    r_mine = client.get("/api/contributions/mine", headers=headers)
    assert r_mine.status_code == 200
    assert any(c["id"] == cid for c in r_mine.json()["data"])

    r_detail = client.get(f"/api/contributions/{cid}", headers=headers)
    assert r_detail.status_code == 200
    assert r_detail.json()["data"]["contact_number"] == "+201012345678"


def test_contribution_ownership_and_not_found(alice, bob):
    alice_headers, _ = alice
    bob_headers, _ = bob

    r = client.post(
        "/api/contributions",
        data={
            "category": "restaurant",
            "name": "Nubian Kitchen",
            "description": "Traditional food in Gharb Soheil",
            "address": "Gharb Soheil, Aswan",
        },
        headers=alice_headers,
    )
    assert r.status_code == 201
    cid = r.json()["data"]["id"]

    r_bob_get = client.get(f"/api/contributions/{cid}", headers=bob_headers)
    assert r_bob_get.status_code == 403
    assert r_bob_get.json()["error"]["code"] == "FORBIDDEN"

    r_bob_patch = client.patch(
        f"/api/contributions/{cid}",
        data={
            "category": "restaurant",
            "name": "Hijacked",
            "description": "Trying to edit someone else's contribution",
            "address": "Aswan",
        },
        headers=bob_headers,
    )
    assert r_bob_patch.status_code == 403
    assert r_bob_patch.json()["error"]["code"] == "FORBIDDEN"

    r_404 = client.get("/api/contributions/nonexistent-id", headers=alice_headers)
    assert r_404.status_code == 404
    assert r_404.json()["error"]["code"] == "CONTRIBUTION_NOT_FOUND"


def test_update_contribution_keep_photos_and_status_reset(alice):
    headers, user_id = alice
    with SessionLocal() as db:
        c = Contribution(
            user_id=user_id,
            category="cafe",
            name="Old Cafe",
            description="Old description",
            address="Old address",
            photos=["https://example.com/p1.jpg", "https://example.com/p2.jpg"],
            status="accepted",
            points_awarded=50,
        )
        db.add(c)
        db.commit()
        cid = c.id

    r_bad_keep = client.patch(
        f"/api/contributions/{cid}",
        data={
            "category": "cafe",
            "name": "New Cafe",
            "description": "Updated description",
            "address": "New address",
            "keep_photos": ["https://evil.com/foreign.jpg"],
        },
        headers=headers,
    )
    assert r_bad_keep.status_code == 422
    assert r_bad_keep.json()["error"]["details"]["keep_photos"] == "INVALID"

    r_ok = client.patch(
        f"/api/contributions/{cid}",
        data={
            "category": "cafe",
            "name": "New Cafe",
            "description": "Updated description",
            "address": "New address",
            "keep_photos": ["https://example.com/p1.jpg"],
        },
        headers=headers,
    )
    assert r_ok.status_code == 200, r_ok.text
    updated = r_ok.json()["data"]
    assert updated["status"] == "pending"
    assert updated["points_awarded"] == 50
    assert updated["photos"] == ["https://example.com/p1.jpg"]
