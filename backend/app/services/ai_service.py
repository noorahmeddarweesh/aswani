"""
app/services/ai_service.py
───────────────────────────
Core AI service: Gemini client, prompt building, structured output parsing.
Handles chat, recommendations ranking, and itinerary generation.
"""
from __future__ import annotations

import httpx
import json
import logging
import time
from typing import Optional

from google import genai
from google.genai import errors, types
from sqlalchemy import String, cast, func, or_, select
from sqlalchemy.orm import Session, joinedload

from app.core.config import settings
from app.core.errors import AppError
from app.db.models import (
    Place,
    PlaceRecommendationData,
    UserPreferences,
)

logger = logging.getLogger(__name__)

# ── Gemini setup ─────────────────────────────────────────────────────────────

_client: genai.Client | None = None


def _get_client() -> genai.Client:
    global _client
    if _client is None:
        if not settings.GEMINI_API_KEY:
            raise AppError(503, "AI_UNAVAILABLE", "Gemini API key is not configured.")
        _client = genai.Client(api_key=settings.GEMINI_API_KEY)
    return _client


def _generate(
    prompt_parts: list[str], *, temperature: float = 0.7, prefer_lite: bool = False,
) -> str:
    client = _get_client()
    deadline = time.monotonic() + settings.AI_REQUEST_TIMEOUT
    models = [settings.GEMINI_MODEL]
    if settings.GEMINI_FALLBACK_MODEL and settings.GEMINI_FALLBACK_MODEL not in models:
        models.append(settings.GEMINI_FALLBACK_MODEL)
    if prefer_lite:
        # Prefer the lower latency model for chat and recommendation lists.
        models.sort(key=lambda model: "flash-lite" not in model)
    for index, model in enumerate(models):
        remaining = deadline - time.monotonic()
        if remaining <= 0:
            break
        try:
            response = client.models.generate_content(
                model=model,
                contents="\n\n".join(prompt_parts),
                config=types.GenerateContentConfig(
                    http_options=types.HttpOptions(
                        timeout=max(1, int(remaining * 1000 / (len(models) - index))),
                        retry_options=types.HttpRetryOptions(attempts=1),
                    ),
                    thinking_config=types.ThinkingConfig(thinking_level="LOW")
                    if "gemini-3" in model else None,
                    response_mime_type="application/json",
                    temperature=temperature,
                ),
            )
            if response.text:
                return response.text
            break
        except errors.APIError as exc:
            logger.warning("Gemini %s returned %s", model, exc.code)
            if exc.code not in (408, 429, 500, 502, 503, 504):
                break
        except Exception as exc:
            logger.warning("Gemini %s request failed (%s)", model, type(exc).__name__)
            if not isinstance(exc, (TimeoutError, httpx.TransportError)) and "Timeout" not in type(exc).__name__:
                break
    if time.monotonic() >= deadline:
        raise AppError(504, "AI_UNAVAILABLE", "AI request timed out. Please retry.")
    raise AppError(503, "AI_UNAVAILABLE", "AI is temporarily unavailable. Please retry.")


# ── Recommendation knowledge helpers ─────────────────────────────────────────

INTEREST_TO_CATEGORIES = {
    "history": ["Landmark", "Cultural Landmark", "Historical Landmark"],
    "nubian": ["Island", "Landmark", "Restaurant", "Cafe", "Cultural Landmark", "Museum"],
    "nature": ["Island", "Landmark"],
    "food": ["Restaurant", "Cafe"],
    "activities": ["Island", "Landmark", "Tourist Attraction"],
}

ACTIVITY_TAGS = (
    "boat", "sailing", "felucca", "cruise", "hiking", "walking", "tour",
    "sightseeing", "birds", "wildlife", "shopping", "photography", "kayaking",
)

INTEREST_TO_FLAGS = {
    "history": {"historical": True},
    "nature": {"nature": True},
}


