"""
app/db/models.py
────────────────
SQLAlchemy 2.0 ORM models for Aswani (Sprint 1 + Sprint 2).
Covers all 20 tables:
  1. users
  2. user_preferences
  3. refresh_tokens
  4. password_reset_codes
  5. places
  6. bookmarks
  7. posts
  8. post_likes
  9. post_bookmarks
  10. comments
  11. highlights
  12. culture_themes
  13. stories
  14. story_saves
  15. guides
  16. guide_requests
  17. guide_applications
  18. place_reports
  19. contributions
  20. deletion_requests

All IDs are UUID strings (String(36)) or explicit slugs (places, themes, stories).
Timestamps are UTC DateTime with timezone=True.
"""
from __future__ import annotations

import uuid
from datetime import date as dt_date, datetime, timezone
from typing import Optional

from sqlalchemy import (
    JSON,
    Boolean,
    Date,
    DateTime,
    Float,
    ForeignKey,
    Index,
    Integer,
    String,
    Text,
    UniqueConstraint,
    true,
)
from sqlalchemy import func, text
from sqlalchemy.dialects.postgresql import JSONB
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.db.session import Base

# JSONB on PostgreSQL for indexing and performance; standard JSON on SQLite for tests
JsonType = JSON().with_variant(JSONB(), "postgresql")


def new_id() -> str:
    """Generate a random UUIDv4 string."""
    return str(uuid.uuid4())


def utcnow() -> datetime:
    """Return timezone-aware current UTC time."""
    return datetime.now(timezone.utc)


# ─── 1. Users ─────────────────────────────────────────────────────────────────

class User(Base):
    __tablename__ = "users"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    full_name: Mapped[str] = mapped_column(String(120), nullable=False)
    identifier: Mapped[str] = mapped_column(String(255), unique=True, index=True, nullable=False)
    password_hash: Mapped[str] = mapped_column(String(255), nullable=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)

    # Sprint 2 columns
    avatar: Mapped[Optional[str]] = mapped_column(String(500), nullable=True)
    city: Mapped[Optional[str]] = mapped_column(String(100), nullable=True)
    bio: Mapped[Optional[str]] = mapped_column(String(500), nullable=True)
    notifications_enabled: Mapped[bool] = mapped_column(
        Boolean, default=True, server_default=true(), nullable=False
    )
    language: Mapped[Optional[str]] = mapped_column(String(5), nullable=True)

    # Relationships
    preferences: Mapped[Optional["UserPreferences"]] = relationship(
        back_populates="user", uselist=False, cascade="all, delete-orphan"
    )
    refresh_tokens: Mapped[list["RefreshToken"]] = relationship(
        back_populates="user", cascade="all, delete-orphan"
    )
    deletion_request: Mapped[Optional["DeletionRequest"]] = relationship(
        back_populates="user", uselist=False, cascade="all, delete-orphan"
    )


# ─── 2. User Preferences ──────────────────────────────────────────────────────

class UserPreferences(Base):
    __tablename__ = "user_preferences"

    user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), primary_key=True
    )
    persona: Mapped[Optional[str]] = mapped_column(String(20), nullable=True)
    purpose: Mapped[Optional[str]] = mapped_column(String(20), nullable=True)
    stay_length: Mapped[Optional[str]] = mapped_column(String(20), nullable=True)
    companions: Mapped[Optional[str]] = mapped_column(String(20), nullable=True)
    language: Mapped[Optional[str]] = mapped_column(String(5), nullable=True)  # ar | en
    interests: Mapped[list] = mapped_column(JsonType, default=list)
    travel_styles: Mapped[list] = mapped_column(JsonType, default=list)
    needs: Mapped[list] = mapped_column(JsonType, default=list)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow, onupdate=utcnow
    )

    user: Mapped["User"] = relationship(back_populates="preferences")


# ─── 3. Refresh Tokens ────────────────────────────────────────────────────────

class RefreshToken(Base):
    __tablename__ = "refresh_tokens"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), index=True, nullable=False
    )
    token_hash: Mapped[str] = mapped_column(String(64), unique=True, index=True, nullable=False)
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    revoked_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)

    user: Mapped["User"] = relationship(back_populates="refresh_tokens")


