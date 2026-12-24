from datetime import UTC, datetime
from decimal import Decimal
from uuid import uuid4

from sqlalchemy import func, select
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import Session, selectinload

from app.database.transactions import commit_transaction
from app.models import (
    Customer,
    CustomerPayment,
    CustomerPaymentAllocation,
    Product,
    SaleChild,
    SaleParent
)
from app.services.transaction_common import (
    InactiveProductError,
    InsufficientStockError,
    TransactionHasPaymentsError,
    add_stock_movement,
    audit_event,
    calculate_line_amounts,
    current_stock,
    get_shop_product,
    lock_shop_products,
    ProductNotFoundError,
    recalculate_total,
    validate_all_shop_products,
    validate_shop_product
)


class SaleNotFoundError(Exception):
    pass


class SaleLineNotFoundError(Exception):
    pass


class SaleCancelledError(Exception):
    pass


class CustomerNotFoundError(Exception):
    pass


class SaleAmountExceedsTotalError(Exception):
    pass


class SaleCustomerRequiredError(Exception):
    pass


def _now() -> datetime:
    return datetime.now(UTC).replace(tzinfo=None)


def _ensure_active(sale: SaleParent) -> None:
    if sale.cancelled_at is not None:
        raise SaleCancelledError


def _sale_query(*, shop_id: int, sale_id: int | None = None):
    statement = (
        select(SaleParent)
        .where(SaleParent.shop_id == shop_id)
        .options(
            selectinload(SaleParent.children).selectinload(SaleChild.product),
            selectinload(SaleParent.payments)
        )
    )
    if sale_id is not None:
        statement = statement.where(SaleParent.id == sale_id)
    return statement


def _get_sale(
    db: Session,
    *,
    shop_id: int,
    sale_id: int,
    for_update: bool = False
) -> SaleParent:
    statement = select(SaleParent).where(
        SaleParent.id == sale_id,
        SaleParent.shop_id == shop_id
    )
    if for_update:
        statement = statement.with_for_update()
    sale = db.scalar(statement)
    if sale is None:
        raise SaleNotFoundError
    return sale


def _validate_customer(
    db: Session,
    *,
    shop_id: int,
    customer_id: int | None
) -> Customer | None:
    if customer_id is None:
        return None
    customer = db.scalar(
        select(Customer).where(
            Customer.id == customer_id,
            Customer.shop_id == shop_id,
            Customer.is_active.is_(True)
        )
    )
    if customer is None:
        raise CustomerNotFoundError
    return customer


def _line_values(
    db: Session,
    *,
    shop_id: int,
    values: dict,
    product_id: int | None = None
) -> dict:
    resolved_product_id = (
        values.get("product_id")
        if "product_id" in values
        else product_id
    )
    if resolved_product_id is None:
        raise ProductNotFoundError
    product = get_shop_product(
        db,
        shop_id=shop_id,
        product_id=resolved_product_id,
        require_active=True,
        for_update=True
    )
    quantity = values.get("sale_qty")
    rate = values.get("sale_rate")
    discount_percent = values.get("discount_percent", Decimal("0"))
    amount, discount_amount, tax_amount = calculate_line_amounts(
        quantity,
        rate,
        discount_percent,
        product.gst_rate
    )
    return {
        "product_id": product.id,
        "sale_qty": quantity,
        "sale_rate": rate,
        "discount_percent": discount_percent,
        "tax_rate": product.gst_rate,
        "discount_amount": discount_amount,
        "tax_amount": tax_amount,
        "sale_amt": amount,
        "product_name_snapshot": product.name,
        "unit_snapshot": product.unit
    }


def _audit_line(line: SaleChild) -> dict:
    return {
        "product_id": line.product_id,
        "sale_qty": str(line.sale_qty),
        "sale_rate": str(line.sale_rate),
        "discount_percent": str(line.discount_percent),
        "sale_amt": str(line.sale_amt),
        "cancelled_at": line.cancelled_at.isoformat()
        if line.cancelled_at else None
    }


def _ensure_payment_covered(sale: SaleParent) -> None:
    if sale.amount_received > (sale.total or Decimal("0")):
        raise TransactionHasPaymentsError


def get_sale(
    db: Session,
    *,
    shop_id: int,
    sale_id: int
) -> SaleParent:
    sale = db.scalar(_sale_query(shop_id=shop_id, sale_id=sale_id))
    if sale is None:
        raise SaleNotFoundError
    return sale


def list_sales(
    db: Session,
    *,
    shop_id: int,
    offset: int,
    limit: int
) -> tuple[list[SaleParent], int]:
    total = db.scalar(
        select(func.count()).select_from(SaleParent).where(
            SaleParent.shop_id == shop_id
        )
    ) or 0
    items = list(
        db.scalars(
            _sale_query(shop_id=shop_id)
            .order_by(SaleParent.id.desc())
            .offset(offset)
            .limit(limit)
        )
    )
    return items, total


