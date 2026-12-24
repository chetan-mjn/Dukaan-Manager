from datetime import datetime

from sqlalchemy import DateTime, func
from sqlalchemy import String
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.database.connection import Base


class Shop(Base):
    __tablename__ = "shops"

    id: Mapped[int] = mapped_column(primary_key=True, index=True)
    name: Mapped[str] = mapped_column(String(150), nullable=False)
    phone: Mapped[str | None] = mapped_column(String(30), nullable=True)
    address: Mapped[str | None] = mapped_column(String(500), nullable=True)
    business_category: Mapped[str | None] = mapped_column(
        String(100),
        nullable=True
    )
    gstin: Mapped[str | None] = mapped_column(String(15), nullable=True)

    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        server_default=func.now()
    )

    users: Mapped[list["User"]] = relationship(back_populates="shop")
    categories: Mapped[list["Category"]] = relationship(back_populates="shop")
    products: Mapped[list["Product"]] = relationship(back_populates="shop")
    purchases: Mapped[list["PurchaseParent"]] = relationship(
        back_populates="shop"
    )
    sales: Mapped[list["SaleParent"]] = relationship(back_populates="shop")
    customers: Mapped[list["Customer"]] = relationship(back_populates="shop")
    suppliers: Mapped[list["Supplier"]] = relationship(back_populates="shop")
    stock_movements: Mapped[list["StockMovement"]] = relationship(
        back_populates="shop"
    )