from datetime import UTC, datetime
from decimal import Decimal

from sqlalchemy import func, select
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import Session, selectinload

from app.database.transactions import commit_transaction
from app.models import (
    PurchaseChild,
    PurchaseParent,
    Supplier,
    SupplierPayment
)
from app.services.accounts import AccountNotFoundError
from app.services.transaction_common import (
    InsufficientStockError,
    TransactionHasPaymentsError,
    add_stock_movement,
    audit_event,
    calculate_line_amounts,
    current_stock,
    get_shop_product,
    lock_shop_products,
    recalculate_total,
    validate_all_shop_products,
    validate_shop_product
)


class PurchaseNotFoundError(Exception):
    pass


class PurchaseLineNotFoundError(Exception):
    pass


class PurchaseCancelledError(Exception):
    pass


class PurchaseSupplierNotFoundError(Exception):
    pass


def _now() -> datetime:
    return datetime.now(UTC).replace(tzinfo=None)


def _ensure_active(purchase: PurchaseParent) -> None:
    if purchase.cancelled_at is not None:
        raise PurchaseCancelledError


def _purchase_query(*, shop_id: int, purchase_id: int | None = None):
    statement = (
        select(PurchaseParent)
        .where(PurchaseParent.shop_id == shop_id)
        .options(
            selectinload(PurchaseParent.children).selectinload(
                PurchaseChild.product
            ),
            selectinload(PurchaseParent.payments)
        )
    )
    if purchase_id is not None:
        statement = statement.where(PurchaseParent.id == purchase_id)
    return statement


def _get_purchase(
    db: Session,
    *,
    shop_id: int,
    purchase_id: int,
    for_update: bool = False
) -> PurchaseParent:
    statement = select(PurchaseParent).where(
        PurchaseParent.id == purchase_id,
        PurchaseParent.shop_id == shop_id
    )
    if for_update:
        statement = statement.with_for_update()
    purchase = db.scalar(statement)
    if purchase is None:
        raise PurchaseNotFoundError
    return purchase


def _validate_supplier(
    db: Session,
    *,
    shop_id: int,
    supplier_id: int | None
) -> Supplier | None:
    if supplier_id is None:
        return None
    supplier = db.scalar(
        select(Supplier).where(
            Supplier.id == supplier_id,
            Supplier.shop_id == shop_id,
            Supplier.is_active.is_(True)
        )
    )
    if supplier is None:
        raise PurchaseSupplierNotFoundError
    return supplier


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
        product_id=resolved_product_id
    )
    quantity = values.get("purchase_qty")
    rate = values.get("purchase_rate")
    discount_percent = values.get("discount_percent", Decimal("0"))
    amount, discount_amount, tax_amount = calculate_line_amounts(
        quantity,
        rate,
        discount_percent,
        product.gst_rate
    )
    return {
        "product_id": product.id,
        "purchase_qty": quantity,
        "purchase_rate": rate,
        "discount_percent": discount_percent,
        "tax_rate": product.gst_rate,
        "discount_amount": discount_amount,
        "tax_amount": tax_amount,
        "purchase_amt": amount,
        "product_name_snapshot": product.name,
        "unit_snapshot": product.unit
    }


def _audit_line(line: PurchaseChild) -> dict:
    return {
        "product_id": line.product_id,
        "purchase_qty": str(line.purchase_qty),
        "purchase_rate": str(line.purchase_rate),
        "discount_percent": str(line.discount_percent),
        "purchase_amt": str(line.purchase_amt),
        "cancelled_at": line.cancelled_at.isoformat()
        if line.cancelled_at else None
    }


def _ensure_payment_covered(purchase: PurchaseParent) -> None:
    if purchase.amount_paid > (purchase.total or Decimal("0")):
        raise TransactionHasPaymentsError


def get_purchase(
    db: Session,
    *,
    shop_id: int,
    purchase_id: int
) -> PurchaseParent:
    purchase = db.scalar(
        _purchase_query(shop_id=shop_id, purchase_id=purchase_id)
    )
    if purchase is None:
        raise PurchaseNotFoundError
    return purchase


def list_purchases(
    db: Session,
    *,
    shop_id: int,
    offset: int,
    limit: int
) -> tuple[list[PurchaseParent], int]:
    total = db.scalar(
        select(func.count()).select_from(PurchaseParent).where(
            PurchaseParent.shop_id == shop_id
        )
    ) or 0
    items = list(
        db.scalars(
            _purchase_query(shop_id=shop_id)
            .order_by(PurchaseParent.id.desc())
            .offset(offset)
            .limit(limit)
        )
    )
    return items, total