def create_sale(
    db: Session,
    *,
    shop_id: int,
    customer: str | None,
    sale_date: datetime | None,
    lines: list[dict],
    customer_id: int | None = None,
    due_date: datetime | None = None,
    amount_received: Decimal | None = None,
    payment_mode: str | None = None,
    actor_user_id: int | None = None
) -> SaleParent:
    validate_all_shop_products(
        db,
        shop_id=shop_id,
        product_ids=[line["product_id"] for line in lines],
        require_active=True
    )
    linked_customer = _validate_customer(
        db,
        shop_id=shop_id,
        customer_id=customer_id
    )
    lock_shop_products(
        db,
        shop_id=shop_id,
        product_ids=[line["product_id"] for line in lines]
    )
    requested: dict[int, Decimal] = {}
    for line in lines:
        requested[line["product_id"]] = (
            requested.get(line["product_id"], Decimal("0"))
            + line["sale_qty"]
        )
    for product_id, quantity in requested.items():
        if current_stock(db, shop_id=shop_id, product_id=product_id) < quantity:
            raise InsufficientStockError

    sale = SaleParent(
        shop_id=shop_id,
        customer=customer or (linked_customer.name if linked_customer else None),
        customer_id=customer_id,
        bill_number=f"DM-{uuid4().hex[:16].upper()}",
        sale_date=sale_date or (_now() if lines else None),
        due_date=due_date
    )
    db.add(sale)
    try:
        db.flush()
        for values in lines:
            data = _line_values(db, shop_id=shop_id, values=values)
            sale.children.append(SaleChild(shop_id=shop_id, **data))
            add_stock_movement(
                db,
                shop_id=shop_id,
                product_id=data["product_id"],
                quantity_delta=-data["sale_qty"],
                movement_type="sale",
                reference_type="sale",
                reference_id=sale.id,
                actor_user_id=actor_user_id
            )
        db.flush()
        recalculate_total(
            db,
            parent=sale,
            child_model=SaleChild,
            parent_id_column=SaleChild.sale_id,
            amount_column=SaleChild.sale_amt
        )
        received = amount_received
        if received is None and customer_id is None and lines:
            received = sale.total or Decimal("0")
        if received is not None:
            if received > (sale.total or Decimal("0")):
                raise SaleAmountExceedsTotalError
            if received < (sale.total or Decimal("0")) and customer_id is None:
                raise SaleCustomerRequiredError
            if received > 0:
                payment = CustomerPayment(
                    shop_id=shop_id,
                    customer_id=customer_id,
                    sale_id=sale.id,
                    amount=received,
                    payment_date=_now(),
                    payment_mode=payment_mode or "cash",
                    recorded_by_user_id=actor_user_id
                )
                db.add(payment)
                db.flush()
                if customer_id is not None:
                    db.add(CustomerPaymentAllocation(
                        shop_id=shop_id,
                        payment_id=payment.id,
                        sale_id=sale.id,
                        amount=received
                    ))
        if actor_user_id is not None:
            audit_event(
                db,
                shop_id=shop_id,
                transaction_type="sale",
                transaction_id=sale.id,
                actor_user_id=actor_user_id,
                event_type="created",
                after_data={
                    "bill_number": sale.bill_number,
                    "customer_id": customer_id,
                    "sale_date": sale.sale_date.isoformat()
                    if sale.sale_date else None,
                    "due_date": sale.due_date.isoformat()
                    if sale.due_date else None,
                    "total": str(sale.total),
                    "amount_received": str(received or Decimal("0"))
                }
            )
        commit_transaction(db)
    except SQLAlchemyError:
        db.rollback()
        raise
    except (SaleAmountExceedsTotalError, SaleCustomerRequiredError):
        db.rollback()
        raise
    return get_sale(db, shop_id=shop_id, sale_id=sale.id)


def update_sale(
    db: Session,
    *,
    shop_id: int,
    sale_id: int,
    values: dict[str, object],
    actor_user_id: int | None = None
) -> SaleParent:
    sale = _get_sale(db, shop_id=shop_id, sale_id=sale_id, for_update=True)
    _ensure_active(sale)
    if "customer_id" in values:
        customer = _validate_customer(
            db,
            shop_id=shop_id,
            customer_id=values["customer_id"]
        )
        if sale.amount_received and values["customer_id"] != sale.customer_id:
            raise TransactionHasPaymentsError
        if customer is not None and not values.get("customer"):
            values["customer"] = customer.name
    before = {
        field: getattr(sale, field).isoformat()
        if isinstance(getattr(sale, field), datetime)
        else getattr(sale, field)
        for field in values
    }
    for field, value in values.items():
        setattr(sale, field, value)
    if actor_user_id is not None:
        audit_event(
            db,
            shop_id=shop_id,
            transaction_type="sale",
            transaction_id=sale.id,
            actor_user_id=actor_user_id,
            event_type="header_updated",
            before_data=before,
            after_data={
                field: getattr(sale, field).isoformat()
                if isinstance(getattr(sale, field), datetime)
                else getattr(sale, field)
                for field in values
            }
        )
    commit_transaction(db)
    return get_sale(db, shop_id=shop_id, sale_id=sale_id)


