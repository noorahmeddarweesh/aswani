"""Enable server-only access on Sprint 3 tables."""

revision = "c431e3196c12"
down_revision = "695994be7cb5"
from alembic import op

TABLES = [
    "notifications",
    "xp_events",
    "reputation_events",
    "quizzes",
    "quiz_questions",
    "quiz_options",
    "quiz_attempts",
    "challenges",
    "challenge_places",
    "user_challenges",
    "stamps",
    "user_stamps",
    "user_achievements",
    "gems",
    "gem_clues",
    "user_gems",
    "diary_memories",
    "teams",
    "team_members",
    "hero_milestones",
]


def upgrade() -> None:
    if op.get_bind().dialect.name != "postgresql":
        return
    for table in TABLES:
        op.execute(f'ALTER TABLE public."{table}" ENABLE ROW LEVEL SECURITY')


def downgrade() -> None:
    if op.get_bind().dialect.name != "postgresql":
        return
    for table in TABLES:
        op.execute(f'ALTER TABLE public."{table}" DISABLE ROW LEVEL SECURITY')
