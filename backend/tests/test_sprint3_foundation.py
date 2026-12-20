from datetime import datetime, timezone

import pytest

from app.core.errors import AppError
from app.core.timeutil import day_end, month_start, week_end
from app.schemas.gamification import ProofIn
from app.services.geo import verify_proof


def test_cairo_boundaries():
    now = datetime(2026, 1, 4, 21, 59, tzinfo=timezone.utc)
    assert day_end(now) == week_end(now) == now.replace(hour=22, minute=0)
    assert month_start(now) == datetime(2025, 12, 31, 22, tzinfo=timezone.utc)


def test_proofs():
    nested = ProofIn.model_validate(
        {"method": "gps", "location": {"latitude": 24, "longitude": 32}}
    )
    assert verify_proof(nested, 24, 32, 100, None) == "gps"
    assert (
        verify_proof(
            ProofIn(method="gps", latitude=24, longitude=32, accuracy_m=5),
            24,
            32,
            100,
            None,
        )
        == "gps"
    )
    for proof in [
        nested.model_copy(update={"latitude": 0, "longitude": 0}),
        ProofIn.model_validate({"method": "gps", "location": {"latitude": 0, "longitude": 0}}),
        ProofIn(method="code", code="SYENU-DEMO"),
        ProofIn(method="gps", latitude=0, longitude=0),
    ]:
        with pytest.raises(AppError):
            verify_proof(proof, 24, 32, 100, "SYENU-DEMO")
