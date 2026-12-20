import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import Session
from sqlalchemy.pool import StaticPool

from app.core.deps import get_db
from app.core.security import create_access_token
from app.db.models import User
from app.db.session import Base
from app.services.notifications_service import notify
from main import app


def auth(uid):
    return {"Authorization": "Bearer " + create_access_token(uid, uid + "@example.com")}


@pytest.fixture
def api():
    engine = create_engine(
        "sqlite://", poolclass=StaticPool, connect_args={"check_same_thread": False}
    )
    Base.metadata.create_all(engine)
    with Session(engine, expire_on_commit=False, autoflush=False) as db:
        db.add_all(
            User(
                id=i,
                identifier=i + "@example.com",
                full_name=i + " Private",
                password_hash="unused",
            )
            for i in ["me", "other"]
        )
        db.commit()
        app.dependency_overrides[get_db] = lambda: db
        try:
            with TestClient(
                app, headers=auth("me"), base_url="http://testserver/api/"
            ) as c:
                yield c, db
        finally:
            app.dependency_overrides.pop(get_db)
    engine.dispose()


def test_notifications(api):
    c, db = api
    for uid in ["me", "me", "other"]:
        notify(db, uid, "reward", "Title", "عنوان", "Body", "نص")
    db.commit()
    path = "notifications"
    page = c.get(path + "?limit=1").json()
    assert page["meta"]["total"] == 2
    url = path + "/" + page["data"][0]["id"] + "/read"
    assert c.post(url, headers=auth("other")).status_code == 404
    assert c.post(url).json()["data"]["is_read"]
    assert c.get(path + "/unread-count").json()["data"]["count"] == 1
    assert c.post(path + "/read-all").json()["data"]["unread_count"] == 0
    assert c.delete(path).status_code == 204
    assert c.get(path).json()["data"] == []
    assert len(c.get(path, headers=auth("other")).json()["data"]) == 1


def test_quiz(api):
    from app.db.models import Quiz, QuizOption, QuizQuestion

    c, db = api
    db.add(Quiz(id="history", title_en="History", title_ar="تاريخ"))
    for i in "123":
        db.add(
            QuizQuestion(
                id=i, quiz_id="history", text_en="?", text_ar="?", correct_option_id=i
            )
        )
        db.add(QuizOption(id=i, question_id=i, text_en="!", text_ar="!"))
    db.commit()
    url = "quizzes/history"
    assert "correct_option_id" not in c.get(url).text
    answers = [dict(question_id=i, option_id=i) for i in "123"]
    assert c.post(url + "/check", json=answers[0]).json()["data"]["is_correct"]
    for invalid in [answers[:1], answers + [answers[0]]]:
        assert (
            c.post(url + "/attempts", json=dict(answers=invalid)).json()["error"][
                "details"
            ]["answers"]
            == "INCOMPLETE"
        )
    for xp in [60, 0]:
        result = c.post(url + "/attempts", json=dict(answers=answers)).json()["data"]
        assert result["xp_awarded"] == xp and result["is_new_best"] == bool(xp)
    assert c.get("quizzes/summary").json()["data"]["points_earned"] == 60


def test_challenge(api):
    from app.db.models import Challenge

    c, db = api
    db.add(
        Challenge(
            id="review",
            period="daily",
            action="review",
            title_en="Review",
            title_ar="مراجعة",
            xp=35,
        )
    )
    db.commit()
    url = "challenges/review/"
    assert (
        c.post(url + "progress", json={}).json()["error"]["code"]
        == "CHALLENGE_NOT_STARTED"
    )
    assert c.post(url + "start").json()["data"]["status"] == "in_progress"
    assert (
        c.post(
            url + "progress", json={"text": "Great spot for sunset on the Nile"}
        ).json()["data"]["status"]
        == "completed"
    )
    assert c.post(url + "claim").json()["data"]["xp_awarded"] == 35
    assert c.post(url + "claim").json()["error"]["code"] == "ALREADY_CLAIMED"
    assert c.get("challenges").json()["data"][0]["status"] == "claimed"


def test_passport(api):
    from app.db.models import Stamp

    c, db = api
    db.add(
        Stamp(
            id="philae",
            category="temples",
            name_en="Philae",
            name_ar="فيلة",
            latitude=24,
            longitude=32,
            xp=40,
            code="SYENU-PHILAE",
        )
    )
    db.commit()
    url = "passport/stamps/philae/check-in"
    assert c.post(url, json=dict(method="code", code="SYENU-DEMO")).status_code == 422
    assert (
        c.post(url, json=dict(method="gps", latitude=0, longitude=0)).json()["error"][
            "details"
        ]["location"]
        == "TOO_FAR"
    )
    proof = dict(method="code", code="SYENU-PHILAE")
    data = c.post(url, json=proof).json()["data"]
    assert data["unlocked"][0]["id"] == "first_stamp"
    assert c.post(url, json=proof).status_code == 409
    assert c.get("passport").json()["data"]["xp"] == 40


