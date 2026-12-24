"""enforce product category ownership at the database level

Revision ID: 3af8b9c1d204
Revises: d9f72c1b6a4e
Create Date: 2026-12-18

"""
from typing import Sequence, Union

from alembic import op


revision: str = "3af8b9c1d204"
down_revision: Union[str, Sequence[str], None] = "d9f72c1b6a4e"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_unique_constraint(
        "uq_categories_id_shop_id",
        "categories",
        ["id", "shop_id"]
    )
    op.drop_constraint(
        "products_category_id_fkey",
        "products",
        type_="foreignkey"
    )
    op.create_foreign_key(
        "fk_products_category_shop",
        "products",
        "categories",
        ["category_id", "shop_id"],
        ["id", "shop_id"],
        ondelete="RESTRICT"
    )


def downgrade() -> None:
    op.drop_constraint(
        "fk_products_category_shop",
        "products",
        type_="foreignkey"
    )
    op.create_foreign_key(
        "products_category_id_fkey",
        "products",
        "categories",
        ["category_id"],
        ["id"],
        ondelete="RESTRICT"
    )
    op.drop_constraint(
        "uq_categories_id_shop_id",
        "categories",
        type_="unique"
    )
