"""AI regression tests. No Gemini credentials or shared database required."""
from types import SimpleNamespace
from unittest.mock import Mock

import pytest
from sqlalchemy import create_engine
from sqlalchemy.orm import Session

from app.core.errors import AppError
from app.db.models import Place, PlaceRecommendationData, User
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


def test_page_before_ranking(db, monkeypatch):
    def rank(records, prefs, language, count):
        assert count == len(records) == 2
        assert [r.id for r in records] == ["2", "3"]
        return [{"rec_id": "3", "reason": "History"}] * 2

    monkeypatch.setattr(ai, "rank_recommendations", rank)
    items, total = service.get_recommendations(db, "u", "history", page=2, limit=2)
    assert total == 5
    assert [item["place"]["id"] for item in items] == ["p3", "p2"]
    assert service.get_recommendations(db, "u", page=4, limit=2) == ([], 5)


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
