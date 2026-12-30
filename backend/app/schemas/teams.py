"""Pydantic schemas for Team Exploration."""
from __future__ import annotations

from typing import Literal, Optional

from pydantic import BaseModel, Field, field_validator


TeamIcon = Literal["compass", "landmark", "users", "gem"]
TeamVisibility = Literal["private", "public"]


class CreateTeamIn(BaseModel):
    name: str = Field(..., min_length=2, max_length=40)
    description: Optional[str] = Field(default=None, max_length=140)
    icon: TeamIcon = "compass"
    visibility: TeamVisibility = "private"

    @field_validator("name", mode="before")
    @classmethod
    def _trim_name(cls, v: str) -> str:
        if isinstance(v, str):
            return v.strip()
        return v

    @field_validator("description", mode="before")
    @classmethod
    def _trim_desc(cls, v: Optional[str]) -> Optional[str]:
        if isinstance(v, str):
            s = v.strip()
            return s or None
        return v


class SendInvitationsIn(BaseModel):
    user_ids: list[str] = Field(..., min_length=1, max_length=10)


class StartQuestIn(BaseModel):
    quest_id: str = Field(..., min_length=1, max_length=36)
