from datetime import datetime
from decimal import Decimal

from sqlalchemy import (
    CheckConstraint,
    Boolean,
    DateTime,
    ForeignKey,
    ForeignKeyConstraint,
    Index,
    JSON,
    Numeric,
    String,
    UniqueConstraint,
    func,
    true
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.database.connection import Base


class Customer(Base):
    __tablename__ = "customers"
    __table_args__ = (
        UniqueConstraint("id", "shop_id", name="uq_customers_id_shop_id"),
        UniqueConstraint(
            "shop_id",
            "mobile_number",
            name="uq_customers_shop_mobile"
        ),
        CheckConstraint(
            "customer_type IN ('retail', 'wholesale')",
            name="ck_customers_type"
        ),
        CheckConstraint(
            "credit_limit IS NULL OR credit_limit >= 0",
            name="ck_customers_credit_limit_nonnegative"
        ),
        CheckConstraint(
            "opening_balance >= 0",
            name="ck_customers_opening_balance_nonnegative"
        ),
    )

    id: Mapped[int] = mapped_column(primary_key=True)
    shop_id: Mapped[int] = mapped_column(
        ForeignKey("shops.id", ondelete="CASCADE"),
        nullable=False,
        index=True
    )
    name: Mapped[str] = mapped_column(String(150), nullable=False)
    mobile_number: Mapped[str | None] = mapped_column(
        String(30),
        nullable=True
    )
    address: Mapped[str | None] = mapped_column(String(500), nullable=True)
    customer_type: Mapped[str] = mapped_column(
        String(20),
        nullable=False,
        default="retail",
        server_default="retail"
    )
    gstin: Mapped[str | None] = mapped_column(String(15), nullable=True)
    credit_limit: Mapped[Decimal | None] = mapped_column(
        Numeric(19, 2),
        nullable=True
    )
    opening_balance: Mapped[Decimal] = mapped_column(
        Numeric(19, 2),
        nullable=False,
        default=Decimal("0"),
        server_default="0"
    )
    remarks: Mapped[str | None] = mapped_column(String(1000), nullable=True)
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

    shop: Mapped["Shop"] = relationship(back_populates="customers")


class Supplier(Base):
    __tablename__ = "suppliers"
    __table_args__ = (
        UniqueConstraint("id", "shop_id", name="uq_suppliers_id_shop_id"),
        UniqueConstraint(
            "shop_id",
            "mobile_number",
            name="uq_suppliers_shop_mobile"
        ),
        CheckConstraint(
            "opening_balance >= 0",
            name="ck_suppliers_opening_balance_nonnegative"
        ),
    )

    id: Mapped[int] = mapped_column(primary_key=True)
    shop_id: Mapped[int] = mapped_column(
        ForeignKey("shops.id", ondelete="CASCADE"),
        nullable=False,
        index=True
    )
    name: Mapped[str] = mapped_column(String(150), nullable=False)
    contact_person: Mapped[str | None] = mapped_column(
        String(150),
        nullable=True
    )
    mobile_number: Mapped[str | None] = mapped_column(
        String(30),
        nullable=True
    )
    address: Mapped[str | None] = mapped_column(String(500), nullable=True)
    gstin: Mapped[str | None] = mapped_column(String(15), nullable=True)
    opening_balance: Mapped[Decimal] = mapped_column(
        Numeric(19, 2),
        nullable=False,
        default=Decimal("0"),
        server_default="0"
    )
    remarks: Mapped[str | None] = mapped_column(String(1000), nullable=True)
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

    shop: Mapped["Shop"] = relationship(back_populates="suppliers")


class CustomerPayment(Base):
    __tablename__ = "customer_payments"
    __table_args__ = (
        UniqueConstraint(
            "id",
            "shop_id",
            name="uq_customer_payments_id_shop_id"
        ),
        ForeignKeyConstraint(
            ["customer_id", "shop_id"],
            ["customers.id", "customers.shop_id"],
            name="fk_customer_payments_customer_shop",
            ondelete="RESTRICT"
        ),
        ForeignKeyConstraint(
            ["sale_id", "shop_id"],
            ["sale_parents.id", "sale_parents.shop_id"],
            name="fk_customer_payments_sale_shop",
            ondelete="RESTRICT"
        ),
        CheckConstraint(
            "amount > 0",
            name="ck_customer_payments_amount_positive"
        ),
        CheckConstraint(
            "customer_id IS NOT NULL OR sale_id IS NOT NULL",
            name="ck_customer_payments_owner_or_sale"
        ),
        CheckConstraint(
            "payment_mode IN ('cash', 'upi', 'card', 'bank_transfer', 'other')",
            name="ck_customer_payments_mode"
        ),
        Index(
            "ix_customer_payments_shop_customer_date",
            "shop_id",
            "customer_id",
            "payment_date"
        ),
    )

    id: Mapped[int] = mapped_column(primary_key=True)
    shop_id: Mapped[int] = mapped_column(
        ForeignKey("shops.id", ondelete="CASCADE"),
        nullable=False
    )
    customer_id: Mapped[int | None] = mapped_column(nullable=True)
    sale_id: Mapped[int | None] = mapped_column(nullable=True)
    amount: Mapped[Decimal] = mapped_column(Numeric(19, 2), nullable=False)
    payment_date: Mapped[datetime] = mapped_column(
        DateTime(timezone=False),
        nullable=False,
        server_default=func.now()
    )
    payment_mode: Mapped[str] = mapped_column(String(20), nullable=False)
    reference: Mapped[str | None] = mapped_column(String(100), nullable=True)
    remarks: Mapped[str | None] = mapped_column(String(1000), nullable=True)
    recorded_by_user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="RESTRICT"),
        nullable=False
    )
    sale: Mapped["SaleParent | None"] = relationship(
        back_populates="payments"
    )


