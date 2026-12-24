from datetime import UTC, datetime, timezone
from decimal import Decimal

from sqlalchemy import func, or_, select
from sqlalchemy.exc import IntegrityError, SQLAlchemyError
from sqlalchemy.orm import Session

from app.database.transactions import commit_transaction
from app.models import (
    Customer,
    CustomerPayment,
    CustomerPaymentAllocation,
    PurchaseParent,
    SaleParent,
    Supplier,
    SupplierPayment
)


class AccountNotFoundError(Exception):
    pass


class DuplicateAccountContactError(Exception):
    pass


class AccountHasBalanceError(Exception):
    pass


class PaymentExceedsBalanceError(Exception):
    pass


class PaymentAllocationError(Exception):
    pass


def _now() -> datetime:
    return datetime.now(UTC).replace(tzinfo=None)


def _ledger_sort_key(entry: dict) -> tuple[datetime, int]:
    entry_date = entry["date"] or _now()
    if entry_date.tzinfo is None:
        entry_date = entry_date.replace(tzinfo=timezone.utc)
    else:
        entry_date = entry_date.astimezone(timezone.utc)
    return entry_date, entry["entry_id"]


def _customer_outstanding(db: Session, customer: Customer) -> Decimal:
    sales = db.scalar(
        select(func.coalesce(func.sum(SaleParent.total), 0)).where(
            SaleParent.shop_id == customer.shop_id,
            SaleParent.customer_id == customer.id,
            SaleParent.cancelled_at.is_(None)
        )
    ) or Decimal("0")
    payments = db.scalar(
        select(func.coalesce(func.sum(CustomerPayment.amount), 0)).where(
            CustomerPayment.shop_id == customer.shop_id,
            CustomerPayment.customer_id == customer.id
        )
    ) or Decimal("0")
    return max(customer.opening_balance + sales - payments, Decimal("0"))


def _supplier_outstanding(db: Session, supplier: Supplier) -> Decimal:
    purchases = db.scalar(
        select(func.coalesce(func.sum(PurchaseParent.total), 0)).where(
            PurchaseParent.shop_id == supplier.shop_id,
            PurchaseParent.supplier_id == supplier.id,
            PurchaseParent.cancelled_at.is_(None)
        )
    ) or Decimal("0")
    payments = db.scalar(
        select(func.coalesce(func.sum(SupplierPayment.amount), 0)).where(
            SupplierPayment.shop_id == supplier.shop_id,
            SupplierPayment.supplier_id == supplier.id
        )
    ) or Decimal("0")
    return max(supplier.opening_balance + purchases - payments, Decimal("0"))


def _customer_response(db: Session, customer: Customer) -> dict:
    outstanding = _customer_outstanding(db, customer)
    overdue_total = db.scalar(
        select(func.coalesce(func.sum(SaleParent.total), 0)).where(
            SaleParent.shop_id == customer.shop_id,
            SaleParent.customer_id == customer.id,
            SaleParent.cancelled_at.is_(None),
            SaleParent.due_date.is_not(None),
            SaleParent.due_date < _now()
        )
    ) or Decimal("0")
    allocated_to_overdue = db.scalar(
        select(func.coalesce(func.sum(CustomerPaymentAllocation.amount), 0))
        .join(
            SaleParent,
            (SaleParent.id == CustomerPaymentAllocation.sale_id)
            & (SaleParent.shop_id == CustomerPaymentAllocation.shop_id)
        )
        .where(
            SaleParent.shop_id == customer.shop_id,
            SaleParent.customer_id == customer.id,
            SaleParent.cancelled_at.is_(None),
            SaleParent.due_date.is_not(None),
            SaleParent.due_date < _now()
        )
    ) or Decimal("0")
    last_sale_date = db.scalar(
        select(func.max(SaleParent.sale_date)).where(
            SaleParent.shop_id == customer.shop_id,
            SaleParent.customer_id == customer.id
        )
    )
    last_payment_date = db.scalar(
        select(func.max(CustomerPayment.payment_date)).where(
            CustomerPayment.shop_id == customer.shop_id,
            CustomerPayment.customer_id == customer.id
        )
    )
    dates = [value for value in (last_sale_date, last_payment_date) if value]
    limit_utilization = None
    if customer.credit_limit is not None and customer.credit_limit > 0:
        limit_utilization = (
            outstanding * Decimal("100") / customer.credit_limit
        ).quantize(Decimal("0.01"))
    return {
        "id": customer.id,
        "shop_id": customer.shop_id,
        "name": customer.name,
        "mobile_number": customer.mobile_number,
        "address": customer.address,
        "customer_type": customer.customer_type,
        "gstin": customer.gstin,
        "credit_limit": customer.credit_limit,
        "opening_balance": customer.opening_balance,
        "remarks": customer.remarks,
        "is_active": customer.is_active,
        "outstanding_balance": outstanding,
        "overdue_balance": max(
            overdue_total - allocated_to_overdue,
            Decimal("0")
        ),
        "credit_limit_utilization": limit_utilization,
        "is_over_credit_limit": (
            customer.credit_limit is not None
            and outstanding > customer.credit_limit
        ),
        "last_transaction_date": max(dates) if dates else None,
        "created_at": customer.created_at,
        "updated_at": customer.updated_at
    }


