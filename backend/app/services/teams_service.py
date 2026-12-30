"""Business logic for Team Exploration (11 contract endpoints)."""
from __future__ import annotations

from sqlalchemy import func, or_, select
from sqlalchemy.orm import Session

from app.core.config import settings
from app.core.errors import AppError
from app.db.models import (
    Notification,
    Team,
    TeamActivity,
    TeamInvitation,
    TeamMember,
    TeamQuest,
    TeamQuestCatalog,
    TeamQuestStep,
    TeamXpEvent,
    User,
    utcnow,
)
from app.schemas.teams import CreateTeamIn
from app.services.common import count_of, iso, like_pattern

_STEP_TITLES = [
    ("step_1", "Plan the route together", "خططوا للمسار معًا"),
    ("step_2", "Log the sample experience", "سجّلوا التجربة النموذجية"),
    ("step_3", "Review member contributions", "راجعوا مساهمات الأعضاء"),
]

_SEED_QUESTS = [
    {
        "id": "q_footsteps",
        "icon": "compass",
        "title_en": "Three footsteps into history",
        "title_ar": "ثلاث خطوات في قلب التاريخ",
        "description_en": "Explore a story from Aswan together, from the first idea to the final reflection.",
        "description_ar": "اكتشفوا حكاية من أسوان معًا، من الفكرة الأولى حتى التأمل الأخير.",
        "reward_xp": 300,
        "badge_en": "Co-op Exploration badge",
        "badge_ar": "شارة الاستكشاف التعاوني",
    },
    {
        "id": "q_gems",
        "icon": "gem",
        "title_en": "Two gems, one team",
        "title_ar": "جوهرتان وفريق واحد",
        "description_en": "Follow two hidden-gem clues and bring your discoveries back to the team.",
        "description_ar": "اتبعوا دليلين لاكتشاف جوهرتين خفيتين وشاركوا اكتشافاتكم مع الفريق.",
        "reward_xp": 300,
        "badge_en": "Co-op Exploration badge",
        "badge_ar": "شارة الاستكشاف التعاوني",
    },
    {
        "id": "q_nubian",
        "icon": "landmark",
        "title_en": "A Nubian cultural experience",
        "title_ar": "تجربة ثقافية نوبية",
        "description_en": "Discover Nubian heritage through a shared cultural experience.",
        "description_ar": "اكتشفوا التراث النوبي من خلال تجربة ثقافية مشتركة.",
        "reward_xp": 300,
        "badge_en": "Co-op Exploration badge",
        "badge_ar": "شارة الاستكشاف التعاوني",
    },
    {
        "id": "q_nile",
        "icon": "compass",
        "title_en": "Together along the Nile",
        "title_ar": "معًا على ضفاف النيل",
        "description_en": "Trace a shared path along the Nile and reflect on the places you find.",
        "description_ar": "ارسموا مسارًا مشتركًا على ضفاف النيل وتأملوا الأماكن التي تكتشفونها.",
        "reward_xp": 300,
        "badge_en": "Co-op Exploration badge",
        "badge_ar": "شارة الاستكشاف التعاوني",
    },
]

_SEED_TEAMS = [
    {
        "id": "t_nile",
        "name": "Nile Explorers",
        "description": "Weekend explorers discovering Aswan's riverfront heritage together.",
        "icon": "compass",
        "visibility": "public",
        "is_sample": True,
    },
    {
        "id": "t_nubia",
        "name": "Nubia Collective",
        "description": "Cultural walks, Nubian stories, and hidden viewpoints.",
        "icon": "landmark",
        "visibility": "public",
        "is_sample": True,
    },
]


def ensure_catalog_seeded(db: Session) -> None:
    if db.scalar(select(func.count(TeamQuestCatalog.id))) == 0:
        steps = [
            {"id": sid, "title_en": en, "title_ar": ar}
            for sid, en, ar in _STEP_TITLES
        ]
        for q in _SEED_QUESTS:
            db.add(TeamQuestCatalog(**q, steps=steps))
        db.commit()

    if db.scalar(select(func.count(Team.id)).where(Team.is_sample.is_(True))) == 0:
        for t in _SEED_TEAMS:
            if db.get(Team, t["id"]) is None:
                db.add(Team(**t))
                db.add(
                    TeamActivity(
                        team_id=t["id"],
                        type="team_created",
                        message_en="Sample exploration team created.",
                        message_ar="تم إنشاء فريق الاستكشاف التجريبي.",
                    )
                )
        db.commit()


