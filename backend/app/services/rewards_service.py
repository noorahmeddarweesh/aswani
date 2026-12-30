"""Business logic for Rewards Store (6 contract endpoints)."""
from __future__ import annotations

import secrets
from typing import Optional

from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.config import settings
from app.core.errors import AppError
from app.db.models import CoinEvent, Redemption, Reward, User, utcnow
from app.services.common import as_utc, count_of, iso

_PROVIDER_EN = "Sample provider"
_PROVIDER_AR = "مزود تجريبي"
_DESCRIPTION_EN = "Illustrative offer only. No business partnership or real discount."
_DESCRIPTION_AR = "عرض توضيحي فقط. لا توجد شراكة تجارية أو خصم حقيقي."
_TERMS_EN = (
    "Available for simulation only. Codes cannot be used at real businesses and do not "
    "represent an offer or booking. Coins are deducted once on confirmation."
)
_TERMS_AR = (
    "متاح للمحاكاة فقط. لا يمكن استخدام الأكواد لدى شركات حقيقية ولا تمثل عرضًا أو حجزًا. "
    "تُخصم العملات مرة واحدة عند التأكيد."
)

_SEED_REWARDS = [
    {
        "id": "r_frame",
        "category": "experiences",
        "title_en": "Nile Explorer profile frame",
        "title_ar": "إطار ملف مستكشف النيل",
        "image": "assets/images/places/nile_corniche.jpg",
        "cost_coins": 180,
    },
    {
        "id": "r_cafe",
        "category": "food",
        "title_en": "Local café coupon · sample",
        "title_ar": "قسيمة مقهى محلي · تجريبية",
        "image": "assets/images/places/nubian_house.jpg",
        "cost_coins": 350,
    },
    {
        "id": "r_stay",
        "category": "stays",
        "title_en": "Nile stay preview",
        "title_ar": "معاينة إقامة على النيل",
        "image": "assets/images/places/philae_temple.jpg",
        "cost_coins": 500,
    },
    {
        "id": "r_market",
        "category": "local_businesses",
        "title_en": "Aswan local shop sample",
        "title_ar": "متجر أسواني تجريبي",
        "image": "assets/images/places/elephantine_island.jpg",
        "cost_coins": 220,
    },
]

_VALID_STATUSES = {"active", "used", "expired"}


def ensure_rewards_seeded(db: Session) -> None:
    if db.scalar(select(func.count(Reward.id))) == 0:
        for r in _SEED_REWARDS:
            db.add(
                Reward(
                    **r,
                    is_demo=True,
                    provider_en=_PROVIDER_EN,
                    provider_ar=_PROVIDER_AR,
                    description_en=_DESCRIPTION_EN,
                    description_ar=_DESCRIPTION_AR,
                    terms_en=_TERMS_EN,
                    terms_ar=_TERMS_AR,
                    is_available=True,
                )
            )
        db.commit()


def ensure_demo_balance(db: Session, user: User) -> int:
    has_events = (
        db.scalar(
            select(CoinEvent.id).where(CoinEvent.user_id == user.id).limit(1)
        )
        is not None
    )
    if not has_events:
        db.add(
            CoinEvent(
                user_id=user.id,
                amount=600,
                source="demo_grant",
                ref_id="initial",
            )
        )
        try:
            db.commit()
        except IntegrityError:
            db.rollback()
    return _coin_balance(db, user.id)


def _coin_balance(db: Session, user_id: str) -> int:
    return int(
        db.scalar(
            select(func.coalesce(func.sum(CoinEvent.amount), 0)).where(
                CoinEvent.user_id == user_id
            )
        )
        or 0
    )


def _reward_dict(r: Reward, *, detail: bool = False) -> dict:
    data = {
        "id": r.id,
        "category": r.category,
        "title_en": r.title_en,
        "title_ar": r.title_ar,
        "image": r.image,
        "cost_coins": r.cost_coins,
        "is_demo": bool(r.is_demo),
    }
    if detail:
        data.update(
            {
                "provider_en": r.provider_en,
                "provider_ar": r.provider_ar,
                "description_en": r.description_en,
                "description_ar": r.description_ar,
                "terms_en": r.terms_en,
                "terms_ar": r.terms_ar,
                "is_available": bool(r.is_available),
            }
        )
    return data


def _effective_status(r: Redemption) -> str:
    if r.status == "active" and r.expires_at is not None:
        if as_utc(r.expires_at) <= utcnow():
            return "expired"
    return r.status


def _redemption_dict(r: Redemption) -> dict:
    return {
        "id": r.id,
        "reward_id": r.reward_id,
        "title_en": r.title_en,
        "title_ar": r.title_ar,
        "image": r.image,
        "code": r.code,
        "status": _effective_status(r),
        "coins_spent": r.coins_spent,
        "redeemed_at": iso(r.redeemed_at),
        "used_at": iso(r.used_at),
        "expires_at": iso(r.expires_at),
    }