def test_gem(api):
    from app.db.models import Gem, GemClue, Stamp

    c, db = api
    db.add(
        Gem(
            id="island",
            category="quiet_nile",
            teaser_title_en="?",
            teaser_title_ar="?",
            hunt_title_en="?",
            hunt_title_ar="?",
            dest_name_en="Secret",
            dest_name_ar="سر",
            latitude=24,
            longitude=32,
            xp=90,
        )
    )
    db.add(
        Stamp(
            id="hidden",
            category="hidden_places",
            gem_id="island",
            name_en="Secret",
            name_ar="سر",
            latitude=24,
            longitude=32,
            xp=90,
        )
    )
    for i in range(1, 4):
        db.add(GemClue(gem_id="island", position=i, text_en="clue", text_ar="دليل"))
    db.commit()
    path = "gems/island"
    proof = dict(method="gps", latitude=24, longitude=32)
    assert c.get("passport/stamps/hidden").json()["data"]["latitude"] == 0
    assert c.post("passport/stamps/hidden/check-in", json=proof).status_code == 409
    assert c.get(path).json()["data"]["destination"] is None
    assert c.post(path + "/reveal").status_code == 409
    for i in range(1, 4):
        assert c.post(path + "/clues").json()["data"]["clues"][-1]["number"] == i
    assert c.post(path + "/clues").status_code == 409
    assert c.post(path + "/reveal").json()["data"]["destination"]["name_en"] == "Secret"
    assert c.post(path + "/check-in", json=proof).json()["data"]["xp_awarded"] == 90
    assert c.post(path + "/check-in", json=proof).status_code == 409
    passport = c.get("passport").json()["data"]
    assert passport["stamps"] == 1 and passport["xp"] == 90


def test_diary(api, monkeypatch):
    from app.services import diary_service

    c, db = api
    photos = ["https://example.com/myphoto"]
    deleted = []
    monkeypatch.setattr(
        diary_service, "upload_images", lambda items, folder: photos if items else []
    )
    monkeypatch.setattr(diary_service, "delete_images", deleted.extend)
    path = "diary/memories"
    fields = dict(
        title="My day",
        visited_on="2025-01-01",
        place_name="Aswan",
        tags=["nile", "history"],
    )
    files = [
        (
            "photos",
            ("a.png", bytes.fromhex("89504e470d0a1a0a") + bytes(50), "image/png"),
        )
    ]
    bad = c.post(
        path, data=dict(fields, title="a", visited_on="2999-01-01"), files=files * 9
    )
    assert set(bad.json()["error"]["details"]) == {"title", "visited_on", "photos"}
    memory = c.post(path, data=fields, files=files).json()["data"]
    url = path + "/" + memory["id"]
    assert c.get(url, headers=auth("other")).status_code == 404
    assert c.get("diary/summary").json()["data"]["photos"] == 1
    assert c.patch(url, data=dict(fields, keep_photos=["another"])).status_code == 422
    assert (
        c.patch(url, data=dict(fields, keep_photos=photos)).json()["data"]["photos"]
        == photos
    )
    assert c.delete(url).status_code == 204
    assert deleted == photos and c.get(path).json()["data"] == []


def test_boards_and_reputation(api):
    from app.db.models import Contribution
    from app.services.reputation_service import accept_contribution

    c, db = api
    row = Contribution(
        user_id="me",
        category="cafe",
        name="Cafe",
        description="Nice",
        address="Aswan",
        photos=["1", "2", "3"],
    )
    db.add(row)
    db.commit()
    accept_contribution(db, row.id)
    with pytest.raises(ValueError):
        accept_contribution(db, row.id)
    row.status = "pending"
    db.commit()
    accept_contribution(db, row.id)
    hero = c.get("local-hero").json()["data"]
    assert hero["points"] == 50 and hero["helpful_photo_sets"] == 1
    assert c.get("passport").json()["data"]["xp"] == 0
    assert c.get("leaderboard?board=teams&period=weekly").json()["data"]["me"] is None
    assert c.get("leaderboard?board=x&period=weekly").status_code == 422
    me = c.get("leaderboard?board=contributors&period=monthly").json()["data"]["me"]
    assert me["name"] == "me" and me["rank"] == 1
    assert (
        c.get("leaderboard/contributors/me?period=all_time").json()["data"]["entry"][
            "value"
        ]
        == 50
    )