def _quest_dict(q: TeamQuestCatalog) -> dict:
    return {
        "id": q.id,
        "icon": q.icon,
        "title_en": q.title_en,
        "title_ar": q.title_ar,
        "description_en": q.description_en,
        "description_ar": q.description_ar,
        "reward_xp": q.reward_xp,
        "badge_en": q.badge_en,
        "badge_ar": q.badge_ar,
        "steps": q.steps or [],
    }


def _active_quest_summary(db: Session, team_id: str) -> dict | None:
    row = db.execute(
        select(TeamQuest, TeamQuestCatalog)
        .join(TeamQuestCatalog, TeamQuestCatalog.id == TeamQuest.quest_id)
        .where(TeamQuest.team_id == team_id, TeamQuest.status == "active")
        .limit(1)
    ).first()
    if not row:
        return None
    tq, cat = row
    done = (
        db.scalar(
            select(func.count(TeamQuestStep.id)).where(
                TeamQuestStep.team_quest_id == tq.id,
                TeamQuestStep.status == "completed",
            )
        )
        or 0
    )
    total = len(cat.steps or [])
    return {
        "quest_id": cat.id,
        "title_en": cat.title_en,
        "title_ar": cat.title_ar,
        "completed_steps": int(done),
        "total_steps": int(total),
    }


def _team_summary(db: Session, team: Team, user_id: str) -> dict:
    member_count = (
        db.scalar(
            select(func.count(TeamMember.user_id)).where(TeamMember.team_id == team.id)
        )
        or 0
    )
    team_xp = (
        db.scalar(
            select(func.coalesce(func.sum(TeamXpEvent.amount), 0)).where(
                TeamXpEvent.team_id == team.id
            )
        )
        or 0
    )
    quests_completed = (
        db.scalar(
            select(func.count(TeamQuest.id)).where(
                TeamQuest.team_id == team.id, TeamQuest.status == "completed"
            )
        )
        or 0
    )
    is_member = (
        db.scalar(
            select(TeamMember.user_id).where(
                TeamMember.team_id == team.id, TeamMember.user_id == user_id
            )
        )
        is not None
    )
    return {
        "id": team.id,
        "name": team.name,
        "description": team.description,
        "icon": team.icon,
        "visibility": team.visibility,
        "member_count": int(member_count),
        "team_xp": int(team_xp),
        "quests_completed": int(quests_completed),
        "is_sample": bool(team.is_sample),
        "is_member": is_member,
        "active_quest": _active_quest_summary(db, team.id),
    }


def _team_detail(db: Session, team: Team, user_id: str) -> dict:
    base = _team_summary(db, team, user_id)
    my_role = db.scalar(
        select(TeamMember.role).where(
            TeamMember.team_id == team.id, TeamMember.user_id == user_id
        )
    )
    member_rows = db.execute(
        select(TeamMember, User)
        .join(User, User.id == TeamMember.user_id)
        .where(TeamMember.team_id == team.id)
        .order_by(
            (TeamMember.role == "leader").desc(),
            TeamMember.joined_at.asc(),
        )
        .limit(50)
    ).all()
    members = [
        {
            "user_id": u.id,
            "name": u.full_name,
            "avatar": u.avatar,
            "role": m.role,
        }
        for m, u in member_rows
    ]
    act_rows = db.scalars(
        select(TeamActivity)
        .where(TeamActivity.team_id == team.id)
        .order_by(TeamActivity.created_at.desc())
        .limit(10)
    ).all()
    activity = [
        {
            "id": a.id,
            "type": a.type,
            "message_en": a.message_en,
            "message_ar": a.message_ar,
            "created_at": iso(a.created_at),
        }
        for a in act_rows
    ]
    return {
        **base,
        "my_role": my_role,
        "members": members,
        "activity": activity,
    }


