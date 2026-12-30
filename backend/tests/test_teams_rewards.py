"""Tests for all 17 Team Exploration and Rewards Store endpoints."""
import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, select
from sqlalchemy.orm import Session
from sqlalchemy.pool import StaticPool

from app.core.config import settings
from app.core.deps import get_db
from app.core.security import create_access_token
from app.db.models import Notification, XpEvent
from app.db.models import User
from app.db.session import Base
from main import app


def _auth(uid: str) -> dict[str, str]:
    return {"Authorization": "Bearer " + create_access_token(uid, f"{uid}@example.com")}


@pytest.fixture
def api():
    engine = create_engine(
        "sqlite://", poolclass=StaticPool, connect_args={"check_same_thread": False}
    )
    Base.metadata.create_all(engine)
    with Session(engine, expire_on_commit=False, autoflush=False) as db:
        db.add_all(
            [
                User(
                    id="me",
                    identifier="me@example.com",
                    full_name="Laila Hassan",
                    password_hash="unused",
                ),
                User(
                    id="other",
                    identifier="other@example.com",
                    full_name="Omar Ali",
                    password_hash="unused",
                ),
                User(
                    id="third",
                    identifier="third@example.com",
                    full_name="Mariam Hassan",
                    password_hash="unused",
                ),
            ]
        )
        db.commit()
        app.dependency_overrides[get_db] = lambda: db
        try:
            with TestClient(
                app, headers=_auth("me"), base_url="http://testserver/api/"
            ) as c:
                yield c, db
        finally:
            app.dependency_overrides.pop(get_db)
    engine.dispose()


def test_team_exploration_full_flow(api, monkeypatch):
    c, db = api

    # 1. Quest catalog & empty mine
    quests = c.get("teams/quests")
    assert quests.status_code == 200
    assert len(quests.json()["data"]) == 4
    assert c.get("teams/mine").json()["data"] == []

    # 2. Public teams list excludes private teams
    pub = c.get("teams")
    assert pub.status_code == 200
    assert len(pub.json()["data"]) >= 2

    # 3. Create private team
    res = c.post(
        "teams",
        json={
            "name": "Nile Friends",
            "description": "Weekend explorers",
            "icon": "compass",
            "visibility": "private",
        },
    )
    assert res.status_code == 201
    team = res.json()["data"]
    tid = team["id"]
    assert team["my_role"] == "leader"
    assert team["member_count"] == 1
    assert team["activity"][0]["type"] == "team_created"

    # Private team does not appear in public list and hides from uninvited users
    pub_ids = [t["id"] for t in c.get("teams").json()["data"]]
    assert tid not in pub_ids
    assert c.get(f"teams/{tid}", headers=_auth("other")).status_code == 404
    assert c.post(f"teams/{tid}/join", headers=_auth("other")).json()["error"]["code"] == "TEAM_PRIVATE"

    # 4. Invite candidates & send invitations (leader only)
    assert (
        c.get(f"teams/{tid}/invite-candidates", headers=_auth("other")).json()["error"]["code"]
        == "NOT_TEAM_LEADER"
    )
    cands = c.get(f"teams/{tid}/invite-candidates?q=Omar").json()["data"]
    assert [u["user_id"] for u in cands] == ["other"]

    inv = c.post(f"teams/{tid}/invitations", json={"user_ids": ["other", "missing"]})
    assert inv.status_code == 200
    assert inv.json()["data"] == {"sent": 1, "skipped": ["missing"]}
    notif = db.scalar(select(Notification).where(Notification.user_id == "other"))
    assert notif is not None and notif.type == "team" and notif.ref_id == tid

    # Invited user can read and join private team
    assert c.get(f"teams/{tid}", headers=_auth("other")).status_code == 200
    joined = c.post(f"teams/{tid}/join", headers=_auth("other"))
    assert joined.status_code == 200
    assert joined.json()["data"]["member_count"] == 2
    assert c.post(f"teams/{tid}/join", headers=_auth("other")).json()["error"]["code"] == "ALREADY_MEMBER"

    # 5. Start quest & simulate completion
    assert c.get(f"teams/{tid}/quest").json()["error"]["code"] == "NO_ACTIVE_QUEST"
    assert (
        c.post(f"teams/{tid}/quest", json={"quest_id": "unknown"}).json()["error"]["code"]
        == "QUEST_NOT_FOUND"
    )
    started = c.post(f"teams/{tid}/quest", json={"quest_id": "q_footsteps"})
    assert started.status_code == 201
    assert started.json()["data"]["completed_steps"] == 0
    assert started.json()["data"]["simulation_only"] is True
    assert (
        c.post(f"teams/{tid}/quest", json={"quest_id": "q_gems"}).json()["error"]["code"]
        == "QUEST_ALREADY_ACTIVE"
    )

    # Disabled simulation flag returns 403 SIMULATION_DISABLED
    monkeypatch.setattr(settings, "SIMULATION_ENABLED", False)
    assert (
        c.post(f"teams/{tid}/quest/simulate-complete").json()["error"]["code"]
        == "SIMULATION_DISABLED"
    )
    monkeypatch.setattr(settings, "SIMULATION_ENABLED", True)

    done = c.post(f"teams/{tid}/quest/simulate-complete")
    assert done.status_code == 200
    payload = done.json()["data"]
    assert payload["reward"]["team_xp"] == 300
    assert payload["team"]["team_xp"] == 300
    assert payload["team"]["quests_completed"] == 1

    # Team XP is NEVER added to individual XP
    assert db.scalar(select(XpEvent).where(XpEvent.user_id == "me")) is None

    # Re-starting completed quest returns QUEST_ALREADY_COMPLETED
    assert (
        c.post(f"teams/{tid}/quest", json={"quest_id": "q_footsteps"}).json()["error"]["code"]
        == "QUEST_ALREADY_COMPLETED"
    )


