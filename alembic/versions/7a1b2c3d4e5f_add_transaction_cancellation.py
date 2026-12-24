"""add irreversible transaction cancellation fields

Revision ID: 7a1b2c3d4e5f
Revises: 3af8b9c1d204
Create Date: 2026-12-18

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


revision: str = "7a1b2c3d4e5f"
down_revision: Union[str, Sequence[str], None] = "3af8b9c1d204"
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    for table in ("purchase_parents", "sale_parents"):
        op.add_column(
            table,
            sa.Column("cancelled_at", sa.DateTime(), nullable=True)
        )
        op.add_column(
            table,
            sa.Column("cancelled_by_user_id", sa.Integer(), nullable=True)
        )
        op.add_column(
            table,
            sa.Column("cancellation_reason", sa.String(length=255), nullable=True)
        )
        op.create_foreign_key(
            f"fk_{table}_cancelled_by_user",
            table,
            "users",
            ["cancelled_by_user_id"],
            ["id"],
            ondelete="RESTRICT"
        )


def downgrade() -> None:
    for table in ("sale_parents", "purchase_parents"):
        op.drop_constraint(
            f"fk_{table}_cancelled_by_user",
            table,
            type_="foreignkey"
        )
        op.drop_column(table, "cancellation_reason")
        op.drop_column(table, "cancelled_by_user_id")
        op.drop_column(table, "cancelled_at")
