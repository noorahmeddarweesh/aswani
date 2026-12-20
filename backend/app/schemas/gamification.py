from pydantic import BaseModel, Field


class ProofIn(BaseModel):
    method: str
    latitude: float | None = Field(None, ge=-90, le=90)
    longitude: float | None = Field(None, ge=-180, le=180)
    accuracy_m: int | None = Field(None, ge=0)
    code: str | None = Field(None, max_length=40)


class AnswerCheckIn(BaseModel):
    question_id: str
    option_id: str


class AttemptIn(BaseModel):
    answers: list[AnswerCheckIn] = Field(max_length=500)
