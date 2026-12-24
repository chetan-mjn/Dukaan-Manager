from datetime import date, datetime
from decimal import Decimal
from typing import Annotated, Any, Literal

from pydantic import (
    BaseModel,
    ConfigDict,
    EmailStr,
    Field,
    StringConstraints,
    model_validator
)
NonnegativeMoney = Annotated[
    Decimal,
    Field(ge=0, max_digits=19, decimal_places=2)
]
PositiveMoney = Annotated[
    Decimal,
    Field(gt=0, max_digits=19, decimal_places=2)
]
Quantity = Annotated[
    Decimal,
    Field(gt=0, max_digits=14, decimal_places=3)
]
Phone = Annotated[
    str,
    StringConstraints(strip_whitespace=True, min_length=7, max_length=30)
]
PaymentMode = Literal["cash", "upi", "card", "bank_transfer", "other"]


class CustomerCreate(BaseModel):
    name: str = Field(min_length=1, max_length=150)
    mobile_number: str | None = Field(default=None, max_length=30)
    address: str | None = Field(default=None, max_length=500)
    customer_type: Literal["retail", "wholesale"] = "retail"
    gstin: str | None = Field(default=None, min_length=15, max_length=15)
    credit_limit: NonnegativeMoney | None = None
    opening_balance: NonnegativeMoney = Decimal("0")
    remarks: str | None = Field(default=None, max_length=1000)

    @model_validator(mode="after")
    def normalize_fields(self):
        self.name = self.name.strip()
        if not self.name:
            raise ValueError("Customer name must not be blank")
        if self.mobile_number is not None:
            self.mobile_number = self.mobile_number.strip() or None
        if self.gstin is not None:
            self.gstin = self.gstin.strip().upper() or None
        return self


class CustomerUpdate(BaseModel):
    name: str | None = Field(default=None, min_length=1, max_length=150)
    mobile_number: str | None = Field(default=None, max_length=30)
    address: str | None = Field(default=None, max_length=500)
    customer_type: Literal["retail", "wholesale"] | None = None
    gstin: str | None = Field(default=None, min_length=15, max_length=15)
    credit_limit: NonnegativeMoney | None = None
    remarks: str | None = Field(default=None, max_length=1000)
    is_active: bool | None = None

    @model_validator(mode="after")
    def normalize_fields(self):
        if not self.model_fields_set:
            raise ValueError("Provide at least one customer field to update")
        if self.name is not None:
            self.name = self.name.strip()
            if not self.name:
                raise ValueError("Customer name must not be blank")
        if self.mobile_number is not None:
            self.mobile_number = self.mobile_number.strip() or None
        if self.gstin is not None:
            self.gstin = self.gstin.strip().upper() or None
        return self


class CustomerResponse(BaseModel):
    id: int
    shop_id: int
    name: str
    mobile_number: str | None
    address: str | None
    customer_type: str
    gstin: str | None
    credit_limit: Decimal | None
    opening_balance: Decimal
    remarks: str | None
    is_active: bool
    outstanding_balance: Decimal
    overdue_balance: Decimal
    credit_limit_utilization: Decimal | None
    is_over_credit_limit: bool
    last_transaction_date: datetime | None
    created_at: datetime
    updated_at: datetime


class CustomerPageResponse(BaseModel):
    items: list[CustomerResponse]
    total: int
    offset: int
    limit: int


class SupplierCreate(BaseModel):
    name: str = Field(min_length=1, max_length=150)
    contact_person: str | None = Field(default=None, max_length=150)
    mobile_number: str | None = Field(default=None, max_length=30)
    address: str | None = Field(default=None, max_length=500)
    gstin: str | None = Field(default=None, min_length=15, max_length=15)
    opening_balance: NonnegativeMoney = Decimal("0")
    remarks: str | None = Field(default=None, max_length=1000)

    @model_validator(mode="after")
    def normalize_fields(self):
        self.name = self.name.strip()
        if not self.name:
            raise ValueError("Supplier name must not be blank")
        if self.mobile_number is not None:
            self.mobile_number = self.mobile_number.strip() or None
        if self.gstin is not None:
            self.gstin = self.gstin.strip().upper() or None
        return self


