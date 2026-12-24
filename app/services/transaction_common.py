from decimal import Decimal, ROUND_HALF_UP
from typing import Any

from sqlalchemy import func, select
from sqlalchemy.orm import InstrumentedAttribute, Session

from app.models import (
    Product,
    PurchaseChild,
    PurchaseParent,
    SaleChild,
    SaleParent,
    StockMovement,
    TransactionAuditEvent
)

TransactionParent = PurchaseParent | SaleParent
TransactionChildModel = type[PurchaseChild] | type[SaleChild]


class ProductNotFoundError(Exception):
    pass


class InactiveProductError(Exception):
    pass


class InsufficientStockError(Exception):
    pass


class TransactionHasPaymentsError(Exception):
    pass


def calculate_line_amounts(
    quantity: Decimal | None,
    rate: Decimal | None,
    discount_percent: Decimal = Decimal("0"),
    tax_rate: Decimal = Decimal("0")
) -> tuple[Decimal | None, Decimal, Decimal]:
    if quantity is None or rate is None:
        return None, Decimal("0.00"), Decimal("0.00")
    gross = (quantity * rate).quantize(
        Decimal("0.01"),
        rounding=ROUND_HALF_UP
    )
    discount = (gross * discount_percent / Decimal("100")).quantize(
        Decimal("0.01"),
        rounding=ROUND_HALF_UP
    )
    taxable = gross - discount
    tax = (taxable * tax_rate / Decimal("100")).quantize(
        Decimal("0.01"),
        rounding=ROUND_HALF_UP
    )
    amount = (taxable + tax).quantize(Decimal("0.0001"))
    return amount, discount, tax


def line_amount(
    quantity: Decimal | None,
    rate: Decimal | None,
    discount_percent: Decimal = Decimal("0"),
    tax_rate: Decimal = Decimal("0")
) -> Decimal | None:
    return calculate_line_amounts(
        quantity,
        rate,
        discount_percent,
        tax_rate
    )[0]


def validate_shop_product(
    db: Session,
    *,
    shop_id: int,
    product_id: int | None,
    require_active: bool = False,
    for_update: bool = False
) -> None:
    if product_id is not None:
        get_shop_product(
            db,
            shop_id=shop_id,
            product_id=product_id,
            require_active=require_active,
            for_update=for_update
        )


def get_shop_product(
    db: Session,
    *,
    shop_id: int,
    product_id: int,
    require_active: bool = False,
    for_update: bool = False
) -> Product:
    statement = select(Product).where(
            Product.id == product_id,
            Product.shop_id == shop_id
        )
    if for_update:
        statement = statement.with_for_update()
    product = db.scalar(statement)
    if product is None:
        raise ProductNotFoundError
    if require_active and not product.is_active:
        raise InactiveProductError
    return product


def lock_shop_products(
    db: Session,
    *,
    shop_id: int,
    product_ids: list[int]
) -> None:
    ids = sorted(set(product_ids))
    if ids:
        list(db.scalars(
            select(Product.id)
            .where(Product.shop_id == shop_id, Product.id.in_(ids))
            .order_by(Product.id)
            .with_for_update()
        ))


def current_stock(
    db: Session,
    *,
    shop_id: int,
    product_id: int
) -> Decimal:
    value = db.scalar(
        select(func.coalesce(func.sum(StockMovement.quantity_delta), 0))
        .where(
            StockMovement.shop_id == shop_id,
            StockMovement.product_id == product_id
        )
    )
    return Decimal(value or 0)


def add_stock_movement(
    db: Session,
    *,
    shop_id: int,
    product_id: int,
    quantity_delta: Decimal,
    movement_type: str,
    reference_type: str | None,
    reference_id: int | None,
    actor_user_id: int | None,
    reason: str | None = None
) -> None:
    if quantity_delta == 0:
        return
    db.add(StockMovement(
        shop_id=shop_id,
        product_id=product_id,
        quantity_delta=quantity_delta,
        movement_type=movement_type,
        reference_type=reference_type,
        reference_id=reference_id,
        created_by_user_id=actor_user_id,
        reason=reason
    ))


def audit_event(
    db: Session,
    *,
    shop_id: int,
    transaction_type: str,
    transaction_id: int,
    actor_user_id: int,
    event_type: str,
    line_id: int | None = None,
    before_data: dict | None = None,
    after_data: dict | None = None,
    reason: str | None = None
) -> None:
    db.add(TransactionAuditEvent(
        shop_id=shop_id,
        transaction_type=transaction_type,
        transaction_id=transaction_id,
        line_id=line_id,
        event_type=event_type,
        actor_user_id=actor_user_id,
        before_data=before_data,
        after_data=after_data,
        reason=reason
    ))


def recalculate_total(
    db: Session,
    *,
    parent: TransactionParent,
    child_model: TransactionChildModel,
    parent_id_column: InstrumentedAttribute[Any],
    amount_column: InstrumentedAttribute[Any]
) -> None:
    parent.total = db.scalar(
        select(func.sum(amount_column)).where(
            parent_id_column == parent.id,
            child_model.shop_id == parent.shop_id,
            child_model.cancelled_at.is_(None)
        )
    )


def validate_all_shop_products(
    db: Session,
    *,
    shop_id: int,
    product_ids: list[int | None],
    require_active: bool = False
) -> None:
    requested_ids = {
        product_id for product_id in product_ids if product_id is not None
    }
    if not requested_ids:
        return
    products = list(db.scalars(
        select(Product).where(
            Product.shop_id == shop_id,
            Product.id.in_(requested_ids)
        )
    ))
    available_ids = {product.id for product in products}
    if requested_ids - available_ids:
        raise ProductNotFoundError
    if require_active and any(not product.is_active for product in products):
        raise InactiveProductError
