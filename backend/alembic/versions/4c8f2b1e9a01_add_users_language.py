"""add users language

Revision ID: 4c8f2b1e9a01
Revises: 242667d3c9c9
"""
from typing import Sequence, Union

import sqlalchemy as sa
from alembic import op

revision: str = "4c8f2b1e9a01"
down_revision: Union[str, None] = "242667d3c9c9"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column("users", sa.Column("language", sa.String(5), nullable=True))


def downgrade() -> None:
    op.drop_column("users", "language")
