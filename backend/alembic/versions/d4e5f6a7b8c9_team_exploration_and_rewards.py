"""Add team exploration and rewards store tables

Revision ID: d4e5f6a7b8c9
Revises: 2f2e5a441583
Create Date: 2026-12-30 16:20:00.000000
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


revision: str = "d4e5f6a7b8c9"
down_revision: Union[str, Sequence[str], None] = "2f2e5a441583"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    bind = op.get_bind()
    dialect = bind.dialect.name

    # ── Extend teams ──────────────────────────────────────────────────────────
    op.add_column("teams", sa.Column("description", sa.String(length=140), nullable=True))
    op.add_column(
        "teams",
        sa.Column("icon", sa.String(length=20), server_default=sa.text("'compass'"), nullable=False),
    )
    op.add_column(
        "teams",
        sa.Column("visibility", sa.String(length=16), server_default=sa.text("'private'"), nullable=False),
    )
    op.add_column("teams", sa.Column("created_by", sa.String(length=36), nullable=True))
    op.add_column(
        "teams",
        sa.Column("is_sample", sa.Boolean(), server_default=sa.text("false"), nullable=False),
    )
    op.add_column(
        "teams",
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
    )
    if dialect != "sqlite":
        op.create_foreign_key(
            "fk_teams_created_by_users",
            "teams",
            "users",
            ["created_by"],
            ["id"],
            ondelete="SET NULL",
        )

    # ── Extend team_members (allow multiple teams per user via composite PK) ──
    with op.batch_alter_table("team_members") as batch_op:
        batch_op.add_column(
            sa.Column("role", sa.String(length=16), server_default=sa.text("'member'"), nullable=False)
        )
        batch_op.add_column(
            sa.Column("joined_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False)
        )
    if dialect == "postgresql":
        op.execute("ALTER TABLE team_members DROP CONSTRAINT IF EXISTS team_members_pkey")
        op.create_primary_key("team_members_pkey", "team_members", ["team_id", "user_id"])
    else:
        with op.batch_alter_table("team_members") as batch_op:
            batch_op.create_primary_key("pk_team_members", ["team_id", "user_id"])

    # ── Team Exploration tables ───────────────────────────────────────────────
    op.create_table(
        "team_invitations",
        sa.Column("id", sa.String(length=36), nullable=False),
        sa.Column("team_id", sa.String(length=36), nullable=False),
        sa.Column("invited_user_id", sa.String(length=36), nullable=False),
        sa.Column("invited_by", sa.String(length=36), nullable=True),
        sa.Column("status", sa.String(length=16), server_default=sa.text("'pending'"), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.ForeignKeyConstraint(["team_id"], ["teams.id"], ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["invited_user_id"], ["users.id"], ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["invited_by"], ["users.id"], ondelete="SET NULL"),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("team_id", "invited_user_id", name="uq_team_invite_once"),
    )
    op.create_index("ix_team_invitations_team_id", "team_invitations", ["team_id"])
    op.create_index("ix_team_invitations_invited_user_id", "team_invitations", ["invited_user_id"])

    op.create_table(
        "team_quest_catalog",
        sa.Column("id", sa.String(length=36), nullable=False),
        sa.Column("icon", sa.String(length=20), nullable=False),
        sa.Column("title_en", sa.String(length=120), nullable=False),
        sa.Column("title_ar", sa.String(length=120), nullable=False),
        sa.Column("description_en", sa.String(length=500), nullable=False),
        sa.Column("description_ar", sa.String(length=500), nullable=False),
        sa.Column("reward_xp", sa.Integer(), nullable=False),
        sa.Column("badge_en", sa.String(length=120), nullable=False),
        sa.Column("badge_ar", sa.String(length=120), nullable=False),
        sa.Column("steps", sa.JSON(), nullable=False),
        sa.PrimaryKeyConstraint("id"),
    )

    op.create_table(
        "team_quests",
        sa.Column("id", sa.String(length=36), nullable=False),
        sa.Column("team_id", sa.String(length=36), nullable=False),
        sa.Column("quest_id", sa.String(length=36), nullable=False),
        sa.Column("status", sa.String(length=16), nullable=False),
        sa.Column("started_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("completed_at", sa.DateTime(timezone=True), nullable=True),
        sa.ForeignKeyConstraint(["team_id"], ["teams.id"], ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["quest_id"], ["team_quest_catalog.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("team_id", "quest_id", name="uq_team_quest_once"),
    )
    op.create_index("ix_team_quests_team_id", "team_quests", ["team_id"])
    op.create_index("ix_team_quests_quest_id", "team_quests", ["quest_id"])

    op.create_table(
        "team_quest_steps",
        sa.Column("id", sa.String(length=36), nullable=False),
        sa.Column("team_quest_id", sa.String(length=36), nullable=False),
        sa.Column("step_id", sa.String(length=36), nullable=False),
        sa.Column("status", sa.String(length=16), nullable=False),
        sa.ForeignKeyConstraint(["team_quest_id"], ["team_quests.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("team_quest_id", "step_id", name="uq_team_quest_step"),
    )
    op.create_index("ix_team_quest_steps_team_quest_id", "team_quest_steps", ["team_quest_id"])

    op.create_table(
        "team_xp_events",
        sa.Column("id", sa.String(length=36), nullable=False),
        sa.Column("team_id", sa.String(length=36), nullable=False),
        sa.Column("amount", sa.Integer(), nullable=False),
        sa.Column("source", sa.String(length=24), nullable=False),
        sa.Column("ref_id", sa.String(length=64), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.ForeignKeyConstraint(["team_id"], ["teams.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("team_id", "source", "ref_id", name="uq_team_xp_once"),
    )
    op.create_index("ix_team_xp_events_team_id", "team_xp_events", ["team_id"])
    op.create_index("ix_team_xp_events_created_at", "team_xp_events", ["created_at"])

    op.create_table(
        "team_activity",
        sa.Column("id", sa.String(length=36), nullable=False),
        sa.Column("team_id", sa.String(length=36), nullable=False),
        sa.Column("type", sa.String(length=24), nullable=False),
        sa.Column("message_en", sa.String(length=200), nullable=False),
        sa.Column("message_ar", sa.String(length=200), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.ForeignKeyConstraint(["team_id"], ["teams.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index("ix_team_activity_team_id", "team_activity", ["team_id"])
    op.create_index("ix_team_activity_created_at", "team_activity", ["created_at"])

    # ── Rewards Store tables ──────────────────────────────────────────────────
    op.create_table(
        "rewards",
        sa.Column("id", sa.String(length=36), nullable=False),
        sa.Column("category", sa.String(length=32), nullable=False),
        sa.Column("title_en", sa.String(length=160), nullable=False),
        sa.Column("title_ar", sa.String(length=160), nullable=False),
        sa.Column("image", sa.String(length=500), nullable=False),
        sa.Column("cost_coins", sa.Integer(), nullable=False),
        sa.Column("is_demo", sa.Boolean(), server_default=sa.text("true"), nullable=False),
        sa.Column("provider_en", sa.String(length=120), nullable=False),
        sa.Column("provider_ar", sa.String(length=120), nullable=False),
        sa.Column("description_en", sa.String(length=500), nullable=False),
        sa.Column("description_ar", sa.String(length=500), nullable=False),
        sa.Column("terms_en", sa.String(length=500), nullable=False),
        sa.Column("terms_ar", sa.String(length=500), nullable=False),
        sa.Column("is_available", sa.Boolean(), server_default=sa.text("true"), nullable=False),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index("ix_rewards_category", "rewards", ["category"])

    op.create_table(
        "redemptions",
        sa.Column("id", sa.String(length=36), nullable=False),
        sa.Column("user_id", sa.String(length=36), nullable=False),
        sa.Column("reward_id", sa.String(length=36), nullable=False),
        sa.Column("title_en", sa.String(length=160), nullable=False),
        sa.Column("title_ar", sa.String(length=160), nullable=False),
        sa.Column("image", sa.String(length=500), nullable=False),
        sa.Column("code", sa.String(length=40), nullable=False),
        sa.Column("status", sa.String(length=16), nullable=False),
        sa.Column("coins_spent", sa.Integer(), nullable=False),
        sa.Column("idempotency_key", sa.String(length=64), nullable=True),
        sa.Column("redeemed_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("used_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=True),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["reward_id"], ["rewards.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("code"),
        sa.UniqueConstraint("user_id", "idempotency_key", name="uq_redemption_idem"),
    )
    op.create_index("ix_redemptions_user_id", "redemptions", ["user_id"])
    op.create_index("ix_redemptions_reward_id", "redemptions", ["reward_id"])
    op.create_index("ix_redemptions_status", "redemptions", ["status"])

    op.create_table(
        "coin_events",
        sa.Column("id", sa.String(length=36), nullable=False),
        sa.Column("user_id", sa.String(length=36), nullable=False),
        sa.Column("amount", sa.Integer(), nullable=False),
        sa.Column("source", sa.String(length=24), nullable=False),
        sa.Column("ref_id", sa.String(length=64), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("user_id", "source", "ref_id", name="uq_coin_once"),
    )
    op.create_index("ix_coin_events_user_id", "coin_events", ["user_id"])
    op.create_index("ix_coin_events_created_at", "coin_events", ["created_at"])

    if dialect == "postgresql":
        for tbl in (
            "team_invitations",
            "team_quest_catalog",
            "team_quests",
            "team_quest_steps",
            "team_xp_events",
            "team_activity",
            "rewards",
            "redemptions",
            "coin_events",
        ):
            op.execute(f"ALTER TABLE {tbl} ENABLE ROW LEVEL SECURITY")


def downgrade() -> None:
    bind = op.get_bind()
    dialect = bind.dialect.name

    for tbl in (
        "coin_events",
        "redemptions",
        "rewards",
        "team_activity",
        "team_xp_events",
        "team_quest_steps",
        "team_quests",
        "team_quest_catalog",
        "team_invitations",
    ):
        op.drop_table(tbl)

    if dialect == "postgresql":
        op.execute("ALTER TABLE team_members DROP CONSTRAINT IF EXISTS team_members_pkey")
        op.create_primary_key("team_members_pkey", "team_members", ["user_id"])
    with op.batch_alter_table("team_members") as batch_op:
        batch_op.drop_column("joined_at")
        batch_op.drop_column("role")

    if dialect != "sqlite":
        op.drop_constraint("fk_teams_created_by_users", "teams", type_="foreignkey")
    for col in ("created_at", "is_sample", "created_by", "visibility", "icon", "description"):
        op.drop_column("teams", col)
