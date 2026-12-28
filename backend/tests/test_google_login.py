from unittest.mock import Mock

import pytest
from sqlalchemy import create_engine
from sqlalchemy.orm import Session

from app.core.errors import AppError
from app.db.models import User
from app.db.session import Base
from app.services import auth_service as auth


@pytest.fixture
def db():
    engine = create_engine("sqlite://")
    Base.metadata.create_all(engine)
    with Session(engine, expire_on_commit=False) as session:
        yield session


@pytest.fixture
def verify(monkeypatch):
    verifier = Mock(return_value={
        "iss": f"https://securetoken.google.com/{auth.settings.FIREBASE_PROJECT_ID}",
        "sub": "firebase-user",
        "email": "User@example.com",
        "email_verified": True,
        "firebase": {"sign_in_provider": "google.com"},
    })
    monkeypatch.setattr(auth.id_token, "verify_firebase_token", verifier)
    return verifier


def test_google_session(db, verify):
    first = auth.google_login(db, "token")
    second = auth.google_login(db, "token")
    assert verify.call_args.kwargs["audience"] == auth.settings.FIREBASE_PROJECT_ID
    assert first["user"] == second["user"]
    assert first["user"]["identifier"] == "user@example.com"
    assert first["refresh_token"] != second["refresh_token"]


@pytest.mark.parametrize("change", [
    {"iss": "other"}, {"email_verified": False}, {"sub": ""},
    {"firebase": {"sign_in_provider": "password"}},
])
def test_reject_invalid_identity(db, verify, change):
    verify.return_value.update(change)
    with pytest.raises(AppError):
        auth.google_login(db, "token")
    assert db.query(User).count() == 0


def test_cannot_claim_password_account(db, verify):
    db.add(User(full_name="Existing", identifier="user@example.com", password_hash="-"))
    db.commit()
    with pytest.raises(AppError):
        auth.google_login(db, "token")
    assert db.query(User).count() == 1
