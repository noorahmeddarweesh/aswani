from typing import Optional

from pydantic import BaseModel, Field


class LatLng(BaseModel):
    latitude: float = Field(ge=-90, le=90)
    longitude: float = Field(ge=-180, le=180)


class ProofIn(BaseModel):
    """Check-in proof. Supports both flat latitude/longitude (mobile mock) and nested location."""

    method: Optional[str] = None  # gps | code
    latitude: Optional[float] = Field(default=None, ge=-90, le=90)
    longitude: Optional[float] = Field(default=None, ge=-180, le=180)
    location: Optional[LatLng] = None
    code: Optional[str] = Field(default=None, max_length=40)


class AnswerCheckIn(BaseModel):
    question_id: str
    option_id: str


class AnswerIn(BaseModel):
    question_id: str
    option_id: str


class AttemptIn(BaseModel):
    answers: list[AnswerIn]
