"""Local relevance scoring and bounded caching of Gemini's shortlist."""
import logging
from collections import OrderedDict
from threading import Lock
from time import monotonic

from sqlalchemy import literal, null, select, union_all
from sqlalchemy.orm import Session

from app.db.models import Bookmark, DiaryMemory, PlaceRecommendationData, Stamp, UserStamp
from app.services import ai_service

logger = logging.getLogger(__name__)
SHORTLIST = 20
INTEREST_TAGS = {
    "history": {"history", "temple", "ancient", "archaeology", "museum", "heritage"},
    "nature": {"nature", "botanical", "wildlife", "garden", "birds", "scenic"},
    "nubian": {"nubian", "village", "culture", "heritage", "traditional"},
    "activities": set(ai_service.ACTIVITY_TAGS),
    "food": {"food", "traditional", "authentic", "dining", "coffee", "local"},
}
_cache = OrderedDict()
_lock = Lock()


def _signals(db, user_id):
    # Fetch only the signals we need in one round trip. Never load diary text.
    bookmarks = select(
        literal("saved"), Bookmark.place_id, null(), PlaceRecommendationData.tags,
    ).outerjoin(
        PlaceRecommendationData, PlaceRecommendationData.place_id == Bookmark.place_id
    ).where(Bookmark.user_id == user_id)
    diary = select(
        literal("visit"), DiaryMemory.place_name, null(), null(),
    ).where(DiaryMemory.user_id == user_id)
    stamps = select(
        literal("visit"), Stamp.name_en, Stamp.name_ar, null(),
    ).join(UserStamp, UserStamp.stamp_id == Stamp.id).where(UserStamp.user_id == user_id)
    saved, favorite_tags, visited = set(), set(), set()
    # Stamps and diary entries have no Place FK. Only match complete names.
    for kind, value, alternate, tags in db.execute(union_all(bookmarks, stamps, diary)):
        if kind == "saved":
            saved.add(value)
            favorite_tags.update(tag.strip().casefold() for tag in tags or [])
        else:
            visited.update(name.strip().casefold() for name in (value, alternate) if name)
    visited.discard("")
    return saved, favorite_tags, visited


def _score(rec, interest, interests, styles, studying, favorite_tags, visited, query):
    tags = {tag.strip().casefold() for tag in rec.tags or []}
    names = {name.strip().casefold() for name in
             (rec.place_name, rec.place.name_en, rec.place.name_ar)}
    photo = {"Excellent": 3, "Very Good": 2, "Good": 1}.get(rec.photography_rating, 0)
    matches = {
        "historical": rec.historical,
        "nature": rec.nature,
        "nubian": "nubian" in tags or rec.place.category == "nubian",
        "food": rec.category in ("Restaurant", "Cafe"),
        "traditional_food": rec.category in ("Restaurant", "Cafe") and "traditional" in tags,
        "local": "local" in tags,
        "community": bool(tags & {"community", "village", "social"}),
        "photography": photo >= 2,
    }
    style_matches = {
        "calm": rec.crowd_level == "Low" or "quiet" in tags,
        "adventurous": bool(tags & {"hiking", "sailing", "boat", "kayaking"}),
        "cultural": rec.historical or bool(tags & {"culture", "nubian", "heritage"}),
        "social": "social" in tags or rec.crowd_level == "High",
        "hidden": rec.crowd_level == "Low" or "hidden" in tags,
    }
    # Explicit preferences outweigh editorial defaults and inferred affinity.
    score = 3 * min(3, len(tags & INTEREST_TAGS.get(interest, set())))
    score += 8 * sum(matches.get(key, False) for key in interests)
    score += 5 * sum(style_matches.get(key, False) for key in styles)
    score += 5 * (studying and rec.budget_level == "Low")
    score += 2 * min(3, len(tags & favorite_tags))
    score += 3 * rec.place.is_editors_pick + 2 * rec.place.is_curated
    if "photography" in interests or interest in ("nature", "history", "activities"):
        score += photo
    score -= 12 * bool(names & visited)
    if query and query in names:
        score += 100
    return score


