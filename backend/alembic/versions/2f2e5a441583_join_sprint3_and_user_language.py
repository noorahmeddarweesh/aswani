"""join sprint3 and user language

Revision ID: 2f2e5a441583
Revises: c431e3196c12, 4c8f2b1e9a01
Create Date: 2026-12-20 14:18:03.383074

"""
from typing import Sequence, Union


# revision identifiers, used by Alembic.
revision: str = '2f2e5a441583'
down_revision: tuple[str, str] = ('c431e3196c12', '4c8f2b1e9a01')
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    pass


def downgrade() -> None:
    pass
