from sqlalchemy import func, select
from sqlalchemy.dialects.postgresql import insert as pg_insert
from sqlalchemy.orm import Session

from app.db.models import User, XpEvent, new_id, utcnow

# D2: (required XP, English title, Arabic title)
RANKS = [
    (0, "Newcomer", "وافد جديد"),
    (100, "Curious Wanderer", "رحّال فضولي"),
    (400, "River Walker", "ماشي النيل"),
    (1000, "Nile Explorer", "مستكشف النيل"),
    (2500, "Temple Seeker", "باحث المعابد"),
    (5000, "Aswan Legend", "أسطورة أسوان"),
]


def lock_user(db: Session, user_id: str) -> None:
    """Lock the user row until commit to prevent parallel double-awards."""
    db.execute(select(User.id).where(User.id == user_id).with_for_update())


def total_xp(db: Session, user_id: str) -> int:
    return (
        db.scalar(
            select(func.coalesce(func.sum(XpEvent.amount), 0)).where(
                XpEvent.user_id == user_id
            )
        )
        or 0
    )


def rank_of(xp: int) -> dict:
    idx = max(i for i, r in enumerate(RANKS) if xp >= r[0])
    cur = RANKS[idx]
    if idx + 1 < len(RANKS):
        progress = (xp - cur[0]) / (RANKS[idx + 1][0] - cur[0])
    else:
        progress = 1.0
    return {
        "rank": idx + 1,
        "title_en": cur[1],
        "title_ar": cur[2],
        "progress": round(progress, 3),
    }


def award_xp(db: Session, user_id: str, amount: int, source: str, ref_id: str) -> int:
    """Record XP once per (user_id, source, ref_id). Returns awarded amount (0 if duplicate)."""
    if amount <= 0:
        return 0
    dialect = db.bind.dialect.name if db.bind is not None else ""
    if dialect == "postgresql":
        res = db.execute(
            pg_insert(XpEvent)
            .values(
                id=new_id(),
                user_id=user_id,
                amount=amount,
                source=source,
                ref_id=ref_id,
                created_at=utcnow(),
            )
            .on_conflict_do_nothing(constraint="uq_xp_once")
        )
        return amount if res.rowcount else 0

    existing = db.scalar(
        select(XpEvent.id).where(
            XpEvent.user_id == user_id,
            XpEvent.source == source,
            XpEvent.ref_id == ref_id,
        )
    )
    if existing is not None:
        return 0
    db.add(
        XpEvent(
            id=new_id(),
            user_id=user_id,
            amount=amount,
            source=source,
            ref_id=ref_id,
            created_at=utcnow(),
        )
    )
    db.flush()
    return amount