def _team_quest_dict(db: Session, team: Team, tq: TeamQuest, cat: TeamQuestCatalog) -> dict:
    step_statuses = {
        s.step_id: s.status
        for s in db.scalars(
            select(TeamQuestStep).where(TeamQuestStep.team_quest_id == tq.id)
        ).all()
    }
    steps = [
        {
            "id": s["id"],
            "title_en": s["title_en"],
            "title_ar": s["title_ar"],
            "status": step_statuses.get(s["id"], "not_started"),
        }
        for s in (cat.steps or [])
    ]
    done = sum(1 for s in steps if s["status"] == "completed")
    return {
        "id": tq.id,
        "quest_id": cat.id,
        "icon": cat.icon,
        "title_en": cat.title_en,
        "title_ar": cat.title_ar,
        "description_en": cat.description_en,
        "description_ar": cat.description_ar,
        "reward_xp": cat.reward_xp,
        "badge_en": cat.badge_en,
        "badge_ar": cat.badge_ar,
        "team_id": team.id,
        "team_name": team.name,
        "status": tq.status,
        "completed_steps": done,
        "total_steps": len(steps),
        "simulation_only": True,
        "steps": steps,
    }


def _require_team(db: Session, team_id: str) -> Team:
    team = db.get(Team, team_id)
    if not team:
        raise AppError(404, "TEAM_NOT_FOUND", "Team not found.")
    return team


def _require_leader(db: Session, team_id: str, user_id: str) -> Team:
    team = _require_team(db, team_id)
    role = db.scalar(
        select(TeamMember.role).where(
            TeamMember.team_id == team.id, TeamMember.user_id == user_id
        )
    )
    if role != "leader":
        raise AppError(403, "NOT_TEAM_LEADER", "Only the team leader can do this.")
    return team


# ── Public Service Operations (11 endpoints) ─────────────────────────────────

def list_quests(db: Session) -> list[dict]:
    ensure_catalog_seeded(db)
    rows = db.scalars(select(TeamQuestCatalog).order_by(TeamQuestCatalog.id)).all()
    return [_quest_dict(q) for q in rows]


def list_my_teams(db: Session, user: User) -> list[dict]:
    ensure_catalog_seeded(db)
    teams = db.scalars(
        select(Team)
        .join(TeamMember, TeamMember.team_id == Team.id)
        .where(TeamMember.user_id == user.id)
        .order_by(TeamMember.joined_at.desc())
    ).all()
    return [_team_summary(db, t, user.id) for t in teams]


def list_public_teams(
    db: Session, user: User, q: str | None, page: int, limit: int
) -> tuple[list[dict], int]:
    ensure_catalog_seeded(db)
    stmt = select(Team).where(Team.visibility == "public")
    if q and q.strip():
        stmt = stmt.where(Team.name.ilike(like_pattern(q), escape="\\"))
    total = count_of(db, stmt)
    rows = db.scalars(
        stmt.order_by(Team.created_at.desc()).offset((page - 1) * limit).limit(limit)
    ).all()
    return [_team_summary(db, t, user.id) for t in rows], total


def create_team(db: Session, user: User, body: CreateTeamIn) -> dict:
    ensure_catalog_seeded(db)
    my_count = (
        db.scalar(
            select(func.count(TeamMember.team_id)).where(TeamMember.user_id == user.id)
        )
        or 0
    )
    if my_count >= settings.MAX_TEAMS_PER_USER:
        raise AppError(409, "TEAM_LIMIT_REACHED", "Maximum team limit reached.")

    team = Team(
        name=body.name,
        description=body.description,
        icon=body.icon,
        visibility=body.visibility,
        created_by=user.id,
        is_sample=False,
    )
    db.add(team)
    db.flush()
    db.add(TeamMember(team_id=team.id, user_id=user.id, role="leader"))
    db.add(
        TeamActivity(
            team_id=team.id,
            type="team_created",
            message_en="Team created.",
            message_ar="تم إنشاء الفريق.",
        )
    )
    db.commit()
    return _team_detail(db, team, user.id)


def get_team_detail(db: Session, user: User, team_id: str) -> dict:
    ensure_catalog_seeded(db)
    team = _require_team(db, team_id)
    if team.visibility == "private":
        is_member = (
            db.scalar(
                select(TeamMember.user_id).where(
                    TeamMember.team_id == team.id, TeamMember.user_id == user.id
                )
            )
            is not None
        )
        is_invited = (
            db.scalar(
                select(TeamInvitation.id).where(
                    TeamInvitation.team_id == team.id,
                    TeamInvitation.invited_user_id == user.id,
                    TeamInvitation.status == "pending",
                )
            )
            is not None
        )
        if not is_member and not is_invited:
            raise AppError(404, "TEAM_NOT_FOUND", "Team not found.")
    return _team_detail(db, team, user.id)