def _supplier_response(db: Session, supplier: Supplier) -> dict:
    return {
        "id": supplier.id,
        "shop_id": supplier.shop_id,
        "name": supplier.name,
        "contact_person": supplier.contact_person,
        "mobile_number": supplier.mobile_number,
        "address": supplier.address,
        "gstin": supplier.gstin,
        "opening_balance": supplier.opening_balance,
        "remarks": supplier.remarks,
        "is_active": supplier.is_active,
        "outstanding_balance": _supplier_outstanding(db, supplier),
        "created_at": supplier.created_at,
        "updated_at": supplier.updated_at
    }


def _get_customer(
    db: Session,
    *,
    shop_id: int,
    customer_id: int,
    for_update: bool = False
) -> Customer:
    statement = select(Customer).where(
        Customer.id == customer_id,
        Customer.shop_id == shop_id
    )
    if for_update:
        statement = statement.with_for_update()
    customer = db.scalar(statement)
    if customer is None:
        raise AccountNotFoundError
    return customer


def _get_supplier(
    db: Session,
    *,
    shop_id: int,
    supplier_id: int,
    for_update: bool = False
) -> Supplier:
    statement = select(Supplier).where(
        Supplier.id == supplier_id,
        Supplier.shop_id == shop_id
    )
    if for_update:
        statement = statement.with_for_update()
    supplier = db.scalar(statement)
    if supplier is None:
        raise AccountNotFoundError
    return supplier


def create_customer(db: Session, *, shop_id: int, values: dict) -> dict:
    customer = Customer(shop_id=shop_id, **values)
    db.add(customer)
    try:
        commit_transaction(db)
    except IntegrityError as exc:
        db.rollback()
        raise DuplicateAccountContactError from exc
    return _customer_response(db, customer)


def list_customers(
    db: Session,
    *,
    shop_id: int,
    offset: int,
    limit: int,
    search: str | None,
    is_active: bool | None
) -> tuple[list[dict], int]:
    filters = [Customer.shop_id == shop_id]
    if search and search.strip():
        term = f"%{search.strip()}%"
        filters.append(
            or_(Customer.name.ilike(term), Customer.mobile_number.ilike(term))
        )
    if is_active is not None:
        filters.append(Customer.is_active.is_(is_active))
    total = db.scalar(
        select(func.count()).select_from(Customer).where(*filters)
    ) or 0
    customers = db.scalars(
        select(Customer)
        .where(*filters)
        .order_by(Customer.name, Customer.id)
        .offset(offset)
        .limit(limit)
    )
    return [_customer_response(db, c) for c in customers], total


def get_customer(db: Session, *, shop_id: int, customer_id: int) -> dict:
    return _customer_response(
        db,
        _get_customer(db, shop_id=shop_id, customer_id=customer_id)
    )


def update_customer(
    db: Session,
    *,
    shop_id: int,
    customer_id: int,
    values: dict
) -> dict:
    customer = _get_customer(
        db,
        shop_id=shop_id,
        customer_id=customer_id,
        for_update=True
    )
    if values.get("is_active") is False and _customer_outstanding(
        db,
        customer
    ) > 0:
        raise AccountHasBalanceError
    for name, value in values.items():
        setattr(customer, name, value)
    try:
        commit_transaction(db)
    except IntegrityError as exc:
        db.rollback()
        raise DuplicateAccountContactError from exc
    return _customer_response(db, customer)


def create_supplier(db: Session, *, shop_id: int, values: dict) -> dict:
    supplier = Supplier(shop_id=shop_id, **values)
    db.add(supplier)
    try:
        commit_transaction(db)
    except IntegrityError as exc:
        db.rollback()
        raise DuplicateAccountContactError from exc
    return _supplier_response(db, supplier)