def build_candidate_query(
    interest: Optional[str],
    q: Optional[str],
    user_prefs: Optional[UserPreferences],
):
    stmt = select(PlaceRecommendationData).options(joinedload(PlaceRecommendationData.place))

    if interest and interest in INTEREST_TO_CATEGORIES:
        cats = INTEREST_TO_CATEGORIES[interest]
        stmt = stmt.where(PlaceRecommendationData.category.in_(cats))

    flags = INTEREST_TO_FLAGS.get(interest or "", {})
    if flags.get("historical"):
        stmt = stmt.where(PlaceRecommendationData.historical.is_(True))
    if flags.get("nature"):
        stmt = stmt.where(PlaceRecommendationData.nature.is_(True))

    rec = PlaceRecommendationData
    tags = cast(rec.tags, String)
    if interest == "nubian":
        stmt = stmt.where(or_(
            rec.place.has(Place.category == "nubian"),
            *(field.ilike(f"%{word}%") for field in (rec.place_name, tags)
              for word in ("nubian", "نوبى", "نوبي", "النوبة")),
        ))
    if interest == "activities":
        stmt = stmt.where(or_(
            rec.category == "Tourist Attraction",
            *(tags.ilike(f'%"{tag}"%') for tag in ACTIVITY_TAGS),
        ))
    if q and q.strip():
        term = q.strip()
        stmt = stmt.where(or_(
            rec.place_name.icontains(term, autoescape=True),
            rec.place.has(or_(Place.name_en.icontains(term, autoescape=True),
                              Place.name_ar.icontains(term, autoescape=True))),
        ))

    if user_prefs:
        if user_prefs.purpose == "studying":
            stmt = stmt.where(PlaceRecommendationData.suitable_for_students.is_(True))
        if user_prefs.companions == "family":
            stmt = stmt.where(PlaceRecommendationData.suitable_for_family.is_(True))
        if user_prefs.companions == "kids":
            stmt = stmt.where(PlaceRecommendationData.suitable_for_kids.is_(True))
        if user_prefs.needs and "wheelchair" in user_prefs.needs:
            stmt = stmt.where(PlaceRecommendationData.wheelchair_accessible == "Yes")

    return stmt.where(
        PlaceRecommendationData.local_recommendation.is_(True),
        PlaceRecommendationData.place_id.isnot(None),
    )


def get_candidates(
    db: Session,
    interest: Optional[str] = None,
    q: Optional[str] = None,
    user_prefs: Optional[UserPreferences] = None,
    limit: int = 50,
    categories: Optional[list[str]] = None,
) -> list[PlaceRecommendationData]:
    stmt = build_candidate_query(interest, q, user_prefs)
    if categories:
        stmt = stmt.where(PlaceRecommendationData.category.in_(categories))
    stmt = stmt.where(
        PlaceRecommendationData.latitude.isnot(None),
        PlaceRecommendationData.longitude.isnot(None),
    )
    # Interleave categories so a small prompt still includes sights and food.
    rank = func.row_number().over(
        partition_by=PlaceRecommendationData.category, order_by=PlaceRecommendationData.id
    )
    stmt = stmt.order_by(rank, PlaceRecommendationData.id).limit(limit)
    return list(db.scalars(stmt).all())


CHAT_CATEGORY_KEYWORDS: dict[str, tuple[str, ...]] = {
    "Restaurant": ("restaurant", "restaurants", "food", "eat", "dinner", "lunch", "breakfast", "مطعم", "مطاعم", "أكل", "اكل", "غداء", "عشاء", "فطار"),
    "Cafe": ("cafe", "cafes", "café", "coffee", "tea", "كافيه", "كافيهات", "مقهى", "قهوة"),
    "Hotel": ("hotel", "hotels", "stay", "resort", "hostel", "guesthouse", "فندق", "فنادق", "إقامة", "اقامة", "منتجع"),
    "Island": ("island", "islands", "جزيرة", "جزر"),
    "Landmark": ("landmark", "landmarks", "temple", "museum", "monument", "obelisk", "attraction", "معلم", "معالم", "معبد", "متحف", "آثار", "اثار"),
}


def infer_chat_filters(message_text: str) -> Optional[list[str]]:
    """Return matching place categories mentioned in a chat message, or None."""
    lowered = (message_text or "").lower()
    matched = [
        cat
        for cat, keywords in CHAT_CATEGORY_KEYWORDS.items()
        if any(kw in lowered for kw in keywords)
    ]
    return matched or None


