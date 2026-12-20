from pydantic import BaseModel, Field


class LatLng(BaseModel):
    latitude: float = Field(ge=-90, le=90)
    longitude: float = Field(ge=-180, le=180)


class ProofIn(BaseModel):
    method: str
    latitude: float | None = Field(None, ge=-90, le=90)
    longitude: float | None = Field(None, ge=-180, le=180)
    location: LatLng | None = None
    accuracy_m: int | None = Field(None, ge=0)
    code: str | None = Field(None, max_length=40)


class AnswerCheckIn(BaseModel):
    question_id: str
    option_id: str


class AttemptIn(BaseModel):
    answers: list[AnswerCheckIn] = Field(max_length=500)