def list_suppliers(
    db: Session,
    *,
    shop_id: int,
    offset: int,
    limit: int,
    search: str | None,
    is_active: bool | None
) -> tuple[list[dict], int]:
    filters = [Supplier.shop_id == shop_id]
    if search and search.strip():
        term = f"%{search.strip()}%"
        filters.append(
            or_(
                Supplier.name.ilike(term),
                Supplier.mobile_number.ilike(term),
                Supplier.contact_person.ilike(term)
            )
        )
    if is_active is not None:
        filters.append(Supplier.is_active.is_(is_active))
    total = db.scalar(
        select(func.count()).select_from(Supplier).where(*filters)
    ) or 0
    suppliers = db.scalars(
        select(Supplier)
        .where(*filters)
        .order_by(Supplier.name, Supplier.id)
        .offset(offset)
        .limit(limit)
    )
    return [_supplier_response(db, s) for s in suppliers], total


def get_supplier(db: Session, *, shop_id: int, supplier_id: int) -> dict:
    return _supplier_response(
        db,
        _get_supplier(db, shop_id=shop_id, supplier_id=supplier_id)
    )


def update_supplier(
    db: Session,
    *,
    shop_id: int,
    supplier_id: int,
    values: dict
) -> dict:
    supplier = _get_supplier(
        db,
        shop_id=shop_id,
        supplier_id=supplier_id,
        for_update=True
    )
    if values.get("is_active") is False and _supplier_outstanding(
        db,
        supplier
    ) > 0:
        raise AccountHasBalanceError
    for name, value in values.items():
        setattr(supplier, name, value)
    try:
        commit_transaction(db)
    except IntegrityError as exc:
        db.rollback()
        raise DuplicateAccountContactError from exc
    return _supplier_response(db, supplier)


def create_customer_payment(
    db: Session,
    *,
    shop_id: int,
    customer_id: int,
    actor_user_id: int,
    values: dict
) -> CustomerPayment:
    customer = _get_customer(
        db,
        shop_id=shop_id,
        customer_id=customer_id,
        for_update=True
    )
    if not customer.is_active:
        raise AccountNotFoundError
    amount = values["amount"]
    if amount > _customer_outstanding(db, customer):
        raise PaymentExceedsBalanceError
    sale_id = values.get("sale_id")
    if sale_id is not None:
        sale = db.scalar(
            select(SaleParent)
            .where(
                SaleParent.id == sale_id,
                SaleParent.shop_id == shop_id,
                SaleParent.customer_id == customer_id,
                SaleParent.cancelled_at.is_(None)
            )
            .with_for_update()
        )
        if sale is None:
            raise PaymentAllocationError
    payment = CustomerPayment(
        shop_id=shop_id,
        customer_id=customer_id,
        sale_id=sale_id,
        amount=amount,
        payment_date=values.get("payment_date") or _now(),
        payment_mode=values["payment_mode"],
        reference=values.get("reference"),
        remarks=values.get("remarks"),
        recorded_by_user_id=actor_user_id
    )
    db.add(payment)
    try:
        db.flush()
        remaining = amount
        if sale_id is not None:
            sales = [sale]
        else:
            sales = list(
                db.scalars(
                    select(SaleParent)
                    .where(
                        SaleParent.shop_id == shop_id,
                        SaleParent.customer_id == customer_id,
                        SaleParent.cancelled_at.is_(None)
                    )
                    .order_by(
                        SaleParent.due_date.asc().nulls_last(),
                        SaleParent.sale_date.asc(),
                        SaleParent.id.asc()
                    )
                    .with_for_update()
                )
            )
        for sale in sales:
            allocated = db.scalar(
                select(func.coalesce(
                    func.sum(CustomerPaymentAllocation.amount),
                    0
                )).where(
                    CustomerPaymentAllocation.shop_id == shop_id,
                    CustomerPaymentAllocation.sale_id == sale.id
                )
            ) or Decimal("0")
            available = max((sale.total or Decimal("0")) - allocated, Decimal("0"))
            applied = min(remaining, available)
            if applied > 0:
                db.add(CustomerPaymentAllocation(
                    shop_id=shop_id,
                    payment_id=payment.id,
                    sale_id=sale.id,
                    amount=applied
                ))
                remaining -= applied
            if remaining == 0:
                break
        if sale_id is not None and remaining > 0:
            raise PaymentAllocationError
        commit_transaction(db)
    except SQLAlchemyError:
        db.rollback()
        raise
    return payment


