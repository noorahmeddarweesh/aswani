from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.db.models import User


def count_of(db: Session, stmt) -> int:
    """Row count of any select (without order/limit)."""
    return (
        db.scalar(select(func.count()).select_from(stmt.order_by(None).subquery())) or 0
    )


def like_pattern(q: str) -> str:
    """For ILIKE search: escapes backslash, % and _ so the user can't break the search.
    Use it with escape="\\\\" (one backslash character)."""
    safe = q.strip().replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_")
    return f"%{safe}%"


def author_dict(u: User) -> dict:
    return {"id": u.id, "full_name": u.full_name, "avatar": u.avatar}


from datetime import datetime, timezone


def as_utc(dt: datetime) -> datetime:
    # SQLite returns naive timestamps for stored UTC values.
    return dt.astimezone(timezone.utc) if dt.tzinfo else dt.replace(tzinfo=timezone.utc)


def iso(dt: datetime | None) -> str | None:
    if dt is None:
        return None
    return as_utc(dt).strftime("%Y-%m-%dT%H:%M:%SZ")
