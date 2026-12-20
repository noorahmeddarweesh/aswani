import hmac
import math

from limits import parse
from limits.storage import MemoryStorage
from limits.strategies import FixedWindowRateLimiter

from app.core.errors import AppError, field_error
from app.schemas.gamification import ProofIn


def distance_m(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    r = 6371000.0
    p1, p2 = math.radians(lat1), math.radians(lat2)
    dp, dl = p2 - p1, math.radians(lon2 - lon1)
    a = math.sin(dp / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
    return 2 * r * math.asin(math.sqrt(min(a, 1)))


def verify_proof(
    proof: ProofIn, lat: float, lon: float, radius_m: float, place_code: str | None
) -> str:
    method = (proof.method or "").strip().lower()
    if method == "gps":
        latitude, longitude = proof.latitude, proof.longitude
        if proof.location is not None:
            if latitude is not None or longitude is not None:
                raise field_error("location", "INVALID")
            latitude, longitude = proof.location.latitude, proof.location.longitude
        if latitude is None or longitude is None:
            raise field_error("location", "REQUIRED")
        if distance_m(latitude, longitude, lat, lon) > radius_m:
            raise field_error("location", "TOO_FAR")
    elif method == "code":
        given = (proof.code or "").strip().upper()
        if not given:
            raise field_error("code", "REQUIRED")
        expected = (place_code or "").strip().upper()
        if (
            not expected
            or given == "SYENU-DEMO"
            or not hmac.compare_digest(given.encode(), expected.encode())
        ):
            raise field_error("code", "INVALID")
    else:
        raise field_error("method", "INVALID")
    return method


_check_ins = FixedWindowRateLimiter(MemoryStorage())
_limit = parse("10/minute")


def limit_check_in(user_id: str):
    if not _check_ins.hit(_limit, user_id):
        raise AppError(429, "RATE_LIMITED", "Too many check-in attempts")
