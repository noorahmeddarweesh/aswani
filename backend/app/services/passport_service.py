from sqlalchemy import and_, func, select
from sqlalchemy.orm import Session

from app.core.errors import AppError, not_found
from app.db.models import Stamp, User, UserAchievement, UserStamp
from app.schemas.gamification import ProofIn
from app.services import achievements_service
from app.services.common import iso
from app.services.geo import limit_check_in, verify_proof
from app.services.notifications_service import notify
from app.services.xp_service import award_xp, lock_user, rank_of, total_xp


def stamp_dto(s: Stamp, collected_at) -> dict:
    hidden = s.category == "hidden_places" and collected_at is None
    return {
        "id": s.id,
        "category": s.category,
        "name_en": "" if hidden else s.name_en,
        "name_ar": "" if hidden else s.name_ar,
        "location_en": "" if hidden else s.location_en,
        "location_ar": "" if hidden else s.location_ar,
        "about_en": "" if hidden else s.about_en,
        "about_ar": "" if hidden else s.about_ar,
        "label": "" if hidden else s.label,
        "image": "" if hidden else s.image,
        "xp": s.xp,
        "latitude": 0.0 if hidden else s.latitude,
        "longitude": 0.0 if hidden else s.longitude,
        "radius_m": 0.0 if hidden else s.radius_m,
        "collected_at": iso(collected_at),
        "gem_id": s.gem_id,
    }


def collect_stamp(db: Session, user_id: str, stamp: Stamp, method: str, give_xp: bool):

    us = UserStamp(user_id=user_id, stamp_id=stamp.id, method=method)
    db.add(us)
    db.flush()
    xp = award_xp(db, user_id, stamp.xp, "stamp", stamp.id) if give_xp else 0
    return us, xp


def summary(db: Session, user: User) -> dict:
    xp = total_xp(db, user.id)
    r = rank_of(xp)
    collected = db.execute(
        select(Stamp, UserStamp.collected_at)
        .join(UserStamp, UserStamp.stamp_id == Stamp.id)
        .where(UserStamp.user_id == user.id)
        .order_by(UserStamp.collected_at.desc())
    ).all()
    return {
        "xp": xp,
        "rank": r["rank"],
        "rank_title_en": r["title_en"],
        "rank_title_ar": r["title_ar"],
        "stamps": len(collected),
        "total_stamps": db.scalar(select(func.count()).select_from(Stamp)) or 0,
        "visited": len(collected),
        "achievements": db.scalar(
            select(func.count())
            .select_from(UserAchievement)
            .where(UserAchievement.user_id == user.id)
        )
        or 0,
        "recent_stamps": [stamp_dto(s, at) for s, at in collected[:3]],
    }


def _with_collected(user_id: str):
    return select(Stamp, UserStamp.collected_at).outerjoin(
        UserStamp, and_(UserStamp.stamp_id == Stamp.id, UserStamp.user_id == user_id)
    )


def list_stamps(db: Session, user: User, category: str) -> list[dict]:
    rows = db.execute(
        _with_collected(user.id)
        .where(Stamp.category == category)
        .order_by(Stamp.sort_order, Stamp.id)
    ).all()

    return [stamp_dto(s, at) for s, at in rows]


def get_stamp(db: Session, user: User, stamp_id: str) -> dict:
    row = db.execute(_with_collected(user.id).where(Stamp.id == stamp_id)).first()

    if row is None:
        raise not_found("STAMP_NOT_FOUND")
    return stamp_dto(row[0], row[1])


def check_in(db: Session, user: User, stamp_id: str, proof: ProofIn) -> dict:
    limit_check_in(user.id)
    lock_user(db, user.id)
    s = db.get(Stamp, stamp_id)
    if s is None:
        raise not_found("STAMP_NOT_FOUND")
    if db.get(UserStamp, (user.id, s.id)) is not None:
        raise AppError(409, "ALREADY_COLLECTED", "Stamp already collected")
    if s.category == "hidden_places":
        raise AppError(409, "GEM_NOT_REVEALED", "Discover the hidden gem first")

    method = verify_proof(proof, s.latitude, s.longitude, s.radius_m, s.code)

    us, xp = collect_stamp(db, user.id, s, method, give_xp=True)
    unlocked = achievements_service.check_achievements(db, user.id)
    notify(
        db,
        user.id,
        "reward",
        f"Stamp collected: {s.name_en}",
        f"ختم جديد: {s.name_ar}",
        f"You earned {xp} XP.",
        f"حصلت على {xp} نقطة.",
        s.id,
    )
    db.commit()
    return {
        "stamp": stamp_dto(s, us.collected_at),
        "xp_awarded": xp,
        "unlocked": unlocked,
    }


def list_achievements(db: Session, user: User) -> list[dict]:
    return achievements_service.list_achievements(db, user)