def join_team(db: Session, user: User, team_id: str) -> dict:
    ensure_catalog_seeded(db)
    team = _require_team(db, team_id)
    existing = db.scalar(
        select(TeamMember.user_id).where(
            TeamMember.team_id == team.id, TeamMember.user_id == user.id
        )
    )
    if existing is not None:
        raise AppError(409, "ALREADY_MEMBER", "Already a member of this team.")

    inv = db.scalar(
        select(TeamInvitation).where(
            TeamInvitation.team_id == team.id,
            TeamInvitation.invited_user_id == user.id,
            TeamInvitation.status == "pending",
        )
    )
    if team.visibility == "private" and inv is None:
        raise AppError(403, "TEAM_PRIVATE", "This team is private.")

    my_count = (
        db.scalar(
            select(func.count(TeamMember.team_id)).where(TeamMember.user_id == user.id)
        )
        or 0
    )
    if my_count >= settings.MAX_TEAMS_PER_USER:
        raise AppError(409, "TEAM_LIMIT_REACHED", "Maximum team limit reached.")

    db.add(TeamMember(team_id=team.id, user_id=user.id, role="member"))
    if inv is not None:
        inv.status = "accepted"
    db.add(
        TeamActivity(
            team_id=team.id,
            type="member_joined",
            message_en=f"{user.full_name} joined the team.",
            message_ar=f"انضم {user.full_name} إلى الفريق.",
        )
    )
    db.commit()
    return _team_detail(db, team, user.id)


def list_invite_candidates(
    db: Session, user: User, team_id: str, q: str | None, page: int, limit: int
) -> tuple[list[dict], int]:
    _require_leader(db, team_id, user.id)
    member_ids = select(TeamMember.user_id).where(TeamMember.team_id == team_id)
    invited_ids = select(TeamInvitation.invited_user_id).where(
        TeamInvitation.team_id == team_id, TeamInvitation.status == "pending"
    )
    stmt = select(User).where(
        User.id.notin_(member_ids),
        User.id.notin_(invited_ids),
    )
    if q and q.strip():
        pat = like_pattern(q)
        stmt = stmt.where(
            or_(
                User.full_name.ilike(pat, escape="\\"),
                User.identifier.ilike(pat, escape="\\"),
            )
        )
    total = count_of(db, stmt)
    rows = db.scalars(
        stmt.order_by(User.full_name.asc()).offset((page - 1) * limit).limit(limit)
    ).all()
    return [
        {"user_id": u.id, "name": u.full_name, "avatar": u.avatar} for u in rows
    ], total


def send_invitations(
    db: Session, user: User, team_id: str, user_ids: list[str]
) -> dict:
    team = _require_leader(db, team_id, user.id)
    sent = 0
    skipped: list[str] = []
    seen: set[str] = set()

    for target_id in user_ids:
        if target_id in seen:
            continue
        seen.add(target_id)
        target = db.get(User, target_id)
        if not target:
            skipped.append(target_id)
            continue
        already_member = db.scalar(
            select(TeamMember.user_id).where(
                TeamMember.team_id == team.id, TeamMember.user_id == target_id
            )
        )
        already_invited = db.scalar(
            select(TeamInvitation.id).where(
                TeamInvitation.team_id == team.id,
                TeamInvitation.invited_user_id == target_id,
                TeamInvitation.status == "pending",
            )
        )
        if already_member or already_invited:
            skipped.append(target_id)
            continue

        db.add(
            TeamInvitation(
                team_id=team.id,
                invited_user_id=target_id,
                invited_by=user.id,
                status="pending",
            )
        )
        db.add(
            Notification(
                user_id=target_id,
                type="team",
                title_en="Team invitation",
                title_ar="دعوة للانضمام إلى فريق",
                body_en=f"{team.name} invited you to join their team.",
                body_ar=f"دعاك فريق {team.name} للانضمام إليه.",
                ref_id=team.id,
            )
        )
        sent += 1

    db.commit()
    return {"sent": sent, "skipped": skipped}


