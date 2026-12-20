from datetime import datetime, timezone
from typing import Optional
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.db.models import User


def iso(dt: Optional[datetime]) -> Optional[str]:
    """Format a datetime as ISO 8601 UTC string (e.g. 2026-12-04T08:00:00Z)."""
    if dt is None:
        return None
    if dt.tzinfo is None:
        dt = dt.replace(tzinfo=timezone.utc)
    return dt.astimezone(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def count_of(db: Session, stmt) -> int:
    """Row count of any select (without order/limit)."""
    return db.scalar(select(func.count()).select_from(stmt.order_by(None).subquery())) or 0


def like_pattern(q: str) -> str:
    """For ILIKE search: escapes backslash, % and _ so the user can't break the search.
    Use it with escape="\\\\" (one backslash character)."""
    safe = q.strip().replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_")
    return f"%{safe}%"


def author_dict(u: User) -> dict:
    return {"id": u.id, "full_name": u.full_name, "avatar": u.avatar}