# ─── 4. Password Reset Codes ──────────────────────────────────────────────────

class PasswordResetCode(Base):
    __tablename__ = "password_reset_codes"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), index=True, nullable=False
    )
    code_hash: Mapped[str] = mapped_column(String(64), nullable=False)
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    used_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    attempts: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)


# ─── 5. Places ────────────────────────────────────────────────────────────────

class Place(Base):
    __tablename__ = "places"

    id: Mapped[str] = mapped_column(String(64), primary_key=True)  # slug: philae, nubian-village
    category: Mapped[str] = mapped_column(String(20), index=True, nullable=False)  # history | nubian | nature | food
    name_en: Mapped[str] = mapped_column(String(200), nullable=False)
    name_ar: Mapped[str] = mapped_column(String(200), nullable=False)
    label_en: Mapped[str] = mapped_column(String(200), default="", server_default="")
    label_ar: Mapped[str] = mapped_column(String(200), default="", server_default="")
    tagline_en: Mapped[str] = mapped_column(String(300), default="", server_default="")
    tagline_ar: Mapped[str] = mapped_column(String(300), default="", server_default="")
    city_en: Mapped[str] = mapped_column(String(100), default="Aswan", server_default="Aswan")
    city_ar: Mapped[str] = mapped_column(String(100), default="أسوان", server_default="أسوان")
    image: Mapped[str] = mapped_column(String(500), default="", server_default="")
    is_curated: Mapped[bool] = mapped_column(Boolean, default=False, server_default="false", index=True)
    is_editors_pick: Mapped[bool] = mapped_column(Boolean, default=False, server_default="false")
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)

    # Sprint 2 extended columns
    location_en: Mapped[str] = mapped_column(String(200), default="", server_default="")
    location_ar: Mapped[str] = mapped_column(String(200), default="", server_default="")
    about_en: Mapped[str] = mapped_column(Text, default="", server_default="")
    about_ar: Mapped[str] = mapped_column(Text, default="", server_default="")
    images: Mapped[Optional[list]] = mapped_column(JsonType, default=list)
    facts: Mapped[Optional[list]] = mapped_column(JsonType, default=list)


# ─── 6. Bookmarks ─────────────────────────────────────────────────────────────

class Bookmark(Base):
    __tablename__ = "bookmarks"

    user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), primary_key=True
    )
    place_id: Mapped[str] = mapped_column(
        ForeignKey("places.id", ondelete="CASCADE"), primary_key=True
    )
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)


# ─── 7. Community: Posts ──────────────────────────────────────────────────────

class Post(Base):
    __tablename__ = "posts"
    __table_args__ = (
        Index("ix_posts_category_created", "category", "created_at"),
    )

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), index=True, nullable=False
    )
    caption: Mapped[str] = mapped_column(String(2000), nullable=False)
    location: Mapped[Optional[str]] = mapped_column(String(200), nullable=True)
    category: Mapped[str] = mapped_column(String(20), nullable=False)  # local_experience | nubian | nile | food | other
    images: Mapped[list] = mapped_column(JsonType, default=list)
    like_count: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    comment_count: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow, index=True
    )

    author: Mapped["User"] = relationship()


# ─── 8. Community: Post Likes ─────────────────────────────────────────────────

class PostLike(Base):
    __tablename__ = "post_likes"

    user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), primary_key=True
    )
    post_id: Mapped[str] = mapped_column(
        ForeignKey("posts.id", ondelete="CASCADE"), primary_key=True
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow, index=True
    )


# ─── 9. Community: Post Bookmarks ─────────────────────────────────────────────

class PostBookmark(Base):
    __tablename__ = "post_bookmarks"

    user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), primary_key=True
    )
    post_id: Mapped[str] = mapped_column(
        ForeignKey("posts.id", ondelete="CASCADE"), primary_key=True
    )
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)


# ─── 10. Community: Comments ──────────────────────────────────────────────────