def start_quest(db: Session, user: User, team_id: str, quest_id: str) -> dict:
    ensure_catalog_seeded(db)
    team = _require_leader(db, team_id, user.id)
    cat = db.get(TeamQuestCatalog, quest_id)
    if not cat:
        raise AppError(404, "QUEST_NOT_FOUND", "Quest not found.")

    active = db.scalar(
        select(TeamQuest.id).where(
            TeamQuest.team_id == team.id, TeamQuest.status == "active"
        )
    )
    if active:
        raise AppError(409, "QUEST_ALREADY_ACTIVE", "Team already has an active quest.")

    prior = db.scalar(
        select(TeamQuest).where(
            TeamQuest.team_id == team.id, TeamQuest.quest_id == cat.id
        )
    )
    if prior and prior.status == "completed":
        raise AppError(
            409, "QUEST_ALREADY_COMPLETED", "Team already completed this quest."
        )

    tq = TeamQuest(team_id=team.id, quest_id=cat.id, status="active")
    db.add(tq)
    db.flush()
    for step in cat.steps or []:
        db.add(
            TeamQuestStep(team_quest_id=tq.id, step_id=step["id"], status="not_started")
        )
    db.add(
        TeamActivity(
            team_id=team.id,
            type="quest_started",
            message_en=f"Started quest: {cat.title_en}",
            message_ar=f"بدأ الفريق مهمة: {cat.title_ar}",
        )
    )
    db.commit()
    return _team_quest_dict(db, team, tq, cat)


def get_active_quest(db: Session, user: User, team_id: str) -> dict:
    ensure_catalog_seeded(db)
    team = _require_team(db, team_id)
    if team.visibility == "private":
        is_member = db.scalar(
            select(TeamMember.user_id).where(
                TeamMember.team_id == team.id, TeamMember.user_id == user.id
            )
        )
        if not is_member:
            raise AppError(404, "TEAM_NOT_FOUND", "Team not found.")
    row = db.execute(
        select(TeamQuest, TeamQuestCatalog)
        .join(TeamQuestCatalog, TeamQuestCatalog.id == TeamQuest.quest_id)
        .where(TeamQuest.team_id == team.id, TeamQuest.status == "active")
        .limit(1)
    ).first()
    if not row:
        raise AppError(404, "NO_ACTIVE_QUEST", "No active quest for this team.")
    tq, cat = row
    return _team_quest_dict(db, team, tq, cat)


def simulate_complete_quest(db: Session, user: User, team_id: str) -> dict:
    if not settings.SIMULATION_ENABLED:
        raise AppError(
            403, "SIMULATION_DISABLED", "Simulation endpoints are disabled."
        )
    ensure_catalog_seeded(db)
    team = _require_leader(db, team_id, user.id)
    row = db.execute(
        select(TeamQuest, TeamQuestCatalog)
        .join(TeamQuestCatalog, TeamQuestCatalog.id == TeamQuest.quest_id)
        .where(TeamQuest.team_id == team.id, TeamQuest.status == "active")
        .limit(1)
    ).first()
    if not row:
        raise AppError(404, "NO_ACTIVE_QUEST", "No active quest for this team.")
    tq, cat = row

    for step in db.scalars(
        select(TeamQuestStep).where(TeamQuestStep.team_quest_id == tq.id)
    ).all():
        step.status = "completed"

    tq.status = "completed"
    tq.completed_at = utcnow()

    already_awarded = db.scalar(
        select(TeamXpEvent.id).where(
            TeamXpEvent.team_id == team.id,
            TeamXpEvent.source == "team_quest",
            TeamXpEvent.ref_id == cat.id,
        )
    )
    if not already_awarded:
        db.add(
            TeamXpEvent(
                team_id=team.id,
                amount=cat.reward_xp,
                source="team_quest",
                ref_id=cat.id,
            )
        )

    db.add(
        TeamActivity(
            team_id=team.id,
            type="quest_completed",
            message_en=f"Completed quest: {cat.title_en}",
            message_ar=f"أكمل الفريق مهمة: {cat.title_ar}",
        )
    )
    db.commit()
    return {
        "team": _team_detail(db, team, user.id),
        "reward": {
            "team_xp": cat.reward_xp,
            "badge_en": cat.badge_en,
            "badge_ar": cat.badge_ar,
        },
    }