def test_team_limit_reached(api, monkeypatch):
    c, _ = api
    monkeypatch.setattr(settings, "MAX_TEAMS_PER_USER", 1)
    assert c.post("teams", json={"name": "First Team"}).status_code == 201
    res = c.post("teams", json={"name": "Second Team"})
    assert res.status_code == 409
    assert res.json()["error"]["code"] == "TEAM_LIMIT_REACHED"


def test_rewards_store_full_flow(api, monkeypatch):
    c, _ = api

    # 1. Summary & catalog
    summary = c.get("rewards/summary")
    assert summary.status_code == 200
    assert summary.json()["data"] == {
        "coins": 600,
        "redeemed_count": 0,
        "is_demo_balance": True,
    }
    catalog = c.get("rewards?category=food")
    assert catalog.status_code == 200
    assert len(catalog.json()["data"]) == 1
    assert catalog.json()["data"][0]["id"] == "r_cafe"

    assert c.get("rewards/missing").json()["error"]["code"] == "REWARD_NOT_FOUND"
    detail = c.get("rewards/r_cafe")
    assert detail.status_code == 200
    assert detail.json()["data"]["is_available"] is True

    # 2. Idempotent redemption (same key never charges twice)
    idem = "11111111-1111-1111-1111-111111111111"
    r1 = c.post("rewards/r_cafe/redeem", headers={"Idempotency-Key": idem})
    assert r1.status_code == 201
    rd = r1.json()["data"]["redemption"]
    assert rd["code"].startswith("DEMO-SYENU-")
    assert r1.json()["data"]["balance_after"] == 250

    r2 = c.post("rewards/r_cafe/redeem", headers={"Idempotency-Key": idem})
    assert r2.status_code == 201
    assert r2.json()["data"]["redemption"]["id"] == rd["id"]
    assert r2.json()["data"]["balance_after"] == 250

    # 3. Insufficient coins check (500 > 250)
    insuff = c.post("rewards/r_stay/redeem", headers={"Idempotency-Key": "22222222-2222-2222-2222-222222222222"})
    assert insuff.status_code == 409
    assert insuff.json()["error"]["code"] == "INSUFFICIENT_COINS"
    assert insuff.json()["error"]["details"]["coins"] == "250"

    # 4. Redemptions list & simulate use
    active_list = c.get("rewards/redemptions?status=active")
    assert active_list.status_code == 200
    assert len(active_list.json()["data"]) == 1
    assert c.get("rewards/redemptions?status=bogus").status_code == 422

    # Other user cannot use my redemption
    assert (
        c.post(f"rewards/redemptions/{rd['id']}/use", headers=_auth("other")).json()["error"]["code"]
        == "REDEMPTION_NOT_FOUND"
    )

    monkeypatch.setattr(settings, "SIMULATION_ENABLED", False)
    assert (
        c.post(f"rewards/redemptions/{rd['id']}/use").json()["error"]["code"]
        == "SIMULATION_DISABLED"
    )
    monkeypatch.setattr(settings, "SIMULATION_ENABLED", True)

    used = c.post(f"rewards/redemptions/{rd['id']}/use")
    assert used.status_code == 200
    assert used.json()["data"]["status"] == "used"
    assert (
        c.post(f"rewards/redemptions/{rd['id']}/use").json()["error"]["code"]
        == "REDEMPTION_NOT_ACTIVE"
    )
