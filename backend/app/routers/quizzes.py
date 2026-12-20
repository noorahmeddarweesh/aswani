from fastapi import APIRouter

from app.core.deps import CurrentUser, DbSession
from app.core.responses import ok
from app.schemas.gamification import AnswerCheckIn, AttemptIn
from app.services import quizzes_service as svc

router = APIRouter(tags=["quizzes"])


@router.get("/quizzes")
def list_quizzes(user: CurrentUser, db: DbSession):
    return ok(svc.list_quizzes(db, user))


@router.get("/quizzes/summary")
def summary(user: CurrentUser, db: DbSession):
    return ok(svc.summary(db, user))


@router.get("/quizzes/{quiz_id}")
def get_quiz(quiz_id: str, user: CurrentUser, db: DbSession):
    return ok(svc.get_quiz(db, user, quiz_id))


@router.post("/quizzes/{quiz_id}/check")
def check(quiz_id: str, body: AnswerCheckIn, user: CurrentUser, db: DbSession):

    return ok(svc.check_answer(db, user, quiz_id, body))


@router.post("/quizzes/{quiz_id}/attempts", status_code=201)
def attempt(quiz_id: str, body: AttemptIn, user: CurrentUser, db: DbSession):
    return ok(svc.create_attempt(db, user, quiz_id, body))
