from fastapi import APIRouter, Request
from fastapi.concurrency import run_in_threadpool

from app.core.deps import CurrentUser, DbSession
from app.core.responses import ok
from app.services import challenges_service as svc

router = APIRouter(tags=["challenges"])


@router.get("/challenges")
def list_challenges(user: CurrentUser, db: DbSession):
    return ok(svc.list_challenges(db, user))


@router.get("/challenges/{challenge_id}")
def get_challenge(challenge_id: str, user: CurrentUser, db: DbSession):
    return ok(svc.get_challenge(db, user, challenge_id))


@router.post("/challenges/{challenge_id}/start")
def start(challenge_id: str, user: CurrentUser, db: DbSession):
    return ok(svc.start(db, user, challenge_id))


@router.post("/challenges/{challenge_id}/progress")
async def progress(
    challenge_id: str, request: Request, user: CurrentUser, db: DbSession
):

    proof: dict = {}
    photo = None
    if request.headers.get("content-type", "").startswith("multipart/form-data"):
        async with request.form(max_files=1) as form:
            return ok(
                await run_in_threadpool(
                    svc.log_progress,
                    db,
                    user,
                    challenge_id,
                    dict(form),
                    form.get("photo"),
                )
            )

    else:
        try:
            body = await request.json()
            proof = body if isinstance(body, dict) else {}
        except ValueError:
            proof = {}
    return ok(
        await run_in_threadpool(svc.log_progress, db, user, challenge_id, proof, photo)
    )


@router.post("/challenges/{challenge_id}/claim")
def claim(challenge_id: str, user: CurrentUser, db: DbSession):
    return ok(svc.claim(db, user, challenge_id))
