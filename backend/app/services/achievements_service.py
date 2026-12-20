from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.db.models import Stamp, User, UserAchievement, UserStamp, utcnow
from app.services.common import iso
from app.services.notifications_service import notify

ACHIEVEMENTS = [
    (
        "first_stamp",
        "stamp",
        None,
        1,
        "First stamp",
        "??? ???",
        "Collect your first stamp anywhere in Aswan.",
        "???? ??? ??? ?? ?? ?? ???? ??????.",
    ),
    (
        "temple_trail",
        "temple",
        "temples",
        2,
        "Temple trail",
        "??? ???????",
        "Collect the stamps of both temples.",
        "???? ???? ????????.",
    ),
    (
        "island_hopper",
        "island",
        "islands",
        2,
        "Island hopper",
        "?????? ??? ?????",
        "Check in on two Nile islands.",
        "???? ????? ?? ??????? ??? ?????.",
    ),
    (
        "nubian_heart",
        "local",
        "nubian",
        2,
        "Nubian heart",
        "??? ????",
        "Visit the Nubian Museum and a Nubian village.",
        "??? ???? ?????? ????? ?????.",
    ),
    (
        "collector",
        "collector",
        None,
        5,
        "Aswan collector",
        "???? ?????",
        "Collect five stamps.",
        "???? ???? ?????.",
    ),
]
TITLES = {a[0]: (a[4], a[5]) for a in ACHIEVEMENTS}


def _counts(db: Session, user_id: str) -> dict[str, int]:
    rows = db.execute(
        select(Stamp.category, func.count())
        .join(UserStamp, UserStamp.stamp_id == Stamp.id)
        .where(UserStamp.user_id == user_id)
        .group_by(Stamp.category)
    ).all()
    counts = {r[0]: r[1] for r in rows}
    counts["_total"] = sum(counts.values())
    counts["nubian"] = db.scalar(
        select(func.count())
        .select_from(UserStamp)
        .where(
            UserStamp.user_id == user_id,
            UserStamp.stamp_id.in_(["nubian_museum", "gharb_soheil"]),
        )
    )
    return counts


def _dto(a: tuple, counts: dict, unlocked_at) -> dict:
    return {
        "id": a[0],
        "kind": a[1],
        "title_en": a[4],
        "title_ar": a[5],
        "description_en": a[6],
        "description_ar": a[7],
        "progress": min(counts.get(a[2] or "_total", 0), a[3]),
        "target": a[3],
        "unlocked_at": iso(unlocked_at),
    }


def list_achievements(db: Session, user: User) -> list[dict]:
    unlocked = {
        r.achievement_id: r.unlocked_at
        for r in db.scalars(
            select(UserAchievement).where(UserAchievement.user_id == user.id)
        )
    }

    counts = _counts(db, user.id)
    return [_dto(a, counts, unlocked.get(a[0])) for a in ACHIEVEMENTS]


def check_achievements(db: Session, user_id: str) -> list[dict]:

    db.flush()
    counts = _counts(db, user_id)
    have = set(
        db.scalars(
            select(UserAchievement.achievement_id).where(
                UserAchievement.user_id == user_id
            )
        )
    )

    now, out = utcnow(), []
    for a in ACHIEVEMENTS:
        if a[0] in have or counts.get(a[2] or "_total", 0) < a[3]:
            continue
        db.add(UserAchievement(user_id=user_id, achievement_id=a[0], unlocked_at=now))

        notify(
            db,
            user_id,
            "achievement",
            f"Achievement unlocked: {a[4]}",
            f"إنجاز جديد: {a[5]}",
            a[6],
            a[7],
            a[0],
        )

        out.append(_dto(a, counts, now))
    return out
