"""
tests/test_community.py
───────────────────────
Section 9 (Community): validation, 404/403 rules, posts and comments.
Runs against whatever DATABASE_URL points to (use a throwaway SQLite file).

Not covered on purpose (PostgreSQL only, ON CONFLICT): like / unlike / bookmark /
unbookmark and the likes list. Also not covered: creating a post WITH images,
because that uploads to Supabase Storage. Test those with curl (guide 9.5).
Posts needed by the tests are inserted straight into the database.

ASSUMPTIONS to check against your models/services:
  * GET /api/users/me returns the user id in data["id"]
  * Post(user_id=, caption=, category=, images=[...]) works, other columns have defaults
  * add_comment returns the comment id in data["id"]
  * errors: POST_NOT_FOUND, COMMENT_NOT_FOUND, FORBIDDEN (guide 5.2)
"""
from __future__ import annotations

import uuid

import pytest
from fastapi.testclient import TestClient

from main import app
from app.core.limiter import limiter
from app.db.models import Post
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
    identifier = f"community-test-{uuid.uuid4().hex[:8]}@example.com"
    r = client.post(
        "/api/auth/register",
        json={"full_name": "Community Tester", "identifier": identifier, "password": PASSWORD},
    )
    assert r.status_code == 201, r.text
    headers = {"Authorization": f"Bearer {r.json()['data']['access_token']}"}
    me = client.get("/api/users/me", headers=headers)
    assert me.status_code == 200, me.text
    return headers, me.json()["data"]["id"]


def _make_post(user_id: str, caption: str = "Sunset on the Nile", category: str = "nile") -> str:
    with SessionLocal() as db:
        post = Post(
            user_id=user_id, caption=caption, category=category,
            images=["https://picsum.photos/seed/community-test/800/600"],
        )
        db.add(post)
        db.commit()
        return post.id


@pytest.fixture(scope="module")
def alice():
    return _new_user()


@pytest.fixture(scope="module")
def bob():
    return _new_user()


def _err(r) -> dict:
    return r.json()["error"]


# ─── POST /community/posts (validation only) ─────────────────────────────────

def test_create_post_without_images_returns_required(alice):
    headers, _ = alice
    r = client.post("/api/community/posts", data={"caption": "hello", "category": "nile"}, headers=headers)
    assert r.status_code == 422
    assert _err(r)["details"]["images"] == "REQUIRED"


def test_create_post_empty_caption_returns_required(alice):
    headers, _ = alice
    r = client.post("/api/community/posts", data={"caption": "", "category": "nile"}, headers=headers)
    assert r.status_code == 422
    assert _err(r)["details"]["caption"] == "REQUIRED"


def test_create_post_bad_category_returns_invalid_value(alice):
    headers, _ = alice
    r = client.post("/api/community/posts", data={"caption": "hello", "category": "wrong"}, headers=headers)
    assert r.status_code == 422
    assert _err(r)["details"]["category"] == "INVALID_VALUE"


# ─── GET /community/posts ────────────────────────────────────────────────────

def test_list_posts_limit_out_of_range(alice):
    headers, _ = alice
    r = client.get("/api/community/posts?limit=51", headers=headers)
    assert r.status_code == 422
    assert _err(r)["details"]["limit"] == "OUT_OF_RANGE"


def test_list_posts_bad_category_returns_invalid_value(alice):
    headers, _ = alice
    r = client.get("/api/community/posts?category=wrong", headers=headers)
    assert r.status_code == 422
    assert _err(r)["details"]["category"] == "INVALID_VALUE"


def test_list_posts_contains_new_post(alice):
    headers, user_id = alice
    post_id = _make_post(user_id, caption=f"list-{uuid.uuid4().hex[:6]}")
    r = client.get("/api/community/posts", params={"limit": 50}, headers=headers)
    assert r.status_code == 200
    assert "meta" in r.json()
    assert any(p["id"] == post_id for p in r.json()["data"])


def test_my_posts_only_returns_own_posts(alice, bob):
    a_headers, a_id = alice
    b_headers, b_id = bob
    a_post = _make_post(a_id)
    b_post = _make_post(b_id)

    mine = client.get("/api/community/posts/mine", params={"limit": 50}, headers=a_headers)
    assert mine.status_code == 200
    ids = {p["id"] for p in mine.json()["data"]}
    assert a_post in ids
    assert b_post not in ids


