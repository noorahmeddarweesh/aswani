"""
app/schemas/ai.py
─────────────────
Pydantic request/response models for the AI endpoints (chat, recommendations, itineraries).
Matches the v0.5 API contract.
"""
from __future__ import annotations

from typing import Optional

from pydantic import BaseModel, Field


# ── Chat ─────────────────────────────────────────────────────────────────────

class ChatContext(BaseModel):
    itinerary_id: Optional[str] = None


class ChatIn(BaseModel):
    request_id: Optional[str] = Field(None, pattern=r"^[a-f0-9-]{36}$")
    conversation_id: Optional[str] = None
    message: str = Field(min_length=1, max_length=500)
    intent: Optional[str] = Field(None, pattern=r"^(plan_day)?$")
    context: Optional[ChatContext] = None


# ── Itineraries ──────────────────────────────────────────────────────────────

class ItineraryCreateIn(BaseModel):
    days: int = Field(1, ge=1, le=3)
    interests: Optional[list[str]] = None
    prompt: Optional[str] = Field(None, max_length=500)
    conversation_id: Optional[str] = None


class ItineraryRegenerateIn(BaseModel):
    instruction: Optional[str] = Field(None, max_length=300)


class StopAddIn(BaseModel):
    place_id: str
    day: int = Field(1, ge=1)
    period: str = Field(..., pattern=r"^(morning|afternoon|evening)$")
    position: Optional[int] = Field(None, ge=0)


class StopPatchIn(BaseModel):
    period: Optional[str] = Field(None, pattern=r"^(morning|afternoon|evening)$")
    suggested_time: Optional[str] = Field(None, pattern=r"^\d{2}:\d{2}$")
    position: Optional[int] = Field(None, ge=0)
