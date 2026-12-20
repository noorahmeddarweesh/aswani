from fastapi import APIRouter

from app.core.deps import CurrentUser, DbSession
from app.core.responses import ok
from app.schemas.gamification import ProofIn
from app.services import gems_service as svc

router = APIRouter(tags=["gems"])


@router.get("/gems")
def list_gems(user: CurrentUser, db: DbSession):
    return ok(svc.list_gems(db, user))


@router.get("/gems/summary")
def summary(user: CurrentUser, db: DbSession):
    return ok(svc.summary(db, user))


@router.get("/gems/{gem_id}")
def get_gem(gem_id: str, user: CurrentUser, db: DbSession):
    return ok(svc.get_gem(db, user, gem_id))


@router.post("/gems/{gem_id}/clues")
def reveal_clue(gem_id: str, user: CurrentUser, db: DbSession):
    return ok(svc.reveal_clue(db, user, gem_id))


@router.post("/gems/{gem_id}/reveal")
def reveal(gem_id: str, user: CurrentUser, db: DbSession):
    return ok(svc.reveal(db, user, gem_id))


@router.post("/gems/{gem_id}/check-in")
def check_in(gem_id: str, body: ProofIn, user: CurrentUser, db: DbSession):
    return ok(svc.check_in(db, user, gem_id, body))