class Comment(Base):
    __tablename__ = "comments"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    post_id: Mapped[str] = mapped_column(
        ForeignKey("posts.id", ondelete="CASCADE"), index=True, nullable=False
    )
    user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), index=True, nullable=False
    )
    text: Mapped[str] = mapped_column(String(1000), nullable=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)

    author: Mapped["User"] = relationship()


# ─── 11. Community: Story Highlights ──────────────────────────────────────────

class Highlight(Base):
    __tablename__ = "highlights"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    title_en: Mapped[str] = mapped_column(String(100), nullable=False)
    title_ar: Mapped[str] = mapped_column(String(100), nullable=False)
    cover_image: Mapped[str] = mapped_column(String(500), default="", server_default="")
    category: Mapped[str] = mapped_column(String(20), nullable=False)
    sort_order: Mapped[int] = mapped_column(Integer, default=0, server_default="0")


# ─── 12. Culture: Themes ──────────────────────────────────────────────────────

class CultureTheme(Base):
    __tablename__ = "culture_themes"

    id: Mapped[str] = mapped_column(String(30), primary_key=True)  # nubian_heritage, ancient_history, etc.
    title_en: Mapped[str] = mapped_column(String(100), nullable=False)
    title_ar: Mapped[str] = mapped_column(String(100), nullable=False)
    image: Mapped[str] = mapped_column(String(500), default="", server_default="")
    sort_order: Mapped[int] = mapped_column(Integer, default=0, server_default="0")


# ─── 13. Culture: Stories ─────────────────────────────────────────────────────

class Story(Base):
    __tablename__ = "stories"

    __table_args__ = (
        # only one featured story in the whole table
        Index("uq_stories_one_featured", "is_featured", unique=True, postgresql_where=text("is_featured"), sqlite_where=text("is_featured")),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=new_id)
    theme: Mapped[str] = mapped_column(String(30), index=True, nullable=False)
    title_en: Mapped[str] = mapped_column(String(200), nullable=False)
    title_ar: Mapped[str] = mapped_column(String(200), nullable=False)
    label_en: Mapped[str] = mapped_column(String(100), default="", server_default="")
    label_ar: Mapped[str] = mapped_column(String(100), default="", server_default="")
    location_en: Mapped[Optional[str]] = mapped_column(String(100), nullable=True)
    location_ar: Mapped[Optional[str]] = mapped_column(String(100), nullable=True)
    cover_image: Mapped[str] = mapped_column(String(500), default="", server_default="")
    read_minutes: Mapped[int] = mapped_column(Integer, default=3, server_default="3")
    is_sample: Mapped[bool] = mapped_column(Boolean, default=True, server_default="true")
    is_featured: Mapped[bool] = mapped_column(Boolean, default=False, server_default="false")
    selected_rank: Mapped[Optional[int]] = mapped_column(Integer)  # "Selected reads" order (empty = not shown)
    blocks: Mapped[list] = mapped_column(JsonType, default=list)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow, index=True
    )


# ─── 14. Culture: Story Saves ─────────────────────────────────────────────────

class StorySave(Base):
    __tablename__ = "story_saves"

    user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), primary_key=True
    )
    story_id: Mapped[str] = mapped_column(
        ForeignKey("stories.id", ondelete="CASCADE"), primary_key=True
    )
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)


# ─── 15. Local Guides ─────────────────────────────────────────────────────────

class Guide(Base):
    __tablename__ = "guides"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    user_id: Mapped[Optional[str]] = mapped_column(
        ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )
    full_name: Mapped[str] = mapped_column(String(120), nullable=False)
    photo: Mapped[Optional[str]] = mapped_column(String(500), nullable=True)
    city: Mapped[str] = mapped_column(String(100), default="Aswan", server_default="Aswan")
    tagline: Mapped[str] = mapped_column(String(200), default="", server_default="")
    languages: Mapped[list] = mapped_column(JsonType, default=list)
    specialties: Mapped[list] = mapped_column(JsonType, default=list)
    durations: Mapped[list] = mapped_column(JsonType, default=list)
    bio: Mapped[str] = mapped_column(Text, default="", server_default="")
    is_featured: Mapped[bool] = mapped_column(Boolean, default=False, server_default="false")
    is_verified: Mapped[bool] = mapped_column(Boolean, default=False, server_default="false")
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow, server_default=func.now())


