from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.core.errors import not_found
from app.core.points import LEADERBOARD_TOP
from app.core.timeutil import month_start, week_start
from app.db.models import (
    Contribution,
    HeroMilestone,
    ReputationEvent,
    Team,
    TeamMember,
    User,
    UserAchievement,
    XpEvent,
    utcnow,
)
from app.services.achievements_service import TITLES
from app.services.common import iso
from app.services.xp_service import rank_of

TEAM_LEVELS = [500, 2000, 5000, 10000]


def _start(period: str, now):
    return (
        week_start(now)
        if period == "weekly"
        else month_start(now)
        if period == "monthly"
        else None
    )


def _totals(board: str, start):
    if board == "explorers":
        stmt = select(
            XpEvent.user_id.label("id"), func.sum(XpEvent.amount).label("v")
        ).group_by(XpEvent.user_id)

        when = XpEvent.created_at
    elif board == "contributors":
        stmt = select(
            ReputationEvent.user_id.label("id"),
            func.sum(ReputationEvent.amount).label("v"),
        ).group_by(ReputationEvent.user_id)

        when = ReputationEvent.created_at
    else:
        stmt = (
            select(TeamMember.team_id.label("id"), func.sum(XpEvent.amount).label("v"))
            .join(XpEvent, XpEvent.user_id == TeamMember.user_id)
            .group_by(TeamMember.team_id)
        )
        when = XpEvent.created_at
    if start is not None:
        stmt = stmt.where(when >= start)
    return stmt.subquery()


def _names(db: Session, board: str, ids: list[str]) -> dict[str, tuple]:
    ids = [i for i in ids if i]
    if not ids:
        return {}
    if board == "teams":
        rows = db.execute(
            select(Team.id, Team.name, Team.avatar).where(Team.id.in_(ids))
        ).all()

    else:
        rows = db.execute(
            select(User.id, User.full_name, User.avatar).where(User.id.in_(ids))
        ).all()

    return {
        key: (name if board == "teams" else name.strip().partition(" ")[0], avatar)
        for key, name, avatar in rows
    }


def _my_id(db: Session, board: str, user: User) -> str | None:
    if board == "teams":
        return db.scalar(
            select(TeamMember.team_id)
            .where(TeamMember.user_id == user.id)
            .order_by(TeamMember.joined_at.asc())
            .limit(1)
        )

    return user.id


def _standing(db: Session, sub, id_: str):
    v = db.scalar(select(sub.c.v).where(sub.c.id == id_))
    if not v:
        return None
    greater = db.scalar(select(func.count()).select_from(sub).where(sub.c.v > v)) or 0

    return int(v), greater + 1


def _explorer_ranks(db: Session, ids: list[str]) -> dict[str, int]:
    ids = [i for i in ids if i]
    if not ids:
        return {}
    rows = db.execute(
        select(XpEvent.user_id, func.sum(XpEvent.amount))
        .where(XpEvent.user_id.in_(ids))
        .group_by(XpEvent.user_id)
    ).all()

    return {r[0]: rank_of(int(r[1]))["rank"] for r in rows}


def _entry(id_, rank, name, avatar, value, explorer_rank, is_me) -> dict:
    return {
        "id": id_,
        "rank": rank,
        "name": name,
        "avatar": avatar,
        "value": int(value),
        "explorer_rank": explorer_rank,
        "is_me": is_me,
    }


def get_board(db: Session, user: User, board: str, period: str) -> dict:
    sub = _totals(board, _start(period, utcnow()))
    rows = db.execute(
        select(sub.c.id, sub.c.v)
        .order_by(sub.c.v.desc(), sub.c.id)
        .limit(LEADERBOARD_TOP)
    ).all()

    me_id = _my_id(db, board, user)
    ids = [r[0] for r in rows]
    names = _names(db, board, ids + [me_id])
    eranks = _explorer_ranks(db, ids + [me_id]) if board == "explorers" else {}

    entries, prev, rank = [], None, 0
    for i, (id_, v) in enumerate(rows, 1):
        if v != prev:
            rank, prev = i, v
        name, avatar = names.get(id_, ("", None))
        entries.append(
            _entry(id_, rank, name, avatar, v, eranks.get(id_), id_ == me_id)
        )

    me = next((e for e in entries if e["is_me"]), None)
    if me is None and me_id:
        st = _standing(db, sub, me_id)
        if st:
            name, avatar = names.get(me_id, ("", None))
            me = _entry(me_id, st[1], name, avatar, st[0], eranks.get(me_id), True)

    return {"board": board, "period": period, "entries": entries, "me": me}


