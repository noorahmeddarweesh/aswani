from sqlalchemy import func, select
from sqlalchemy.dialects.postgresql import insert as pg_insert
from sqlalchemy.dialects.sqlite import insert as sqlite_insert
from sqlalchemy.orm import Session

from app.db.models import User, XpEvent, new_id, utcnow

RANKS = [
    (0, "Newcomer", "وافد جديد"),
    (400, "Wanderer", "متجوّل"),
    (800, "Pathfinder", "مستكشف الدروب"),
    (1200, "Nile Explorer", "مستكشف النيل"),
    (1600, "Aswan Insider", "عارف بأسوان"),
    (2000, "SYENU Legend", "أسطورة SYENU"),
]


def event_insert(db: Session):
    return sqlite_insert if db.get_bind().dialect.name == "sqlite" else pg_insert


def lock_user(db: Session, user_id: str) -> None:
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
    if amount <= 0:
        return 0
    res = db.execute(
        event_insert(db)(XpEvent)
        .values(
            id=new_id(),
            user_id=user_id,
            amount=amount,
            source=source,
            ref_id=ref_id,
            created_at=utcnow(),
        )
        .on_conflict_do_nothing(index_elements=["user_id", "source", "ref_id"])
    )
    return amount if res.rowcount else 0