def create_purchase(
    db: Session,
    *,
    shop_id: int,
    supplier: str | None,
    purchase_date: datetime | None,
    lines: list[dict],
    supplier_id: int | None = None,
    amount_paid: Decimal | None = None,
    payment_mode: str | None = None,
    actor_user_id: int | None = None
) -> PurchaseParent:
    validate_all_shop_products(
        db,
        shop_id=shop_id,
        product_ids=[line["product_id"] for line in lines]
    )
    linked_supplier = _validate_supplier(
        db,
        shop_id=shop_id,
        supplier_id=supplier_id
    )
    if amount_paid and linked_supplier is None:
        raise PurchaseSupplierNotFoundError
    purchase = PurchaseParent(
        shop_id=shop_id,
        supplier=supplier or (linked_supplier.name if linked_supplier else None),
        supplier_id=supplier_id,
        purchase_date=purchase_date or (_now() if lines else None)
    )
    db.add(purchase)
    try:
        db.flush()
        for values in lines:
            data = _line_values(db, shop_id=shop_id, values=values)
            purchase.children.append(PurchaseChild(
                shop_id=shop_id,
                **data
            ))
            add_stock_movement(
                db,
                shop_id=shop_id,
                product_id=data["product_id"],
                quantity_delta=data["purchase_qty"],
                movement_type="purchase",
                reference_type="purchase",
                reference_id=purchase.id,
                actor_user_id=actor_user_id
            )
        db.flush()
        recalculate_total(
            db,
            parent=purchase,
            child_model=PurchaseChild,
            parent_id_column=PurchaseChild.purchase_id,
            amount_column=PurchaseChild.purchase_amt
        )
        amount_paid = amount_paid or Decimal("0")
        if amount_paid > (purchase.total or Decimal("0")):
            raise TransactionHasPaymentsError
        if amount_paid > 0 and linked_supplier is not None:
            payment = SupplierPayment(
                shop_id=shop_id,
                supplier_id=linked_supplier.id,
                purchase_id=purchase.id,
                amount=amount_paid,
                payment_date=_now(),
                payment_mode=payment_mode or "cash",
                recorded_by_user_id=actor_user_id
            )
            db.add(payment)
        if actor_user_id is not None:
            audit_event(
                db,
                shop_id=shop_id,
                transaction_type="purchase",
                transaction_id=purchase.id,
                actor_user_id=actor_user_id,
                event_type="created",
                after_data={
                    "supplier_id": supplier_id,
                    "purchase_date": purchase.purchase_date.isoformat()
                    if purchase.purchase_date else None,
                    "line_count": len(lines)
                }
            )
        commit_transaction(db)
    except SQLAlchemyError:
        db.rollback()
        raise
    return get_purchase(db, shop_id=shop_id, purchase_id=purchase.id)


def update_purchase(
    db: Session,
    *,
    shop_id: int,
    purchase_id: int,
    values: dict[str, object],
    actor_user_id: int | None = None
) -> PurchaseParent:
    purchase = _get_purchase(
        db,
        shop_id=shop_id,
        purchase_id=purchase_id,
        for_update=True
    )
    _ensure_active(purchase)
    before = {
        field: getattr(purchase, field).isoformat()
        if isinstance(getattr(purchase, field), datetime)
        else getattr(purchase, field)
        for field in values
    }
    if "supplier_id" in values:
        linked_supplier = _validate_supplier(
            db,
            shop_id=shop_id,
            supplier_id=values["supplier_id"]
        )
        if purchase.amount_paid and (
            linked_supplier is None
            or linked_supplier.id != purchase.supplier_id
        ):
            raise TransactionHasPaymentsError
        if linked_supplier is not None and not values.get("supplier"):
            values["supplier"] = linked_supplier.name
    for field, value in values.items():
        setattr(purchase, field, value)
    if actor_user_id is not None:
        audit_event(
            db,
            shop_id=shop_id,
            transaction_type="purchase",
            transaction_id=purchase.id,
            actor_user_id=actor_user_id,
            event_type="header_updated",
            before_data=before,
            after_data={
                field: getattr(purchase, field).isoformat()
                if isinstance(getattr(purchase, field), datetime)
                else getattr(purchase, field)
                for field in values
            }
        )
    commit_transaction(db)
    return get_purchase(db, shop_id=shop_id, purchase_id=purchase_id)


