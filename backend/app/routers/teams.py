"""Team Exploration API routes (11 endpoints)."""
from typing import Optional

from fastapi import APIRouter, Query, Request, status

from app.core.deps import CurrentUser, DbSession
from app.core.limiter import limiter
from app.core.responses import ok, paginated
from app.schemas.teams import CreateTeamIn, SendInvitationsIn, StartQuestIn
from app.services import teams_service as svc

router = APIRouter(prefix="/teams", tags=["Teams"])


@router.get("/quests")
def list_quests(user: CurrentUser, db: DbSession):
    return ok(svc.list_quests(db))


@router.get("/mine")
def list_my_teams(user: CurrentUser, db: DbSession):
    return ok(svc.list_my_teams(db, user))


@router.get("")
def list_public_teams(
    user: CurrentUser,
    db: DbSession,
    q: Optional[str] = Query(default=None),
    page: int = Query(default=1, ge=1),
    limit: int = Query(default=20, ge=1, le=50),
):
    items, total = svc.list_public_teams(db, user, q, page, limit)
    return paginated(items, page=page, limit=limit, total=total)


@router.post("", status_code=status.HTTP_201_CREATED)
@limiter.limit("5/day")
def create_team(request: Request, body: CreateTeamIn, user: CurrentUser, db: DbSession):
    return ok(svc.create_team(db, user, body))


@router.get("/{team_id}")
def get_team(team_id: str, user: CurrentUser, db: DbSession):
    return ok(svc.get_team_detail(db, user, team_id))


@router.post("/{team_id}/join")
def join_team(team_id: str, user: CurrentUser, db: DbSession):
    return ok(svc.join_team(db, user, team_id))


@router.get("/{team_id}/invite-candidates")
def list_invite_candidates(
    team_id: str,
    user: CurrentUser,
    db: DbSession,
    q: Optional[str] = Query(default=None),
    page: int = Query(default=1, ge=1),
    limit: int = Query(default=20, ge=1, le=50),
):
    items, total = svc.list_invite_candidates(db, user, team_id, q, page, limit)
    return paginated(items, page=page, limit=limit, total=total)


@router.post("/{team_id}/invitations")
@limiter.limit("20/hour")
def send_invitations(
    request: Request,
    team_id: str,
    body: SendInvitationsIn,
    user: CurrentUser,
    db: DbSession,
):
    return ok(svc.send_invitations(db, user, team_id, body.user_ids))


@router.post("/{team_id}/quest", status_code=status.HTTP_201_CREATED)
def start_quest(
    team_id: str, body: StartQuestIn, user: CurrentUser, db: DbSession
):
    return ok(svc.start_quest(db, user, team_id, body.quest_id))


@router.get("/{team_id}/quest")
def get_active_quest(team_id: str, user: CurrentUser, db: DbSession):
    return ok(svc.get_active_quest(db, user, team_id))


@router.post("/{team_id}/quest/simulate-complete")
def simulate_complete_quest(team_id: str, user: CurrentUser, db: DbSession):
    return ok(svc.simulate_complete_quest(db, user, team_id))
