from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.errors import AppError, field_error, not_found
from app.core.timeutil import day_end, week_end
from app.db.models import Challenge, ChallengePlace, Place, User, UserChallenge, utcnow
from app.services.common import as_utc, iso
from app.services.notifications_service import notify
from app.services.storage_service import read_images, upload_images
from app.services.xp_service import award_xp, lock_user


def _get(db: Session, challenge_id: str) -> Challenge:
    ch = db.get(Challenge, challenge_id)
    if ch is None or not ch.is_active:
        raise not_found("CHALLENGE_NOT_FOUND")
    return ch


def _ends_at(ch: Challenge, now):
    if ch.expires_at:
        return as_utc(ch.expires_at)
    return day_end(now) if ch.period == "daily" else week_end(now)


def _state(db: Session, user_id: str, ch: Challenge, now):

    done = db.scalar(
        select(UserChallenge)
        .where(
            UserChallenge.user_id == user_id,
            UserChallenge.challenge_id == ch.id,
            UserChallenge.status == "completed",
        )
        .order_by(UserChallenge.ends_at.desc())
        .limit(1)
    )
    if done is not None:
        return done, as_utc(done.ends_at)
    ends = _ends_at(ch, now)
    row = db.scalar(
        select(UserChallenge).where(
            UserChallenge.user_id == user_id,
            UserChallenge.challenge_id == ch.id,
            UserChallenge.ends_at == ends,
        )
    )
    return row, ends


def _places(db: Session, challenges: list[Challenge]) -> dict[str, list[dict]]:

    ids = [c.id for c in challenges if c.action == "visit"]
    out: dict[str, list[dict]] = {}
    if not ids:
        return out

    rows = db.execute(
        select(ChallengePlace.challenge_id, Place.id, Place.name_en, Place.name_ar)
        .join(Place, Place.id == ChallengePlace.place_id)
        .where(ChallengePlace.challenge_id.in_(ids))
        .order_by(Place.name_en)
    ).all()
    for cid, pid, en, ar in rows:
        out.setdefault(cid, []).append({"id": pid, "name_en": en, "name_ar": ar})

    return out


def _dto(ch: Challenge, row: UserChallenge | None, ends, now, places: dict) -> dict:

    status = row.status if row else "not_started"
    if status in ("not_started", "in_progress") and ends <= now:
        status = "expired"
    return {
        "id": ch.id,
        "period": ch.period,
        "action": ch.action,
        "title_en": ch.title_en,
        "title_ar": ch.title_ar,
        "description_en": ch.description_en,
        "description_ar": ch.description_ar,
        "xp": ch.xp,
        "target": ch.target,
        "progress": row.progress if row else 0,
        "status": status,
        "ends_at": iso(ends),
        "places": places.get(ch.id, []),
    }


def list_challenges(db: Session, user: User) -> list[dict]:
    now = utcnow()
    chs = db.scalars(
        select(Challenge)
        .where(Challenge.is_active.is_(True))
        .order_by(Challenge.period, Challenge.sort_order, Challenge.id)
    ).all()

    places = _places(db, chs)

    windows = {c.id: _ends_at(c, now) for c in chs}
    states = {}
    rows = db.scalars(
        select(UserChallenge).where(
            UserChallenge.user_id == user.id,
            (UserChallenge.status == "completed")
            | UserChallenge.ends_at.in_(list(windows.values())),
        )
    )
    for row in rows:
        key = row.challenge_id
        if row.status == "completed" or (
            key not in states and as_utc(row.ends_at) == windows.get(key)
        ):
            states[key] = row
    return [
        _dto(
            c,
            states.get(c.id),
            as_utc(states[c.id].ends_at) if c.id in states else windows[c.id],
            now,
            places,
        )
        for c in chs
    ]


def get_challenge(db: Session, user: User, challenge_id: str) -> dict:
    now = utcnow()
    ch = _get(db, challenge_id)
    row, ends = _state(db, user.id, ch, now)
    return _dto(ch, row, ends, now, _places(db, [ch]))