class CustomerPaymentAllocation(Base):
    __tablename__ = "customer_payment_allocations"
    __table_args__ = (
        ForeignKeyConstraint(
            ["payment_id", "shop_id"],
            ["customer_payments.id", "customer_payments.shop_id"],
            name="fk_customer_payment_allocations_payment_shop",
            ondelete="RESTRICT"
        ),
        ForeignKeyConstraint(
            ["sale_id", "shop_id"],
            ["sale_parents.id", "sale_parents.shop_id"],
            name="fk_customer_payment_allocations_sale_shop",
            ondelete="RESTRICT"
        ),
        UniqueConstraint(
            "payment_id",
            "sale_id",
            name="uq_customer_payment_allocations_payment_sale"
        ),
        CheckConstraint(
            "amount > 0",
            name="ck_customer_payment_allocations_amount_positive"
        ),
    )

    id: Mapped[int] = mapped_column(primary_key=True)
    shop_id: Mapped[int] = mapped_column(nullable=False)
    payment_id: Mapped[int] = mapped_column(nullable=False)
    sale_id: Mapped[int] = mapped_column(nullable=False)
    amount: Mapped[Decimal] = mapped_column(Numeric(19, 2), nullable=False)


class SupplierPayment(Base):
    __tablename__ = "supplier_payments"
    __table_args__ = (
        UniqueConstraint(
            "id",
            "shop_id",
            name="uq_supplier_payments_id_shop_id"
        ),
        ForeignKeyConstraint(
            ["supplier_id", "shop_id"],
            ["suppliers.id", "suppliers.shop_id"],
            name="fk_supplier_payments_supplier_shop",
            ondelete="RESTRICT"
        ),
        ForeignKeyConstraint(
            ["purchase_id", "shop_id"],
            ["purchase_parents.id", "purchase_parents.shop_id"],
            name="fk_supplier_payments_purchase_shop",
            ondelete="RESTRICT"
        ),
        CheckConstraint(
            "amount > 0",
            name="ck_supplier_payments_amount_positive"
        ),
        CheckConstraint(
            "payment_mode IN ('cash', 'upi', 'card', 'bank_transfer', 'other')",
            name="ck_supplier_payments_mode"
        ),
        Index(
            "ix_supplier_payments_shop_supplier_date",
            "shop_id",
            "supplier_id",
            "payment_date"
        ),
    )

    id: Mapped[int] = mapped_column(primary_key=True)
    shop_id: Mapped[int] = mapped_column(
        ForeignKey("shops.id", ondelete="CASCADE"),
        nullable=False
    )
    supplier_id: Mapped[int] = mapped_column(nullable=False)
    purchase_id: Mapped[int | None] = mapped_column(nullable=True)
    amount: Mapped[Decimal] = mapped_column(Numeric(19, 2), nullable=False)
    payment_date: Mapped[datetime] = mapped_column(
        DateTime(timezone=False),
        nullable=False,
        server_default=func.now()
    )
    payment_mode: Mapped[str] = mapped_column(String(20), nullable=False)
    reference: Mapped[str | None] = mapped_column(String(100), nullable=True)
    remarks: Mapped[str | None] = mapped_column(String(1000), nullable=True)
    recorded_by_user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="RESTRICT"),
        nullable=False
    )
    purchase: Mapped["PurchaseParent | None"] = relationship(
        back_populates="payments"
    )