class SupplierUpdate(BaseModel):
    name: str | None = Field(default=None, min_length=1, max_length=150)
    contact_person: str | None = Field(default=None, max_length=150)
    mobile_number: str | None = Field(default=None, max_length=30)
    address: str | None = Field(default=None, max_length=500)
    gstin: str | None = Field(default=None, min_length=15, max_length=15)
    remarks: str | None = Field(default=None, max_length=1000)
    is_active: bool | None = None

    @model_validator(mode="after")
    def normalize_fields(self):
        if not self.model_fields_set:
            raise ValueError("Provide at least one supplier field to update")
        if self.name is not None:
            self.name = self.name.strip()
            if not self.name:
                raise ValueError("Supplier name must not be blank")
        if self.mobile_number is not None:
            self.mobile_number = self.mobile_number.strip() or None
        if self.gstin is not None:
            self.gstin = self.gstin.strip().upper() or None
        return self


class SupplierResponse(BaseModel):
    id: int
    shop_id: int
    name: str
    contact_person: str | None
    mobile_number: str | None
    address: str | None
    gstin: str | None
    opening_balance: Decimal
    remarks: str | None
    is_active: bool
    outstanding_balance: Decimal
    created_at: datetime
    updated_at: datetime


class SupplierPageResponse(BaseModel):
    items: list[SupplierResponse]
    total: int
    offset: int
    limit: int


class PaymentCreate(BaseModel):
    amount: PositiveMoney
    payment_mode: PaymentMode
    payment_date: datetime | None = None
    reference: str | None = Field(default=None, max_length=100)
    remarks: str | None = Field(default=None, max_length=1000)
    sale_id: int | None = Field(default=None, ge=1)


class SupplierPaymentCreate(PaymentCreate):
    purchase_id: int | None = Field(default=None, ge=1)


class PaymentResponse(BaseModel):
    id: int
    shop_id: int
    customer_id: int | None
    sale_id: int | None
    amount: Decimal
    payment_date: datetime
    payment_mode: str
    reference: str | None
    remarks: str | None


class SupplierPaymentResponse(BaseModel):
    id: int
    shop_id: int
    supplier_id: int
    purchase_id: int | None
    amount: Decimal
    payment_date: datetime
    payment_mode: str
    reference: str | None
    remarks: str | None


class StockAdjustmentCreate(BaseModel):
    quantity_delta: Decimal = Field(
        max_digits=14,
        decimal_places=3
    )
    reason: str = Field(min_length=3, max_length=255)

    @model_validator(mode="after")
    def normalize_reason(self):
        if self.quantity_delta == 0:
            raise ValueError("Stock adjustment must not be zero")
        self.reason = self.reason.strip()
        if len(self.reason) < 3:
            raise ValueError("A meaningful adjustment reason is required")
        return self


class StockMovementResponse(BaseModel):
    id: int
    shop_id: int
    product_id: int
    product_name: str
    quantity_delta: Decimal
    movement_type: str
    reference_type: str | None
    reference_id: int | None
    reason: str | None
    created_by_user_id: int | None
    created_at: datetime


class StockMovementPageResponse(BaseModel):
    items: list[StockMovementResponse]
    total: int
    offset: int
    limit: int


class ShopProfileUpdate(BaseModel):
    name: str | None = Field(default=None, min_length=1, max_length=150)
    owner_name: str | None = Field(default=None, min_length=1, max_length=100)
    phone: Phone | None = None
    address: str | None = Field(default=None, max_length=500)
    business_category: str | None = Field(default=None, max_length=100)
    gstin: str | None = Field(default=None, min_length=15, max_length=15)

    @model_validator(mode="after")
    def validate_update(self):
        if not self.model_fields_set:
            raise ValueError("Provide at least one shop profile field")
        for field in ("name", "owner_name", "phone", "gstin"):
            value = getattr(self, field)
            if value is not None and not value.strip():
                raise ValueError(f"{field} must not be blank")
        if self.gstin is not None:
            self.gstin = self.gstin.strip().upper()
        return self


class ShopProfileResponse(BaseModel):
    id: int
    name: str
    phone: str | None
    address: str | None
    business_category: str | None
    gstin: str | None
    owner_name: str
    owner_email: EmailStr | None
    created_at: datetime


class DashboardResponse(BaseModel):
    sales_today: Decimal
    purchases_today: Decimal
    customer_outstanding: Decimal
    product_count: int
    low_stock_count: int
    payments_collected_today: Decimal


class DateRangeReport(BaseModel):
    start_date: date
    end_date: date
    items: list[dict[str, Any]]
    total: Decimal | None = None
