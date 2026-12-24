from datetime import datetime
from decimal import Decimal
from uuid import uuid4

from sqlalchemy import (
    Boolean,
    CheckConstraint,
    DateTime,
    ForeignKey,
    ForeignKeyConstraint,
    Numeric,
    String,
    UniqueConstraint,
    func,
    true
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.database.connection import Base


class Product(Base):
    __tablename__ = "products"
    __table_args__ = (
        UniqueConstraint(
            "shop_id",
            "product_code",
            name="uq_products_shop_product_code"
        ),
        UniqueConstraint(
            "id",
            "shop_id",
            name="uq_products_id_shop_id"
        ),
        UniqueConstraint(
            "shop_id",
            "barcode",
            name="uq_products_shop_barcode"
        ),
        ForeignKeyConstraint(
            ["category_id", "shop_id"],
            ["categories.id", "categories.shop_id"],
            name="fk_products_category_shop",
            ondelete="RESTRICT"
        ),
        CheckConstraint(
            "mrp IS NULL OR mrp >= 0",
            name="ck_products_mrp_nonnegative"
        ),
        CheckConstraint(
            "minimum_stock_level >= 0",
            name="ck_products_min_stock_nonnegative"
        ),
        CheckConstraint(
            "gst_rate >= 0 AND gst_rate <= 100",
            name="ck_products_gst_rate_range"
        ),
    )

    id: Mapped[int] = mapped_column(primary_key=True)
    shop_id: Mapped[int] = mapped_column(
        ForeignKey("shops.id"),
        nullable=False,
        index=True
    )
    category_id: Mapped[int | None] = mapped_column(
        nullable=True,
        index=True
    )
    name: Mapped[str] = mapped_column(String(150), nullable=False)
    product_code: Mapped[str] = mapped_column(
        String(64),
        nullable=False,
        default=lambda: f"SKU-{uuid4().hex[:12].upper()}"
    )
    brand: Mapped[str | None] = mapped_column(String(100), nullable=True)
    barcode: Mapped[str | None] = mapped_column(String(100), nullable=True)
    mrp: Mapped[Decimal | None] = mapped_column(
        Numeric(12, 2),
        nullable=True
    )
    minimum_stock_level: Mapped[Decimal] = mapped_column(
        Numeric(14, 3),
        nullable=False,
        default=Decimal("0"),
        server_default="0"
    )
    opening_stock: Mapped[Decimal] = mapped_column(
        Numeric(14, 3),
        nullable=False,
        default=Decimal("0"),
        server_default="0"
    )
    gst_rate: Mapped[Decimal] = mapped_column(
        Numeric(5, 2),
        nullable=False,
        default=Decimal("0"),
        server_default="0"
    )
    image_url: Mapped[str | None] = mapped_column(String(2048), nullable=True)
    selling_price: Mapped[Decimal] = mapped_column(
        Numeric(12, 2),
        nullable=False
    )
    purchase_price: Mapped[Decimal | None] = mapped_column(
        Numeric(12, 2),
        nullable=True
    )
    unit: Mapped[str] = mapped_column(String(30), nullable=False)
    is_active: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        default=True,
        server_default=true()
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
        server_default=func.now()
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
        server_default=func.now(),
        onupdate=func.now()
    )

    shop: Mapped["Shop"] = relationship(back_populates="products")
    category: Mapped["Category | None"] = relationship(
        back_populates="products",
        primaryjoin=(
            "(Product.category_id == Category.id) & "
            "(Product.shop_id == Category.shop_id)"
        ),
        foreign_keys="Product.category_id",
        viewonly=True
    )
