import hmac
import math
from typing import Optional

from app.core.errors import field_error
from app.schemas.gamification import ProofIn


def distance_m(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    r = 6371000.0
    p1, p2 = math.radians(lat1), math.radians(lat2)
    dp, dl = p2 - p1, math.radians(lon2 - lon1)
    a = math.sin(dp / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
    return 2 * r * math.asin(math.sqrt(a))


def verify_proof(
    proof: ProofIn,
    lat: float,
    lon: float,
    radius_m: float,
    place_code: Optional[str],
) -> str:
    """Validate GPS or code check-in proof; raise 422 on failure, return 'gps' or 'code'."""
    method = (proof.method or "").strip().lower()
    if method == "gps":
        if proof.location is not None:
            user_lat, user_lon = proof.location.latitude, proof.location.longitude
        elif proof.latitude is not None and proof.longitude is not None:
            user_lat, user_lon = proof.latitude, proof.longitude
        else:
            raise field_error("location", "REQUIRED")
        if distance_m(user_lat, user_lon, lat, lon) > radius_m:
            raise field_error("location", "TOO_FAR")
    elif method == "code":
        given = (proof.code or "").strip().upper()
        if not given:
            raise field_error("code", "REQUIRED")
        expected = (place_code or "").strip().upper()
        if not expected or not hmac.compare_digest(given.encode(), expected.encode()):
            raise field_error("code", "INVALID")
    else:
        raise field_error("method", "INVALID")
    return method
