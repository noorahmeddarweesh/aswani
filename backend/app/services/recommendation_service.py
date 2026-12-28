"""
app/services/recommendation_service.py
───────────────────────────────────────
Business logic for AI recommendations, conversations, and itineraries.
Orchestrates SQL pre-filtering, Gemini calls, and DB persistence.
"""
from __future__ import annotations

import logging
import re
from uuid import NAMESPACE_URL, uuid5
from sqlalchemy.exc import IntegrityError
from typing import Optional

from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.core.errors import AppError
from app.core.security import as_utc
from app.db.models import (
    Conversation,
    Itinerary,
    ItineraryStop,
    Message,
    Place,
    PlaceRecommendationData,
    UserPreferences,
    utcnow,
)
from app.services import ai_service, recommendation_ranking as ranking
from app.services.places_service import place_to_dict

logger = logging.getLogger(__name__)


# ── Recommendations ──────────────────────────────────────────────────────────

def get_recommendations(
    db: Session,
    user_id: str,
    interest: Optional[str] = None,
    q: Optional[str] = None,
    page: int = 1,
    limit: int = 10,
    language: str = "en",
) -> tuple[list[dict], int]:
    prefs = db.get(UserPreferences, user_id)

    candidates, saved = ranking.ranked_candidates(db, user_id, prefs, interest, q)
    total = len(candidates)
    start = (page - 1) * limit
    if start >= total:
        return [], total

    # Only the strongest candidates go to Gemini. Keep the locally ranked tail
    # available for discovery without increasing inference cost on deeper pages.
    reasons = {}
    if start < ranking.SHORTLIST:
        top = candidates[:ranking.SHORTLIST]
        reasons = ranking.rerank(user_id, top, prefs, language, interest, q)
        by_id = {rec.id: rec for rec in top}
        candidates[:len(top)] = [by_id[rid] for rid in reasons] + [
            rec for rec in top if rec.id not in reasons
        ]

    results = []
    for rec in candidates[start:start + limit]:
        place = place_to_dict(rec.place, rec.place_id in saved)
        results.append({
            "place": place,
            "location_label": rec.address or place["city_ar" if language == "ar" else "city_en"],
            "reason": reasons.get(rec.id) or ranking.local_reason(rec, prefs, language, interest),
            "reason_source": "gemini" if rec.id in reasons else "local",
        })
    return results, total


def chat(
    db: Session,
    user_id: str,
    conversation_id: Optional[str],
    message_text: str,
    intent: Optional[str] = None,
    itinerary_id: Optional[str] = None,
    language: str = "en",
    request_id: Optional[str] = None,
) -> dict:
    # The two primary keys make a retried send atomic even across workers.
    def message_id(role):
        return str(uuid5(NAMESPACE_URL, f"aswani/chat/{user_id}/{request_id}/{role}"))

    def replay():
        previous = db.get(Message, message_id("user"))
        if previous is None:
            return None
        answer = db.get(Message, message_id("assistant"))
        if (previous.text != message_text or not answer
                or previous.conversation.user_id != user_id
                or (conversation_id and previous.conversation_id != conversation_id)
                or answer.conversation_id != previous.conversation_id):
            raise AppError(409, "REQUEST_CONFLICT", "Conflicting chat request.")
        return {"conversation_id": previous.conversation_id,
                "user_message": _message_to_dict(previous),
                "assistant_message": _message_to_dict(answer)}

    if request_id and (saved := replay()):
        return saved
    # Get or create conversation
    if conversation_id:
        convo = db.get(Conversation, conversation_id)
        if not convo or convo.user_id != user_id:
            raise AppError(404, "CONVERSATION_NOT_FOUND", "Conversation not found.")
    else:
        convo = Conversation(user_id=user_id)


    # Build context
    prefs = db.get(UserPreferences, user_id)
    categories = ai_service.infer_chat_filters(message_text)
    catalog_summary = ai_service.get_catalog_counts(db)
    candidates = ai_service.get_candidates(
        db, user_prefs=prefs, categories=categories, limit=28
    )
    if categories and len(candidates) < 5:
        candidates = ai_service.get_candidates(
            db, user_prefs=None, categories=categories, limit=28
        ) or ai_service.get_candidates(db, user_prefs=prefs, limit=28)
    candidates_ctx = ai_service.candidates_to_context(candidates)
    prefs_ctx = ai_service.prefs_to_context(prefs)

    # Load conversation history (last 20 messages for context window)
    history = db.scalars(
        select(Message)
        .where(Message.conversation_id == convo.id)
        .order_by(Message.created_at.desc())
        .limit(20)
    ).all() if conversation_id else []
    history_dicts = [{"role": m.role, "text": m.text} for m in reversed(history)]
    history_dicts.append({"role": "user", "text": message_text})

    # Call Gemini
    ai_result = ai_service.chat_with_ai(
        history_dicts, candidates_ctx, prefs_ctx, language, intent, catalog_summary
    )

    # Avoid holding a database write lock while waiting for Gemini.
    if not conversation_id:
        db.add(convo)
        db.flush()
    # Flush both messages together once the response is ready.
    user_msg = Message(conversation_id=convo.id, role="user", text=message_text)

    # Process AI response
    attachments = []
    suggested_replies = []
    assistant_text = ""

    if ai_result.get("type") == "itinerary":
        itinerary = _create_itinerary_from_ai(
            db, user_id, ai_result, convo.id, candidates
        )
        attachments = [{"type": "itinerary", "itinerary_id": itinerary.id}]
        assistant_text = ai_result.get("title", "Here's your plan!")
    else:
        assistant_text = ai_result.get("text", "")
        suggested_replies = ai_result.get("suggested_replies", [])

    # Save assistant message
    assistant_msg = Message(
        conversation_id=convo.id,
        role="assistant",
        text=assistant_text,
        attachments=attachments,
        suggested_replies=suggested_replies,
    )
    if request_id:
        user_msg.id = message_id("user")
        assistant_msg.id = message_id("assistant")
    db.add_all([user_msg, assistant_msg])

    convo.updated_at = utcnow()
    try:
        db.commit()
    except IntegrityError:
        db.rollback()
        if request_id and (saved := replay()):
            return saved
        raise

    return {
        "conversation_id": convo.id,
        "user_message": _message_to_dict(user_msg),
        "assistant_message": _message_to_dict(assistant_msg),
    }