def _level_progress(points: int, thresholds: list[int]) -> float:
    below = [t for t in thresholds if t <= points]
    above = [t for t in thresholds if t > points]
    if not above:
        return 1.0
    lo = below[-1] if below else 0
    return round((points - lo) / (above[0] - lo), 3)


def detail(db: Session, user: User, board: str, id_: str, period: str) -> dict:
    me_id = _my_id(db, board, user)
    if id_ == "me":
        id_ = me_id
    names = _names(db, board, [id_])
    if not id_ or id_ not in names:
        raise not_found("LEADER_NOT_FOUND")
    st = _standing(db, _totals(board, _start(period, utcnow())), id_)
    value, rank = (
        st
        if st
        else (
            0,
            (
                db.scalar(
                    select(func.count()).select_from(
                        _totals(board, _start(period, utcnow()))
                    )
                )
                or 0
            )
            + 1,
        )
    )

    name, avatar = names[id_]
    erank = _explorer_ranks(db, [id_]).get(id_) if board == "explorers" else None

    entry = _entry(id_, rank, name, avatar, value, erank, id_ == me_id)
    all_time = _standing(db, _totals(board, None), id_)
    total = all_time[0] if all_time else 0
    achievements: list[dict] = []
    if board == "explorers":
        progress = rank_of(total)["progress"]
        rows = db.scalars(
            select(UserAchievement)
            .where(UserAchievement.user_id == id_)
            .order_by(UserAchievement.unlocked_at.desc())
            .limit(5)
        )

        achievements = [
            {
                "title_en": TITLES[r.achievement_id][0],
                "title_ar": TITLES[r.achievement_id][1],
                "date": iso(r.unlocked_at),
            }
            for r in rows
            if r.achievement_id in TITLES
        ]
    elif board == "contributors":
        pts = list(
            db.scalars(select(HeroMilestone.points).order_by(HeroMilestone.points))
        )

        progress = _level_progress(total, pts)
        rows = db.scalars(
            select(Contribution)
            .where(Contribution.user_id == id_, Contribution.status == "accepted")
            .order_by(Contribution.updated_at.desc())
            .limit(5)
        )

        achievements = [
            {
                "title_en": f"Contribution accepted: {c.name}",
                "title_ar": f"تم قبول مساهمة: {c.name}",
                "date": iso(c.updated_at),
            }
            for c in rows
        ]

    else:
        progress = _level_progress(total, TEAM_LEVELS)
    return {
        "entry": entry,
        "board": board,
        "progress": progress,
        "achievements": achievements,
    }


def local_hero(db: Session, user: User) -> dict:
    points = (
        db.scalar(
            select(func.coalesce(func.sum(ReputationEvent.amount), 0)).where(
                ReputationEvent.user_id == user.id
            )
        )
        or 0
    )

    accepted = db.execute(
        select(Contribution.photos).where(
            Contribution.user_id == user.id, Contribution.status == "accepted"
        )
    ).all()

    milestones = db.scalars(select(HeroMilestone).order_by(HeroMilestone.points)).all()

    return {
        "points": points,
        "accepted_contributions": len(accepted),
        "helpful_photo_sets": sum(1 for r in accepted if len(r[0] or []) >= 3),
        "milestones": [
            {
                "id": m.id,
                "title_en": m.title_en,
                "title_ar": m.title_ar,
                "points": m.points,
            }
            for m in milestones
        ],
    }
