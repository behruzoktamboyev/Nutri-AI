"""Baseline Nutri AI schema, UserProfile extended health columns, and active assignment index.

Revision ID: 0001_baseline_health
Revises:
Create Date: 2026-12-19 17:20:00
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

revision: str = "0001_baseline_health"
down_revision: Union[str, Sequence[str], None] = None
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    """Create missing tables and idempotently add extended health columns and indexes."""
    import app.db.models  # noqa: F401
    from app.db.base import Base

    bind = op.get_bind()
    Base.metadata.create_all(bind=bind)

    inspector = sa.inspect(bind)
    tables = set(inspector.get_table_names())
    if "user_profiles" in tables:
        existing_cols = {col["name"] for col in inspector.get_columns("user_profiles")}
        if "health_conditions" not in existing_cols:
            op.add_column(
                "user_profiles",
                sa.Column("health_conditions", sa.JSON(), nullable=False, server_default="[]"),
            )
        if "medications" not in existing_cols:
            op.add_column(
                "user_profiles",
                sa.Column("medications", sa.String(length=500), nullable=False, server_default=""),
            )
        if "health_notes" not in existing_cols:
            op.add_column(
                "user_profiles",
                sa.Column("health_notes", sa.Text(), nullable=False, server_default=""),
            )

    if "diet_assignments" in tables:
        existing_indexes = {idx["name"] for idx in inspector.get_indexes("diet_assignments")}
        if "ix_diet_assignments_user_active" not in existing_indexes:
            op.create_index(
                "ix_diet_assignments_user_active",
                "diet_assignments",
                ["user_id", "active"],
                if_not_exists=True,
            )


def downgrade() -> None:
    """Drop composite index and extended health columns added to user_profiles."""
    bind = op.get_bind()
    inspector = sa.inspect(bind)
    tables = set(inspector.get_table_names())
    if "diet_assignments" in tables:
        existing_indexes = {idx["name"] for idx in inspector.get_indexes("diet_assignments")}
        if "ix_diet_assignments_user_active" in existing_indexes:
            op.drop_index("ix_diet_assignments_user_active", table_name="diet_assignments")

    if "user_profiles" in tables:
        existing_cols = {col["name"] for col in inspector.get_columns("user_profiles")}
        with op.batch_alter_table("user_profiles") as batch_op:
            if "health_notes" in existing_cols:
                batch_op.drop_column("health_notes")
            if "medications" in existing_cols:
                batch_op.drop_column("medications")
            if "health_conditions" in existing_cols:
                batch_op.drop_column("health_conditions")
