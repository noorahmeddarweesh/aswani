"""
app/db/models.py
────────────────
SQLAlchemy 2.0 ORM models for Aswani through Sprint 3.
Original 20 tables (AI and Sprint 3 models follow):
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
    UniqueConstraint,
    String,
    Text,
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


# ═══════════════════════════════════════════════════════════════════════════════
# AI Recommendation, Chat and Itinerary tables (Sprint 3 / v0.5)
# ═══════════════════════════════════════════════════════════════════════════════


# ─── 21. Place Recommendation Data ──────────────────────────────────────────

class PlaceRecommendationData(Base):
    __tablename__ = "place_recommendation_data"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    place_id: Mapped[Optional[str]] = mapped_column(
        ForeignKey("places.id", ondelete="SET NULL"), index=True, nullable=True
    )
    google_place_id: Mapped[Optional[str]] = mapped_column(String(100), unique=True, nullable=True)
    place_name: Mapped[str] = mapped_column(String(200), nullable=False)
    category: Mapped[str] = mapped_column(String(50), index=True, nullable=False)
    budget_level: Mapped[str] = mapped_column(String(10), nullable=False)  # Low | Medium | High
    estimated_cost: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    suitable_for_students: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    suitable_for_family: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    suitable_for_kids: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    suitable_for_elderly: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    wheelchair_accessible: Mapped[str] = mapped_column(String(10), default="No", nullable=False)  # Yes | No | Partial
    recommended_duration: Mapped[str] = mapped_column(String(20), default="1 Hour", nullable=False)
    best_visit_time: Mapped[str] = mapped_column(String(20), default="Anytime", nullable=False)
    crowd_level: Mapped[str] = mapped_column(String(10), default="Medium", nullable=False)
    indoor_outdoor: Mapped[str] = mapped_column(String(10), default="Both", nullable=False)
    requires_ticket: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    historical: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    nature: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    photography_rating: Mapped[str] = mapped_column(String(20), default="Good", nullable=False)
    local_recommendation: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    tags: Mapped[list] = mapped_column(JsonType, default=list)
    latitude: Mapped[Optional[float]] = mapped_column(Float, nullable=True)
    longitude: Mapped[Optional[float]] = mapped_column(Float, nullable=True)
    address: Mapped[Optional[str]] = mapped_column(String(500), nullable=True)

    place: Mapped[Optional["Place"]] = relationship()


# ─── 22. Conversations ──────────────────────────────────────────────────────

class Conversation(Base):
    __tablename__ = "conversations"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), index=True, nullable=False
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow, onupdate=utcnow
    )
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)

    messages: Mapped[list["Message"]] = relationship(
        back_populates="conversation", cascade="all, delete-orphan",
        order_by="Message.created_at",
    )


# ─── 23. Messages ───────────────────────────────────────────────────────────

class Message(Base):
    __tablename__ = "messages"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    conversation_id: Mapped[str] = mapped_column(
        ForeignKey("conversations.id", ondelete="CASCADE"), index=True, nullable=False
    )
    role: Mapped[str] = mapped_column(String(10), nullable=False)  # user | assistant
    text: Mapped[str] = mapped_column(Text, nullable=False)
    attachments: Mapped[list] = mapped_column(JsonType, default=list)
    suggested_replies: Mapped[list] = mapped_column(JsonType, default=list)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)

    conversation: Mapped["Conversation"] = relationship(back_populates="messages")


# ─── 24. Itineraries ────────────────────────────────────────────────────────

class Itinerary(Base):
    __tablename__ = "itineraries"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), index=True, nullable=False
    )
    conversation_id: Mapped[Optional[str]] = mapped_column(
        ForeignKey("conversations.id", ondelete="SET NULL"), nullable=True
    )
    title: Mapped[str] = mapped_column(String(300), nullable=False)
    day_count: Mapped[int] = mapped_column(Integer, default=1, nullable=False)
    is_saved: Mapped[bool] = mapped_column(Boolean, default=False, server_default="false", nullable=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow, onupdate=utcnow
    )

    stops: Mapped[list["ItineraryStop"]] = relationship(
        back_populates="itinerary", cascade="all, delete-orphan",
        order_by="ItineraryStop.day, ItineraryStop.position",
    )


# ─── 25. Itinerary Stops ────────────────────────────────────────────────────

class ItineraryStop(Base):
    __tablename__ = "itinerary_stops"
    __table_args__ = (
        Index("ix_itinerary_stops_itinerary_day", "itinerary_id", "day"),
    )

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    itinerary_id: Mapped[str] = mapped_column(
        ForeignKey("itineraries.id", ondelete="CASCADE"), index=True, nullable=False
    )
    place_id: Mapped[str] = mapped_column(
        ForeignKey("places.id", ondelete="CASCADE"), nullable=False
    )
    day: Mapped[int] = mapped_column(Integer, default=1, nullable=False)
    period: Mapped[str] = mapped_column(String(10), nullable=False)  # morning | afternoon | evening
    suggested_time: Mapped[str] = mapped_column(String(5), nullable=False)  # HH:mm
    position: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    name: Mapped[str] = mapped_column(String(200), nullable=False)
    location_label: Mapped[str] = mapped_column(String(300), default="", server_default="")
    description: Mapped[str] = mapped_column(String(500), default="", server_default="")
    image: Mapped[str] = mapped_column(String(500), default="", server_default="")
    latitude: Mapped[Optional[float]] = mapped_column(Float, nullable=True)
    longitude: Mapped[Optional[float]] = mapped_column(Float, nullable=True)

    itinerary: Mapped["Itinerary"] = relationship(back_populates="stops")
    place: Mapped["Place"] = relationship()


# Sprint 3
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
    is_read: Mapped[bool] = mapped_column(
        Boolean, default=False, server_default=text("false")
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow
    )


class XpEvent(Base):
    __tablename__ = "xp_events"
    __table_args__ = (
        UniqueConstraint("user_id", "source", "ref_id", name="uq_xp_once"),
    )
    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), index=True
    )
    amount: Mapped[int] = mapped_column(Integer)
    source: Mapped[str] = mapped_column(String(20))

    ref_id: Mapped[str] = mapped_column(String(64))
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow, index=True
    )


class ReputationEvent(Base):
    __tablename__ = "reputation_events"
    __table_args__ = (
        UniqueConstraint("user_id", "source", "ref_id", name="uq_reputation_once"),
    )
    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), index=True
    )
    amount: Mapped[int] = mapped_column(Integer)
    source: Mapped[str] = mapped_column(String(20))
    ref_id: Mapped[str] = mapped_column(String(64))
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow, index=True
    )


class Quiz(Base):
    __tablename__ = "quizzes"
    id: Mapped[str] = mapped_column(String(30), primary_key=True)
    title_en: Mapped[str] = mapped_column(String(100))
    title_ar: Mapped[str] = mapped_column(String(100))
    subtitle_en: Mapped[str] = mapped_column(String(200), default="")
    subtitle_ar: Mapped[str] = mapped_column(String(200), default="")
    image: Mapped[str] = mapped_column(String(500), default="")
    minutes: Mapped[int] = mapped_column(Integer, default=2)
    difficulty: Mapped[str] = mapped_column(String(10), default="easy")

    is_featured: Mapped[bool] = mapped_column(Boolean, default=False)
    sort_order: Mapped[int] = mapped_column(Integer, default=0)


class QuizQuestion(Base):
    __tablename__ = "quiz_questions"
    id: Mapped[str] = mapped_column(String(30), primary_key=True)
    quiz_id: Mapped[str] = mapped_column(
        ForeignKey("quizzes.id", ondelete="CASCADE"), index=True
    )
    text_en: Mapped[str] = mapped_column(String(300))
    text_ar: Mapped[str] = mapped_column(String(300))
    correct_option_id: Mapped[str] = mapped_column(String(40))
    explanation_en: Mapped[str] = mapped_column(String(500), default="")
    explanation_ar: Mapped[str] = mapped_column(String(500), default="")
    sort_order: Mapped[int] = mapped_column(Integer, default=0)


class QuizOption(Base):
    __tablename__ = "quiz_options"
    id: Mapped[str] = mapped_column(String(40), primary_key=True)
    question_id: Mapped[str] = mapped_column(
        ForeignKey("quiz_questions.id", ondelete="CASCADE"), index=True
    )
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
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow, index=True
    )


class Challenge(Base):
    __tablename__ = "challenges"
    id: Mapped[str] = mapped_column(String(30), primary_key=True)
    period: Mapped[str] = mapped_column(String(10))
    action: Mapped[str] = mapped_column(String(10))

    title_en: Mapped[str] = mapped_column(String(100))
    title_ar: Mapped[str] = mapped_column(String(100))
    description_en: Mapped[str] = mapped_column(String(300), default="")
    description_ar: Mapped[str] = mapped_column(String(300), default="")
    xp: Mapped[int] = mapped_column(Integer)
    target: Mapped[int] = mapped_column(Integer, default=1)
    expires_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True))
    is_active: Mapped[bool] = mapped_column(
        Boolean, default=True, server_default=true()
    )
    sort_order: Mapped[int] = mapped_column(Integer, default=0)


class ChallengePlace(Base):
    __tablename__ = "challenge_places"
    challenge_id: Mapped[str] = mapped_column(
        ForeignKey("challenges.id", ondelete="CASCADE"), primary_key=True
    )
    place_id: Mapped[str] = mapped_column(
        ForeignKey("places.id", ondelete="CASCADE"), primary_key=True
    )


class UserChallenge(Base):
    __tablename__ = "user_challenges"
    __table_args__ = (
        UniqueConstraint(
            "user_id", "challenge_id", "ends_at", name="uq_user_challenge_window"
        ),
    )
    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), index=True
    )
    challenge_id: Mapped[str] = mapped_column(
        ForeignKey("challenges.id", ondelete="CASCADE")
    )
    ends_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    progress: Mapped[int] = mapped_column(Integer, default=0)
    status: Mapped[str] = mapped_column(String(12), default="in_progress")

    proofs: Mapped[list] = mapped_column(JsonType, default=list)
    started_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow
    )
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
    code: Mapped[Optional[str]] = mapped_column(String(40))
    gem_id: Mapped[Optional[str]] = mapped_column(String(40), unique=True)
    sort_order: Mapped[int] = mapped_column(Integer, default=0)


class UserStamp(Base):
    __tablename__ = "user_stamps"
    user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), primary_key=True
    )
    stamp_id: Mapped[str] = mapped_column(
        ForeignKey("stamps.id", ondelete="CASCADE"), primary_key=True
    )
    collected_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow, index=True
    )
    method: Mapped[str] = mapped_column(String(10), default="gps")


class UserAchievement(Base):
    __tablename__ = "user_achievements"
    user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), primary_key=True
    )
    achievement_id: Mapped[str] = mapped_column(String(40), primary_key=True)
    unlocked_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow
    )


class Gem(Base):
    __tablename__ = "gems"
    id: Mapped[str] = mapped_column(String(40), primary_key=True)
    category: Mapped[str] = mapped_column(String(20))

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

    dest_name_en: Mapped[str] = mapped_column(String(200))
    dest_name_ar: Mapped[str] = mapped_column(String(200))
    dest_kind_en: Mapped[str] = mapped_column(String(100), default="")
    dest_kind_ar: Mapped[str] = mapped_column(String(100), default="")
    difficulty: Mapped[str] = mapped_column(String(10), default="easy")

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
    code: Mapped[Optional[str]] = mapped_column(String(40))


class GemClue(Base):
    __tablename__ = "gem_clues"
    __table_args__ = (
        UniqueConstraint("gem_id", "position", name="uq_gem_clue_position"),
    )
    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    gem_id: Mapped[str] = mapped_column(
        ForeignKey("gems.id", ondelete="CASCADE"), index=True
    )
    position: Mapped[int] = mapped_column(Integer)
    text_en: Mapped[str] = mapped_column(Text)
    text_ar: Mapped[str] = mapped_column(Text)


class UserGem(Base):
    __tablename__ = "user_gems"
    user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), primary_key=True
    )
    gem_id: Mapped[str] = mapped_column(
        ForeignKey("gems.id", ondelete="CASCADE"), primary_key=True
    )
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
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow, onupdate=utcnow
    )


class Team(Base):
    __tablename__ = "teams"
    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    name: Mapped[str] = mapped_column(String(100))
    avatar: Mapped[Optional[str]] = mapped_column(String(500))
    description: Mapped[Optional[str]] = mapped_column(String(140))
    icon: Mapped[str] = mapped_column(
        String(20), default="compass", server_default=text("'compass'")
    )
    visibility: Mapped[str] = mapped_column(
        String(16), default="private", server_default=text("'private'")
    )
    created_by: Mapped[Optional[str]] = mapped_column(
        ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )
    is_sample: Mapped[bool] = mapped_column(
        Boolean, default=False, server_default=text("false")
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow
    )


class TeamMember(Base):
    __tablename__ = "team_members"
    team_id: Mapped[str] = mapped_column(
        ForeignKey("teams.id", ondelete="CASCADE"), primary_key=True, index=True
    )
    user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), primary_key=True, index=True
    )
    role: Mapped[str] = mapped_column(
        String(16), default="member", server_default=text("'member'")
    )
    joined_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow
    )


class TeamInvitation(Base):
    __tablename__ = "team_invitations"
    __table_args__ = (
        UniqueConstraint("team_id", "invited_user_id", name="uq_team_invite_once"),
    )
    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    team_id: Mapped[str] = mapped_column(
        ForeignKey("teams.id", ondelete="CASCADE"), index=True
    )
    invited_user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), index=True
    )
    invited_by: Mapped[Optional[str]] = mapped_column(
        ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )
    status: Mapped[str] = mapped_column(
        String(16), default="pending", server_default=text("'pending'")
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow
    )


class TeamQuestCatalog(Base):
    __tablename__ = "team_quest_catalog"
    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    icon: Mapped[str] = mapped_column(String(20), default="compass")
    title_en: Mapped[str] = mapped_column(String(120))
    title_ar: Mapped[str] = mapped_column(String(120))
    description_en: Mapped[str] = mapped_column(String(500))
    description_ar: Mapped[str] = mapped_column(String(500))
    reward_xp: Mapped[int] = mapped_column(Integer, default=300)
    badge_en: Mapped[str] = mapped_column(String(120))
    badge_ar: Mapped[str] = mapped_column(String(120))
    steps: Mapped[list] = mapped_column(JSON, default=list)


class TeamQuest(Base):
    __tablename__ = "team_quests"
    __table_args__ = (
        UniqueConstraint("team_id", "quest_id", name="uq_team_quest_once"),
    )
    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    team_id: Mapped[str] = mapped_column(
        ForeignKey("teams.id", ondelete="CASCADE"), index=True
    )
    quest_id: Mapped[str] = mapped_column(
        ForeignKey("team_quest_catalog.id", ondelete="CASCADE"), index=True
    )
    status: Mapped[str] = mapped_column(String(16), default="active")
    started_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow
    )
    completed_at: Mapped[Optional[datetime]] = mapped_column(
        DateTime(timezone=True), nullable=True
    )


class TeamQuestStep(Base):
    __tablename__ = "team_quest_steps"
    __table_args__ = (
        UniqueConstraint("team_quest_id", "step_id", name="uq_team_quest_step"),
    )
    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    team_quest_id: Mapped[str] = mapped_column(
        ForeignKey("team_quests.id", ondelete="CASCADE"), index=True
    )
    step_id: Mapped[str] = mapped_column(String(36))
    status: Mapped[str] = mapped_column(String(16), default="not_started")


class TeamXpEvent(Base):
    __tablename__ = "team_xp_events"
    __table_args__ = (
        UniqueConstraint("team_id", "source", "ref_id", name="uq_team_xp_once"),
    )
    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    team_id: Mapped[str] = mapped_column(
        ForeignKey("teams.id", ondelete="CASCADE"), index=True
    )
    amount: Mapped[int] = mapped_column(Integer)
    source: Mapped[str] = mapped_column(String(24))
    ref_id: Mapped[str] = mapped_column(String(64))
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow, index=True
    )


class TeamActivity(Base):
    __tablename__ = "team_activity"
    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    team_id: Mapped[str] = mapped_column(
        ForeignKey("teams.id", ondelete="CASCADE"), index=True
    )
    type: Mapped[str] = mapped_column(String(24))
    message_en: Mapped[str] = mapped_column(String(200))
    message_ar: Mapped[str] = mapped_column(String(200))
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow, index=True
    )


class Reward(Base):
    __tablename__ = "rewards"
    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    category: Mapped[str] = mapped_column(String(32), index=True)
    title_en: Mapped[str] = mapped_column(String(160))
    title_ar: Mapped[str] = mapped_column(String(160))
    image: Mapped[str] = mapped_column(String(500))
    cost_coins: Mapped[int] = mapped_column(Integer)
    is_demo: Mapped[bool] = mapped_column(
        Boolean, default=True, server_default=text("true")
    )
    provider_en: Mapped[str] = mapped_column(String(120))
    provider_ar: Mapped[str] = mapped_column(String(120))
    description_en: Mapped[str] = mapped_column(String(500))
    description_ar: Mapped[str] = mapped_column(String(500))
    terms_en: Mapped[str] = mapped_column(String(500))
    terms_ar: Mapped[str] = mapped_column(String(500))
    is_available: Mapped[bool] = mapped_column(
        Boolean, default=True, server_default=text("true")
    )


class Redemption(Base):
    __tablename__ = "redemptions"
    __table_args__ = (
        UniqueConstraint("user_id", "idempotency_key", name="uq_redemption_idem"),
    )
    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), index=True
    )
    reward_id: Mapped[str] = mapped_column(
        ForeignKey("rewards.id", ondelete="CASCADE"), index=True
    )
    title_en: Mapped[str] = mapped_column(String(160))
    title_ar: Mapped[str] = mapped_column(String(160))
    image: Mapped[str] = mapped_column(String(500))
    code: Mapped[str] = mapped_column(String(40), unique=True)
    status: Mapped[str] = mapped_column(String(16), default="active", index=True)
    coins_spent: Mapped[int] = mapped_column(Integer)
    idempotency_key: Mapped[Optional[str]] = mapped_column(String(64), nullable=True)
    redeemed_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow
    )
    used_at: Mapped[Optional[datetime]] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    expires_at: Mapped[Optional[datetime]] = mapped_column(
        DateTime(timezone=True), nullable=True
    )


class CoinEvent(Base):
    __tablename__ = "coin_events"
    __table_args__ = (
        UniqueConstraint("user_id", "source", "ref_id", name="uq_coin_once"),
    )
    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=new_id)
    user_id: Mapped[str] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), index=True
    )
    amount: Mapped[int] = mapped_column(Integer)
    source: Mapped[str] = mapped_column(String(24))
    ref_id: Mapped[str] = mapped_column(String(64))
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow, index=True
    )


class HeroMilestone(Base):
    __tablename__ = "hero_milestones"
    id: Mapped[str] = mapped_column(String(30), primary_key=True)
    title_en: Mapped[str] = mapped_column(String(100))
    title_ar: Mapped[str] = mapped_column(String(100))
    points: Mapped[int] = mapped_column(Integer)
