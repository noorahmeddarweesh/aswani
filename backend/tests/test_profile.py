"""
tests/test_profile.py
─────────────────────
Section 12 (Profile & Settings): profile, PATCH /me, avatar validation, /saved,
settings (without touching user_preferences), preferences GET, change-password,
and deletion-request.
"""
from __future__ import annotations

import uuid

import pytest
from fastapi.testclient import TestClient

from main import app
from app.core.limiter import limiter
from app.db.models import Bookmark, Place, Story, StorySave
from app.db.session import Base, SessionLocal, engine

client = TestClient(app, raise_server_exceptions=True)

PASSWORD = "ValidPassword123"
NEW_PASSWORD = "NewValidPassword456"


@pytest.fixture(scope="module", autouse=True)
def prepared_db():
    previous = limiter.enabled
    limiter.enabled = False
    Base.metadata.create_all(bind=engine)
    with SessionLocal() as db:
        db.merge(
            Place(
                id="profile-test-place",
                name_en="Philae Temple",
                name_ar="معبد فيلة",
                category="history",
                about_en="Ancient temple",
                image="https://picsum.photos/seed/philae-p/800/500",
            )
        )
        db.merge(
            Story(
                id="profile-test-story",
                theme="nubian_heritage",
                title_en="Nubian Art",
                title_ar="الفن النوبي",
                cover_image="https://picsum.photos/seed/nubian-p/800/500",
                read_minutes=3,
                is_featured=False,
                blocks=[],
            )
        )
        db.commit()
    yield
    limiter.enabled = previous


def _register() -> tuple[dict, str, str]:
    identifier = f"profile-unit-{uuid.uuid4().hex[:8]}@example.com"
    r = client.post(
        "/api/auth/register",
        json={"full_name": "Profile User", "identifier": identifier, "password": PASSWORD},
    )
    assert r.status_code == 201, r.text
    data = r.json()["data"]
    return (
        {"Authorization": f"Bearer {data['access_token']}"},
        data["refresh_token"],
        data["user"]["id"],
    )


def test_preferences_preserve_legacy_language():
    from app.db.models import UserPreferences

    headers, _, user_id = _register()
    with SessionLocal() as db:
        db.add(UserPreferences(user_id=user_id, language="ar"))
        db.commit()

    result = client.put("/api/users/preferences", headers=headers, json={"persona": "visitor"})
    assert result.is_success, result.text
    for path in ("preferences", "settings"):
        response = client.get(f"/api/users/{path}", headers=headers)
        assert response.json()["data"]["language"] == "ar"


def test_profile_get_and_patch_me():
    headers, _, _ = _register()

    r_prof = client.get("/api/users/me/profile", headers=headers)
    assert r_prof.status_code == 200
    assert r_prof.json()["data"]["full_name"] == "Profile User"

    r_patch = client.patch(
        "/api/users/me",
        json={"full_name": "  Updated Name  ", "city": "Aswan", "bio": "Explorer"},
        headers=headers,
    )
    assert r_patch.status_code == 200
    pdata = r_patch.json()["data"]
    assert pdata["full_name"] == "Updated Name"
    assert pdata["city"] == "Aswan"
    assert pdata["bio"] == "Explorer"

    # Empty string clears city/bio to None
    r_clear = client.patch("/api/users/me", json={"city": "", "bio": ""}, headers=headers)
    assert r_clear.status_code == 200
    assert r_clear.json()["data"]["city"] is None
    assert r_clear.json()["data"]["bio"] is None

    # Empty full_name is rejected
    r_bad_name = client.patch("/api/users/me", json={"full_name": "   "}, headers=headers)
    assert r_bad_name.status_code == 422


def test_avatar_requires_file():
    headers, _, _ = _register()
    r = client.put("/api/users/me/avatar", headers=headers)
    assert r.status_code == 422


def test_saved_polymorphic_and_filter():
    headers, _, user_id = _register()
    with SessionLocal() as db:
        db.merge(Bookmark(user_id=user_id, place_id="profile-test-place"))
        db.merge(StorySave(user_id=user_id, story_id="profile-test-story"))
        db.commit()

    r_all = client.get("/api/saved", headers=headers)
    assert r_all.status_code == 200
    assert r_all.json()["meta"]["total"] == 2

    r_places = client.get("/api/saved", params={"type": "place"}, headers=headers)
    assert r_places.status_code == 200
    assert all(x["type"] == "place" for x in r_places.json()["data"])

    r_stories = client.get("/api/saved", params={"type": "story"}, headers=headers)
    assert r_stories.status_code == 200
    assert all(x["type"] == "story" for x in r_stories.json()["data"])

    r_bad = client.get("/api/saved", params={"type": "invalid"}, headers=headers)
    assert r_bad.status_code == 422


def test_settings_does_not_create_preferences_and_preferences_get():
    headers, _, _ = _register()

    r_prefs_empty = client.get("/api/users/preferences", headers=headers)
    assert r_prefs_empty.status_code == 200
    assert r_prefs_empty.json()["data"] == {}

    r_get = client.get("/api/users/settings", headers=headers)
    assert r_get.status_code == 200
    assert r_get.json()["data"]["language"] == "en"
    assert r_get.json()["data"]["notifications_enabled"] is True

    r_patch = client.patch(
        "/api/users/settings",
        json={"language": "ar", "notifications_enabled": False},
        headers=headers,
    )
    assert r_patch.status_code == 200
    assert r_patch.json()["data"] == {"language": "ar", "notifications_enabled": False}

    # Changing language in settings must NOT mark has_preferences=True
    r_me = client.get("/api/users/me", headers=headers)
    assert r_me.status_code == 200
    assert r_me.json()["data"]["has_preferences"] is False

    prefs = "/api/users/preferences"
    settings = "/api/users/settings"
    assert client.put(prefs, json={"persona": "visitor"}, headers=headers).status_code == 204
    assert client.get(prefs, headers=headers).json()["data"]["language"] == "ar"
    assert client.put(prefs, json={"language": "en"}, headers=headers).status_code == 204
    assert client.get(settings, headers=headers).json()["data"]["language"] == "en"
    assert client.patch(settings, json={"language": "ar"}, headers=headers).status_code == 200
    assert client.get(prefs, headers=headers).json()["data"]["language"] == "ar"


def test_change_password_and_deletion_request():
    headers, refresh_token, _ = _register()

    r_bad = client.post(
        "/api/auth/change-password",
        json={"current_password": "WrongPassword1", "new_password": NEW_PASSWORD},
        headers=headers,
    )
    assert r_bad.status_code == 422
    assert r_bad.json()["error"]["code"] == "INVALID_CURRENT_PASSWORD"

    r_ok = client.post(
        "/api/auth/change-password",
        json={"current_password": PASSWORD, "new_password": NEW_PASSWORD},
        headers=headers,
    )
    assert r_ok.status_code == 204

    # Old refresh token should be revoked
    r_ref = client.post("/api/auth/refresh", json={"refresh_token": refresh_token})
    assert r_ref.status_code == 401

    # Deletion request: first 202, second 409
    r_del1 = client.post("/api/users/me/deletion-request", headers=headers)
    assert r_del1.status_code == 202
    assert r_del1.json()["data"]["status"] == "requested"

    r_del2 = client.post("/api/users/me/deletion-request", headers=headers)
    assert r_del2.status_code == 409
    assert r_del2.json()["error"]["code"] == "DELETION_ALREADY_REQUESTED"
