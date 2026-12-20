from fastapi import APIRouter

from app.core.deps import CurrentUser, DbSession
from app.core.responses import ok
from app.schemas.common import LeaderBoard, LeaderPeriod
from app.services import leaderboard_service as svc

router = APIRouter(tags=["leaderboard"])


@router.get("/leaderboard")
def board(board: LeaderBoard, period: LeaderPeriod, user: CurrentUser, db: DbSession):

    return ok(svc.get_board(db, user, board, period))


@router.get("/leaderboard/{board}/{entry_id}")
def board_detail(
    board: LeaderBoard,
    entry_id: str,
    period: LeaderPeriod,
    user: CurrentUser,
    db: DbSession,
):

    return ok(svc.detail(db, user, board, entry_id, period))


@router.get("/local-hero")
def local_hero(user: CurrentUser, db: DbSession):
    return ok(svc.local_hero(db, user))
