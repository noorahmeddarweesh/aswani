"""
tests/test_culture.py
─────────────────────
Section 10 (Culture): home, stories list/filter, story detail, save/unsave/saved.
"""
from __future__ import annotations

import uuid

import pytest
from fastapi.testclient import TestClient

from main import app
from app.core.limiter import limiter
from app.db.models import CultureTheme, Story
from app.db.session import Base, SessionLocal, engine

client = TestClient(app, raise_server_exceptions=True)

PASSWORD = "ValidPassword123"


@pytest.fixture(scope="module", autouse=True)
def prepared_db():
    previous = limiter.enabled
    limiter.enabled = False
    Base.metadata.create_all(bind=engine)
    with SessionLocal() as db:
        db.merge(
            CultureTheme(
                id="nubian_heritage",
                title_en="Nubian Heritage",
                title_ar="التراث النوبي",
                image="https://picsum.photos/seed/nubian-theme/600/400",
                sort_order=1,
            )
        )
        db.merge(
            CultureTheme(
                id="ancient_history",
                title_en="Ancient History",
                title_ar="التاريخ القديم",
                image="https://picsum.photos/seed/ancient-theme/600/400",
                sort_order=2,
            )
        )
        # Ensure only one featured story exists in the table
        existing_featured = db.query(Story).filter(Story.is_featured.is_(True)).first()
        if not existing_featured:
            db.merge(
                Story(
                    id="story-test-featured",
                    theme="nubian_heritage",
                    title_en="Colors of Gharb Soheil",
                    title_ar="ألوان غرب سهيل",
                    label_en="Heritage",
                    label_ar="تراث",
                    cover_image="https://picsum.photos/seed/featured/800/500",
                    read_minutes=4,
                    is_featured=True,
                    selected_rank=None,
                    blocks=[{"type": "lead", "text_en": "Lead", "text_ar": "مقدمة"}],
                )
            )
        db.merge(
            Story(
                id="story-test-selected-1",
                theme="ancient_history",
                title_en="Philae Island",
                title_ar="جزيرة فيلة",
                label_en="History",
                label_ar="تاريخ",
                cover_image="https://picsum.photos/seed/philae/800/500",
                read_minutes=3,
                is_featured=False,
                selected_rank=1,
                blocks=[{"type": "paragraph", "text_en": "Body", "text_ar": "نص"}],
            )
        )
        db.commit()
    yield
    limiter.enabled = previous


@pytest.fixture(scope="module")
def auth_headers() -> dict:
    identifier = f"culture-test-{uuid.uuid4().hex[:8]}@example.com"
    r = client.post(
        "/api/auth/register",
        json={"full_name": "Culture Tester", "identifier": identifier, "password": PASSWORD},
    )
    assert r.status_code == 201, r.text
    return {"Authorization": f"Bearer {r.json()['data']['access_token']}"}


def test_culture_home_anonymous_and_authenticated(auth_headers):
    r_anon = client.get("/api/culture/home")
    assert r_anon.status_code == 200
    data = r_anon.json()["data"]
    assert data["featured"] is not None
    assert data["featured"]["is_saved"] is False
    assert len(data["themes"]) >= 2
    assert any(s["id"] == "story-test-selected-1" for s in data["selected_reads"])

    r_auth = client.get("/api/culture/home", headers=auth_headers)
    assert r_auth.status_code == 200


def test_list_stories_filter_and_invalid_theme():
    r = client.get("/api/culture/stories", params={"theme": "nubian_heritage"})
    assert r.status_code == 200
    assert all(s["theme"] == "nubian_heritage" for s in r.json()["data"])

    r_bad = client.get("/api/culture/stories", params={"theme": "unknown_theme"})
    assert r_bad.status_code == 422
    assert r_bad.json()["error"]["details"]["theme"] == "UNKNOWN_THEME"


def test_get_story_detail_and_not_found():
    r = client.get("/api/culture/stories/story-test-selected-1")
    assert r.status_code == 200
    data = r.json()["data"]
    assert data["id"] == "story-test-selected-1"
    assert "is_featured" in data
    assert isinstance(data["blocks"], list) and len(data["blocks"]) == 1

    r_404 = client.get("/api/culture/stories/nonexistent-story")
    assert r_404.status_code == 404
    assert r_404.json()["error"]["code"] == "STORY_NOT_FOUND"


def test_save_unsave_and_list_saved_stories(auth_headers):
    sid = "story-test-selected-1"

    r_save = client.post(f"/api/culture/stories/{sid}/save", headers=auth_headers)
    assert r_save.status_code == 200
    assert r_save.json()["data"]["is_saved"] is True

    # Idempotent save
    r_save2 = client.post(f"/api/culture/stories/{sid}/save", headers=auth_headers)
    assert r_save2.status_code == 200
    assert r_save2.json()["data"]["is_saved"] is True

    r_saved = client.get("/api/culture/saved", headers=auth_headers)
    assert r_saved.status_code == 200
    assert any(s["id"] == sid and s["is_saved"] is True for s in r_saved.json()["data"])

    r_unsave = client.delete(f"/api/culture/stories/{sid}/save", headers=auth_headers)
    assert r_unsave.status_code == 200
    assert r_unsave.json()["data"]["is_saved"] is False

    r_404 = client.post("/api/culture/stories/nope/save", headers=auth_headers)
    assert r_404.status_code == 404
    assert r_404.json()["error"]["code"] == "STORY_NOT_FOUND"
