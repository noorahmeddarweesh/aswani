"""AI regression tests. No Gemini credentials or shared database required."""
from datetime import date
from types import SimpleNamespace
from unittest.mock import Mock

import pytest
from sqlalchemy import create_engine
from sqlalchemy.orm import Session

from app.core.errors import AppError
from app.db.models import (
    Bookmark, DiaryMemory, Place, PlaceRecommendationData, Stamp, User, UserPreferences, UserStamp,
)
from app.schemas.preferences import PreferencesIn
from app.services import recommendation_ranking as ranking
from app.db.session import Base
from app.services import ai_service as ai, recommendation_service as service


@pytest.fixture
def db():
    engine = create_engine("sqlite://")
    Base.metadata.create_all(engine)
    with Session(engine, expire_on_commit=False) as session:
        session.add(User(id="u", identifier="test", full_name="Test", password_hash="-"))
        for i in range(5):
            session.add(PlaceRecommendationData(
                id=str(i), place_name=f"Place {i}", category="Landmark",
                budget_level="Low", historical=True, local_recommendation=True,
                latitude=24, longitude=32,
                place=Place(id=f"p{i}", name_en="Temple", name_ar="Temple", category="history"),
            ))
        session.commit()
        yield session
    engine.dispose()


@pytest.fixture(autouse=True)
def isolate_ranking(monkeypatch):
    ranking._cache.clear()
    monkeypatch.setattr(ai.settings, "GEMINI_API_KEY", "")


def test_global_shortlist_before_pagination(db, monkeypatch):
    for i in range(5, 25):
        db.add(PlaceRecommendationData(
            id=str(i), place_name=f"Site {i}", category="Landmark", historical=True,
            budget_level="Low", local_recommendation=True, nature=i == 24,
            place=Place(id=f"p{i}", name_en=f"Site {i}", name_ar="موقع", category="history"),
        ))
    db.add(UserPreferences(user_id="u", interests=["nature"]))
    db.commit()
    def rank(records, prefs, language, interest):
        assert interest == "history"
        assert len(records) == 20
        assert records[0].id == "24"
        return [{"rec_id": "unknown", "reason": "Invented"}, {"rec_id": "24", "reason": " "},
                {"rec_id": "0", "reason": "History"}] * 2

    mock = Mock(side_effect=rank)
    monkeypatch.setattr(ai, "rank_recommendations", mock)
    pages = [service.get_recommendations(db, "u", "history", page=i, limit=7)
             for i in range(1, 6)]
    items = [item for page, _ in pages for item in page]
    assert [item["place"]["id"] for item in items[:2]] == ["p0", "p24"]
    assert [item["reason_source"] for item in items[:2]] == ["gemini", "local"]
    assert len(items) == len({item["place"]["id"] for item in items}) == 25
    assert pages[-1] == ([], 25)
    mock.assert_called_once()


def test_interest_filters_and_literal_search(db):
    db.get(PlaceRecommendationData, "1").tags = ["nubian"]
    db.get(PlaceRecommendationData, "2").tags = ["hiking"]
    db.get(PlaceRecommendationData, "3").place.name_ar = "فيلة"
    db.commit()
    for interest, query, expected in [("nubian", None, "p1"), ("activities", None, "p2"),
                                      ("history", " فيلة ", "p3")]:
        items, total = service.get_recommendations(db, "u", interest, q=query)
        assert total == 1 and items[0]["place"]["id"] == expected
    assert service.get_recommendations(db, "u", q="%") == ([], 0)


def test_onboarding_filters(db):
    prefs = PreferencesIn(purpose="studying", companions="kids", needs=["wheelchair"])
    db.add(UserPreferences(user_id="u", **prefs.model_dump()))
    for i in range(4):
        rec = db.get(PlaceRecommendationData, str(i))
        rec.suitable_for_kids = i != 1
        rec.suitable_for_students = i != 2
        rec.wheelchair_accessible = "Partial" if i == 3 else "Yes"
    db.commit()
    items, total = service.get_recommendations(db, "u", language="ar")
    assert total == 1 and items[0]["place"]["id"] == "p0"
    assert "المتحركة" in items[0]["reason"]


def test_behavior_is_user_specific(db):
    db.get(PlaceRecommendationData, "3").tags = ["garden"]
    db.get(PlaceRecommendationData, "4").tags = ["garden"]
    db.add(Bookmark(user_id="u", place_id="p4"))
    db.add(DiaryMemory(user_id="u", place_name="Place 0", title="Visit",
                       story="private", visited_on=date(2026, 1, 1)))
    db.add(Stamp(id="s", name_en="Place 4", name_ar="مكان", category="history",
                 latitude=24, longitude=32))
    db.add(UserStamp(user_id="u", stamp_id="s"))
    db.commit()
    items, _ = service.get_recommendations(db, "u")
    assert items[0]["place"]["id"] == "p3"
    # Both visits move down. Bookmark affinity still favors p4 over p0.
    assert [item["place"]["id"] for item in items[-2:]] == ["p4", "p0"]
    assert items[-2]["place"]["is_bookmarked"]
    assert service.get_recommendations(db, "other")[0][0]["place"]["id"] == "p0"