# ─── 16. Guide Requests ───────────────────────────────────────────────────────

class GuideRequest(Base):
    __tablename__ = "guide_requests"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), index=True, nullable=False
    )
    guide_id: Mapped[str] = mapped_column(
        ForeignKey("guides.id", ondelete="CASCADE"), index=True, nullable=False
    )
    date: Mapped[dt_date] = mapped_column(Date, nullable=False)
    duration: Mapped[str] = mapped_column(String(20), nullable=False)
    duration_hours: Mapped[Optional[int]] = mapped_column(Integer, nullable=True)
    start_time: Mapped[str] = mapped_column(String(5), nullable=False)  # HH:mm
    group_size: Mapped[int] = mapped_column(Integer, nullable=False)
    language: Mapped[str] = mapped_column(String(5), nullable=False)
    interests: Mapped[list] = mapped_column(JsonType, default=list)
    notes: Mapped[Optional[str]] = mapped_column(String(1000), nullable=True)
    status: Mapped[str] = mapped_column(String(20), default="pending", server_default="pending")
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow, index=True
    )

    guide: Mapped["Guide"] = relationship()


# ─── 17. Guide Applications ───────────────────────────────────────────────────

class GuideApplication(Base):
    __tablename__ = "guide_applications"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), unique=True, nullable=False
    )
    full_name: Mapped[str] = mapped_column(String(120), nullable=False)
    languages: Mapped[list] = mapped_column(JsonType, default=list)
    specialties: Mapped[list] = mapped_column(JsonType, default=list)
    durations: Mapped[list] = mapped_column(JsonType, default=list)
    bio: Mapped[str] = mapped_column(Text, default="", server_default="")
    contact: Mapped[str] = mapped_column(String(20), nullable=False)
    profile_photo: Mapped[Optional[str]] = mapped_column(String(500), nullable=True)
    status: Mapped[str] = mapped_column(String(20), default="pending", server_default="pending")
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)


# ─── 18. Place Reports ────────────────────────────────────────────────────────

class PlaceReport(Base):
    __tablename__ = "place_reports"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), index=True, nullable=False
    )
    place_id: Mapped[str] = mapped_column(
        ForeignKey("places.id", ondelete="CASCADE"), index=True, nullable=False
    )
    reason: Mapped[str] = mapped_column(String(30), nullable=False)
    details: Mapped[str] = mapped_column(String(1000), nullable=False)
    photo: Mapped[Optional[str]] = mapped_column(String(500), nullable=True)
    status: Mapped[str] = mapped_column(String(20), default="pending", server_default="pending")
    points_awarded: Mapped[int] = mapped_column(Integer, default=0, server_default="0")
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow, index=True
    )

    place: Mapped["Place"] = relationship()


# ─── 19. Contributions ────────────────────────────────────────────────────────

class Contribution(Base):
    __tablename__ = "contributions"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), index=True, nullable=False
    )
    category: Mapped[str] = mapped_column(String(20), nullable=False)
    name: Mapped[str] = mapped_column(String(200), nullable=False)
    description: Mapped[str] = mapped_column(Text, nullable=False)
    address: Mapped[str] = mapped_column(String(300), nullable=False)
    contact_number: Mapped[Optional[str]] = mapped_column(String(20), nullable=True)
    photos: Mapped[list] = mapped_column(JsonType, default=list)
    status: Mapped[str] = mapped_column(String(20), default="pending", server_default="pending")
    points_awarded: Mapped[int] = mapped_column(Integer, default=0, server_default="0")
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow, index=True
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow, onupdate=utcnow
    )


# ─── 20. Deletion Requests ────────────────────────────────────────────────────

class DeletionRequest(Base):
    __tablename__ = "deletion_requests"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), unique=True, nullable=False
    )
    status: Mapped[str] = mapped_column(String(20), default="requested", server_default="requested")
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)

    user: Mapped["User"] = relationship(back_populates="deletion_request")


# ===================== Sprint 3 (Contract v0.4) =====================