def add_sale_line(
    db: Session,
    *,
    shop_id: int,
    sale_id: int,
    values: dict,
    actor_user_id: int | None = None
) -> SaleParent:
    sale = _get_sale(db, shop_id=shop_id, sale_id=sale_id, for_update=True)
    _ensure_active(sale)
    product_id = values["product_id"]
    validate_shop_product(
        db,
        shop_id=shop_id,
        product_id=product_id,
        require_active=True,
        for_update=True
    )
    requested_qty = values["sale_qty"]
    if current_stock(db, shop_id=shop_id, product_id=product_id) < requested_qty:
        raise InsufficientStockError
    try:
        data = _line_values(db, shop_id=shop_id, values=values)
        line = SaleChild(shop_id=shop_id, **data)
        sale.children.append(line)
        db.flush()
        add_stock_movement(
            db,
            shop_id=shop_id,
            product_id=data["product_id"],
            quantity_delta=-data["sale_qty"],
            movement_type="sale",
            reference_type="sale_line",
            reference_id=line.id,
            actor_user_id=actor_user_id
        )
        recalculate_total(
            db,
            parent=sale,
            child_model=SaleChild,
            parent_id_column=SaleChild.sale_id,
            amount_column=SaleChild.sale_amt
        )
        _ensure_payment_covered(sale)
        if actor_user_id is not None:
            audit_event(
                db,
                shop_id=shop_id,
                transaction_type="sale",
                transaction_id=sale_id,
                line_id=line.id,
                actor_user_id=actor_user_id,
                event_type="line_added",
                after_data=_audit_line(line)
            )
        commit_transaction(db)
    except SQLAlchemyError:
        db.rollback()
        raise
    except TransactionHasPaymentsError:
        db.rollback()
        raise
    return get_sale(db, shop_id=shop_id, sale_id=sale_id)


def update_sale_line(
    db: Session,
    *,
    shop_id: int,
    sale_id: int,
    line_id: int,
    values: dict[str, object],
    actor_user_id: int | None = None
) -> SaleParent:
    sale = _get_sale(db, shop_id=shop_id, sale_id=sale_id, for_update=True)
    _ensure_active(sale)
    line = db.scalar(
        select(SaleChild).where(
            SaleChild.id == line_id,
            SaleChild.sale_id == sale_id,
            SaleChild.shop_id == shop_id,
            SaleChild.cancelled_at.is_(None)
        ).with_for_update()
    )
    if line is None:
        raise SaleLineNotFoundError
    before = _audit_line(line)
    old_product_id = line.product_id
    old_quantity = line.sale_qty or Decimal("0")
    merged_values = {
        "product_id": line.product_id,
        "sale_qty": line.sale_qty,
        "sale_rate": line.sale_rate,
        "discount_percent": line.discount_percent
    }
    merged_values.update(values)
    data = _line_values(
        db,
        shop_id=shop_id,
        values=merged_values,
        product_id=old_product_id
    )
    lock_shop_products(
        db,
        shop_id=shop_id,
        product_ids=[
            product_id
            for product_id in (old_product_id, data["product_id"])
            if product_id is not None
        ]
    )
    if data["product_id"] == old_product_id:
        available = current_stock(
            db,
            shop_id=shop_id,
            product_id=data["product_id"]
        ) + old_quantity
        if available < (data["sale_qty"] or Decimal("0")):
            raise InsufficientStockError
    elif current_stock(
        db,
        shop_id=shop_id,
        product_id=data["product_id"]
    ) < (data["sale_qty"] or Decimal("0")):
        raise InsufficientStockError
    for field, value in data.items():
        setattr(line, field, value)
    db.flush()
    if old_product_id != line.product_id:
        add_stock_movement(
            db,
            shop_id=shop_id,
            product_id=old_product_id,
            quantity_delta=old_quantity,
            movement_type="sale_correction",
            reference_type="sale_line",
            reference_id=line.id,
            actor_user_id=actor_user_id,
            reason="Product corrected"
        )
        add_stock_movement(
            db,
            shop_id=shop_id,
            product_id=line.product_id,
            quantity_delta=-(line.sale_qty or Decimal("0")),
            movement_type="sale_correction",
            reference_type="sale_line",
            reference_id=line.id,
            actor_user_id=actor_user_id,
            reason="Product corrected"
        )
    else:
        add_stock_movement(
            db,
            shop_id=shop_id,
            product_id=line.product_id,
            quantity_delta=old_quantity - (line.sale_qty or Decimal("0")),
            movement_type="sale_correction",
            reference_type="sale_line",
            reference_id=line.id,
            actor_user_id=actor_user_id,
            reason="Quantity corrected"
        )
    recalculate_total(
        db,
        parent=sale,
        child_model=SaleChild,
        parent_id_column=SaleChild.sale_id,
        amount_column=SaleChild.sale_amt
    )
    try:
        _ensure_payment_covered(sale)
        if actor_user_id is not None:
            audit_event(
                db,
                shop_id=shop_id,
                transaction_type="sale",
                transaction_id=sale_id,
                line_id=line.id,
                actor_user_id=actor_user_id,
                event_type="line_updated",
                before_data=before,
                after_data=_audit_line(line)
            )
        commit_transaction(db)
    except (SQLAlchemyError, TransactionHasPaymentsError):
        db.rollback()
        raise
    return get_sale(db, shop_id=shop_id, sale_id=sale_id)


