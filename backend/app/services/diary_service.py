from datetime import date
from typing import get_args

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.errors import AppError, not_found
from app.core.timeutil import cairo_today
from app.db.models import DiaryMemory, User
from app.schemas.common import MemoryTag
from app.services.common import count_of, iso
from app.services.storage_service import (
    delete_images,
    read_images,
    sign_diary_photos,
    upload_images,
)

MAX_PHOTOS = 8
MIN_DATE = date(2000, 1, 1)
TAGS = set(get_args(MemoryTag))


def _dto(m: DiaryMemory, signed: dict[str, str] | None = None) -> dict:
    if signed is None:
        signed = sign_diary_photos(m.photos or [])
    return {
        "id": m.id,
        "title": m.title,
        "story": m.story,
        "place_name": m.place_name,
        "visited_on": m.visited_on.isoformat(),
        "tags": m.tags or [],
        "photos": [signed.get(ref, ref) for ref in m.photos or []],
        "is_private": True,
        "created_at": iso(m.created_at),
    }


def _validate(title, story, place_name, visited_on, tags) -> tuple[dict, dict]:
    d: dict[str, str] = {}
    title = (title or "").strip()
    if not title:
        d["title"] = "REQUIRED"
    elif len(title) < 3:
        d["title"] = "TOO_SHORT"
    elif len(title) > 80:
        d["title"] = "TOO_LONG"
    story = (story or "").strip()
    if len(story) > 2000:
        d["story"] = "TOO_LONG"
    place = (place_name or "").strip()
    if not place:
        d["place_name"] = "REQUIRED"
    elif len(place) < 2:
        d["place_name"] = "TOO_SHORT"
    elif len(place) > 80:
        d["place_name"] = "TOO_LONG"
    visited = None
    raw = (visited_on or "").strip()
    if not raw:
        d["visited_on"] = "REQUIRED"
    else:
        try:
            visited = date.fromisoformat(raw)
            if visited.isoformat() != raw:
                raise ValueError
        except ValueError:
            d["visited_on"] = "INVALID"
        else:
            if visited > cairo_today():
                d["visited_on"] = "IN_FUTURE"
            elif visited < MIN_DATE:
                d["visited_on"] = "TOO_EARLY"
    clean_tags = list(dict.fromkeys(t.strip() for t in (tags or []) if t.strip()))

    if any(t not in TAGS for t in clean_tags):
        d["tags"] = "INVALID"
    return {
        "title": title,
        "story": story,
        "place_name": place,
        "visited_on": visited,
        "tags": clean_tags,
    }, d


def _files(photos) -> list:
    return [f for f in (photos or []) if f and f.filename]


def _mine(db: Session, user: User, memory_id: str, *, lock: bool = True) -> DiaryMemory:
    stmt = select(DiaryMemory).where(
        DiaryMemory.id == memory_id, DiaryMemory.user_id == user.id
    )
    m = db.scalar(stmt.with_for_update() if lock else stmt)

    if m is None:
        raise not_found("MEMORY_NOT_FOUND")
    return m


def _invalid(details: dict) -> AppError:
    return AppError(422, "VALIDATION_ERROR", "Invalid request", details)


def summary(db: Session, user: User) -> dict:
    rows = db.execute(
        select(DiaryMemory.place_name, DiaryMemory.photos).where(
            DiaryMemory.user_id == user.id
        )
    ).all()

    return {
        "memories": len(rows),
        "places": len({(r[0] or "").strip().lower() for r in rows}),
        "photos": sum(len(r[1] or []) for r in rows),
    }


def list_memories(db: Session, user: User, page: int, limit: int):
    base = select(DiaryMemory).where(DiaryMemory.user_id == user.id)
    total = count_of(db, base)
    rows = db.scalars(
        base.order_by(
            DiaryMemory.visited_on.desc(), DiaryMemory.created_at.desc(), DiaryMemory.id
        )
        .offset((page - 1) * limit)
        .limit(limit)
    ).all()
    signed = sign_diary_photos([ref for m in rows for ref in m.photos])
    return [_dto(m, signed) for m in rows], total


def get_memory(db: Session, user: User, memory_id: str) -> dict:
    return _dto(_mine(db, user, memory_id, lock=False))


def _commit(db: Session, memory: DiaryMemory, urls: list[str]) -> dict:
    try:
        db.flush()
        result = _dto(memory)
        db.commit()
        return result
    except Exception:
        db.rollback()
        delete_images(urls)
        raise


def create_memory(
    db: Session, user: User, title, story, place_name, visited_on, tags, photos
) -> dict:
    clean, details = _validate(title, story, place_name, visited_on, tags)
    files = _files(photos)
    if len(files) > MAX_PHOTOS:
        details["photos"] = "TOO_MANY_PHOTOS"
    if details:
        raise _invalid(details)
    items = read_images(files, field="photos", max_files=MAX_PHOTOS)
    urls = upload_images(items, "diary")
    m = DiaryMemory(user_id=user.id, photos=urls, **clean)
    db.add(m)
    return _commit(db, m, urls)


def update_memory(
    db: Session,
    user: User,
    memory_id: str,
    title,
    story,
    place_name,
    visited_on,
    tags,
    keep_photos,
    photos,
) -> dict:
    m = _mine(db, user, memory_id)
    clean, details = _validate(title, story, place_name, visited_on, tags)
    files = _files(photos)
    keep = list(dict.fromkeys(u.partition("?")[0] for u in keep_photos or []))
    if any(u not in (m.photos or []) for u in keep):
        details["keep_photos"] = "INVALID"
    elif len(keep) + len(files) > MAX_PHOTOS:
        details["photos"] = "TOO_MANY_PHOTOS"

    if details:
        raise _invalid(details)
    items = read_images(files, field="photos", max_files=MAX_PHOTOS)
    new_urls = upload_images(items, "diary")
    removed = [u for u in (m.photos or []) if u not in keep]
    for key, value in clean.items():
        setattr(m, key, value)
    m.photos = [*keep, *new_urls]
    result = _commit(db, m, new_urls)
    delete_images(removed)
    return result


def delete_memory(db: Session, user: User, memory_id: str) -> None:
    m = _mine(db, user, memory_id)
    urls = list(m.photos or [])
    db.delete(m)
    db.commit()
    delete_images(urls)
