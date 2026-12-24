from datetime import datetime
from decimal import Decimal
from typing import Annotated, Literal

from pydantic import BaseModel, ConfigDict, Field, model_validator

ProductId = Annotated[int, Field(ge=1)]
Quantity = Annotated[Decimal, Field(gt=0, max_digits=14, decimal_places=3)]
Rate = Annotated[Decimal, Field(ge=0, max_digits=12, decimal_places=2)]
PaymentMode = Literal["cash", "upi", "card", "bank_transfer", "other"]
DiscountPercent = Annotated[
    Decimal,
    Field(ge=0, le=100, max_digits=5, decimal_places=2)
]


class PurchaseLineInput(BaseModel):
    product_id: ProductId
    purchase_qty: Quantity
    purchase_rate: Rate
    discount_percent: DiscountPercent = Decimal("0")


class SaleLineInput(BaseModel):
    product_id: ProductId
    sale_qty: Quantity
    sale_rate: Rate
    discount_percent: DiscountPercent = Decimal("0")


class PurchaseCreate(BaseModel):
    supplier: str | None = Field(default=None, max_length=255)
    supplier_id: int | None = Field(default=None, ge=1)
    purchase_date: datetime | None = None
    amount_paid: Decimal | None = Field(
        default=None,
        ge=0,
        max_digits=19,
        decimal_places=2
    )
    payment_mode: PaymentMode | None = None
    lines: list[PurchaseLineInput] = Field(default_factory=list)


class SaleCreate(BaseModel):
    customer: str | None = Field(default=None, max_length=255)
    customer_id: int | None = Field(default=None, ge=1)
    sale_date: datetime | None = None
    due_date: datetime | None = None
    amount_received: Decimal | None = Field(
        default=None,
        ge=0,
        max_digits=19,
        decimal_places=2
    )
    payment_mode: PaymentMode | None = None
    lines: list[SaleLineInput] = Field(default_factory=list)


class PurchaseUpdate(BaseModel):
    supplier: str | None = Field(default=None, max_length=255)
    supplier_id: int | None = Field(default=None, ge=1)
    purchase_date: datetime | None = None

    @model_validator(mode="after")
    def require_update_field(self):
        if not self.model_fields_set:
            raise ValueError("Provide at least one purchase field to update")
        return self


class SaleUpdate(BaseModel):
    customer: str | None = Field(default=None, max_length=255)
    customer_id: int | None = Field(default=None, ge=1)
    sale_date: datetime | None = None
    due_date: datetime | None = None

    @model_validator(mode="after")
    def require_update_field(self):
        if not self.model_fields_set:
            raise ValueError("Provide at least one sale field to update")
        return self


class TransactionCancellation(BaseModel):
    reason: str | None = Field(default=None, max_length=255)


class PurchaseLineUpdate(BaseModel):
    product_id: ProductId | None = None
    purchase_qty: Quantity | None = None
    purchase_rate: Rate | None = None
    discount_percent: DiscountPercent | None = None

    @model_validator(mode="after")
    def require_update_field(self):
        if not self.model_fields_set:
            raise ValueError("Provide at least one purchase line field to update")
        return self


class SaleLineUpdate(BaseModel):
    product_id: ProductId | None = None
    sale_qty: Quantity | None = None
    sale_rate: Rate | None = None
    discount_percent: DiscountPercent | None = None

    @model_validator(mode="after")
    def require_update_field(self):
        if not self.model_fields_set:
            raise ValueError("Provide at least one sale line field to update")
        return self


class PurchaseLineResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    product_id: int | None
    product_name: str | None
    purchase_qty: Decimal | None
    purchase_rate: Decimal | None
    discount_percent: Decimal
    tax_rate: Decimal
    discount_amount: Decimal
    tax_amount: Decimal
    purchase_amt: Decimal | None
    cancelled_at: datetime | None
    cancellation_reason: str | None


class SaleLineResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    product_id: int | None
    product_name: str | None
    sale_qty: Decimal | None
    sale_rate: Decimal | None
    discount_percent: Decimal
    tax_rate: Decimal
    discount_amount: Decimal
    tax_amount: Decimal
    sale_amt: Decimal | None
    cancelled_at: datetime | None
    cancellation_reason: str | None


class PurchaseResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    shop_id: int
    supplier: str | None
    supplier_id: int | None
    purchase_date: datetime | None
    total: Decimal | None
    amount_paid: Decimal
    outstanding_amount: Decimal
    cancelled_at: datetime | None
    cancellation_reason: str | None
    children: list[PurchaseLineResponse]


class SaleResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    shop_id: int
    customer: str | None
    customer_id: int | None
    bill_number: str
    sale_date: datetime | None
    due_date: datetime | None
    total: Decimal | None
    amount_received: Decimal
    balance_due: Decimal
    cancelled_at: datetime | None
    cancellation_reason: str | None
    children: list[SaleLineResponse]


class PurchasePageResponse(BaseModel):
    items: list[PurchaseResponse]
    total: int
    offset: int
    limit: int


class SalePageResponse(BaseModel):
    items: list[SaleResponse]
    total: int
    offset: int
    limit: int


class StockItemResponse(BaseModel):
    product_id: int
    product_name: str
    category_id: int | None
    category_name: str | None
    product_code: str | None
    brand: str | None
    barcode: str | None
    unit: str
    is_active: bool
    selling_price: Decimal
    purchase_price: Decimal | None
    opening_stock: Decimal
    minimum_stock_level: Decimal
    total_purchase_qty: Decimal
    total_sale_qty: Decimal
    adjustment_qty: Decimal
    balance_stock: Decimal
    is_low_stock: bool


class StockPageResponse(BaseModel):
    items: list[StockItemResponse]
    total: int
    offset: int
    limit: int
