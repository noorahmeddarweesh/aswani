"""
backend/app/deps.py
───────────────────
Re-exports dependencies from app.core.deps and provides typed DbSession and
CurrentUser (full User ORM instance) dependencies for Sprint 3 routers.
"""
from typing import Annotated

from fastapi import Depends
from sqlalchemy.orm import Session

from app.core.deps import *  # noqa: F403
from app.core.deps import get_current_user_id, get_db
from app.core.errors import AppError
from app.db.models import User

DbSession = Annotated[Session, Depends(get_db)]


def _get_current_user(
    user_id: Annotated[str, Depends(get_current_user_id)],
    db: DbSession,
) -> User:
    """Load authenticated user model from DB; raise 401 if not found."""
    user = db.get(User, user_id)
    if not user:
        raise AppError(401, "UNAUTHORIZED", "Missing, expired or invalid token")
    return user


CurrentUser = Annotated[User, Depends(_get_current_user)]