def get_latest_conversation(db: Session, user_id: str) -> dict:
    convo = db.scalar(
        select(Conversation)
        .where(Conversation.user_id == user_id)
        .order_by(Conversation.updated_at.desc())
        .limit(1)
    )
    if not convo:
        raise AppError(404, "CONVERSATION_NOT_FOUND", "No conversations found.")
    return _conversation_to_dict(db, convo)


def get_conversation(db: Session, user_id: str, conversation_id: str) -> dict:
    convo = db.get(Conversation, conversation_id)
    if not convo or convo.user_id != user_id:
        raise AppError(404, "CONVERSATION_NOT_FOUND", "Conversation not found.")
    return _conversation_to_dict(db, convo)


def _conversation_to_dict(db: Session, convo: Conversation) -> dict:
    messages = db.scalars(
        select(Message)
        .where(Message.conversation_id == convo.id)
        .order_by(Message.created_at.asc())
        .limit(50)
    ).all()
    return {
        "id": convo.id,
        "updated_at": convo.updated_at.isoformat(),
        "messages": [_message_to_dict(m) for m in messages],
    }


def _message_to_dict(msg: Message) -> dict:
    return {
        "id": msg.id,
        "role": msg.role,
        "text": msg.text,
        "created_at": as_utc(msg.created_at).isoformat() if msg.created_at else utcnow().isoformat(),
        "attachments": msg.attachments or [],
        "suggested_replies": msg.suggested_replies or [],
    }


# ── Itineraries ──────────────────────────────────────────────────────────────

def create_itinerary(
    db: Session,
    user_id: str,
    days: int = 1,
    interests: Optional[list[str]] = None,
    prompt: Optional[str] = None,
    conversation_id: Optional[str] = None,
    language: str = "en",
) -> dict:
    prefs = db.get(UserPreferences, user_id)
    interest = (interests[0] if interests else None)
    candidates = ai_service.get_candidates(db, interest=interest, user_prefs=prefs, limit=max(12, days * 6))

    if not candidates:
        raise AppError(503, "AI_UNAVAILABLE", "Not enough places to build an itinerary.")

    ai_result = ai_service.generate_itinerary_with_ai(
        candidates, prefs, days, language, prompt
    )

    itinerary = _create_itinerary_from_ai(
        db, user_id, ai_result, conversation_id, candidates, days
    )
    db.commit()
    return _itinerary_to_dict(itinerary)


def _create_itinerary_from_ai(
    db: Session,
    user_id: str,
    ai_result: dict,
    conversation_id: Optional[str],
    candidates: list[PlaceRecommendationData],
    expected_days: int | None = None,
) -> Itinerary:
    stops, day_count = _build_stops(ai_result, candidates, expected_days)
    itinerary = Itinerary(
        user_id=user_id, conversation_id=conversation_id,
        title=str(ai_result.get("title") or "Your trip in Aswan")[:300],
        day_count=day_count, stops=stops,
    )
    db.add(itinerary)
    db.flush()
    return itinerary