def test_local_fallback_and_cache_isolation(db, monkeypatch):
    monkeypatch.setattr(ai.settings, "GEMINI_API_KEY", "test")
    generate = Mock(side_effect=[AppError(503, "AI_UNAVAILABLE", "offline"),
                                 "invalid", '[{"rec_id":"3","reason":"Ancient site"}]',
                                 "[]", "[]", "[]"])
    monkeypatch.setattr(ai, "_generate", generate)
    for _ in range(2):
        items, _ = service.get_recommendations(db, "u", "history")
        assert items[0]["reason_source"] == "local"
        assert items[0]["reason"] != "Place 0"
    for _ in range(2):
        items, _ = service.get_recommendations(db, "u", "history")
        assert items[0]["reason_source"] == "gemini"
    assert "Selected interest: history" in generate.call_args.args[0][0]
    service.get_recommendations(db, "other", "history")
    service.get_recommendations(db, "u", "history", language="ar")
    db.add(UserPreferences(user_id="u", interests=["photography"]))
    db.commit()
    service.get_recommendations(db, "u", "history")
    assert generate.call_count == 6


@pytest.mark.parametrize("flat", [False, True])
def test_chat_plan_and_failed_regeneration(db, monkeypatch, flat):
    stops = [{"rec_id": "0"}, {"rec_id": "0"}, {"rec_id": "unknown"}]
    plan = {"stops": stops} if flat else {"days": [{"day": 1, "stops": stops}]}
    monkeypatch.setattr(ai, "chat_with_ai", lambda *a: {"type": "itinerary", **plan})
    result = service.chat(db, "u", None, "Plan a day", "plan_day")
    trip_id = result["assistant_message"]["attachments"][0]["itinerary_id"]
    before = service.get_itinerary(db, "u", trip_id)
    assert [s["place_id"] for s in before["days"][0]["stops"]] == ["p0"]
    monkeypatch.setattr(ai, "generate_itinerary_with_ai", lambda *a, **k: {"days": []})
    with pytest.raises(AppError):
        service.regenerate_itinerary(db, "u", trip_id)
    assert service.get_itinerary(db, "u", trip_id) == before


def test_recommendations_prefer_configured_lite_model(monkeypatch):
    generate = Mock(return_value=SimpleNamespace(text="[]"))
    monkeypatch.setattr(ai, "_get_client", lambda: SimpleNamespace(
        models=SimpleNamespace(generate_content=generate)))
    monkeypatch.setattr(ai.settings, "GEMINI_MODEL", "primary")
    monkeypatch.setattr(ai.settings, "GEMINI_FALLBACK_MODEL", "gemini-3.1-flash-lite")
    ai._generate(["rank"], prefer_lite=True)
    ai._generate(["chat"])
    assert [call.kwargs["model"] for call in generate.call_args_list] == [
        "gemini-3.1-flash-lite", "primary"
    ]


def test_chat_uses_lite_first_and_falls_back(monkeypatch):
    generate = Mock(side_effect=[TimeoutError(), SimpleNamespace(text='{"type":"chat","text":"Hi"}')])
    monkeypatch.setattr(ai, "_get_client", lambda: SimpleNamespace(
        models=SimpleNamespace(generate_content=generate)))
    monkeypatch.setattr(ai.settings, "GEMINI_API_KEY", "test")
    monkeypatch.setattr(ai.settings, "GEMINI_MODEL", "primary")
    monkeypatch.setattr(ai.settings, "GEMINI_FALLBACK_MODEL", "gemini-3.1-flash-lite")
    reply = ai.chat_with_ai([{"role": "user", "text": "Hello"}], "[]", "{}")
    assert reply["text"] == "Hi"
    assert [call.kwargs["model"] for call in generate.call_args_list] == [
        "gemini-3.1-flash-lite", "primary"
    ]


def test_fallback_shares_timeout(monkeypatch):
    generate = Mock(side_effect=[TimeoutError(), SimpleNamespace(text="{}")])
    monkeypatch.setattr(ai, "_get_client", lambda: SimpleNamespace(
        models=SimpleNamespace(generate_content=generate)))
    monkeypatch.setattr(ai.settings, "GEMINI_MODEL", "primary")
    monkeypatch.setattr(ai.settings, "GEMINI_FALLBACK_MODEL", "backup")
    monkeypatch.setattr(ai.settings, "AI_REQUEST_TIMEOUT", 25)
    monkeypatch.setattr(ai, "time", SimpleNamespace(monotonic=Mock(side_effect=[0, 0, 12])))
    assert ai._generate(["test"]) == "{}"
    calls = [call.kwargs for call in generate.call_args_list]
    assert [c["model"] for c in calls] == ["primary", "backup"]
    assert [c["config"].http_options.timeout for c in calls] == [12500, 13000]