def add_purchase_line(
    db: Session,
    *,
    shop_id: int,
    purchase_id: int,
    values: dict,
    actor_user_id: int | None = None
) -> PurchaseParent:
    purchase = _get_purchase(
        db,
        shop_id=shop_id,
        purchase_id=purchase_id,
        for_update=True
    )
    _ensure_active(purchase)
    validate_shop_product(
        db,
        shop_id=shop_id,
        product_id=values["product_id"]
    )
    try:
        data = _line_values(db, shop_id=shop_id, values=values)
        line = PurchaseChild(shop_id=shop_id, **data)
        purchase.children.append(line)
        db.flush()
        add_stock_movement(
            db,
            shop_id=shop_id,
            product_id=data["product_id"],
            quantity_delta=data["purchase_qty"],
            movement_type="purchase",
            reference_type="purchase_line",
            reference_id=line.id,
            actor_user_id=actor_user_id
        )
        recalculate_total(
            db,
            parent=purchase,
            child_model=PurchaseChild,
            parent_id_column=PurchaseChild.purchase_id,
            amount_column=PurchaseChild.purchase_amt
        )
        _ensure_payment_covered(purchase)
        if actor_user_id is not None:
            audit_event(
                db,
                shop_id=shop_id,
                transaction_type="purchase",
                transaction_id=purchase_id,
                line_id=line.id,
                actor_user_id=actor_user_id,
                event_type="line_added",
                after_data=_audit_line(line)
            )
        commit_transaction(db)
    except SQLAlchemyError:
        db.rollback()
        raise
    except Exception:
        db.rollback()
        raise
    return get_purchase(db, shop_id=shop_id, purchase_id=purchase_id)


def update_purchase_line(
    db: Session,
    *,
    shop_id: int,
    purchase_id: int,
    line_id: int,
    values: dict[str, object],
    actor_user_id: int | None = None
) -> PurchaseParent:
    purchase = _get_purchase(
        db,
        shop_id=shop_id,
        purchase_id=purchase_id,
        for_update=True
    )
    _ensure_active(purchase)
    line = db.scalar(
        select(PurchaseChild).where(
            PurchaseChild.id == line_id,
            PurchaseChild.purchase_id == purchase_id,
            PurchaseChild.shop_id == shop_id,
            PurchaseChild.cancelled_at.is_(None)
        ).with_for_update()
    )
    if line is None:
        raise PurchaseLineNotFoundError
    before = _audit_line(line)
    old_product_id = line.product_id
    old_quantity = line.purchase_qty or Decimal("0")
    merged_values = {
        "product_id": line.product_id,
        "purchase_qty": line.purchase_qty,
        "purchase_rate": line.purchase_rate,
        "discount_percent": line.discount_percent
    }
    merged_values.update(values)
    resolved_product_id = merged_values["product_id"]
    lock_shop_products(
        db,
        shop_id=shop_id,
        product_ids=[
            product_id
            for product_id in (old_product_id, resolved_product_id)
            if product_id is not None
        ]
    )
    data = _line_values(
        db,
        shop_id=shop_id,
        values=merged_values,
        product_id=old_product_id
    )
    new_quantity = data["purchase_qty"] or Decimal("0")
    if old_product_id == data["product_id"]:
        if current_stock(
            db,
            shop_id=shop_id,
            product_id=data["product_id"]
        ) + new_quantity - old_quantity < 0:
            raise InsufficientStockError
    else:
        lock_shop_products(
            db,
            shop_id=shop_id,
            product_ids=[old_product_id, data["product_id"]]
        )
        if current_stock(
            db,
            shop_id=shop_id,
            product_id=old_product_id
        ) - old_quantity < 0:
            raise InsufficientStockError
    for field, value in data.items():
        setattr(line, field, value)
    db.flush()
    if old_product_id != line.product_id:
        add_stock_movement(
            db,
            shop_id=shop_id,
            product_id=old_product_id,
            quantity_delta=-old_quantity,
            movement_type="purchase_correction",
            reference_type="purchase_line",
            reference_id=line.id,
            actor_user_id=actor_user_id,
            reason="Product corrected"
        )
        add_stock_movement(
            db,
            shop_id=shop_id,
            product_id=line.product_id,
            quantity_delta=line.purchase_qty or Decimal("0"),
            movement_type="purchase_correction",
            reference_type="purchase_line",
            reference_id=line.id,
            actor_user_id=actor_user_id,
            reason="Product corrected"
        )
    else:
        add_stock_movement(
            db,
            shop_id=shop_id,
            product_id=line.product_id,
            quantity_delta=(line.purchase_qty or Decimal("0")) - old_quantity,
            movement_type="purchase_correction",
            reference_type="purchase_line",
            reference_id=line.id,
            actor_user_id=actor_user_id,
            reason="Quantity corrected"
        )
    recalculate_total(
        db,
        parent=purchase,
        child_model=PurchaseChild,
        parent_id_column=PurchaseChild.purchase_id,
        amount_column=PurchaseChild.purchase_amt
    )
    _ensure_payment_covered(purchase)
    if actor_user_id is not None:
        audit_event(
            db,
            shop_id=shop_id,
            transaction_type="purchase",
            transaction_id=purchase_id,
            line_id=line.id,
            actor_user_id=actor_user_id,
            event_type="line_updated",
            before_data=before,
            after_data=_audit_line(line)
        )
    try:
        commit_transaction(db)
    except SQLAlchemyError:
        db.rollback()
        raise
    return get_purchase(db, shop_id=shop_id, purchase_id=purchase_id)


