"""
app/routers/ai.py
─────────────────
AI endpoints: chat, recommendations, itineraries.
Implements the v0.5 API contract.
"""
from typing import Optional

from fastapi import APIRouter, Depends, Query, Request, Response
from sqlalchemy.orm import Session

from app.core.deps import Pagination, get_current_user_id, get_db
from app.core.limiter import limiter
from app.core.responses import ok, paginated
from app.schemas.ai import (
    ChatIn,
    ItineraryCreateIn,
    ItineraryRegenerateIn,
    StopAddIn,
    StopPatchIn,
)
from app.services import recommendation_service

router = APIRouter(prefix="/ai", tags=["AI"])


def _language(request: Request) -> str:
    accept = request.headers.get("accept-language", "en")
    return "ar" if accept.startswith("ar") else "en"


# ── Chat ─────────────────────────────────────────────────────────────────────

@router.post("/chat")
@limiter.limit("20/minute")
def chat(
    request: Request,
    response: Response,
    body: ChatIn,
    user_id: str = Depends(get_current_user_id),
    db: Session = Depends(get_db),
):
    result = recommendation_service.chat(
        db,
        user_id=user_id,
        conversation_id=body.conversation_id,
        message_text=body.message,
        request_id=body.request_id,
        intent=body.intent,
        itinerary_id=body.context.itinerary_id if body.context else None,
        language=_language(request),
    )
    return ok(result)


@router.get("/conversations/latest")
def latest_conversation(
    request: Request,
    user_id: str = Depends(get_current_user_id),
    db: Session = Depends(get_db),
):
    result = recommendation_service.get_latest_conversation(db, user_id)
    return ok(result)


@router.get("/conversations/{conversation_id}")
def get_conversation(
    conversation_id: str,
    request: Request,
    user_id: str = Depends(get_current_user_id),
    db: Session = Depends(get_db),
):
    result = recommendation_service.get_conversation(db, user_id, conversation_id)
    return ok(result)


# ── Recommendations ──────────────────────────────────────────────────────────

@router.get("/recommendations")
@limiter.limit("20/minute")
def get_recommendations(
    request: Request,
    response: Response,
    interest: Optional[str] = Query(None, pattern=r"^(history|nubian|nature|food|activities)?$"),
    q: Optional[str] = Query(None, max_length=200),
    pg: Pagination = Depends(),
    user_id: str = Depends(get_current_user_id),
    db: Session = Depends(get_db),
):
    items, total = recommendation_service.get_recommendations(
        db,
        user_id=user_id,
        interest=interest,
        q=q,
        page=pg.page,
        limit=pg.limit,
        language=_language(request),
    )
    return paginated(items, page=pg.page, limit=pg.limit, total=total)


# ── Itineraries ──────────────────────────────────────────────────────────────

@router.post("/itineraries", status_code=201)
@limiter.limit("20/minute")
def create_itinerary(
    request: Request,
    response: Response,
    body: ItineraryCreateIn,
    user_id: str = Depends(get_current_user_id),
    db: Session = Depends(get_db),
):
    result = recommendation_service.create_itinerary(
        db,
        user_id=user_id,
        days=body.days,
        interests=body.interests,
        prompt=body.prompt,
        conversation_id=body.conversation_id,
        language=_language(request),
    )
    return ok(result)


@router.get("/itineraries/{itinerary_id}")
def get_itinerary(
    itinerary_id: str,
    request: Request,
    user_id: str = Depends(get_current_user_id),
    db: Session = Depends(get_db),
):
    result = recommendation_service.get_itinerary(db, user_id, itinerary_id)
    return ok(result)


@router.post("/itineraries/{itinerary_id}/regenerate")
@limiter.limit("20/minute")
def regenerate_itinerary(
    itinerary_id: str,
    request: Request,
    response: Response,
    body: ItineraryRegenerateIn = ItineraryRegenerateIn(),
    user_id: str = Depends(get_current_user_id),
    db: Session = Depends(get_db),
):
    result = recommendation_service.regenerate_itinerary(
        db, user_id, itinerary_id, body.instruction, _language(request)
    )
    return ok(result)


@router.post("/itineraries/{itinerary_id}/stops", status_code=201)
def add_stop(
    itinerary_id: str,
    body: StopAddIn,
    request: Request,
    user_id: str = Depends(get_current_user_id),
    db: Session = Depends(get_db),
):
    result = recommendation_service.add_stop(
        db, user_id, itinerary_id,
        place_id=body.place_id,
        day=body.day,
        period=body.period,
        position=body.position,
        language=_language(request),
    )
    return ok(result)


@router.delete("/itineraries/{itinerary_id}/stops/{stop_id}", status_code=204)
def delete_stop(
    itinerary_id: str,
    stop_id: str,
    user_id: str = Depends(get_current_user_id),
    db: Session = Depends(get_db),
):
    recommendation_service.delete_stop(db, user_id, itinerary_id, stop_id)
    return Response(status_code=204)


@router.post("/itineraries/{itinerary_id}/stops/{stop_id}/replace")
@limiter.limit("20/minute")
def replace_stop(
    itinerary_id: str,
    stop_id: str,
    request: Request,
    response: Response,
    user_id: str = Depends(get_current_user_id),
    db: Session = Depends(get_db),
):
    result = recommendation_service.replace_stop(
        db, user_id, itinerary_id, stop_id, _language(request)
    )
    return ok(result)


@router.patch("/itineraries/{itinerary_id}/stops/{stop_id}")
def patch_stop(
    itinerary_id: str,
    stop_id: str,
    body: StopPatchIn,
    user_id: str = Depends(get_current_user_id),
    db: Session = Depends(get_db),
):
    # Reserved endpoint — not fully designed yet
    it = recommendation_service.get_itinerary(db, user_id, itinerary_id)
    return ok({"message": "reserved"})


@router.post("/itineraries/{itinerary_id}/save", status_code=204)
def save_itinerary(
    itinerary_id: str,
    user_id: str = Depends(get_current_user_id),
    db: Session = Depends(get_db),
):
    recommendation_service.save_itinerary(db, user_id, itinerary_id)
    return Response(status_code=204)


@router.delete("/itineraries/{itinerary_id}/save", status_code=204)
def unsave_itinerary(
    itinerary_id: str,
    user_id: str = Depends(get_current_user_id),
    db: Session = Depends(get_db),
):
    recommendation_service.unsave_itinerary(db, user_id, itinerary_id)
    return Response(status_code=204)