def start(db: Session, user: User, challenge_id: str) -> dict:
    now = utcnow()
    lock_user(db, user.id)
    ch = _get(db, challenge_id)
    row, ends = _state(db, user.id, ch, now)
    if row is None:
        if ends <= now:
            raise AppError(409, "CHALLENGE_EXPIRED", "Challenge ended")
        row = UserChallenge(
            user_id=user.id,
            challenge_id=ch.id,
            ends_at=ends,
            progress=0,
            status="in_progress",
            started_at=now,
        )

        db.add(row)
        db.commit()
    elif row.status == "in_progress" and ends <= now:
        raise AppError(409, "CHALLENGE_EXPIRED", "Challenge ended")
    return _dto(ch, row, ends, now, _places(db, [ch]))


def _check_proof(db: Session, ch: Challenge, row: UserChallenge, proof: dict, photo):

    if ch.action == "visit":
        pid = str(proof.get("place_id") or "").strip()
        if not pid:
            raise field_error("place_id", "REQUIRED")
        allowed = db.scalar(
            select(ChallengePlace.place_id).where(
                ChallengePlace.challenge_id == ch.id, ChallengePlace.place_id == pid
            )
        )

        if allowed is None or any(p.get("place_id") == pid for p in (row.proofs or [])):
            raise field_error("place_id", "INVALID")
        return {"place_id": pid}, None
    if ch.action == "review":
        text = proof.get("text") if isinstance(proof.get("text"), str) else ""
        text = text.strip()
        if len(text) < 20:
            raise field_error("text", "TOO_SHORT")
        if len(text) > 500:
            raise field_error("text", "TOO_LONG")
        return {"text": text}, None
    if ch.action == "photo":
        if photo is None or not getattr(photo, "filename", None):
            raise field_error("photo", "REQUIRED")
        return {}, read_images([photo], field="photo", max_files=1)

    raise field_error("action", "INVALID")


def log_progress(
    db: Session, user: User, challenge_id: str, proof: dict, photo
) -> dict:

    now = utcnow()
    lock_user(db, user.id)
    ch = _get(db, challenge_id)
    row, ends = _state(db, user.id, ch, now)
    if row is None:
        raise AppError(
            409,
            "CHALLENGE_EXPIRED" if ends <= now else "CHALLENGE_NOT_STARTED",
            "Cannot log progress",
        )

    if row.status in ("completed", "claimed"):
        raise AppError(409, "CHALLENGE_ALREADY_DONE", "Challenge already done")

    if ends <= now:
        raise AppError(409, "CHALLENGE_EXPIRED", "Challenge ended")
    entry, items = _check_proof(db, ch, row, proof, photo)
    if items:
        entry["photo"] = upload_images(items, "challenges")[0]
    entry["at"] = iso(now)
    row.proofs = [*(row.proofs or []), entry]
    row.progress += 1
    if row.progress >= ch.target:
        row.status = "completed"
        row.completed_at = now
        notify(
            db,
            user.id,
            "challenge",
            "Challenge completed!",
            "أكملت التحدي!",
            f"Claim your {ch.xp} XP reward.",
            f"استلم جايزتك {ch.xp} XP.",
            ch.id,
        )

    db.commit()
    return _dto(ch, row, ends, now, _places(db, [ch]))


def claim(db: Session, user: User, challenge_id: str) -> dict:
    now = utcnow()
    lock_user(db, user.id)
    ch = _get(db, challenge_id)
    row, ends = _state(db, user.id, ch, now)
    if row is None or row.status == "in_progress":
        raise AppError(
            409,
            "CHALLENGE_EXPIRED" if ends <= now else "CHALLENGE_NOT_COMPLETED",
            "Challenge not claimable",
        )

    if row.status == "claimed":
        raise AppError(409, "ALREADY_CLAIMED", "Reward already claimed")
    row.status = "claimed"
    row.claimed_at = now
    xp = award_xp(db, user.id, ch.xp, "challenge", row.id)
    notify(
        db,
        user.id,
        "reward",
        "Reward claimed",
        "تم استالم الجايزة",
        f"You earned {xp} XP.",
        f"كسبت {xp} XP.",
        ch.id,
    )

    db.commit()
    return {"challenge": _dto(ch, row, ends, now, _places(db, [ch])), "xp_awarded": xp}
