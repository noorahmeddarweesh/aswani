from typing import Annotated

from fastapi import APIRouter, Depends, Response

from app.core.deps import CurrentUser, DbSession, Pagination
from app.core.responses import ok, paginated
from app.services import notifications_service as svc

router = APIRouter(tags=["notifications"])


@router.get("/notifications")
def list_notifications(
    user: CurrentUser, db: DbSession, pg: Annotated[Pagination, Depends()]
):
    items, total = svc.list_notifications(db, user, pg.page, pg.limit)
    return paginated(items, page=pg.page, limit=pg.limit, total=total)


@router.delete("/notifications", status_code=204)
def clear_notifications(user: CurrentUser, db: DbSession):
    svc.clear_all(db, user)
    return Response(status_code=204)


@router.get("/notifications/unread-count")
def unread_count(user: CurrentUser, db: DbSession):
    return ok(svc.unread_count(db, user))


@router.post("/notifications/read-all")
def read_all(user: CurrentUser, db: DbSession):
    return ok(svc.read_all(db, user))


@router.post("/notifications/{notification_id}/read")
def mark_read(notification_id: str, user: CurrentUser, db: DbSession):
    return ok(svc.mark_read(db, user, notification_id))