def delete_sale_line(
    db: Session,
    *,
    shop_id: int,
    sale_id: int,
    line_id: int,
    actor_user_id: int | None = None,
    reason: str | None = None
) -> SaleParent:
    sale = _get_sale(db, shop_id=shop_id, sale_id=sale_id, for_update=True)
    _ensure_active(sale)
    line = db.scalar(
        select(SaleChild).where(
            SaleChild.id == line_id,
            SaleChild.sale_id == sale_id,
            SaleChild.shop_id == shop_id,
            SaleChild.cancelled_at.is_(None)
        ).with_for_update()
    )
    if line is None:
        raise SaleLineNotFoundError
    before = _audit_line(line)
    line.cancelled_at = _now()
    line.cancelled_by_user_id = actor_user_id
    line.cancellation_reason = reason or "Line removed by user"
    add_stock_movement(
        db,
        shop_id=shop_id,
        product_id=line.product_id,
        quantity_delta=line.sale_qty or Decimal("0"),
        movement_type="sale_correction",
        reference_type="sale_line",
        reference_id=line.id,
        actor_user_id=actor_user_id,
        reason=line.cancellation_reason
    )
    recalculate_total(
        db,
        parent=sale,
        child_model=SaleChild,
        parent_id_column=SaleChild.sale_id,
        amount_column=SaleChild.sale_amt
    )
    try:
        _ensure_payment_covered(sale)
        if actor_user_id is not None:
            audit_event(
                db,
                shop_id=shop_id,
                transaction_type="sale",
                transaction_id=sale_id,
                line_id=line.id,
                actor_user_id=actor_user_id,
                event_type="line_voided",
                before_data=before,
                after_data=_audit_line(line),
                reason=line.cancellation_reason
            )
        commit_transaction(db)
    except (SQLAlchemyError, TransactionHasPaymentsError):
        db.rollback()
        raise
    return get_sale(db, shop_id=shop_id, sale_id=sale_id)


def cancel_sale(
    db: Session,
    *,
    shop_id: int,
    sale_id: int,
    cancelled_by_user_id: int,
    reason: str | None
) -> SaleParent:
    sale = _get_sale(db, shop_id=shop_id, sale_id=sale_id, for_update=True)
    _ensure_active(sale)
    if sale.amount_received > 0:
        raise TransactionHasPaymentsError
    lines = list(db.scalars(
        select(SaleChild).where(
            SaleChild.sale_id == sale_id,
            SaleChild.shop_id == shop_id,
            SaleChild.cancelled_at.is_(None)
        ).with_for_update()
    ))
    sale.cancelled_at = _now()
    sale.cancelled_by_user_id = cancelled_by_user_id
    sale.cancellation_reason = reason
    for line in lines:
        add_stock_movement(
            db,
            shop_id=shop_id,
            product_id=line.product_id,
            quantity_delta=line.sale_qty or Decimal("0"),
            movement_type="sale_cancellation",
            reference_type="sale",
            reference_id=sale_id,
            actor_user_id=cancelled_by_user_id,
            reason=reason or "Sale cancelled"
        )
    audit_event(
        db,
        shop_id=shop_id,
        transaction_type="sale",
        transaction_id=sale_id,
        actor_user_id=cancelled_by_user_id,
        event_type="cancelled",
        reason=reason
    )
    try:
        commit_transaction(db)
    except SQLAlchemyError:
        db.rollback()
        raise
    return get_sale(db, shop_id=shop_id, sale_id=sale_id)