def create_supplier_payment(
    db: Session,
    *,
    shop_id: int,
    supplier_id: int,
    actor_user_id: int,
    values: dict
) -> SupplierPayment:
    supplier = _get_supplier(
        db,
        shop_id=shop_id,
        supplier_id=supplier_id,
        for_update=True
    )
    if not supplier.is_active:
        raise AccountNotFoundError
    amount = values["amount"]
    if amount > _supplier_outstanding(db, supplier):
        raise PaymentExceedsBalanceError
    purchase_id = values.get("purchase_id")
    if purchase_id is not None:
        purchase = db.scalar(
            select(PurchaseParent)
            .where(
                PurchaseParent.id == purchase_id,
                PurchaseParent.shop_id == shop_id,
                PurchaseParent.supplier_id == supplier_id,
                PurchaseParent.cancelled_at.is_(None)
            )
            .with_for_update()
        )
        if purchase is None:
            raise PaymentAllocationError
        paid = db.scalar(
            select(func.coalesce(func.sum(SupplierPayment.amount), 0)).where(
                SupplierPayment.shop_id == shop_id,
                SupplierPayment.purchase_id == purchase_id
            )
        ) or Decimal("0")
        if amount > max((purchase.total or Decimal("0")) - paid, Decimal("0")):
            raise PaymentAllocationError
    payment = SupplierPayment(
        shop_id=shop_id,
        supplier_id=supplier_id,
        purchase_id=purchase_id,
        amount=amount,
        payment_date=values.get("payment_date") or _now(),
        payment_mode=values["payment_mode"],
        reference=values.get("reference"),
        remarks=values.get("remarks"),
        recorded_by_user_id=actor_user_id
    )
    db.add(payment)
    commit_transaction(db)
    return payment


def customer_ledger(
    db: Session,
    *,
    shop_id: int,
    customer_id: int
) -> list[dict]:
    customer = _get_customer(db, shop_id=shop_id, customer_id=customer_id)
    entries = [{
        "entry_type": "opening_balance",
        "entry_id": customer.id,
        "date": customer.created_at,
        "description": "Opening balance",
        "debit": customer.opening_balance,
        "credit": Decimal("0"),
        "reference": None
    }]
    for sale in db.scalars(
        select(SaleParent).where(
            SaleParent.shop_id == shop_id,
            SaleParent.customer_id == customer_id
        )
    ):
        entries.append({
            "entry_type": "sale",
            "entry_id": sale.id,
            "date": sale.sale_date,
            "description": f"Sale {sale.bill_number}",
            "debit": sale.total or Decimal("0"),
            "credit": Decimal("0"),
            "reference": sale.bill_number,
            "cancelled": sale.cancelled_at is not None
        })
    for payment in db.scalars(
        select(CustomerPayment).where(
            CustomerPayment.shop_id == shop_id,
            CustomerPayment.customer_id == customer_id
        )
    ):
        entries.append({
            "entry_type": "payment",
            "entry_id": payment.id,
            "date": payment.payment_date,
            "description": f"Payment received ({payment.payment_mode})",
            "debit": Decimal("0"),
            "credit": payment.amount,
            "reference": payment.reference
        })
    return sorted(entries, key=_ledger_sort_key)


def supplier_ledger(
    db: Session,
    *,
    shop_id: int,
    supplier_id: int
) -> list[dict]:
    supplier = _get_supplier(db, shop_id=shop_id, supplier_id=supplier_id)
    entries = [{
        "entry_type": "opening_balance",
        "entry_id": supplier.id,
        "date": supplier.created_at,
        "description": "Opening balance",
        "debit": Decimal("0"),
        "credit": supplier.opening_balance,
        "reference": None
    }]
    for purchase in db.scalars(
        select(PurchaseParent).where(
            PurchaseParent.shop_id == shop_id,
            PurchaseParent.supplier_id == supplier_id
        )
    ):
        entries.append({
            "entry_type": "purchase",
            "entry_id": purchase.id,
            "date": purchase.purchase_date,
            "description": f"Purchase {purchase.id}",
            "debit": Decimal("0"),
            "credit": purchase.total or Decimal("0"),
            "reference": str(purchase.id),
            "cancelled": purchase.cancelled_at is not None
        })
    for payment in db.scalars(
        select(SupplierPayment).where(
            SupplierPayment.shop_id == shop_id,
            SupplierPayment.supplier_id == supplier_id
        )
    ):
        entries.append({
            "entry_type": "payment",
            "entry_id": payment.id,
            "date": payment.payment_date,
            "description": f"Payment made ({payment.payment_mode})",
            "debit": payment.amount,
            "credit": Decimal("0"),
            "reference": payment.reference
        })
    return sorted(entries, key=_ledger_sort_key)