class Notification(Base):
    __tablename__ = "notifications"
    __table_args__ = (Index("ix_notifications_user_created", "user_id", "created_at"),)

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    user_id: Mapped[str] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"))
    type: Mapped[str] = mapped_column(String(20))
    title_en: Mapped[str] = mapped_column(String(200))
    title_ar: Mapped[str] = mapped_column(String(200))
    body_en: Mapped[str] = mapped_column(String(500))
    body_ar: Mapped[str] = mapped_column(String(500))
    ref_id: Mapped[Optional[str]] = mapped_column(String(64))
    is_read: Mapped[bool] = mapped_column(Boolean, default=False, server_default=text("false"))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)


class XpEvent(Base):  # XP ledger (D1): single source of truth
    __tablename__ = "xp_events"
    __table_args__ = (UniqueConstraint("user_id", "source", "ref_id", name="uq_xp_once"),)

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    user_id: Mapped[str] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)
    amount: Mapped[int] = mapped_column(Integer)
    source: Mapped[str] = mapped_column(String(20))  # quiz | challenge | stamp | gem
    ref_id: Mapped[str] = mapped_column(String(64))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow, index=True)


class ReputationEvent(Base):  # Reputation points: accepted contributions/reports only (D10/D17)
    __tablename__ = "reputation_events"
    __table_args__ = (UniqueConstraint("user_id", "source", "ref_id", name="uq_reputation_once"),)

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    user_id: Mapped[str] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)
    amount: Mapped[int] = mapped_column(Integer)
    source: Mapped[str] = mapped_column(String(20))  # contribution | place_report
    ref_id: Mapped[str] = mapped_column(String(64))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow, index=True)


class Quiz(Base):
    __tablename__ = "quizzes"

    id: Mapped[str] = mapped_column(String(30), primary_key=True)
    title_en: Mapped[str] = mapped_column(String(100))
    title_ar: Mapped[str] = mapped_column(String(100))
    subtitle_en: Mapped[str] = mapped_column(String(200), default="")
    subtitle_ar: Mapped[str] = mapped_column(String(200), default="")
    image: Mapped[str] = mapped_column(String(500), default="")
    minutes: Mapped[int] = mapped_column(Integer, default=2)
    difficulty: Mapped[str] = mapped_column(String(10), default="easy")  # easy | medium | hard
    is_featured: Mapped[bool] = mapped_column(Boolean, default=False)
    sort_order: Mapped[int] = mapped_column(Integer, default=0)


class QuizQuestion(Base):
    __tablename__ = "quiz_questions"

    id: Mapped[str] = mapped_column(String(30), primary_key=True)
    quiz_id: Mapped[str] = mapped_column(ForeignKey("quizzes.id", ondelete="CASCADE"), index=True)
    text_en: Mapped[str] = mapped_column(String(300))
    text_ar: Mapped[str] = mapped_column(String(300))
    correct_option_id: Mapped[str] = mapped_column(String(40))  # never sent in GET
    explanation_en: Mapped[str] = mapped_column(String(500), default="")
    explanation_ar: Mapped[str] = mapped_column(String(500), default="")
    sort_order: Mapped[int] = mapped_column(Integer, default=0)


class QuizOption(Base):
    __tablename__ = "quiz_options"

    id: Mapped[str] = mapped_column(String(40), primary_key=True)
    question_id: Mapped[str] = mapped_column(ForeignKey("quiz_questions.id", ondelete="CASCADE"), index=True)
    text_en: Mapped[str] = mapped_column(String(200))
    text_ar: Mapped[str] = mapped_column(String(200))
    sort_order: Mapped[int] = mapped_column(Integer, default=0)


class QuizAttempt(Base):
    __tablename__ = "quiz_attempts"
    __table_args__ = (Index("ix_quiz_attempts_user_quiz", "user_id", "quiz_id"),)

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    user_id: Mapped[str] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"))
    quiz_id: Mapped[str] = mapped_column(ForeignKey("quizzes.id", ondelete="CASCADE"))
    correct: Mapped[int] = mapped_column(Integer)
    total: Mapped[int] = mapped_column(Integer)
    xp_awarded: Mapped[int] = mapped_column(Integer, default=0)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow, index=True)