def ranked_candidates(db: Session, user_id, prefs, interest, q):
    saved, favorite_tags, visited = _signals(db, user_id)
    interests = set(prefs.interests or []) if prefs else set()
    styles = set(prefs.travel_styles or []) if prefs else set()
    studying = prefs is not None and prefs.purpose == "studying"
    query = (q or "").strip().casefold()
    stmt = ai_service.build_candidate_query(interest, q, prefs)
    scored = []
    for rec in db.scalars(stmt):
        if rec.place:
            score = _score(rec, interest, interests, styles, studying, favorite_tags, visited, query)
            scored.append((-score, rec.id, rec))
    unique = {}
    for _, _, rec in sorted(scored):
        unique.setdefault(rec.place_id, rec)
    return list(unique.values()), saved


def rerank(user_id, candidates, prefs, language, interest, q):
    # Cache only IDs and reasons, never ORM objects or bookmark state.
    key = (user_id, language, interest, q, ai_service.prefs_to_context(prefs),
           ai_service.candidates_to_context(candidates))
    with _lock:
        cached = _cache.get(key)
        if cached and cached[0] > monotonic():
            _cache.move_to_end(key)
            return cached[1]

    rankings = ai_service.rank_recommendations(candidates, prefs, language, interest)
    allowed = {rec.id: rec.place_name for rec in candidates}
    reasons = {}
    for item in rankings:
        if not isinstance(item, dict):
            continue
        rid, reason = item.get("rec_id"), item.get("reason")
        if isinstance(rid, str) and rid in allowed and isinstance(reason, str):
            reason = reason.strip()
            if reason and reason != allowed[rid]:
                reasons.setdefault(rid, reason)
    if len(reasons) < len(candidates):
        logger.warning("Using local reasons for %d/%d candidates",
                       len(candidates) - len(reasons), len(candidates))
    if reasons:
        with _lock:
            _cache[key] = (monotonic() + 300, reasons)
            _cache.move_to_end(key)
            if len(_cache) > 256:
                _cache.popitem(last=False)
    return reasons


def local_reason(rec, prefs, language, interest):
    ar = language == "ar"
    if prefs and "wheelchair" in (prefs.needs or []):
        return "مدرج كمكان مناسب للكراسي المتحركة." if ar else "Listed as wheelchair accessible."
    if prefs and prefs.companions == "kids":
        return "مناسب لزيارة مع الأطفال." if ar else "Suitable for a visit with children."
    if prefs and prefs.companions == "family":
        return "مناسب لنزهة عائلية." if ar else "Suitable for a family outing."
    if prefs and prefs.purpose == "studying" and rec.budget_level == "Low":
        return "خيار اقتصادي مناسب للطلاب." if ar else "A low-budget option suitable for students."
    if rec.crowd_level == "Low" and prefs and "calm" in (prefs.travel_styles or []):
        return "مكان قليل الازدحام يناسب رحلتك الهادئة." if ar else "Low crowd levels suit a quiet visit."
    if interest == "nubian":
        return "خيار محلي لاستكشاف الثقافة النوبية." if ar else "A local pick for exploring Nubian culture."
    if interest == "history" or (not interest and rec.historical):
        return "معلم تاريخي للتعرف على ماضي أسوان." if ar else "Explore Aswan’s past at this historic site."
    if interest == "nature" or (not interest and rec.nature):
        return "وجهة لاستكشاف طبيعة أسوان." if ar else "A local pick for exploring nature in Aswan."
    if rec.category == "Cafe":
        return "مقهى محلي للاستراحة." if ar else "A local café for a break between stops."
    if rec.category == "Restaurant":
        return "مطعم مقترح لتناول وجبة في أسوان." if ar else "A locally recommended restaurant in Aswan."
    if rec.photography_rating in ("Excellent", "Very Good"):
        return "خيار مميز لمحبي التصوير." if ar else "Highly rated for photography."
    return "وجهة يوصى بها محليًا في أسوان." if ar else "A locally recommended stop in Aswan."
