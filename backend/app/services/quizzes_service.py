from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.core.errors import field_error, not_found
from app.core.points import XP_PER_ANSWER
from app.db.models import Quiz, QuizAttempt, QuizOption, QuizQuestion, User
from app.schemas.gamification import AnswerCheckIn, AttemptIn
from app.services.common import iso
from app.services.notifications_service import notify
from app.services.xp_service import award_xp, lock_user


def _get_quiz(db: Session, quiz_id: str) -> Quiz:
    q = db.get(Quiz, quiz_id)
    if q is None:
        raise not_found("QUIZ_NOT_FOUND")
    return q


def _best_map(db: Session, user_id: str) -> dict[str, int]:
    rows = db.execute(
        select(QuizAttempt.quiz_id, func.max(QuizAttempt.correct))
        .where(QuizAttempt.user_id == user_id)
        .group_by(QuizAttempt.quiz_id)
    ).all()
    return {r[0]: r[1] for r in rows}


def _counts(db: Session) -> dict[str, int]:
    rows = db.execute(
        select(QuizQuestion.quiz_id, func.count()).group_by(QuizQuestion.quiz_id)
    ).all()

    return {r[0]: r[1] for r in rows}


def _quiz_dto(q: Quiz, count: int, best: int | None) -> dict:
    return {
        "id": q.id,
        "title_en": q.title_en,
        "title_ar": q.title_ar,
        "subtitle_en": q.subtitle_en,
        "subtitle_ar": q.subtitle_ar,
        "image": q.image,
        "question_count": count,
        "minutes": q.minutes,
        "difficulty": q.difficulty,
        "max_xp": count * XP_PER_ANSWER,
        "is_featured": q.is_featured,
        "best_correct": best,
    }


def list_quizzes(db: Session, user: User) -> list[dict]:
    quizzes = db.scalars(select(Quiz).order_by(Quiz.sort_order, Quiz.id)).all()

    counts, best = _counts(db), _best_map(db, user.id)
    return [_quiz_dto(q, counts.get(q.id, 0), best.get(q.id)) for q in quizzes]


def get_quiz(db: Session, user: User, quiz_id: str) -> dict:
    q = _get_quiz(db, quiz_id)
    questions = db.scalars(
        select(QuizQuestion)
        .where(QuizQuestion.quiz_id == q.id)
        .order_by(QuizQuestion.sort_order, QuizQuestion.id)
    ).all()
    options = db.scalars(
        select(QuizOption)
        .where(QuizOption.question_id.in_([x.id for x in questions]))
        .order_by(QuizOption.sort_order, QuizOption.id)
    ).all()
    by_q: dict[str, list[dict]] = {}
    for o in options:
        by_q.setdefault(o.question_id, []).append(
            {"id": o.id, "text_en": o.text_en, "text_ar": o.text_ar}
        )

    dto = _quiz_dto(q, len(questions), _best_map(db, user.id).get(q.id))
    dto["questions"] = [
        {
            "id": x.id,
            "text_en": x.text_en,
            "text_ar": x.text_ar,
            "options": by_q.get(x.id, []),
        }
        for x in questions
    ]
    return dto


def summary(db: Session, user: User) -> dict:
    total = db.scalar(select(func.count()).select_from(Quiz)) or 0
    mine = QuizAttempt.user_id == user.id
    completed = (
        db.scalar(select(func.count(func.distinct(QuizAttempt.quiz_id))).where(mine))
        or 0
    )

    points = (
        db.scalar(
            select(func.coalesce(func.sum(QuizAttempt.xp_awarded), 0)).where(mine)
        )
        or 0
    )

    best = db.scalar(
        select(QuizAttempt)
        .where(mine)
        .order_by(QuizAttempt.correct.desc(), QuizAttempt.created_at.desc())
        .limit(1)
    )

    recent = db.execute(
        select(QuizAttempt, Quiz)
        .join(Quiz, Quiz.id == QuizAttempt.quiz_id)
        .where(mine)
        .order_by(QuizAttempt.created_at.desc())
        .limit(3)
    ).all()
    return {
        "completed": completed,
        "total": total,
        "points_earned": points,
        "best_correct": best.correct if best else 0,
        "best_total": best.total if best else 0,
        "recent": [
            {
                "quiz_id": q.id,
                "title_en": q.title_en,
                "title_ar": q.title_ar,
                "correct": a.correct,
                "total": a.total,
                "finished_at": iso(a.created_at),
            }
            for a, q in recent
        ],
    }


def check_answer(db: Session, user: User, quiz_id: str, body: AnswerCheckIn) -> dict:
    _get_quiz(db, quiz_id)
    q = db.get(QuizQuestion, body.question_id)
    if q is None or q.quiz_id != quiz_id:
        raise field_error("question_id", "INVALID")
    opt = db.get(QuizOption, body.option_id)
    if opt is None or opt.question_id != q.id:
        raise field_error("option_id", "INVALID")
    return {
        "question_id": q.id,
        "is_correct": opt.id == q.correct_option_id,
        "correct_option_id": q.correct_option_id,
        "explanation_en": q.explanation_en,
        "explanation_ar": q.explanation_ar,
    }


def create_attempt(db: Session, user: User, quiz_id: str, body: AttemptIn) -> dict:
    lock_user(db, user.id)
    _get_quiz(db, quiz_id)
    correct_map = {
        q.id: q.correct_option_id
        for q in db.scalars(select(QuizQuestion).where(QuizQuestion.quiz_id == quiz_id))
    }

    ids = [a.question_id for a in body.answers]
    if not set(ids) <= set(correct_map):
        raise field_error("answers", "INVALID")
    if len(ids) != len(set(ids)) or set(ids) != set(correct_map):
        raise field_error("answers", "INCOMPLETE")
    rows = db.execute(
        select(QuizOption.question_id, QuizOption.id).where(
            QuizOption.question_id.in_(ids)
        )
    ).all()

    valid = {(r[0], r[1]) for r in rows}
    if any((a.question_id, a.option_id) not in valid for a in body.answers):
        raise field_error("answers", "INVALID")
    correct = sum(1 for a in body.answers if correct_map[a.question_id] == a.option_id)

    prev = db.scalar(
        select(func.max(QuizAttempt.correct)).where(
            QuizAttempt.user_id == user.id, QuizAttempt.quiz_id == quiz_id
        )
    )

    xp = max(0, correct - (prev or 0)) * XP_PER_ANSWER
    attempt = QuizAttempt(
        user_id=user.id,
        quiz_id=quiz_id,
        correct=correct,
        total=len(correct_map),
        xp_awarded=xp,
    )

    db.add(attempt)
    db.flush()
    award_xp(db, user.id, xp, "quiz", attempt.id)
    if xp > 0:
        notify(
            db,
            user.id,
            "quiz",
            "New quiz best!",
            "رقم قياسي جديد!",
            f"You got {correct}/{len(correct_map)} and earned {xp} XP.",
            f"الإجابات الصحيحة: {correct} من {len(correct_map)}. حصلت على {xp} نقطة.",
            quiz_id,
        )

    db.commit()
    return {
        "correct": correct,
        "total": len(correct_map),
        "score_xp": correct * XP_PER_ANSWER,
        "xp_awarded": xp,
        "best_correct": max(correct, prev or 0),
        "is_new_best": prev is None or correct > prev,
    }
