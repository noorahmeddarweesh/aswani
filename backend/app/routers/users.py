"""
app/routers/users.py
────────────────────
User profile, preferences, settings, avatar upload, and account deletion endpoints.
"""
from typing import Annotated, Optional
from fastapi import APIRouter, Depends, File, Response, UploadFile
from pydantic import BaseModel, ConfigDict, Field, field_validator
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.deps import get_current_user_id, get_db
from app.core.errors import AppError
from app.core.responses import ok
from app.core.validators import normalize_full_name
from app.db.models import DeletionRequest, User
from app.schemas.preferences import PreferencesIn
from app.services import auth_service, preferences_service, profile_service, storage_service

router = APIRouter(prefix="/users", tags=["Users"])

# Type aliases for dependency injection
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


class ProfileUpdateIn(BaseModel):
    model_config = ConfigDict(str_strip_whitespace=True)

    full_name: Optional[str] = None
    bio: Optional[str] = Field(default=None, max_length=300)
    city: Optional[str] = Field(default=None, max_length=80)

    @field_validator("full_name")
    @classmethod
    def _validate_full_name(cls, v: Optional[str]) -> Optional[str]:
        if v is None:
            return None
        try:
            return normalize_full_name(v)
        except ValueError:
            raise ValueError("INVALID_NAME")


class SettingsUpdateIn(BaseModel):
    language: Optional[str] = Field(default=None, pattern=r"^(?:ar|en)$")
    notifications_enabled: Optional[bool] = None


@router.get("/me")
def me(user_id: str = Depends(get_current_user_id), db: Session = Depends(get_db)):
    user = db.get(User, user_id)
    if not user:
        raise AppError(401, "UNAUTHORIZED", "User not found.")
    return ok(auth_service.user_to_dict(user))


@router.put("/preferences", status_code=204)
def put_preferences(
    body: PreferencesIn,
    user: CurrentUser,
    db: DbSession,
):
    # Delegate to service layer to save preferences
    preferences_service.save_preferences(db, user, body)
    return Response(status_code=204)


@router.get("/preferences")
def get_preferences(
    user_id: str = Depends(get_current_user_id),
    db: Session = Depends(get_db),
):
    prefs = preferences_service.get_preferences(db, user_id)
    return ok(prefs or {})


@router.patch("/me")
def update_profile(
    body: ProfileUpdateIn,
    user_id: str = Depends(get_current_user_id),
    db: Session = Depends(get_db),
):
    user = db.get(User, user_id)
    if not user:
        raise AppError(401, "UNAUTHORIZED", "User not found.")

    data = body.model_dump(exclude_unset=True)
    if data.get("full_name") is not None:
        user.full_name = data["full_name"]
    if "bio" in data:
        user.bio = data["bio"] or None
    if "city" in data:
        user.city = data["city"] or None

    db.commit()
    return ok(profile_service.get_profile(db, user_id))


@router.put("/me/avatar")
def upload_avatar(
    user_id: str = Depends(get_current_user_id),
    db: Session = Depends(get_db),
    avatar: UploadFile = File(...),
):
    user = db.get(User, user_id)
    if not user:
        raise AppError(401, "UNAUTHORIZED", "User not found.")

    items = storage_service.read_images([avatar], field="avatar", max_files=1)
    if not items:
        raise AppError(422, "VALIDATION_ERROR", "Avatar image is required.", {"avatar": "REQUIRED"})

    urls = storage_service.upload_images(items, folder="avatars")
    user.avatar = urls[0]
    db.commit()

    return ok({"avatar": user.avatar})


def _effective_language(user: User) -> str:
    prefs_lang = user.preferences.language if user.preferences else None
    return user.language or prefs_lang or "en"


@router.get("/settings")
def get_settings(
    user_id: str = Depends(get_current_user_id),
    db: Session = Depends(get_db),
):
    user = db.get(User, user_id)
    if not user:
        raise AppError(401, "UNAUTHORIZED", "User not found.")
    return ok({
        "language": _effective_language(user),
        "notifications_enabled": user.notifications_enabled,
    })


@router.patch("/settings")
def patch_settings(
    body: SettingsUpdateIn,
    user_id: str = Depends(get_current_user_id),
    db: Session = Depends(get_db),
):
    user = db.get(User, user_id)
    if not user:
        raise AppError(401, "UNAUTHORIZED", "User not found.")

    if body.notifications_enabled is not None:
        user.notifications_enabled = body.notifications_enabled

    if body.language is not None:
        user.language = body.language
        if user.preferences is not None:
            user.preferences.language = body.language

    db.commit()
    db.refresh(user)
    return ok({
        "language": _effective_language(user),
        "notifications_enabled": user.notifications_enabled,
    })


@router.post("/me/deletion-request", status_code=202)
def request_account_deletion(
    user_id: str = Depends(get_current_user_id),
    db: Session = Depends(get_db),
):
    existing = db.scalar(select(DeletionRequest.id).where(DeletionRequest.user_id == user_id))
    if existing:
        raise AppError(
            409,
            "DELETION_ALREADY_REQUESTED",
            "Account deletion was already requested.",
        )

    db.add(DeletionRequest(user_id=user_id, status="requested"))
    auth_service._revoke_all_sessions(db, user_id)
    try:
        db.commit()
    except IntegrityError:
        db.rollback()
        if not db.scalar(select(DeletionRequest.id).where(DeletionRequest.user_id == user_id)):
            raise
        raise AppError(
            409,
            "DELETION_ALREADY_REQUESTED",
            "Account deletion was already requested.",
        ) from None

    return ok({"status": "requested"})
