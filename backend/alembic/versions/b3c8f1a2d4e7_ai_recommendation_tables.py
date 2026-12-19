"""ai_recommendation_tables

Revision ID: b3c8f1a2d4e7
Revises: 9b5a2234ba7d
Create Date: 2026-12-19 12:00:00.000000

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy import Text
from sqlalchemy.dialects import postgresql

revision: str = 'b3c8f1a2d4e7'
down_revision: Union[str, None] = '9b5a2234ba7d'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    # 21. Place Recommendation Data
    op.create_table('place_recommendation_data',
        sa.Column('id', sa.String(length=36), nullable=False),
        sa.Column('place_id', sa.String(length=64), nullable=True),
        sa.Column('google_place_id', sa.String(length=100), nullable=True),
        sa.Column('place_name', sa.String(length=200), nullable=False),
        sa.Column('category', sa.String(length=50), nullable=False),
        sa.Column('budget_level', sa.String(length=10), nullable=False),
        sa.Column('estimated_cost', sa.Integer(), nullable=False),
        sa.Column('suitable_for_students', sa.Boolean(), nullable=False),
        sa.Column('suitable_for_family', sa.Boolean(), nullable=False),
        sa.Column('suitable_for_kids', sa.Boolean(), nullable=False),
        sa.Column('suitable_for_elderly', sa.Boolean(), nullable=False),
        sa.Column('wheelchair_accessible', sa.String(length=10), nullable=False),
        sa.Column('recommended_duration', sa.String(length=20), nullable=False),
        sa.Column('best_visit_time', sa.String(length=20), nullable=False),
        sa.Column('crowd_level', sa.String(length=10), nullable=False),
        sa.Column('indoor_outdoor', sa.String(length=10), nullable=False),
        sa.Column('requires_ticket', sa.Boolean(), nullable=False),
        sa.Column('historical', sa.Boolean(), nullable=False),
        sa.Column('nature', sa.Boolean(), nullable=False),
        sa.Column('photography_rating', sa.String(length=20), nullable=False),
        sa.Column('local_recommendation', sa.Boolean(), nullable=False),
        sa.Column('tags', sa.JSON().with_variant(postgresql.JSONB(astext_type=Text()), 'postgresql'), nullable=False),
        sa.Column('latitude', sa.Float(), nullable=True),
        sa.Column('longitude', sa.Float(), nullable=True),
        sa.Column('address', sa.String(length=500), nullable=True),
        sa.ForeignKeyConstraint(['place_id'], ['places.id'], ondelete='SET NULL'),
        sa.PrimaryKeyConstraint('id'),
        sa.UniqueConstraint('google_place_id'),
    )
    op.create_index(op.f('ix_place_recommendation_data_place_id'), 'place_recommendation_data', ['place_id'], unique=False)
    op.create_index(op.f('ix_place_recommendation_data_category'), 'place_recommendation_data', ['category'], unique=False)

    # 22. Conversations
    op.create_table('conversations',
        sa.Column('id', sa.String(length=36), nullable=False),
        sa.Column('user_id', sa.String(length=36), nullable=False),
        sa.Column('updated_at', sa.DateTime(timezone=True), nullable=False),
        sa.Column('created_at', sa.DateTime(timezone=True), nullable=False),
        sa.ForeignKeyConstraint(['user_id'], ['users.id'], ondelete='CASCADE'),
        sa.PrimaryKeyConstraint('id'),
    )
    op.create_index(op.f('ix_conversations_user_id'), 'conversations', ['user_id'], unique=False)

    # 23. Messages
    op.create_table('messages',
        sa.Column('id', sa.String(length=36), nullable=False),
        sa.Column('conversation_id', sa.String(length=36), nullable=False),
        sa.Column('role', sa.String(length=10), nullable=False),
        sa.Column('text', sa.Text(), nullable=False),
        sa.Column('attachments', sa.JSON().with_variant(postgresql.JSONB(astext_type=Text()), 'postgresql'), nullable=False),
        sa.Column('suggested_replies', sa.JSON().with_variant(postgresql.JSONB(astext_type=Text()), 'postgresql'), nullable=False),
        sa.Column('created_at', sa.DateTime(timezone=True), nullable=False),
        sa.ForeignKeyConstraint(['conversation_id'], ['conversations.id'], ondelete='CASCADE'),
        sa.PrimaryKeyConstraint('id'),
    )
    op.create_index(op.f('ix_messages_conversation_id'), 'messages', ['conversation_id'], unique=False)

    # 24. Itineraries
    op.create_table('itineraries',
        sa.Column('id', sa.String(length=36), nullable=False),
        sa.Column('user_id', sa.String(length=36), nullable=False),
        sa.Column('conversation_id', sa.String(length=36), nullable=True),
        sa.Column('title', sa.String(length=300), nullable=False),
        sa.Column('day_count', sa.Integer(), nullable=False),
        sa.Column('is_saved', sa.Boolean(), server_default='false', nullable=False),
        sa.Column('created_at', sa.DateTime(timezone=True), nullable=False),
        sa.Column('updated_at', sa.DateTime(timezone=True), nullable=False),
        sa.ForeignKeyConstraint(['conversation_id'], ['conversations.id'], ondelete='SET NULL'),
        sa.ForeignKeyConstraint(['user_id'], ['users.id'], ondelete='CASCADE'),
        sa.PrimaryKeyConstraint('id'),
    )
    op.create_index(op.f('ix_itineraries_user_id'), 'itineraries', ['user_id'], unique=False)

    # 25. Itinerary Stops
    op.create_table('itinerary_stops',
        sa.Column('id', sa.String(length=36), nullable=False),
        sa.Column('itinerary_id', sa.String(length=36), nullable=False),
        sa.Column('place_id', sa.String(length=64), nullable=False),
        sa.Column('day', sa.Integer(), nullable=False),
        sa.Column('period', sa.String(length=10), nullable=False),
        sa.Column('suggested_time', sa.String(length=5), nullable=False),
        sa.Column('position', sa.Integer(), nullable=False),
        sa.Column('name', sa.String(length=200), nullable=False),
        sa.Column('location_label', sa.String(length=300), server_default='', nullable=False),
        sa.Column('description', sa.String(length=500), server_default='', nullable=False),
        sa.Column('image', sa.String(length=500), server_default='', nullable=False),
        sa.Column('latitude', sa.Float(), nullable=True),
        sa.Column('longitude', sa.Float(), nullable=True),
        sa.ForeignKeyConstraint(['itinerary_id'], ['itineraries.id'], ondelete='CASCADE'),
        sa.ForeignKeyConstraint(['place_id'], ['places.id'], ondelete='CASCADE'),
        sa.PrimaryKeyConstraint('id'),
    )
    op.create_index(op.f('ix_itinerary_stops_itinerary_id'), 'itinerary_stops', ['itinerary_id'], unique=False)
    op.create_index('ix_itinerary_stops_itinerary_day', 'itinerary_stops', ['itinerary_id', 'day'], unique=False)

    # Enable RLS on new tables (PostgreSQL only)
    bind = op.get_bind()
    if bind.dialect.name == "postgresql":
        for table in [
            "place_recommendation_data", "conversations", "messages",
            "itineraries", "itinerary_stops",
        ]:
            op.execute(f'ALTER TABLE public."{table}" ENABLE ROW LEVEL SECURITY')


def downgrade() -> None:
    op.drop_index('ix_itinerary_stops_itinerary_day', table_name='itinerary_stops')
    op.drop_index(op.f('ix_itinerary_stops_itinerary_id'), table_name='itinerary_stops')
    op.drop_table('itinerary_stops')
    op.drop_index(op.f('ix_itineraries_user_id'), table_name='itineraries')
    op.drop_table('itineraries')
    op.drop_index(op.f('ix_messages_conversation_id'), table_name='messages')
    op.drop_table('messages')
    op.drop_index(op.f('ix_conversations_user_id'), table_name='conversations')
    op.drop_table('conversations')
    op.drop_index(op.f('ix_place_recommendation_data_category'), table_name='place_recommendation_data')
    op.drop_index(op.f('ix_place_recommendation_data_place_id'), table_name='place_recommendation_data')
    op.drop_table('place_recommendation_data')
