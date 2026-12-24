from datetime import datetime
from decimal import Decimal
from uuid import uuid4

from sqlalchemy import (
    DateTime,
    CheckConstraint,
    ForeignKey,
    ForeignKeyConstraint,
    Index,
    Numeric,
    String,
    UniqueConstraint,
    and_
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.database.connection import Base
from app.models.product import Product


class SaleParent(Base):
    __tablename__ = "sale_parents"
    __table_args__ = (
        UniqueConstraint(
            "id",
            "shop_id",
            name="uq_sale_parents_id_shop_id"
        ),
        UniqueConstraint(
            "shop_id",
            "bill_number",
            name="uq_sale_parents_shop_bill_number"
        ),
        ForeignKeyConstraint(
            ["customer_id", "shop_id"],
            ["customers.id", "customers.shop_id"],
            name="fk_sale_parents_customer_shop",
            ondelete="RESTRICT"
        ),
    )

    id: Mapped[int] = mapped_column(primary_key=True)
    shop_id: Mapped[int] = mapped_column(
        ForeignKey("shops.id"),
        nullable=False,
        index=True
    )
    customer: Mapped[str | None] = mapped_column(
        String(255),
        nullable=True
    )
    customer_id: Mapped[int | None] = mapped_column(nullable=True)
    bill_number: Mapped[str] = mapped_column(
        String(40),
        nullable=False,
        default=lambda: f"DM-{uuid4().hex[:16].upper()}"
    )
    due_date: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=False),
        nullable=True
    )
    sale_date: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=False),
        nullable=True
    )
    total: Mapped[Decimal | None] = mapped_column(
        Numeric(19, 4),
        nullable=True
    )
    cancelled_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=False),
        nullable=True
    )
    cancelled_by_user_id: Mapped[int | None] = mapped_column(
        ForeignKey(
            "users.id",
            name="fk_sale_parents_cancelled_by_user",
            ondelete="RESTRICT"
        ),
        nullable=True
    )
    cancellation_reason: Mapped[str | None] = mapped_column(
        String(255),
        nullable=True
    )

    shop: Mapped["Shop"] = relationship(back_populates="sales")
    children: Mapped[list["SaleChild"]] = relationship(
        back_populates="sale",
        order_by="SaleChild.id"
    )
    payments: Mapped[list["CustomerPayment"]] = relationship(
        back_populates="sale"
    )

    @property
    def amount_received(self) -> Decimal:
        return sum(
            (payment.amount for payment in self.payments),
            Decimal("0")
        )

    @property
    def balance_due(self) -> Decimal:
        return max((self.total or Decimal("0")) - self.amount_received, Decimal("0"))


class SaleChild(Base):
    __tablename__ = "sale_children"
    __table_args__ = (
        ForeignKeyConstraint(
            ["sale_id", "shop_id"],
            ["sale_parents.id", "sale_parents.shop_id"],
            name="fk_sale_children_parent_shop",
            ondelete="CASCADE"
        ),
        ForeignKeyConstraint(
            ["product_id", "shop_id"],
            ["products.id", "products.shop_id"],
            name="fk_sale_children_product_shop",
            ondelete="RESTRICT"
        ),
        Index(
            "ix_sale_children_shop_sale",
            "shop_id",
            "sale_id"
        ),
        CheckConstraint(
            "sale_qty IS NULL OR sale_qty > 0",
            name="ck_sale_children_qty_positive"
        ),
        CheckConstraint(
            "sale_rate IS NULL OR sale_rate >= 0",
            name="ck_sale_children_rate_nonnegative"
        ),
        CheckConstraint(
            "discount_percent >= 0 AND discount_percent <= 100",
            name="ck_sale_children_discount_range"
        ),
        CheckConstraint(
            "tax_rate >= 0 AND tax_rate <= 100",
            name="ck_sale_children_tax_range"
        ),
        Index(
            "ix_sale_children_shop_product",
            "shop_id",
            "product_id"
        ),
    )

    id: Mapped[int] = mapped_column(primary_key=True)
    shop_id: Mapped[int] = mapped_column(nullable=False)
    sale_id: Mapped[int] = mapped_column(nullable=False)
    product_id: Mapped[int | None] = mapped_column(nullable=True)
    sale_qty: Mapped[Decimal | None] = mapped_column(
        Numeric(14, 3),
        nullable=True
    )
    sale_rate: Mapped[Decimal | None] = mapped_column(
        Numeric(12, 2),
        nullable=True
    )
    discount_percent: Mapped[Decimal] = mapped_column(
        Numeric(5, 2),
        nullable=False,
        default=Decimal("0"),
        server_default="0"
    )
    tax_rate: Mapped[Decimal] = mapped_column(
        Numeric(5, 2),
        nullable=False,
        default=Decimal("0"),
        server_default="0"
    )
    discount_amount: Mapped[Decimal] = mapped_column(
        Numeric(19, 2),
        nullable=False,
        default=Decimal("0"),
        server_default="0"
    )
    tax_amount: Mapped[Decimal] = mapped_column(
        Numeric(19, 2),
        nullable=False,
        default=Decimal("0"),
        server_default="0"
    )
    sale_amt: Mapped[Decimal | None] = mapped_column(
        Numeric(19, 4),
        nullable=True
    )
    product_name_snapshot: Mapped[str | None] = mapped_column(
        String(150),
        nullable=True
    )
    unit_snapshot: Mapped[str | None] = mapped_column(
        String(30),
        nullable=True
    )
    cancelled_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=False),
        nullable=True
    )
    cancelled_by_user_id: Mapped[int | None] = mapped_column(
        ForeignKey("users.id", ondelete="RESTRICT"),
        nullable=True
    )
    cancellation_reason: Mapped[str | None] = mapped_column(
        String(255),
        nullable=True
    )

    sale: Mapped[SaleParent] = relationship(
        back_populates="children",
        primaryjoin=lambda: and_(
            SaleChild.sale_id == SaleParent.id,
            SaleChild.shop_id == SaleParent.shop_id
        ),
        foreign_keys=lambda: [SaleChild.sale_id, SaleChild.shop_id]
    )
    product: Mapped[Product | None] = relationship(
        primaryjoin=lambda: and_(
            SaleChild.product_id == Product.id,
            SaleChild.shop_id == Product.shop_id
        ),
        foreign_keys=lambda: [SaleChild.product_id, SaleChild.shop_id],
        viewonly=True
    )

    @property
    def product_name(self) -> str | None:
        if self.product_name_snapshot is not None:
            return self.product_name_snapshot
        return self.product.name if self.product is not None else None