def get_catalog_counts(db: Session) -> dict:
    """Return real per-category and total place counts in the Aswani catalog."""
    rows = db.execute(
        select(PlaceRecommendationData.category, func.count(PlaceRecommendationData.id))
        .where(
            PlaceRecommendationData.local_recommendation.is_(True),
            PlaceRecommendationData.place_id.isnot(None),
        )
        .group_by(PlaceRecommendationData.category)
    ).all()
    by_category = {cat: int(cnt) for cat, cnt in rows if cat}
    return {"total": sum(by_category.values()), "by_category": by_category}


def candidates_to_context(candidates: list[PlaceRecommendationData]) -> str:
    items = []
    for c in candidates:
        items.append({
            "id": c.id,
            "name": c.place_name,
            "category": c.category,
            "budget": c.budget_level,
            "cost_egp": c.estimated_cost,
            "duration": c.recommended_duration,
            "best_time": c.best_visit_time,
            "crowd": c.crowd_level,
            "indoor_outdoor": c.indoor_outdoor,
            "tags": c.tags or [],
            "wheelchair": c.wheelchair_accessible,
            "photography": c.photography_rating,
            "historical": c.historical,
            "nature": c.nature,
            "lat": c.latitude,
            "lng": c.longitude,
        })
    return json.dumps(items, ensure_ascii=False)


def prefs_to_context(prefs: Optional[UserPreferences]) -> str:
    if not prefs:
        return "{}"
    return json.dumps({
        "persona": prefs.persona,
        "purpose": prefs.purpose,
        "stay_length": prefs.stay_length,
        "companions": prefs.companions,
        "interests": prefs.interests or [],
        "travel_styles": prefs.travel_styles or [],
        "needs": prefs.needs or [],
    }, ensure_ascii=False)


# ── LLM calls ───────────────────────────────────────────────────────────────

RECOMMEND_SYSTEM_PROMPT = """You are SYENU, the intelligent guide to Aswan, Egypt.
Selected interest: {interest}. Candidates are already ordered by local preference and visit signals.
Prioritize the selected interest and preserve this order for equally good matches.
Given a list of candidate places and the user's preferences, rank the best places
and write a one-line reason for each in {language}.

Rules:
- Output ONLY a JSON array of objects: [{{"rec_id": "...", "reason": "..."}}]
- rec_id is the id from the candidates list.
- reason is one sentence in {language} explaining why this place fits the user.
- Use ONLY information from the provided data. Never invent facts.
- Return all {count} items once each, ranked best first.
"""

CHAT_SYSTEM_PROMPT = """You are SYENU, the friendly and knowledgeable AI guide to Aswan, Egypt.
You help users discover places, plan trips, and learn about Aswan's culture.

Rules:
- Reply in the language the user explicitly requests, otherwise detect and use the language of the latest user message, including Arabic, Egyptian Arabic and any other language. Switch when the user switches.
- For short ambiguous replies, continue the user's previous language. Only if there is no language signal use the UI locale ({language}).
- Apply this to text, suggested reply labels, trip titles and stop descriptions. Keep JSON keys, IDs, type and period values unchanged. Database and history language do not override this rule.
- You may ONLY recommend specific named places from the provided shortlist. Never invent place names.
- The provided shortlist is a curated sample for this message from the full Aswani database. When asked how many places, restaurants, cafes, hotels, landmarks, or islands you know or exist in Aswan, report the exact counts from `Catalog totals in full Aswani database` (never count only the shortlist!).
- When the user asks to plan a day or trip, generate an itinerary using the provided places.
- Keep answers concise and helpful.
- If you generate an itinerary, output JSON: {{"type":"itinerary","title":"...","days":[{{"day":1,"stops":[{{"rec_id":"candidate id","name":"...","period":"morning|afternoon|evening","suggested_time":"HH:mm","description":"..."}}]}}]}}
- If it's a normal chat reply, output JSON: {{"type": "chat", "text": "...", "suggested_replies": [{{"id": "r1", "label": "..."}}]}}
"""