def test_all_sprint3_routes_require_auth():
    from fastapi.routing import APIRoute

    groups = {
        "notifications",
        "quizzes",
        "challenges",
        "passport",
        "gems",
        "diary",
        "leaderboard",
        "local-hero",
    }
    routes = [
        route
        for route in app.routes
        if isinstance(route, APIRoute)
        and route.path.startswith("/api/")
        and route.path.split("/")[2] in groups
    ]
    assert len(routes) == 35
    with TestClient(app) as client:
        for route in routes:
            url = route.path.format(**{key: "test" for key in route.param_convertors})
            response = client.request(next(iter(route.methods)), url)
            assert response.status_code == 401, (url, response.text)


def test_catalog_reseed_and_team(api):
    from app.db.models import Place, TeamMember
    from scripts.seed_sprint3 import seed

    c, db = api
    for pid in ["philae", "nubian-village", "nubian-museum", "elephantine"]:
        db.add(Place(id=pid, category="history", name_en=pid, name_ar=pid))
    db.commit()
    seed(db, sample_codes=True)
    seed(db)
    assert len(c.get("quizzes").json()["data"]) == 6
    assert len(c.get("challenges").json()["data"]) == 6
    assert c.get("passport").json()["data"]["total_stamps"] == 12
    assert c.get("gems/summary").json()["data"]["total"] == 4
    db.add(TeamMember(user_id="me", team_id="team_nile"))
    db.commit()
    url = "challenges/w_visits/"
    c.post(url + "start")
    for pid in ["philae", "nubian-village", "elephantine"]:
        assert c.post(url + "progress", json={"place_id": pid}).status_code == 200
        if pid == "philae":
            assert c.post(url + "progress", json={"place_id": pid}).status_code == 422
    assert c.post(url + "claim").status_code == 200
    team = c.get("leaderboard?board=teams&period=weekly").json()["data"]["me"]
    assert team["value"] == 150
    assert (
        c.get("local-hero").json()["data"]["milestones"][0]["title_ar"] == "وافد جديد"
    )


def test_private_diary_photos(api, monkeypatch):
    import httpx

    from app.core.config import settings
    from app.db.models import DiaryMemory
    from app.services import storage_service

    c, db = api
    monkeypatch.setattr(settings, "SUPABASE_URL", "https://storage.example")
    monkeypatch.setattr(settings, "SUPABASE_SERVICE_ROLE_KEY", "test")
    calls = []

    def post(url, **kwargs):
        calls.append(url)
        assert "diary-private" in url and "/public/" not in url
        body = {}
        if "/object/sign/" in url:
            body = [
                dict(
                    path=p,
                    signedURL="/object/sign/diary-private/"
                    + p
                    + "?token="
                    + str(len(calls)),
                )
                for p in kwargs["json"]["paths"]
            ]
        return httpx.Response(200, json=body, request=httpx.Request("POST", url))

    monkeypatch.setattr(storage_service.httpx, "post", post)
    fields = dict(title="My day", visited_on="2025-01-01", place_name="Aswan")
    path = "diary/memories"
    photo = ("p.png", bytes.fromhex("89504e470d0a1a0a") + bytes(32), "image/png")
    data = c.post(path, data=fields, files={"photos": photo}).json()["data"]
    url = path + "/" + data["id"]
    assert "token=" in data["photos"][0]
    assert "?" not in db.get(DiaryMemory, data["id"]).photos[0]
    assert c.get(url).json()["data"]["photos"] != data["photos"]
    assert (
        c.patch(url, data=dict(fields, keep_photos=data["photos"])).status_code == 200
    )
    assert c.get(url, headers=auth("other")).status_code == 404
    assert len(calls) == 4


def test_expired_window_and_late_claim(api):
    from datetime import timedelta

    from app.db.models import Challenge, UserChallenge, utcnow

    c, db = api
    past = utcnow() - timedelta(days=2)
    db.add(
        Challenge(
            id="ended",
            period="daily",
            action="review",
            title_en="Event",
            title_ar="فعالية",
            xp=30,
            expires_at=past,
        )
    )
    db.commit()
    assert (
        c.post("challenges/ended/start").json()["error"]["code"] == "CHALLENGE_EXPIRED"
    )
    db.add(
        UserChallenge(
            user_id="me",
            challenge_id="ended",
            status="completed",
            progress=1,
            ends_at=past,
        )
    )
    db.commit()
    assert c.post("challenges/ended/claim").json()["data"]["xp_awarded"] == 30