def _build_stops(ai_result, candidates, expected_days):
    """Validate a complete replacement before changing a persisted itinerary."""
    invalid = AppError(503, "AI_UNAVAILABLE", "Could not build a complete itinerary. Please retry.")
    if not isinstance(ai_result, dict):
        raise invalid
    days = ai_result.get("days") or [{"day": 1, "stops": ai_result.get("stops")}]
    if not isinstance(days, list) or not 1 <= len(days) <= 3:
        raise invalid
    if expected_days is not None and len(days) != expected_days:
        raise invalid
    by_id = {c.id: c for c in candidates}
    by_place = {c.place_id: c for c in candidates if c.place_id}
    by_name = {}
    for rec in candidates:
        key = rec.place_name.casefold()
        by_name[key] = rec if key not in by_name else None
    used = set()
    stops = []
    times = {"morning": "09:00", "afternoon": "14:00", "evening": "18:00"}
    for day, data in enumerate(days, 1):
        if not isinstance(data, dict) or data.get("day", day) != day or not isinstance(data.get("stops"), list):
            raise invalid
        start = len(stops)
        for item in data["stops"]:
            if not isinstance(item, dict):
                continue
            rec = (by_id.get(str(item.get("rec_id"))) or by_place.get(str(item.get("place_id")))
                   or by_name.get(str(item.get("name")).casefold()))
            if not rec or not rec.place_id or rec.place_id in used:
                continue
            if rec.latitude is None or rec.longitude is None:
                continue
            period = str(item.get("period", "morning"))
            when = str(item.get("suggested_time") or times.get(period, ""))
            if period not in times or not re.fullmatch(r"(?:[01]\d|2[0-3]):[0-5]\d", when):
                continue
            used.add(rec.place_id)
            stops.append(ItineraryStop(
                place_id=rec.place_id, day=day, period=period, suggested_time=when,
                position=len(stops), name=rec.place_name,
                location_label=(rec.address or rec.place.location_en or "Aswan")[:300],
                description=str(item.get("description") or "")[:500],
                image=rec.place.image or "", latitude=rec.latitude, longitude=rec.longitude,
            ))
        if len(stops) == start:
            raise invalid
    return stops, len(days)


def get_itinerary(db: Session, user_id: str, itinerary_id: str) -> dict:
    it = db.get(Itinerary, itinerary_id)
    if not it or it.user_id != user_id:
        raise AppError(404, "ITINERARY_NOT_FOUND", "Itinerary not found.")
    return _itinerary_to_dict(it)


def regenerate_itinerary(
    db: Session,
    user_id: str,
    itinerary_id: str,
    instruction: Optional[str] = None,
    language: str = "en",
) -> dict:
    it = db.get(Itinerary, itinerary_id)
    if not it or it.user_id != user_id:
        raise AppError(404, "ITINERARY_NOT_FOUND", "Itinerary not found.")

    prefs = db.get(UserPreferences, user_id)
    candidates = ai_service.get_candidates(db, user_prefs=prefs, limit=max(12, it.day_count * 6))

    ai_result = ai_service.generate_itinerary_with_ai(
        candidates, prefs, it.day_count, language, instruction=instruction
    )

    stops, _ = _build_stops(ai_result, candidates, it.day_count)
    it.stops.clear()
    db.flush()
    it.stops = stops
    it.title = str(ai_result.get("title") or it.title)[:300]
    it.updated_at = utcnow()
    db.commit()
    return _itinerary_to_dict(it)


def add_stop(
    db: Session,
    user_id: str,
    itinerary_id: str,
    place_id: str,
    day: int,
    period: str,
    position: Optional[int] = None,
    language: str = "en",
) -> dict:
    it = db.get(Itinerary, itinerary_id)
    if not it or it.user_id != user_id:
        raise AppError(404, "ITINERARY_NOT_FOUND", "Itinerary not found.")

    place = db.get(Place, place_id)
    if not place:
        raise AppError(404, "PLACE_NOT_FOUND", "Place not found.")

    # Check duplicate
    existing = db.scalar(
        select(ItineraryStop).where(
            ItineraryStop.itinerary_id == itinerary_id,
            ItineraryStop.place_id == place_id,
        )
    )
    if existing:
        raise AppError(409, "STOP_ALREADY_IN_PLAN", "This place is already in the plan.")

    # Determine position
    if position is None:
        max_pos = db.scalar(
            select(func.max(ItineraryStop.position)).where(
                ItineraryStop.itinerary_id == itinerary_id,
                ItineraryStop.day == day,
                ItineraryStop.period == period,
            )
        )
        position = (max_pos or 0) + 1

    time_map = {"morning": "09:00", "afternoon": "14:00", "evening": "18:00"}

    rec = db.scalar(
        select(PlaceRecommendationData).where(
            PlaceRecommendationData.place_id == place_id
        ).limit(1)
    )

    stop = ItineraryStop(
        itinerary_id=itinerary_id,
        place_id=place_id,
        day=day,
        period=period,
        suggested_time=time_map.get(period, "12:00"),
        position=position,
        name=place.name_en,
        location_label=place.location_en or "Aswan",
        description="",
        image=place.image or "",
        latitude=rec.latitude if rec else None,
        longitude=rec.longitude if rec else None,
    )
    db.add(stop)
    it.updated_at = utcnow()
    db.commit()
    return _stop_to_dict(stop)


