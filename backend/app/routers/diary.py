from typing import Annotated

from fastapi import APIRouter, Depends, File, Form, Response, UploadFile

from app.core.deps import CurrentUser, DbSession, Pagination
from app.core.responses import ok, paginated
from app.services import diary_service as svc

router = APIRouter(tags=["diary"])


@router.get("/diary/summary")
def summary(user: CurrentUser, db: DbSession):
    return ok(svc.summary(db, user))


@router.get("/diary/memories")
def list_memories(
    user: CurrentUser, db: DbSession, pg: Annotated[Pagination, Depends()]
):

    items, total = svc.list_memories(db, user, pg.page, pg.limit)
    return paginated(items, page=pg.page, limit=pg.limit, total=total)


@router.post("/diary/memories", status_code=201)
def create_memory(
    user: CurrentUser,
    db: DbSession,
    title: str = Form(""),
    story: str = Form(""),
    place_name: str = Form(""),
    visited_on: str = Form(""),
    tags: list[str] = Form(default=[]),
    photos: list[UploadFile] = File(default=[]),
):

    return ok(
        svc.create_memory(db, user, title, story, place_name, visited_on, tags, photos)
    )


@router.get("/diary/memories/{memory_id}")
def get_memory(memory_id: str, user: CurrentUser, db: DbSession):
    return ok(svc.get_memory(db, user, memory_id))


@router.patch("/diary/memories/{memory_id}")
def update_memory(
    memory_id: str,
    user: CurrentUser,
    db: DbSession,
    title: str = Form(""),
    story: str = Form(""),
    place_name: str = Form(""),
    visited_on: str = Form(""),
    tags: list[str] = Form(default=[]),
    keep_photos: list[str] = Form(default=[]),
    photos: list[UploadFile] = File(default=[]),
):

    return ok(
        svc.update_memory(
            db,
            user,
            memory_id,
            title,
            story,
            place_name,
            visited_on,
            tags,
            keep_photos,
            photos,
        )
    )


@router.delete("/diary/memories/{memory_id}", status_code=204)
def delete_memory(memory_id: str, user: CurrentUser, db: DbSession):
    svc.delete_memory(db, user, memory_id)
    return Response(status_code=204)
