"""create shop-scoped purchase and sale transactions

Revision ID: d9f72c1b6a4e
Revises: 5883befa5cee
Create Date: 2026-12-18

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


revision: str = "d9f72c1b6a4e"
down_revision: Union[str, Sequence[str], None] = "5883befa5cee"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_unique_constraint(
        "uq_products_id_shop_id",
        "products",
        ["id", "shop_id"]
    )

    op.create_table(
        "purchase_parents",
        sa.Column("id", sa.Integer(), nullable=False),
        sa.Column("shop_id", sa.Integer(), nullable=False),
        sa.Column("supplier", sa.String(length=255), nullable=True),
        sa.Column("purchase_date", sa.DateTime(timezone=False), nullable=True),
        sa.Column("total", sa.Numeric(precision=19, scale=4), nullable=True),
        sa.ForeignKeyConstraint(["shop_id"], ["shops.id"]),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint(
            "id",
            "shop_id",
            name="uq_purchase_parents_id_shop_id"
        )
    )
    op.create_index(
        "ix_purchase_parents_shop_id",
        "purchase_parents",
        ["shop_id"]
    )

    op.create_table(
        "purchase_children",
        sa.Column("id", sa.Integer(), nullable=False),
        sa.Column("shop_id", sa.Integer(), nullable=False),
        sa.Column("purchase_id", sa.Integer(), nullable=False),
        sa.Column("product_id", sa.Integer(), nullable=True),
        sa.Column("purchase_qty", sa.Integer(), nullable=True),
        sa.Column("purchase_rate", sa.Integer(), nullable=True),
        sa.Column("purchase_amt", sa.Numeric(precision=19, scale=4), nullable=True),
        sa.ForeignKeyConstraint(
            ["purchase_id", "shop_id"],
            ["purchase_parents.id", "purchase_parents.shop_id"],
            name="fk_purchase_children_parent_shop",
            ondelete="CASCADE"
        ),
        sa.ForeignKeyConstraint(
            ["product_id", "shop_id"],
            ["products.id", "products.shop_id"],
            name="fk_purchase_children_product_shop",
            ondelete="RESTRICT"
        ),
        sa.PrimaryKeyConstraint("id")
    )
    op.create_index(
        "ix_purchase_children_shop_purchase",
        "purchase_children",
        ["shop_id", "purchase_id"]
    )
    op.create_index(
        "ix_purchase_children_shop_product",
        "purchase_children",
        ["shop_id", "product_id"]
    )

    op.create_table(
        "sale_parents",
        sa.Column("id", sa.Integer(), nullable=False),
        sa.Column("shop_id", sa.Integer(), nullable=False),
        sa.Column("customer", sa.String(length=255), nullable=True),
        sa.Column("sale_date", sa.DateTime(timezone=False), nullable=True),
        sa.Column("total", sa.Numeric(precision=19, scale=4), nullable=True),
        sa.ForeignKeyConstraint(["shop_id"], ["shops.id"]),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint(
            "id",
            "shop_id",
            name="uq_sale_parents_id_shop_id"
        )
    )
    op.create_index(
        "ix_sale_parents_shop_id",
        "sale_parents",
        ["shop_id"]
    )

    op.create_table(
        "sale_children",
        sa.Column("id", sa.Integer(), nullable=False),
        sa.Column("shop_id", sa.Integer(), nullable=False),
        sa.Column("sale_id", sa.Integer(), nullable=False),
        sa.Column("product_id", sa.Integer(), nullable=True),
        sa.Column("sale_qty", sa.Integer(), nullable=True),
        sa.Column("sale_rate", sa.Integer(), nullable=True),
        sa.Column("sale_amt", sa.Numeric(precision=19, scale=4), nullable=True),
        sa.ForeignKeyConstraint(
            ["sale_id", "shop_id"],
            ["sale_parents.id", "sale_parents.shop_id"],
            name="fk_sale_children_parent_shop",
            ondelete="CASCADE"
        ),
        sa.ForeignKeyConstraint(
            ["product_id", "shop_id"],
            ["products.id", "products.shop_id"],
            name="fk_sale_children_product_shop",
            ondelete="RESTRICT"
        ),
        sa.PrimaryKeyConstraint("id")
    )
    op.create_index(
        "ix_sale_children_shop_sale",
        "sale_children",
        ["shop_id", "sale_id"]
    )
    op.create_index(
        "ix_sale_children_shop_product",
        "sale_children",
        ["shop_id", "product_id"]
    )


def downgrade() -> None:
    op.drop_table("sale_children")
    op.drop_index("ix_sale_parents_shop_id", table_name="sale_parents")
    op.drop_table("sale_parents")
    op.drop_table("purchase_children")
    op.drop_index(
        "ix_purchase_parents_shop_id",
        table_name="purchase_parents"
    )
    op.drop_table("purchase_parents")
    op.drop_constraint(
        "uq_products_id_shop_id",
        "products",
        type_="unique"
    )