class Challenge(Base):
    __tablename__ = "challenges"

    id: Mapped[str] = mapped_column(String(30), primary_key=True)
    period: Mapped[str] = mapped_column(String(10))  # daily | weekly
    action: Mapped[str] = mapped_column(String(10))  # visit | photo | review | other
    title_en: Mapped[str] = mapped_column(String(100))
    title_ar: Mapped[str] = mapped_column(String(100))
    description_en: Mapped[str] = mapped_column(String(300), default="")
    description_ar: Mapped[str] = mapped_column(String(300), default="")
    xp: Mapped[int] = mapped_column(Integer)
    target: Mapped[int] = mapped_column(Integer, default=1)
    expires_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True))
    is_active: Mapped[bool] = mapped_column(Boolean, default=True, server_default=true())
    sort_order: Mapped[int] = mapped_column(Integer, default=0)


class ChallengePlace(Base):
    __tablename__ = "challenge_places"

    challenge_id: Mapped[str] = mapped_column(ForeignKey("challenges.id", ondelete="CASCADE"), primary_key=True)
    place_id: Mapped[str] = mapped_column(ForeignKey("places.id", ondelete="CASCADE"), primary_key=True)


class UserChallenge(Base):
    __tablename__ = "user_challenges"
    __table_args__ = (UniqueConstraint("user_id", "challenge_id", "ends_at", name="uq_user_challenge_window"),)

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    user_id: Mapped[str] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)
    challenge_id: Mapped[str] = mapped_column(ForeignKey("challenges.id", ondelete="CASCADE"))
    ends_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    progress: Mapped[int] = mapped_column(Integer, default=0)
    status: Mapped[str] = mapped_column(String(12), default="in_progress")  # in_progress | completed | claimed
    proofs: Mapped[list] = mapped_column(JsonType, default=list)
    started_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)
    completed_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True))
    claimed_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True))


class Stamp(Base):
    __tablename__ = "stamps"

    id: Mapped[str] = mapped_column(String(40), primary_key=True)
    category: Mapped[str] = mapped_column(String(20), index=True)
    name_en: Mapped[str] = mapped_column(String(100))
    name_ar: Mapped[str] = mapped_column(String(100))
    location_en: Mapped[str] = mapped_column(String(200), default="")
    location_ar: Mapped[str] = mapped_column(String(200), default="")
    about_en: Mapped[str] = mapped_column(Text, default="")
    about_ar: Mapped[str] = mapped_column(Text, default="")
    label: Mapped[str] = mapped_column(String(40), default="")
    image: Mapped[str] = mapped_column(String(500), default="")
    xp: Mapped[int] = mapped_column(Integer, default=0)
    latitude: Mapped[float] = mapped_column(Float)
    longitude: Mapped[float] = mapped_column(Float)
    radius_m: Mapped[float] = mapped_column(Float, default=300)
    code: Mapped[Optional[str]] = mapped_column(String(40))  # secret: never sent to client
    gem_id: Mapped[Optional[str]] = mapped_column(String(40), unique=True)
    sort_order: Mapped[int] = mapped_column(Integer, default=0)


class UserStamp(Base):
    __tablename__ = "user_stamps"

    user_id: Mapped[str] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), primary_key=True)
    stamp_id: Mapped[str] = mapped_column(ForeignKey("stamps.id", ondelete="CASCADE"), primary_key=True)
    collected_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow, index=True)
    method: Mapped[str] = mapped_column(String(10), default="gps")  # gps | code | gem


class UserAchievement(Base):
    __tablename__ = "user_achievements"

    user_id: Mapped[str] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), primary_key=True)
    achievement_id: Mapped[str] = mapped_column(String(40), primary_key=True)
    unlocked_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)


