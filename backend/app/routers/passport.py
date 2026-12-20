from fastapi import APIRouter

from app.core.deps import CurrentUser, DbSession
from app.core.responses import ok
from app.schemas.common import StampCategory
from app.schemas.gamification import ProofIn
from app.services import passport_service as svc

router = APIRouter(tags=["passport"])


@router.get("/passport")
def passport(user: CurrentUser, db: DbSession):
    return ok(svc.summary(db, user))


@router.get("/passport/stamps")
def stamps(category: StampCategory, user: CurrentUser, db: DbSession):
    return ok(svc.list_stamps(db, user, category))


@router.get("/passport/achievements")
def achievements(user: CurrentUser, db: DbSession):
    return ok(svc.list_achievements(db, user))


@router.get("/passport/stamps/{stamp_id}")
def stamp(stamp_id: str, user: CurrentUser, db: DbSession):
    return ok(svc.get_stamp(db, user, stamp_id))


@router.post("/passport/stamps/{stamp_id}/check-in")
def check_in(stamp_id: str, body: ProofIn, user: CurrentUser, db: DbSession):
    return ok(svc.check_in(db, user, stamp_id, body))