ITINERARY_SYSTEM_PROMPT = """You are SYENU, planning a {days}-day trip in Aswan for a user.

Rules:
- Use ONLY places from the provided candidates list.
- Output JSON: {{"title": "...", "days": [{{"day": 1, "stops": [{{"rec_id": "...", "name": "...", "period": "morning|afternoon|evening", "suggested_time": "HH:mm", "description": "one localized line"}}]}}]}}
- Each day should have 3-5 stops spread across morning, afternoon, and evening.
- suggested_time is Aswan local time (HH:mm, 24h).
- description is a short AI line about why to visit. Write the title and descriptions in the language explicitly requested or used by the user in their latest instruction or request. Fall back to {language} if ambiguous.
- Never repeat a place across days.
- Order stops logically by time and geography.
"""


def rank_recommendations(
    candidates: list[PlaceRecommendationData],
    user_prefs: Optional[UserPreferences],
    language: str = "en",
    interest: Optional[str] = None,
) -> list[dict]:
    if not candidates:
        return []
    if not settings.GEMINI_API_KEY:
        logger.warning("Recommendations using local scoring: Gemini key missing")
        return []

    prompt = RECOMMEND_SYSTEM_PROMPT.format(
        language=language, count=len(candidates), interest=interest or "general discovery",
    )
    try:
        result = json.loads(_generate([
            prompt, prefs_to_context(user_prefs), candidates_to_context(candidates),
        ], temperature=0, prefer_lite=True))
        if isinstance(result, list):
            return result
        logger.warning("Gemini recommendation response was not a list")
    except (AppError, ValueError, TypeError) as exc:
        logger.warning("Gemini ranking unavailable (%s)", type(exc).__name__)
    return []


def chat_with_ai(
    messages_history: list[dict],
    candidates_context: str,
    user_prefs_context: str,
    language: str = "en",
    intent: Optional[str] = None,
    catalog_summary: Optional[dict] = None,
) -> dict:
    if not settings.GEMINI_API_KEY:
        raise AppError(503, "AI_UNAVAILABLE", "Gemini API key is not configured.")

    system_prompt = CHAT_SYSTEM_PROMPT.format(language=language)
    if intent == "plan_day":
        system_prompt += (
            "\nThe user wants to plan a day trip. "
            "Generate an itinerary with 4-5 stops."
        )

    catalog_block = (
        f"Catalog totals in full Aswani database:\n{json.dumps(catalog_summary, ensure_ascii=False)}\n\n"
        if catalog_summary
        else ""
    )
    context_block = (
        f"User preferences:\n{user_prefs_context}\n\n"
        f"{catalog_block}"
        f"Curated places shortlist for this message:\n{candidates_context}\n\n"
    )

    history_text = "\n".join(
        f"{'User' if m['role'] == 'user' else 'Assistant'}: {m['text']}"
        for m in messages_history
    )

    try:
        text = _generate([system_prompt, context_block, history_text], prefer_lite=True)
        result = json.loads(text)
        if not isinstance(result, dict):
            raise AppError(503, "AI_UNAVAILABLE", "Invalid chat response.")
        return result
    except json.JSONDecodeError:
        return {"type": "chat", "text": text, "suggested_replies": []}



def generate_itinerary_with_ai(
    candidates: list[PlaceRecommendationData],
    user_prefs: Optional[UserPreferences],
    days: int = 1,
    language: str = "en",
    prompt: Optional[str] = None,
    instruction: Optional[str] = None,
) -> dict:
    if not settings.GEMINI_API_KEY:
        raise AppError(503, "AI_UNAVAILABLE", "Gemini API key is not configured.")

    system_prompt = ITINERARY_SYSTEM_PROMPT.format(days=days, language=language)
    user_msg = (
        f"User preferences:\n{prefs_to_context(user_prefs)}\n\n"
        f"Available places:\n{candidates_to_context(candidates)}\n\n"
    )
    if prompt:
        user_msg += f"User request: {prompt}\n"
    if instruction:
        user_msg += f"Additional instruction: {instruction}\n"
    user_msg += f"Plan a {days}-day trip."

    try:
        text = _generate([system_prompt, user_msg])
        return json.loads(text)
    except json.JSONDecodeError as exc:
        raise AppError(503, "AI_UNAVAILABLE", "Invalid itinerary response.") from exc
