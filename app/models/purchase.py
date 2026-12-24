from datetime import datetime
from decimal import Decimal

from sqlalchemy import (
    DateTime,
    ForeignKey,
    ForeignKeyConstraint,
    Index,
    CheckConstraint,
    Numeric,
    String,
    UniqueConstraint,
    and_
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.database.connection import Base
from app.models.product import Product


class PurchaseParent(Base):
    __tablename__ = "purchase_parents"
    __table_args__ = (
        UniqueConstraint(
            "id",
            "shop_id",
            name="uq_purchase_parents_id_shop_id"
        ),
        ForeignKeyConstraint(
            ["supplier_id", "shop_id"],
            ["suppliers.id", "suppliers.shop_id"],
            name="fk_purchase_parents_supplier_shop",
            ondelete="RESTRICT"
        ),
    )

    id: Mapped[int] = mapped_column(primary_key=True)
    shop_id: Mapped[int] = mapped_column(
        ForeignKey("shops.id"),
        nullable=False,
        index=True
    )
    supplier: Mapped[str | None] = mapped_column(
        String(255),
        nullable=True
    )
    supplier_id: Mapped[int | None] = mapped_column(nullable=True)
    purchase_date: Mapped[datetime | None] = mapped_column(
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
            name="fk_purchase_parents_cancelled_by_user",
            ondelete="RESTRICT"
        ),
        nullable=True
    )
    cancellation_reason: Mapped[str | None] = mapped_column(
        String(255),
        nullable=True
    )

    shop: Mapped["Shop"] = relationship(back_populates="purchases")
    children: Mapped[list["PurchaseChild"]] = relationship(
        back_populates="purchase",
        order_by="PurchaseChild.id"
    )
    payments: Mapped[list["SupplierPayment"]] = relationship(
        back_populates="purchase"
    )

    @property
    def amount_paid(self) -> Decimal:
        return sum(
            (payment.amount for payment in self.payments),
            Decimal("0")
        )

    @property
    def outstanding_amount(self) -> Decimal:
        return max((self.total or Decimal("0")) - self.amount_paid, Decimal("0"))


class PurchaseChild(Base):
    __tablename__ = "purchase_children"
    __table_args__ = (
        ForeignKeyConstraint(
            ["purchase_id", "shop_id"],
            ["purchase_parents.id", "purchase_parents.shop_id"],
            name="fk_purchase_children_parent_shop",
            ondelete="CASCADE"
        ),
        ForeignKeyConstraint(
            ["product_id", "shop_id"],
            ["products.id", "products.shop_id"],
            name="fk_purchase_children_product_shop",
            ondelete="RESTRICT"
        ),
        Index(
            "ix_purchase_children_shop_purchase",
            "shop_id",
            "purchase_id"
        ),
        CheckConstraint(
            "purchase_qty IS NULL OR purchase_qty > 0",
            name="ck_purchase_children_qty_positive"
        ),
        CheckConstraint(
            "purchase_rate IS NULL OR purchase_rate >= 0",
            name="ck_purchase_children_rate_nonnegative"
        ),
        CheckConstraint(
            "discount_percent >= 0 AND discount_percent <= 100",
            name="ck_purchase_children_discount_range"
        ),
        CheckConstraint(
            "tax_rate >= 0 AND tax_rate <= 100",
            name="ck_purchase_children_tax_range"
        ),
        Index(
            "ix_purchase_children_shop_product",
            "shop_id",
            "product_id"
        ),
    )

    id: Mapped[int] = mapped_column(primary_key=True)
    shop_id: Mapped[int] = mapped_column(nullable=False)
    purchase_id: Mapped[int] = mapped_column(nullable=False)
    product_id: Mapped[int | None] = mapped_column(nullable=True)
    purchase_qty: Mapped[Decimal | None] = mapped_column(
        Numeric(14, 3),
        nullable=True
    )
    purchase_rate: Mapped[Decimal | None] = mapped_column(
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
    purchase_amt: Mapped[Decimal | None] = mapped_column(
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

    purchase: Mapped[PurchaseParent] = relationship(
        back_populates="children",
        primaryjoin=lambda: and_(
            PurchaseChild.purchase_id == PurchaseParent.id,
            PurchaseChild.shop_id == PurchaseParent.shop_id
        ),
        foreign_keys=lambda: [
            PurchaseChild.purchase_id,
            PurchaseChild.shop_id
        ]
    )
    product: Mapped[Product | None] = relationship(
        primaryjoin=lambda: and_(
            PurchaseChild.product_id == Product.id,
            PurchaseChild.shop_id == Product.shop_id
        ),
        foreign_keys=lambda: [
            PurchaseChild.product_id,
            PurchaseChild.shop_id
        ],
        viewonly=True
    )

    @property
    def product_name(self) -> str | None:
        if self.product_name_snapshot is not None:
            return self.product_name_snapshot
        return self.product.name if self.product is not None else None