def delete_purchase_line(
    db: Session,
    *,
    shop_id: int,
    purchase_id: int,
    line_id: int,
    actor_user_id: int | None = None,
    reason: str | None = None
) -> PurchaseParent:
    purchase = _get_purchase(
        db,
        shop_id=shop_id,
        purchase_id=purchase_id,
        for_update=True
    )
    _ensure_active(purchase)
    line = db.scalar(
        select(PurchaseChild).where(
            PurchaseChild.id == line_id,
            PurchaseChild.purchase_id == purchase_id,
            PurchaseChild.shop_id == shop_id,
            PurchaseChild.cancelled_at.is_(None)
        ).with_for_update()
    )
    if line is None:
        raise PurchaseLineNotFoundError
    lock_shop_products(
        db,
        shop_id=shop_id,
        product_ids=[line.product_id]
    )
    if current_stock(
        db,
        shop_id=shop_id,
        product_id=line.product_id
    ) - (line.purchase_qty or Decimal("0")) < 0:
        raise InsufficientStockError
    before = _audit_line(line)
    line.cancelled_at = _now()
    line.cancelled_by_user_id = actor_user_id
    line.cancellation_reason = reason or "Line removed by user"
    add_stock_movement(
        db,
        shop_id=shop_id,
        product_id=line.product_id,
        quantity_delta=-(line.purchase_qty or Decimal("0")),
        movement_type="purchase_correction",
        reference_type="purchase_line",
        reference_id=line.id,
        actor_user_id=actor_user_id,
        reason=line.cancellation_reason
    )
    recalculate_total(
        db,
        parent=purchase,
        child_model=PurchaseChild,
        parent_id_column=PurchaseChild.purchase_id,
        amount_column=PurchaseChild.purchase_amt
    )
    _ensure_payment_covered(purchase)
    if actor_user_id is not None:
        audit_event(
            db,
            shop_id=shop_id,
            transaction_type="purchase",
            transaction_id=purchase_id,
            line_id=line.id,
            actor_user_id=actor_user_id,
            event_type="line_voided",
            before_data=before,
            after_data=_audit_line(line),
            reason=line.cancellation_reason
        )
    try:
        commit_transaction(db)
    except SQLAlchemyError:
        db.rollback()
        raise
    return get_purchase(db, shop_id=shop_id, purchase_id=purchase_id)


def cancel_purchase(
    db: Session,
    *,
    shop_id: int,
    purchase_id: int,
    cancelled_by_user_id: int,
    reason: str | None
) -> PurchaseParent:
    purchase = _get_purchase(
        db,
        shop_id=shop_id,
        purchase_id=purchase_id,
        for_update=True
    )
    _ensure_active(purchase)
    if purchase.amount_paid > 0:
        raise TransactionHasPaymentsError
    lines = list(db.scalars(
        select(PurchaseChild).where(
            PurchaseChild.purchase_id == purchase_id,
            PurchaseChild.shop_id == shop_id,
            PurchaseChild.cancelled_at.is_(None)
        ).with_for_update()
    ))
    quantities: dict[int, Decimal] = {}
    for line in lines:
        quantities[line.product_id] = (
            quantities.get(line.product_id, Decimal("0"))
            + (line.purchase_qty or Decimal("0"))
        )
    lock_shop_products(
        db,
        shop_id=shop_id,
        product_ids=list(quantities)
    )
    if any(
        current_stock(db, shop_id=shop_id, product_id=product_id) < quantity
        for product_id, quantity in quantities.items()
    ):
        raise InsufficientStockError
    purchase.cancelled_at = _now()
    purchase.cancelled_by_user_id = cancelled_by_user_id
    purchase.cancellation_reason = reason
    for line in lines:
        add_stock_movement(
            db,
            shop_id=shop_id,
            product_id=line.product_id,
            quantity_delta=-(line.purchase_qty or Decimal("0")),
            movement_type="purchase_cancellation",
            reference_type="purchase",
            reference_id=purchase_id,
            actor_user_id=cancelled_by_user_id,
            reason=reason or "Purchase cancelled"
        )
    audit_event(
        db,
        shop_id=shop_id,
        transaction_type="purchase",
        transaction_id=purchase_id,
        actor_user_id=cancelled_by_user_id,
        event_type="cancelled",
        reason=reason
    )
    try:
        commit_transaction(db)
    except SQLAlchemyError:
        db.rollback()
        raise
    return get_purchase(db, shop_id=shop_id, purchase_id=purchase_id)
