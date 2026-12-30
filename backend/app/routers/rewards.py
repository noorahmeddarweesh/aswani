"""Rewards Store API routes (6 endpoints)."""
from typing import Optional

from fastapi import APIRouter, Header, Query, Request, status

from app.core.deps import CurrentUser, DbSession
from app.core.limiter import limiter
from app.core.responses import ok, paginated
from app.services import rewards_service as svc

router = APIRouter(prefix="/rewards", tags=["Rewards"])


@router.get("/summary")
def get_summary(user: CurrentUser, db: DbSession):
    return ok(svc.get_summary(db, user))


@router.get("/redemptions")
def list_redemptions(
    user: CurrentUser,
    db: DbSession,
    status_filter: str = Query(default="active", alias="status"),
    page: int = Query(default=1, ge=1),
    limit: int = Query(default=20, ge=1, le=50),
):
    items, total = svc.list_redemptions(db, user, status_filter, page, limit)
    return paginated(items, page=page, limit=limit, total=total)


@router.post("/redemptions/{redemption_id}/use")
def use_redemption(redemption_id: str, user: CurrentUser, db: DbSession):
    return ok(svc.use_redemption(db, user, redemption_id))


@router.get("")
def list_rewards(
    user: CurrentUser,
    db: DbSession,
    category: Optional[str] = Query(default=None),
    page: int = Query(default=1, ge=1),
    limit: int = Query(default=20, ge=1, le=50),
):
    items, total = svc.list_rewards(db, category, page, limit)
    return paginated(items, page=page, limit=limit, total=total)


@router.get("/{reward_id}")
def get_reward(reward_id: str, user: CurrentUser, db: DbSession):
    return ok(svc.get_reward_detail(db, reward_id))


@router.post("/{reward_id}/redeem", status_code=status.HTTP_201_CREATED)
@limiter.limit("10/hour")
def redeem_reward(
    request: Request,
    reward_id: str,
    user: CurrentUser,
    db: DbSession,
    idempotency_key: Optional[str] = Header(default=None, alias="Idempotency-Key"),
):
    return ok(svc.redeem_reward(db, user, reward_id, idempotency_key))
