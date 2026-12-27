"""Public Aswan catalog and optional authenticated, on-demand venue photos."""
from functools import lru_cache
import json
import re
from pathlib import Path
from urllib.parse import urlparse

import httpx
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.config import settings
from app.db.models import PlaceRecommendationData


@lru_cache(maxsize=1)
def catalog():
    path = Path(__file__).resolve().parents[1] / "place_photos.json"
    return json.loads(path.read_text(encoding="utf8"))


def venue_photo(db: Session, place_id: str):
    key = settings.GOOGLE_PLACES_API_KEY
    if not key:
        return None
    google_id = db.scalar(select(PlaceRecommendationData.google_place_id)
                          .where(PlaceRecommendationData.place_id == place_id))
    if not google_id or not re.fullmatch(r"[\w-]+", google_id):
        return None
    # Release the database connection before external network calls.
    db.close()
    try:
        with httpx.Client(base_url="https://places.googleapis.com/v1/",
                          headers={"X-Goog-Api-Key": key}, timeout=5) as client:
            details = client.get(f"places/{google_id}", headers={"X-Goog-FieldMask": "photos"})
            details.raise_for_status()
            photos = details.json().get("photos", [])
            if not photos:
                return None
            photo = photos[0]
            name = photo["name"]
            if not re.fullmatch(rf"places/{re.escape(google_id)}/photos/[\w-]+", name):
                return None
            media = client.get(name + "/media", params={"maxWidthPx": 800, "skipHttpRedirect": "true"})
            media.raise_for_status()
            url = media.json()["photoUri"]
            parsed = urlparse(url)
            if parsed.scheme != "https" or not (parsed.hostname or "").endswith(".googleusercontent.com"):
                return None
            authors = photo.get("authorAttributions") or []
            return {"url": url, "license": "Google Maps",
                    "author": ", ".join(a["displayName"] for a in authors if a.get("displayName")),
                    "source": (authors[0].get("uri") if authors else None) or
                    f"https://www.google.com/maps/search/?api=1&query=Aswan&query_place_id={google_id}"}
    except (httpx.HTTPError, ValueError, KeyError, TypeError):
        return None