def delete_stop(
    db: Session, user_id: str, itinerary_id: str, stop_id: str
) -> None:
    it = db.get(Itinerary, itinerary_id)
    if not it or it.user_id != user_id:
        raise AppError(404, "ITINERARY_NOT_FOUND", "Itinerary not found.")

    stop = db.get(ItineraryStop, stop_id)
    if not stop or stop.itinerary_id != itinerary_id:
        raise AppError(404, "STOP_NOT_FOUND", "Stop not found.")

    db.delete(stop)
    it.updated_at = utcnow()
    db.commit()


def replace_stop(
    db: Session, user_id: str, itinerary_id: str, stop_id: str, language: str = "en"
) -> dict:
    it = db.get(Itinerary, itinerary_id)
    if not it or it.user_id != user_id:
        raise AppError(404, "ITINERARY_NOT_FOUND", "Itinerary not found.")

    old_stop = db.get(ItineraryStop, stop_id)
    if not old_stop or old_stop.itinerary_id != itinerary_id:
        raise AppError(404, "STOP_NOT_FOUND", "Stop not found.")

    # Find all place_ids already in this itinerary
    used_ids = set(db.scalars(
        select(ItineraryStop.place_id).where(
            ItineraryStop.itinerary_id == itinerary_id
        )
    ).all())

    # Find an alternative from recommendation data
    alt = db.scalar(
        select(PlaceRecommendationData).where(
            PlaceRecommendationData.place_id.isnot(None),
            PlaceRecommendationData.place_id.notin_(used_ids),
        ).limit(1)
    )
    if not alt or not alt.place_id:
        raise AppError(409, "NO_ALTERNATIVE_AVAILABLE", "No suitable alternative found.")

    place = db.get(Place, alt.place_id)
    if not place:
        raise AppError(409, "NO_ALTERNATIVE_AVAILABLE", "No suitable alternative found.")

    # Replace
    db.delete(old_stop)
    db.flush()

    new_stop = ItineraryStop(
        itinerary_id=itinerary_id,
        place_id=alt.place_id,
        day=old_stop.day,
        period=old_stop.period,
        suggested_time=old_stop.suggested_time,
        position=old_stop.position,
        name=place.name_en,
        location_label=place.location_en or "Aswan",
        description="",
        image=place.image or "",
        latitude=alt.latitude,
        longitude=alt.longitude,
    )
    db.add(new_stop)
    it.updated_at = utcnow()
    db.commit()
    return _stop_to_dict(new_stop)


def save_itinerary(db: Session, user_id: str, itinerary_id: str) -> None:
    it = db.get(Itinerary, itinerary_id)
    if not it or it.user_id != user_id:
        raise AppError(404, "ITINERARY_NOT_FOUND", "Itinerary not found.")
    it.is_saved = True
    db.commit()


def unsave_itinerary(db: Session, user_id: str, itinerary_id: str) -> None:
    it = db.get(Itinerary, itinerary_id)
    if not it or it.user_id != user_id:
        raise AppError(404, "ITINERARY_NOT_FOUND", "Itinerary not found.")
    it.is_saved = False
    db.commit()


# ── Serialization ────────────────────────────────────────────────────────────

def _itinerary_to_dict(it: Itinerary) -> dict:
    days_map: dict[int, list] = {}
    for stop in sorted(it.stops, key=lambda s: (s.day, s.position)):
        days_map.setdefault(stop.day, []).append(_stop_to_dict(stop))

    return {
        "id": it.id,
        "title": it.title,
        "conversation_id": it.conversation_id,
        "day_count": it.day_count,
        "is_saved": it.is_saved,
        "created_at": it.created_at.isoformat() if it.created_at else "",
        "updated_at": it.updated_at.isoformat() if it.updated_at else "",
        "days": [
            {"day": day_num, "stops": stops}
            for day_num, stops in sorted(days_map.items())
        ],
    }


def _stop_to_dict(stop: ItineraryStop) -> dict:
    return {
        "id": stop.id,
        "place_id": stop.place_id,
        "period": stop.period,
        "suggested_time": stop.suggested_time,
        "name": stop.name,
        "location_label": stop.location_label,
        "description": stop.description,
        "image": stop.image,
        "latitude": stop.latitude,
        "longitude": stop.longitude,
    }
