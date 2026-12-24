from datetime import datetime
from decimal import Decimal
from typing import Annotated

from pydantic import (
    BaseModel,
    ConfigDict,
    Field,
    StringConstraints,
    field_validator,
    model_validator
)

ProductName = Annotated[
    str,
    StringConstraints(strip_whitespace=True, min_length=1, max_length=150)
]
ProductUnit = Annotated[
    str,
    StringConstraints(strip_whitespace=True, min_length=1, max_length=30)
]
ProductPrice = Annotated[
    Decimal,
    Field(ge=0, max_digits=12, decimal_places=2)
]


class ProductCreate(BaseModel):
    name: ProductName
    product_code: str | None = Field(default=None, max_length=64)
    brand: str | None = Field(default=None, max_length=100)
    category_id: int | None = Field(default=None, ge=1)
    barcode: str | None = Field(default=None, max_length=100)
    mrp: ProductPrice | None = None
    minimum_stock_level: Decimal = Field(
        default=Decimal("0"),
        ge=0,
        max_digits=14,
        decimal_places=3
    )
    opening_stock: Decimal = Field(
        default=Decimal("0"),
        ge=0,
        max_digits=14,
        decimal_places=3
    )
    gst_rate: Decimal = Field(
        default=Decimal("0"),
        ge=0,
        le=100,
        max_digits=5,
        decimal_places=2
    )
    image_url: str | None = Field(default=None, max_length=2048)
    selling_price: ProductPrice
    purchase_price: ProductPrice | None = None
    unit: ProductUnit

    @field_validator("barcode", mode="before")
    @classmethod
    def normalize_barcode(cls, value: str | None) -> str | None:
        if value is None:
            return None
        if isinstance(value, str):
            return value.strip() or None
        return value


class ProductUpdate(BaseModel):
    name: ProductName | None = None
    product_code: str | None = Field(default=None, max_length=64)
    brand: str | None = Field(default=None, max_length=100)
    category_id: int | None = Field(default=None, ge=1)
    barcode: str | None = Field(default=None, max_length=100)
    mrp: ProductPrice | None = None
    minimum_stock_level: Decimal | None = Field(
        default=None,
        ge=0,
        max_digits=14,
        decimal_places=3
    )
    gst_rate: Decimal | None = Field(
        default=None,
        ge=0,
        le=100,
        max_digits=5,
        decimal_places=2
    )
    image_url: str | None = Field(default=None, max_length=2048)
    selling_price: ProductPrice | None = None
    purchase_price: ProductPrice | None = None
    unit: ProductUnit | None = None
    is_active: bool | None = None

    @field_validator("barcode", mode="before")
    @classmethod
    def normalize_barcode(cls, value: str | None) -> str | None:
        if value is None:
            return None
        if isinstance(value, str):
            return value.strip() or None
        return value

    @model_validator(mode="after")
    def validate_patch(self):
        if not self.model_fields_set:
            raise ValueError("Provide at least one product field to update")
        for field in ("name", "selling_price", "unit", "is_active"):
            if field in self.model_fields_set and getattr(self, field) is None:
                raise ValueError(f"{field} cannot be null")
        return self


class ProductResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    shop_id: int
    category_id: int | None
    name: str
    product_code: str
    brand: str | None
    barcode: str | None
    mrp: Decimal | None
    minimum_stock_level: Decimal
    opening_stock: Decimal
    gst_rate: Decimal
    image_url: str | None
    selling_price: Decimal
    purchase_price: Decimal | None
    unit: str
    is_active: bool
    created_at: datetime
    updated_at: datetime


class ProductListResponse(BaseModel):
    items: list[ProductResponse]
    total: int
    offset: int
    limit: int