class StockMovement(Base):
    __tablename__ = "stock_movements"
    __table_args__ = (
        ForeignKeyConstraint(
            ["product_id", "shop_id"],
            ["products.id", "products.shop_id"],
            name="fk_stock_movements_product_shop",
            ondelete="RESTRICT"
        ),
        CheckConstraint(
            "quantity_delta != 0",
            name="ck_stock_movements_nonzero"
        ),
        CheckConstraint(
            "movement_type IN ('opening', 'purchase', 'sale', 'adjustment', "
            "'purchase_correction', 'sale_correction', "
            "'purchase_cancellation', 'sale_cancellation')",
            name="ck_stock_movements_type"
        ),
        Index(
            "ix_stock_movements_shop_product_created",
            "shop_id",
            "product_id",
            "created_at"
        ),
    )

    id: Mapped[int] = mapped_column(primary_key=True)
    shop_id: Mapped[int] = mapped_column(
        ForeignKey("shops.id", ondelete="CASCADE"),
        nullable=False
    )
    product_id: Mapped[int] = mapped_column(nullable=False)
    quantity_delta: Mapped[Decimal] = mapped_column(
        Numeric(14, 3),
        nullable=False
    )
    movement_type: Mapped[str] = mapped_column(String(32), nullable=False)
    reference_type: Mapped[str | None] = mapped_column(
        String(32),
        nullable=True
    )
    reference_id: Mapped[int | None] = mapped_column(nullable=True)
    reason: Mapped[str | None] = mapped_column(String(255), nullable=True)
    created_by_user_id: Mapped[int | None] = mapped_column(
        ForeignKey("users.id", ondelete="RESTRICT"),
        nullable=True
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=False),
        nullable=False,
        server_default=func.now()
    )

    shop: Mapped["Shop"] = relationship(back_populates="stock_movements")


class TransactionAuditEvent(Base):
    __tablename__ = "transaction_audit_events"
    __table_args__ = (
        Index(
            "ix_transaction_audit_shop_parent_created",
            "shop_id",
            "transaction_type",
            "transaction_id",
            "created_at"
        ),
    )

    id: Mapped[int] = mapped_column(primary_key=True)
    shop_id: Mapped[int] = mapped_column(
        ForeignKey("shops.id", ondelete="CASCADE"),
        nullable=False
    )
    transaction_type: Mapped[str] = mapped_column(String(16), nullable=False)
    transaction_id: Mapped[int] = mapped_column(nullable=False)
    line_id: Mapped[int | None] = mapped_column(nullable=True)
    event_type: Mapped[str] = mapped_column(String(32), nullable=False)
    actor_user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="RESTRICT"),
        nullable=False
    )
    before_data: Mapped[dict | None] = mapped_column(JSON, nullable=True)
    after_data: Mapped[dict | None] = mapped_column(JSON, nullable=True)
    reason: Mapped[str | None] = mapped_column(String(255), nullable=True)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=False),
        nullable=False,
        server_default=func.now()
    )
