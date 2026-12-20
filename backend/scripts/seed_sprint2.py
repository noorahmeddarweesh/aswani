"""
scripts/seed_sprint2.py
───────────────────────
Idempotent Sprint 2 demo seed that complements `scripts/seed.py` without
duplicating its records or hardcoding any passwords/secrets.

Ensures:
  • All 4 CultureThemes have proper `sort_order` (1..4).
  • Exactly ONE Story has `is_featured=True`, and 3 Stories have `selected_rank` (1..3).
  • 5th Community Highlight (`other` / "More") is present alongside the 4 in `seed.py`.
  • 2 additional Guides (`khaled-omar`, `sara-nabil`) so 4 Guides are available.

Run from `backend/`:
  python -m scripts.seed_sprint2
"""
from __future__ import annotations

import logging
import uuid

from sqlalchemy import select

from app.db.models import CultureTheme, Guide, Highlight, Story
from app.db.session import SessionLocal

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)


def sid(name: str) -> str:
    return str(uuid.uuid5(uuid.NAMESPACE_DNS, f"aswani.{name}"))


def pic(name: str, w: int = 800, h: int = 600) -> str:
    return f"https://picsum.photos/seed/aswani-{name}/{w}/{h}"


THEMES = [
    ("nubian_heritage", "Nubian Heritage", "التراث النوبي", 1),
    ("ancient_history", "Ancient History", "التاريخ القديم", 2),
    ("traditions", "Traditions", "العادات والتقاليد", 3),
    ("arts_crafts", "Arts & Crafts", "الفنون والحرف", 4),
]

EXTRA_STORIES = [
    (
        "quarry",
        "ancient_history",
        "The Unfinished Obelisk",
        "المسلة الناقصة",
        "History",
        "تاريخ",
        "Aswan",
        "أسوان",
        4,
    ),
    (
        "basket",
        "arts_crafts",
        "Weaving Palm Baskets",
        "نسج سلال النخيل",
        "Crafts",
        "حرف",
        "Aswan",
        "أسوان",
        3,
    ),
]

# Preferred existing story IDs from scripts/seed.py to receive selected_rank 1..3
SELECTED_STORY_IDS = ["s_nile", "s_stones", "s_souq"]

EXTRA_HIGHLIGHTS = [
    ("More", "المزيد", "other", 5),
]

EXTRA_GUIDES = [
    (
        "khaled",
        "Khaled Omar",
        "Nile sunsets and felucca",
        ["ar", "en", "de"],
        ["nile", "photography"],
        ["few_hours"],
        False,
    ),
    (
        "sara",
        "Sara Nabil",
        "Nubian villages and crafts",
        ["ar", "en", "it"],
        ["nubian_culture", "local_experiences"],
        ["few_hours", "one_day"],
        False,
    ),
]


def _story_blocks(key: str, title_en: str, title_ar: str) -> list[dict]:
    return [
        {
            "type": "lead",
            "text_en": f"A short introduction to {title_en}.",
            "text_ar": f"مقدمة قصيرة عن {title_ar}.",
        },
        {
            "type": "paragraph",
            "text_en": "Sample story text for Sprint 2 demo.",
            "text_ar": "نص تجريبي للقصة للعرض في Sprint 2.",
        },
        {
            "type": "image",
            "url": pic(f"{key}-inline"),
            "caption_en": title_en,
            "caption_ar": title_ar,
        },
        {
            "type": "quote",
            "text_en": "Aswan keeps its stories alive.",
            "text_ar": "أسوان تحافظ على حكاياتها حيّة.",
        },
    ]


def seed() -> None:
    with SessionLocal() as db:
        # 1. Ensure all 4 CultureThemes exist with sort_order
        for tid, title_en, title_ar, order in THEMES:
            existing = db.get(CultureTheme, tid)
            if existing:
                existing.sort_order = order
            else:
                db.add(
                    CultureTheme(
                        id=tid,
                        title_en=title_en,
                        title_ar=title_ar,
                        image=pic(tid),
                        sort_order=order,
                    )
                )
        db.flush()

        # 2. Ensure extra stories exist (non-featured)
        for key, theme, ten, tar, len_, lar, locen, locar, mins in EXTRA_STORIES:
            story_id = sid(key)
            if not db.get(Story, story_id):
                db.add(
                    Story(
                        id=story_id,
                        theme=theme,
                        title_en=ten,
                        title_ar=tar,
                        label_en=len_,
                        label_ar=lar,
                        location_en=locen,
                        location_ar=locar,
                        cover_image=pic(key),
                        read_minutes=mins,
                        is_sample=True,
                        is_featured=False,
                        selected_rank=None,
                        blocks=_story_blocks(key, ten, tar),
                    )
                )
        db.flush()

        # 3. Guarantee exactly ONE featured story
        featured_stories = db.scalars(
            select(Story).where(Story.is_featured.is_(True))
        ).all()
        if not featured_stories:
            candidate = db.get(Story, "s_homes") or db.scalar(select(Story).limit(1))
            if candidate:
                candidate.is_featured = True
                candidate.selected_rank = None

        # 4. Guarantee 3 stories have selected_rank 1..3
        ranked_count = 0
        for rank, story_id in enumerate(SELECTED_STORY_IDS, start=1):
            s = db.get(Story, story_id)
            if s and not s.is_featured:
                s.selected_rank = rank
                ranked_count += 1

        if ranked_count < 3:
            fallback_stories = db.scalars(
                select(Story)
                .where(Story.is_featured.is_(False), Story.selected_rank.is_(None))
                .limit(3 - ranked_count)
            ).all()
            for idx, s in enumerate(fallback_stories, start=ranked_count + 1):
                s.selected_rank = idx

        # 5. Ensure 5th highlight ('other') exists
        for en, ar, cat, order in EXTRA_HIGHLIGHTS:
            db.merge(
                Highlight(
                    id=sid(f"hl-{cat}"),
                    title_en=en,
                    title_ar=ar,
                    cover_image=pic(f"hl-{cat}", 200, 200),
                    category=cat,
                    sort_order=order,
                )
            )

        # 6. Ensure extra guides exist
        for key, name, tagline, langs, specs, durs, featured in EXTRA_GUIDES:
            db.merge(
                Guide(
                    id=sid(f"guide-{key}"),
                    full_name=name,
                    photo=pic(f"guide-{key}", 400, 400),
                    city="Aswan",
                    tagline=tagline,
                    languages=langs,
                    specialties=specs,
                    durations=durs,
                    bio="Sample guide profile for Sprint 2 demo.",
                    is_featured=featured,
                    is_verified=False,
                )
            )

        db.commit()
    logger.info("Sprint 2 seed completed.")


if __name__ == "__main__":
    seed()
