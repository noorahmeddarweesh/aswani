from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.core.errors import AppError, not_found
from app.db.models import Gem, GemClue, Stamp, User, UserGem, UserStamp, utcnow
from app.schemas.gamification import ProofIn
from app.services import achievements_service
from app.services.common import iso
from app.services.geo import limit_check_in, verify_proof
from app.services.notifications_service import notify
from app.services.passport_service import collect_stamp
from app.services.xp_service import award_xp, lock_user


def _get(db: Session, gem_id: str) -> Gem:
    g = db.get(Gem, gem_id)
    if g is None:
        raise not_found("GEM_NOT_FOUND")
    return g


def _user_gem(
    db: Session, user_id: str, gem_id: str, create: bool = False
) -> UserGem | None:

    ug = db.get(UserGem, (user_id, gem_id))
    if ug is None and create:
        ug = UserGem(user_id=user_id, gem_id=gem_id, clues_revealed=0)
        db.add(ug)
        db.flush()
    return ug


def _clue_count(db: Session, gem_id: str) -> int:
    return (
        db.scalar(
            select(func.count()).select_from(GemClue).where(GemClue.gem_id == gem_id)
        )
        or 0
    )


def _status(count: int, ug: UserGem | None) -> str:
    if ug is None:
        return "hunting"
    if ug.discovered_at:
        return "discovered"
    if ug.revealed_at:
        return "revealed"
    return "clues_revealed" if ug.clues_revealed >= count else "hunting"


def _base(g: Gem, clue_count: int, ug: UserGem | None) -> dict:
    return {
        "id": g.id,
        "category": g.category,
        "teaser_title_en": g.teaser_title_en,
        "teaser_title_ar": g.teaser_title_ar,
        "teaser_body_en": g.teaser_body_en,
        "teaser_body_ar": g.teaser_body_ar,
        "hunt_title_en": g.hunt_title_en,
        "hunt_title_ar": g.hunt_title_ar,
        "tag_en": g.tag_en,
        "tag_ar": g.tag_ar,
        "image": g.image,
        "xp": g.xp,
        "clue_count": clue_count,
        "status": _status(clue_count, ug),
        "discovered_at": iso(ug.discovered_at) if ug else None,
        "revealed_count": ug.clues_revealed if ug else 0,
    }


def _destination(g: Gem) -> dict:
    return {
        "name_en": g.dest_name_en,
        "name_ar": g.dest_name_ar,
        "kind_en": g.dest_kind_en,
        "kind_ar": g.dest_kind_ar,
        "difficulty": g.difficulty,
        "area_en": g.area_en,
        "area_ar": g.area_ar,
        "story_en": g.story_en,
        "story_ar": g.story_ar,
        "map_label_en": g.map_label_en,
        "map_label_ar": g.map_label_ar,
        "highlights": g.highlights or [],
        "latitude": g.latitude,
        "longitude": g.longitude,
        "radius_m": g.radius_m,
    }


def _full(db: Session, g: Gem, ug: UserGem | None) -> dict:
    dto = _base(g, _clue_count(db, g.id), ug)
    shown = ug.clues_revealed if ug else 0
    clues = db.scalars(
        select(GemClue)
        .where(GemClue.gem_id == g.id, GemClue.position <= shown)
        .order_by(GemClue.position)
    ).all()

    dto["clues"] = [
        {"number": c.position, "text_en": c.text_en, "text_ar": c.text_ar}
        for c in clues
    ]

    dto["destination"] = _destination(g) if ug and ug.revealed_at else None
    return dto


def list_gems(db: Session, user: User) -> list[dict]:
    gems = db.scalars(select(Gem).order_by(Gem.sort_order, Gem.id)).all()
    counts = {
        r[0]: r[1]
        for r in db.execute(
            select(GemClue.gem_id, func.count()).group_by(GemClue.gem_id)
        ).all()
    }

    mine = {
        ug.gem_id: ug
        for ug in db.scalars(select(UserGem).where(UserGem.user_id == user.id))
    }

    return [_base(g, counts.get(g.id, 0), mine.get(g.id)) for g in gems]


def summary(db: Session, user: User) -> dict:
    discovered = (
        db.scalar(
            select(func.count())
            .select_from(UserGem)
            .where(UserGem.user_id == user.id, UserGem.discovered_at.is_not(None))
        )
        or 0
    )

    featured = db.scalar(
        select(Gem.id)
        .where(Gem.is_featured.is_(True))
        .order_by(Gem.sort_order)
        .limit(1)
    )

    return {
        "discovered": discovered,
        "total": db.scalar(select(func.count()).select_from(Gem)) or 0,
        "featured_id": featured,
        "tip": None,
    }


def get_gem(db: Session, user: User, gem_id: str) -> dict:
    g = _get(db, gem_id)
    return _full(db, g, _user_gem(db, user.id, g.id))


def reveal_clue(db: Session, user: User, gem_id: str) -> dict:
    lock_user(db, user.id)
    g = _get(db, gem_id)
    ug = _user_gem(db, user.id, g.id, create=True)
    if ug.clues_revealed >= _clue_count(db, g.id):
        raise AppError(409, "NO_MORE_CLUES", "Every clue is already out")
    ug.clues_revealed += 1
    db.commit()
    return _full(db, g, ug)


def reveal(db: Session, user: User, gem_id: str) -> dict:
    lock_user(db, user.id)
    g = _get(db, gem_id)
    ug = _user_gem(db, user.id, g.id, create=True)
    if ug.revealed_at is None:
        if ug.clues_revealed < _clue_count(db, g.id):
            raise AppError(409, "CLUES_NOT_REVEALED", "Some clues are still hidden")

        ug.revealed_at = utcnow()
        db.commit()
    return _full(db, g, ug)


def check_in(db: Session, user: User, gem_id: str, proof: ProofIn) -> dict:
    limit_check_in(user.id)
    lock_user(db, user.id)
    g = _get(db, gem_id)
    ug = _user_gem(db, user.id, g.id)
    if ug is not None and ug.discovered_at:
        raise AppError(409, "ALREADY_DISCOVERED", "Gem already discovered")
    if ug is None or ug.revealed_at is None:
        raise AppError(409, "GEM_NOT_REVEALED", "Reveal the gem first")
    verify_proof(proof, g.latitude, g.longitude, g.radius_m, g.code)
    ug.discovered_at = utcnow()
    xp = award_xp(db, user.id, g.xp, "gem", g.id)
    stamp = db.scalar(select(Stamp).where(Stamp.gem_id == g.id))
    if stamp is not None and db.get(UserStamp, (user.id, stamp.id)) is None:
        collect_stamp(db, user.id, stamp, "gem", give_xp=False)
        achievements_service.check_achievements(db, user.id)
    notify(
        db,
        user.id,
        "hidden_gem",
        f"Gem discovered: {g.dest_name_en}",
        f"اكتشفت جوهرة: {g.dest_name_ar}",
        f"You earned {xp} XP.",
        f"كسبت {xp} XP.",
        g.id,
    )
    db.commit()
    return {"gem": _full(db, g, ug), "xp_awarded": xp}
