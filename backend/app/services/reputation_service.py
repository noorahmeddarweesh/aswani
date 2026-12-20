from sqlalchemy.orm import Session

from app.core.points import POINTS_CONTRIBUTION
from app.db.models import Contribution, ReputationEvent, new_id, utcnow
from app.services.notifications_service import notify
from app.services.xp_service import event_insert


def _pending(db: Session, contribution_id: str) -> Contribution:
    c = db.get(
        Contribution, contribution_id, with_for_update=True, populate_existing=True
    )
    if c is None:
        raise ValueError("contribution not found")
    if c.status != "pending":
        raise ValueError(f"contribution is already {c.status}")
    return c


def accept_contribution(db: Session, contribution_id: str) -> None:
    points = POINTS_CONTRIBUTION

    c = _pending(db, contribution_id)
    c.status = "accepted"
    c.points_awarded = points
    result = db.execute(
        event_insert(db)(ReputationEvent)
        .values(
            id=new_id(),
            user_id=c.user_id,
            amount=points,
            source="contribution",
            ref_id=c.id,
            created_at=utcnow(),
        )
        .on_conflict_do_nothing(index_elements=["user_id", "source", "ref_id"])
    )
    points = points if result.rowcount else 0
    notify(
        db,
        c.user_id,
        "contribution",
        "Contribution accepted",
        "تم قبول مساهمتك",
        f"{c.name} was accepted. +{points} Reputation Points.",
        f"تم قبول {c.name}. +{points} نقطة سمعة.",
        c.id,
    )

    db.commit()


def reject_contribution(db: Session, contribution_id: str) -> None:
    c = _pending(db, contribution_id)
    c.status = "rejected"
    notify(
        db,
        c.user_id,
        "contribution",
        "Contribution reviewed",
        "تمت مراجعة مساهمتك",
        f"{c.name} was not accepted this time.",
        f"لم يتم قبول {c.name} هذه المرة.",
        c.id,
    )
    db.commit()
