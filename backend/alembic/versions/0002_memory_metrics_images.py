"""Add user_ai_memories, body_metric_snapshots, and ingredients.image_url.

Revision ID: 0002_memory_metrics_images
Revises: 0001_baseline_health
Create Date: 2026-12-20 10:05:00
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

revision: str = "0002_memory_metrics_images"
down_revision: Union[str, Sequence[str], None] = "0001_baseline_health"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    """Create new memory/metric tables and idempotently add ingredients.image_url."""
    import app.db.models  # noqa: F401
    from app.db.base import Base

    bind = op.get_bind()
    Base.metadata.create_all(bind=bind)

    inspector = sa.inspect(bind)
    tables = set(inspector.get_table_names())
    if "ingredients" in tables:
        existing_cols = {col["name"] for col in inspector.get_columns("ingredients")}
        if "image_url" not in existing_cols:
            op.add_column(
                "ingredients",
                sa.Column("image_url", sa.String(length=500), nullable=True),
            )


def downgrade() -> None:
    """Drop ingredients.image_url and newly created chat/metric tables."""
    bind = op.get_bind()
    inspector = sa.inspect(bind)
    tables = set(inspector.get_table_names())

    if "ingredients" in tables:
        existing_cols = {col["name"] for col in inspector.get_columns("ingredients")}
        if "image_url" in existing_cols:
            with op.batch_alter_table("ingredients") as batch_op:
                batch_op.drop_column("image_url")

    if "body_metric_snapshots" in tables:
        op.drop_table("body_metric_snapshots")
    if "user_ai_memories" in tables:
        op.drop_table("user_ai_memories")