def _generate_demo_code(db: Session) -> str:
    for _ in range(10):
        digits = f"{secrets.randbelow(90000) + 10000}"
        code = f"DEMO-SYENU-{digits}"
        if db.scalar(select(Redemption.id).where(Redemption.code == code)) is None:
            return code
    return f"DEMO-SYENU-{secrets.token_hex(4).upper()}"


# ── Public Service Operations (6 endpoints) ──────────────────────────────────

def get_summary(db: Session, user: User) -> dict:
    ensure_rewards_seeded(db)
    coins = ensure_demo_balance(db, user)
    redeemed_count = (
        db.scalar(
            select(func.count(Redemption.id)).where(Redemption.user_id == user.id)
        )
        or 0
    )
    return {
        "coins": coins,
        "redeemed_count": int(redeemed_count),
        "is_demo_balance": True,
    }


def list_rewards(
    db: Session, category: Optional[str], page: int, limit: int
) -> tuple[list[dict], int]:
    ensure_rewards_seeded(db)
    stmt = select(Reward)
    if category and category.strip():
        stmt = stmt.where(Reward.category == category.strip())
    total = count_of(db, stmt)
    rows = db.scalars(
        stmt.order_by(Reward.cost_coins.asc(), Reward.id.asc())
        .offset((page - 1) * limit)
        .limit(limit)
    ).all()
    return [_reward_dict(r, detail=False) for r in rows], total


def get_reward_detail(db: Session, reward_id: str) -> dict:
    ensure_rewards_seeded(db)
    reward = db.get(Reward, reward_id)
    if not reward:
        raise AppError(404, "REWARD_NOT_FOUND", "Reward not found.")
    return _reward_dict(reward, detail=True)


def redeem_reward(
    db: Session, user: User, reward_id: str, idempotency_key: Optional[str]
) -> dict:
    ensure_rewards_seeded(db)
    balance = ensure_demo_balance(db, user)

    if idempotency_key:
        existing = db.scalar(
            select(Redemption).where(
                Redemption.user_id == user.id,
                Redemption.idempotency_key == idempotency_key,
            )
        )
        if existing:
            return {
                "redemption": _redemption_dict(existing),
                "balance_after": balance,
            }

    reward = db.get(Reward, reward_id)
    if not reward:
        raise AppError(404, "REWARD_NOT_FOUND", "Reward not found.")
    if not reward.is_available:
        raise AppError(409, "REWARD_UNAVAILABLE", "Reward is unavailable.")
    if balance < reward.cost_coins:
        raise AppError(
            409,
            "INSUFFICIENT_COINS",
            "Not enough SYENU coins.",
            details={"coins": str(balance)},
        )

    redemption = Redemption(
        user_id=user.id,
        reward_id=reward.id,
        title_en=reward.title_en,
        title_ar=reward.title_ar,
        image=reward.image,
        code=_generate_demo_code(db),
        status="active",
        coins_spent=reward.cost_coins,
        idempotency_key=idempotency_key,
    )
    db.add(redemption)
    db.flush()
    db.add(
        CoinEvent(
            user_id=user.id,
            amount=-reward.cost_coins,
            source="redemption",
            ref_id=redemption.id,
        )
    )
    try:
        db.commit()
    except IntegrityError:
        db.rollback()
        if idempotency_key:
            existing = db.scalar(
                select(Redemption).where(
                    Redemption.user_id == user.id,
                    Redemption.idempotency_key == idempotency_key,
                )
            )
            if existing:
                return {
                    "redemption": _redemption_dict(existing),
                    "balance_after": _coin_balance(db, user.id),
                }
        raise

    return {
        "redemption": _redemption_dict(redemption),
        "balance_after": _coin_balance(db, user.id),
    }


def list_redemptions(
    db: Session, user: User, status_filter: str, page: int, limit: int
) -> tuple[list[dict], int]:
    if status_filter not in _VALID_STATUSES:
        raise AppError(
            422,
            "VALIDATION_ERROR",
            "Invalid redemption status.",
            details={"status": "INVALID_STATUS"},
        )
    rows = db.scalars(
        select(Redemption)
        .where(Redemption.user_id == user.id)
        .order_by(Redemption.redeemed_at.desc())
    ).all()
    filtered = [r for r in rows if _effective_status(r) == status_filter]
    total = len(filtered)
    start = (page - 1) * limit
    page_items = filtered[start : start + limit]
    return [_redemption_dict(r) for r in page_items], total


def use_redemption(db: Session, user: User, redemption_id: str) -> dict:
    if not settings.SIMULATION_ENABLED:
        raise AppError(
            403, "SIMULATION_DISABLED", "Simulation endpoints are disabled."
        )
    redemption = db.get(Redemption, redemption_id)
    if not redemption or redemption.user_id != user.id:
        raise AppError(404, "REDEMPTION_NOT_FOUND", "Redemption not found.")
    if _effective_status(redemption) != "active":
        raise AppError(409, "REDEMPTION_NOT_ACTIVE", "Redemption is not active.")
    redemption.status = "used"
    redemption.used_at = utcnow()
    db.commit()
    return _redemption_dict(redemption)
