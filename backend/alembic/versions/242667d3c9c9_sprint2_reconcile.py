"""sprint2 reconcile

Revision ID: 242667d3c9c9
Revises: b3c8f1a2d4e7
"""
from typing import Sequence, Union

import sqlalchemy as sa
from alembic import op

revision: str = "242667d3c9c9"
down_revision: Union[str, None] = "b3c8f1a2d4e7"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column(
        "culture_themes",
        sa.Column("sort_order", sa.Integer(), server_default="0", nullable=False),
    )
    op.add_column(
        "guides",
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
    )
    op.add_column("stories", sa.Column("selected_rank", sa.Integer(), nullable=True))
    op.create_index(
        "uq_stories_one_featured",
        "stories",
        ["is_featured"],
        unique=True,
        sqlite_where=sa.text("is_featured = 1"),
        postgresql_where=sa.text("is_featured"),
    )


def downgrade() -> None:
    op.drop_index("uq_stories_one_featured", table_name="stories", postgresql_where=sa.text("is_featured"))
    op.drop_column("stories", "selected_rank")
    op.drop_column("guides", "created_at")
    op.drop_column("culture_themes", "sort_order")
