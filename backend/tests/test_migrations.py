"""Exercise Alembic itself, independently of the ORM test fixtures."""
import os
from pathlib import Path
import subprocess
import sys

from sqlalchemy import create_engine, inspect, text

from app.db import models  # noqa: F401
from app.db.session import Base


def test_fresh_upgrade_preserves_sprint1_data(tmp_path):
    url = f"sqlite:///{(tmp_path / 'fresh.db').as_posix()}"

    def upgrade(target):
        subprocess.run(
            [sys.executable, "-m", "alembic", "upgrade", target],
            cwd=Path(__file__).resolve().parents[1],
            env={**os.environ, "DATABASE_URL": url},
            check=True,
        )

    upgrade("12886796a605")
    engine = create_engine(url)
    with engine.begin() as db:
        db.execute(text(
            "INSERT INTO users (id, full_name, identifier, password_hash, created_at) "
            "VALUES ('legacy', 'Test User', 'test@example.com', '-', CURRENT_TIMESTAMP)"
        ))
    upgrade("head")
    upgrade("head")
    with engine.connect() as db:
        schema = inspect(db)
        for table in Base.metadata.sorted_tables:
            assert set(table.columns.keys()) == {
                col["name"] for col in schema.get_columns(table.name)
            }
        assert db.scalar(text("SELECT id FROM users")) == "legacy"
        assert db.scalar(text("SELECT version_num FROM alembic_version")) == "2f2e5a441583"
    engine.dispose()