def test_seed_preserves_ids_and_matches_coordinates_by_google_id(db, monkeypatch, tmp_path):
    from openpyxl import Workbook
    from sqlalchemy.orm import sessionmaker
    from scripts import seed_recommendation_data as importer

    rec = db.get(PlaceRecommendationData, "0")
    rec.google_place_id = "google-0"
    rec.place = None
    rec.latitude = rec.longitude = None
    db.commit()
    workbook = Workbook()
    nav = workbook.active
    nav.title = "Aswan POIs & Navigation"
    nav.append(["poi_place_id", "poi_latitude", "poi_longitude", "address"])
    nav.append(["google-0", 24.1, 32.2, "Aswan"])
    data = workbook.create_sheet("Aswan Recommendation Knowledge")
    data.append(["google_place_id", "place_name"])
    data.append(["google-0", rec.place_name])
    path = tmp_path / "places.xlsx"
    workbook.save(path)
    monkeypatch.setattr(importer, "SessionLocal", sessionmaker(bind=db.get_bind()))
    for _ in range(2):
        importer.seed(path)
        db.expire_all()
        assert rec.place_id.startswith("poi-")
        assert (rec.latitude, rec.longitude) == (24.1, 32.2)
        assert db.query(Place).count() == 6
        assert db.query(PlaceRecommendationData).count() == 5


def test_lost_reply_is_replayed_without_duplicate_turn(db, monkeypatch):
    generate = Mock(return_value={"type": "chat", "text": "أهلاً"})
    monkeypatch.setattr(ai, "chat_with_ai", generate)
    def send(text):
        return service.chat(db, "u", None, text, request_id="test-request")

    result = send("مرحبا")
    assert send("مرحبا") == result
    assert generate.call_count == 1
    with pytest.raises(AppError):
        send("different message")


def test_message_language_overrides_interface(monkeypatch):
    monkeypatch.setattr(ai.settings, "GEMINI_API_KEY", "fake")
    generate = Mock(return_value='{"type":"chat","text":"تمام"}')
    monkeypatch.setattr(ai, "_generate", generate)
    ai.chat_with_ai([{"role": "user", "text": "عايز أزور فيلة"}], "", "", "en")
    prompt = generate.call_args.args[0][0]
    assert "latest user message" in prompt and "Respond in en" not in prompt


def test_infer_chat_filters_en_and_ar():
    assert ai.infer_chat_filters("How many restaurants do you know?") == ["Restaurant"]
    assert ai.infer_chat_filters("عايز مطاعم وكافيهات حلوة") == ["Restaurant", "Cafe"]
    assert ai.infer_chat_filters("أفضل فندق في أسوان") == ["Hotel"]
    assert ai.infer_chat_filters("Hello there!") is None


def test_chat_passes_catalog_counts_and_filtered_restaurants(db, monkeypatch):
    for i in range(10, 22):
        db.add(PlaceRecommendationData(
            id=str(i), place_name=f"Nile Grill {i}", category="Restaurant",
            budget_level="Low", local_recommendation=True, latitude=24.1, longitude=32.9,
            place=Place(id=f"p{i}", name_en=f"Nile Grill {i}", name_ar=f"مطعم {i}", category="food"),
        ))
    db.commit()

    captured = {}

    def fake_chat(history, candidates_ctx, prefs_ctx, language="en", intent=None, catalog_summary=None):
        captured["candidates_ctx"] = candidates_ctx
        captured["catalog_summary"] = catalog_summary
        return {"type": "chat", "text": "I know 12 restaurants."}

    with monkeypatch.context() as m:
        m.setattr(ai, "chat_with_ai", fake_chat)
        service.chat(db, "u", None, "How many restaurants do you know?")
    assert captured["catalog_summary"]["by_category"]["Restaurant"] == 12
    assert captured["catalog_summary"]["total"] == 17
    assert "Nile Grill 10" in captured["candidates_ctx"]
    assert "Place 0" not in captured["candidates_ctx"]

    monkeypatch.setattr(ai.settings, "GEMINI_API_KEY", "fake")
    generate = Mock(return_value='{"type":"chat","text":"12"}')
    monkeypatch.setattr(ai, "_generate", generate)
    ai.chat_with_ai([{"role": "user", "text": "How many?"}], "[]", "{}", catalog_summary=captured["catalog_summary"])
    context_sent = generate.call_args.args[0][1]
    assert "Catalog totals in full Aswani database" in context_sent
    assert '"Restaurant": 12' in context_sent