# ─── GET /community/posts/{id} ───────────────────────────────────────────────

def test_get_post_details(alice):
    headers, user_id = alice
    post_id = _make_post(user_id)
    r = client.get(f"/api/community/posts/{post_id}", headers=headers)
    assert r.status_code == 200
    data = r.json()["data"]
    assert data["id"] == post_id
    assert data["category"] == "nile"
    for key in ("author", "images", "like_count", "comment_count"):
        assert key in data, f"missing {key}"


def test_get_unknown_post_returns_404(alice):
    headers, _ = alice
    r = client.get("/api/community/posts/no-such-post", headers=headers)
    assert r.status_code == 404
    assert _err(r)["code"] == "POST_NOT_FOUND"


# ─── DELETE /community/posts/{id} ────────────────────────────────────────────

def test_delete_someone_elses_post_returns_403(alice, bob):
    a_headers, a_id = alice
    b_headers, _ = bob
    post_id = _make_post(a_id)
    r = client.delete(f"/api/community/posts/{post_id}", headers=b_headers)
    assert r.status_code == 403
    assert _err(r)["code"] == "FORBIDDEN"
    # still there
    assert client.get(f"/api/community/posts/{post_id}", headers=a_headers).status_code == 200


def test_delete_own_post_then_404(alice):
    headers, user_id = alice
    post_id = _make_post(user_id)
    r = client.delete(f"/api/community/posts/{post_id}", headers=headers)
    assert r.status_code == 204
    gone = client.get(f"/api/community/posts/{post_id}", headers=headers)
    assert gone.status_code == 404
    assert _err(gone)["code"] == "POST_NOT_FOUND"


# ─── Comments ────────────────────────────────────────────────────────────────

def test_comment_on_unknown_post_returns_404(alice):
    headers, _ = alice
    r = client.post("/api/community/posts/no-such-post/comments", json={"text": "hi"}, headers=headers)
    assert r.status_code == 404
    assert _err(r)["code"] == "POST_NOT_FOUND"


def test_comment_text_limits(alice):
    headers, user_id = alice
    post_id = _make_post(user_id)
    empty = client.post(f"/api/community/posts/{post_id}/comments", json={"text": ""}, headers=headers)
    assert empty.status_code == 422
    assert _err(empty)["details"]["text"] == "REQUIRED"

    too_long = client.post(
        f"/api/community/posts/{post_id}/comments", json={"text": "x" * 1001}, headers=headers
    )
    assert too_long.status_code == 422
    assert _err(too_long)["details"]["text"] == "TOO_LONG"


def test_comment_created_listed_and_counted(alice):
    headers, user_id = alice
    post_id = _make_post(user_id)
    r = client.post(f"/api/community/posts/{post_id}/comments", json={"text": "Beautiful!"}, headers=headers)
    assert r.status_code == 201, r.text
    comment_id = r.json()["data"]["id"]

    listed = client.get(f"/api/community/posts/{post_id}/comments", headers=headers)
    assert listed.status_code == 200
    assert any(c["id"] == comment_id for c in listed.json()["data"])

    post = client.get(f"/api/community/posts/{post_id}", headers=headers).json()["data"]
    assert post["comment_count"] == 1


def test_only_comment_author_can_delete_comment(alice, bob):
    a_headers, a_id = alice
    b_headers, _ = bob
    post_id = _make_post(a_id)
    created = client.post(
        f"/api/community/posts/{post_id}/comments", json={"text": "mine"}, headers=a_headers
    )
    comment_id = created.json()["data"]["id"]

    # D10: even the post owner is not enough, only the author. Bob is neither.
    forbidden = client.delete(f"/api/community/comments/{comment_id}", headers=b_headers)
    assert forbidden.status_code == 403
    assert _err(forbidden)["code"] == "FORBIDDEN"

    ok = client.delete(f"/api/community/comments/{comment_id}", headers=a_headers)
    assert ok.status_code == 204

    again = client.delete(f"/api/community/comments/{comment_id}", headers=a_headers)
    assert again.status_code == 404
    assert _err(again)["code"] == "COMMENT_NOT_FOUND"