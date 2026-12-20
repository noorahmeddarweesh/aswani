from sqlalchemy import delete, select, update
from sqlalchemy.orm import Session

from app.core.errors import not_found
from app.db.models import Notification, User
from app.services.common import count_of, iso


def notify(
    db: Session,
    user_id: str,
    type_: str,
    title_en: str,
    title_ar: str,
    body_en: str,
    body_ar: str,
    ref_id: str | None = None,
) -> None:
    if not db.scalar(select(User.notifications_enabled).where(User.id == user_id)):
        return
    db.add(
        Notification(
            user_id=user_id,
            type=type_,
            title_en=title_en,
            title_ar=title_ar,
            body_en=body_en,
            body_ar=body_ar,
            ref_id=ref_id,
        )
    )


def _dto(n: Notification) -> dict:
    return {
        "id": n.id,
        "type": n.type,
        "title_en": n.title_en,
        "title_ar": n.title_ar,
        "body_en": n.body_en,
        "body_ar": n.body_ar,
        "ref_id": n.ref_id,
        "is_read": n.is_read,
        "created_at": iso(n.created_at),
    }


def list_notifications(db: Session, user: User, page: int, limit: int):
    base = select(Notification).where(Notification.user_id == user.id)
    total = count_of(db, base)
    rows = db.scalars(
        base.order_by(Notification.created_at.desc(), Notification.id.desc())
        .offset((page - 1) * limit)
        .limit(limit)
    ).all()
    return [_dto(n) for n in rows], total


def clear_all(db: Session, user: User) -> None:
    db.execute(delete(Notification).where(Notification.user_id == user.id))
    db.commit()


def unread_count(db: Session, user: User) -> dict:
    stmt = select(Notification.id).where(
        Notification.user_id == user.id, Notification.is_read.is_(False)
    )
    return {"count": count_of(db, stmt)}


def mark_read(db: Session, user: User, notification_id: str) -> dict:
    n = db.scalar(
        select(Notification).where(
            Notification.id == notification_id, Notification.user_id == user.id
        )
    )
    if n is None:
        raise not_found("NOTIFICATION_NOT_FOUND")

    n.is_read = True
    db.commit()
    return {"id": n.id, "is_read": True}


def read_all(db: Session, user: User) -> dict:
    db.execute(
        update(Notification)
        .where(Notification.user_id == user.id, Notification.is_read.is_(False))
        .values(is_read=True)
    )
    db.commit()
    return {"unread_count": 0}