class Gem(Base):
    __tablename__ = "gems"

    id: Mapped[str] = mapped_column(String(40), primary_key=True)
    category: Mapped[str] = mapped_column(String(20))  # hidden_nature | nubian_corners | local_food | quiet_nile
    teaser_title_en: Mapped[str] = mapped_column(String(200))
    teaser_title_ar: Mapped[str] = mapped_column(String(200))
    teaser_body_en: Mapped[str] = mapped_column(Text, default="")
    teaser_body_ar: Mapped[str] = mapped_column(Text, default="")
    hunt_title_en: Mapped[str] = mapped_column(String(200))
    hunt_title_ar: Mapped[str] = mapped_column(String(200))
    tag_en: Mapped[str] = mapped_column(String(60), default="")
    tag_ar: Mapped[str] = mapped_column(String(60), default="")
    image: Mapped[str] = mapped_column(String(500), default="")
    xp: Mapped[int] = mapped_column(Integer, default=0)
    is_featured: Mapped[bool] = mapped_column(Boolean, default=False)
    sort_order: Mapped[int] = mapped_column(Integer, default=0)
    # Destination (sent only after reveal)
    dest_name_en: Mapped[str] = mapped_column(String(200))
    dest_name_ar: Mapped[str] = mapped_column(String(200))
    dest_kind_en: Mapped[str] = mapped_column(String(100), default="")
    dest_kind_ar: Mapped[str] = mapped_column(String(100), default="")
    difficulty: Mapped[str] = mapped_column(String(10), default="easy")  # easy | moderate | hard
    area_en: Mapped[str] = mapped_column(String(200), default="")
    area_ar: Mapped[str] = mapped_column(String(200), default="")
    story_en: Mapped[str] = mapped_column(Text, default="")
    story_ar: Mapped[str] = mapped_column(Text, default="")
    map_label_en: Mapped[str] = mapped_column(String(200), default="")
    map_label_ar: Mapped[str] = mapped_column(String(200), default="")
    highlights: Mapped[list] = mapped_column(JsonType, default=list)
    latitude: Mapped[float] = mapped_column(Float)
    longitude: Mapped[float] = mapped_column(Float)
    radius_m: Mapped[float] = mapped_column(Float, default=400)
    code: Mapped[Optional[str]] = mapped_column(String(40))  # secret


class GemClue(Base):
    __tablename__ = "gem_clues"
    __table_args__ = (UniqueConstraint("gem_id", "position", name="uq_gem_clue_position"),)

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    gem_id: Mapped[str] = mapped_column(ForeignKey("gems.id", ondelete="CASCADE"), index=True)
    position: Mapped[int] = mapped_column(Integer)  # 1, 2, 3...
    text_en: Mapped[str] = mapped_column(Text)
    text_ar: Mapped[str] = mapped_column(Text)


class UserGem(Base):
    __tablename__ = "user_gems"

    user_id: Mapped[str] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), primary_key=True)
    gem_id: Mapped[str] = mapped_column(ForeignKey("gems.id", ondelete="CASCADE"), primary_key=True)
    clues_revealed: Mapped[int] = mapped_column(Integer, default=0)
    revealed_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True))
    discovered_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True))


class DiaryMemory(Base):
    __tablename__ = "diary_memories"
    __table_args__ = (Index("ix_diary_user_visited", "user_id", "visited_on"),)

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    user_id: Mapped[str] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"))
    title: Mapped[str] = mapped_column(String(80))
    story: Mapped[str] = mapped_column(String(2000), default="")
    place_name: Mapped[str] = mapped_column(String(80))
    visited_on: Mapped[dt_date] = mapped_column(Date)
    tags: Mapped[list] = mapped_column(JsonType, default=list)
    photos: Mapped[list] = mapped_column(JsonType, default=list)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow, onupdate=utcnow)


class Team(Base):  # D9
    __tablename__ = "teams"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    name: Mapped[str] = mapped_column(String(100))
    avatar: Mapped[Optional[str]] = mapped_column(String(500))


class TeamMember(Base):
    __tablename__ = "team_members"

    user_id: Mapped[str] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), primary_key=True)
    team_id: Mapped[str] = mapped_column(ForeignKey("teams.id", ondelete="CASCADE"), index=True)


class HeroMilestone(Base):
    __tablename__ = "hero_milestones"

    id: Mapped[str] = mapped_column(String(30), primary_key=True)
    title_en: Mapped[str] = mapped_column(String(100))
    title_ar: Mapped[str] = mapped_column(String(100))
    points: Mapped[int] = mapped_column(Integer)
