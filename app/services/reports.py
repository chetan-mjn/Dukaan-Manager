from datetime import date, datetime, time, timedelta, timezone
from decimal import Decimal

from sqlalchemy import and_, func, select
from sqlalchemy.orm import Session

from app.models import (
    Customer,
    CustomerPayment,
    Product,
    PurchaseParent,
    SaleChild,
    SaleParent,
    StockMovement,
    Supplier,
    SupplierPayment
)


def _decimal(value) -> Decimal:
    return Decimal(str(value or 0))


def _daily_rows(rows) -> list[dict]:
    return [
        {
            "date": row["date"],
            "transaction_count": row["transaction_count"],
            "total": str(_decimal(row["total"]))
        }
        for row in rows
    ]


def _utc_range(start_date: date, end_date: date) -> tuple[datetime, datetime]:
    start = datetime.combine(start_date, time.min, tzinfo=timezone.utc)
    end = datetime.combine(
        end_date + timedelta(days=1),
        time.min,
        tzinfo=timezone.utc
    )
    return start.replace(tzinfo=None), end.replace(tzinfo=None)


def _outstanding_totals(db: Session, shop_id: int) -> tuple[Decimal, Decimal]:
    sales = db.scalar(
        select(func.coalesce(func.sum(SaleParent.total), 0)).where(
            SaleParent.shop_id == shop_id,
            SaleParent.cancelled_at.is_(None)
        )
    ) or Decimal("0")
    customer_opening = db.scalar(
        select(func.coalesce(func.sum(Customer.opening_balance), 0)).where(
            Customer.shop_id == shop_id
        )
    ) or Decimal("0")
    received = db.scalar(
        select(func.coalesce(func.sum(CustomerPayment.amount), 0)).where(
            CustomerPayment.shop_id == shop_id
        )
    ) or Decimal("0")
    purchases = db.scalar(
        select(func.coalesce(func.sum(PurchaseParent.total), 0)).where(
            PurchaseParent.shop_id == shop_id,
            PurchaseParent.cancelled_at.is_(None)
        )
    ) or Decimal("0")
    supplier_opening = db.scalar(
        select(func.coalesce(func.sum(Supplier.opening_balance), 0)).where(
            Supplier.shop_id == shop_id
        )
    ) or Decimal("0")
    paid = db.scalar(
        select(func.coalesce(func.sum(SupplierPayment.amount), 0)).where(
            SupplierPayment.shop_id == shop_id
        )
    ) or Decimal("0")
    return (
        max(customer_opening + sales - received, Decimal("0")),
        max(supplier_opening + purchases - paid, Decimal("0"))
    )


def get_dashboard(db: Session, *, shop_id: int) -> dict:
    now = datetime.now(timezone.utc).replace(tzinfo=None)
    start, end = _utc_range(now.date(), now.date())
    sales_today = db.scalar(
        select(func.coalesce(func.sum(SaleParent.total), 0)).where(
            SaleParent.shop_id == shop_id,
            SaleParent.cancelled_at.is_(None),
            SaleParent.sale_date >= start,
            SaleParent.sale_date < end
        )
    ) or Decimal("0")
    purchases_today = db.scalar(
        select(func.coalesce(func.sum(PurchaseParent.total), 0)).where(
            PurchaseParent.shop_id == shop_id,
            PurchaseParent.cancelled_at.is_(None),
            PurchaseParent.purchase_date >= start,
            PurchaseParent.purchase_date < end
        )
    ) or Decimal("0")
    collections_today = db.scalar(
        select(func.coalesce(func.sum(CustomerPayment.amount), 0)).where(
            CustomerPayment.shop_id == shop_id,
            CustomerPayment.payment_date >= start,
            CustomerPayment.payment_date < end
        )
    ) or Decimal("0")
    movements = (
        select(
            StockMovement.product_id.label("product_id"),
            func.sum(StockMovement.quantity_delta).label("balance")
        )
        .where(StockMovement.shop_id == shop_id)
        .group_by(StockMovement.product_id)
        .subquery()
    )
    balance = func.coalesce(movements.c.balance, 0)
    low_stock_count = db.scalar(
        select(func.count())
        .select_from(Product)
        .outerjoin(movements, movements.c.product_id == Product.id)
        .where(
            Product.shop_id == shop_id,
            Product.is_active.is_(True),
            balance <= Product.minimum_stock_level
        )
    ) or 0
    customer_outstanding, supplier_outstanding = _outstanding_totals(
        db,
        shop_id
    )
    return {
        "sales_today": str(_decimal(sales_today)),
        "purchases_today": str(_decimal(purchases_today)),
        "customer_outstanding": str(_decimal(customer_outstanding)),
        "supplier_outstanding": str(_decimal(supplier_outstanding)),
        "product_count": db.scalar(
            select(func.count()).select_from(Product).where(
                Product.shop_id == shop_id,
                Product.is_active.is_(True)
            )
        ) or 0,
        "low_stock_count": low_stock_count,
        "collections_today": str(_decimal(collections_today))
    }


def get_sales_report(
    db: Session,
    *,
    shop_id: int,
    start_date: date,
    end_date: date
) -> dict:
    start, end = _utc_range(start_date, end_date)
    daily_result = db.execute(
        select(
            func.date(SaleParent.sale_date).label("date"),
            func.count(SaleParent.id).label("transaction_count"),
            func.coalesce(func.sum(SaleParent.total), 0).label("total")
        )
        .where(
            SaleParent.shop_id == shop_id,
            SaleParent.cancelled_at.is_(None),
            SaleParent.sale_date >= start,
            SaleParent.sale_date < end
        )
        .group_by(func.date(SaleParent.sale_date))
        .order_by(func.date(SaleParent.sale_date))
    ).mappings().all()
    daily = _daily_rows(daily_result)
    product_result = db.execute(
        select(
            Product.id.label("product_id"),
            Product.name.label("product_name"),
            Product.product_code.label("product_code"),
            func.sum(SaleChild.sale_qty).label("quantity"),
            func.sum(SaleChild.sale_amt).label("total")
        )
        .join(
            SaleChild,
            and_(
                SaleChild.product_id == Product.id,
                SaleChild.shop_id == Product.shop_id
            )
        )
        .join(
            SaleParent,
            and_(
                SaleParent.id == SaleChild.sale_id,
                SaleParent.shop_id == SaleChild.shop_id
            )
        )
        .where(
            Product.shop_id == shop_id,
            SaleChild.cancelled_at.is_(None),
            SaleParent.cancelled_at.is_(None),
            SaleParent.sale_date >= start,
            SaleParent.sale_date < end
        )
        .group_by(Product.id, Product.name, Product.product_code)
        .order_by(func.sum(SaleChild.sale_qty).desc(), Product.name)
    ).mappings().all()
    products = [
        {
            "product_id": row["product_id"],
            "product_name": row["product_name"],
            "product_code": row["product_code"],
            "quantity": str(_decimal(row["quantity"])),
            "total": str(_decimal(row["total"]))
        }
        for row in product_result
    ]
    payment_mode_result = db.execute(
        select(
            CustomerPayment.payment_mode.label("payment_mode"),
            func.sum(CustomerPayment.amount).label("amount")
        )
        .where(
            CustomerPayment.shop_id == shop_id,
            CustomerPayment.payment_date >= start,
            CustomerPayment.payment_date < end
        )
        .group_by(CustomerPayment.payment_mode)
        .order_by(CustomerPayment.payment_mode)
    ).mappings().all()
    payment_modes = [
        {
            "payment_mode": row["payment_mode"],
            "amount": str(_decimal(row["amount"]))
        }
        for row in payment_mode_result
    ]
    return {
        "start_date": start_date,
        "end_date": end_date,
        "daily": [dict(row) for row in daily],
        "products": [dict(row) for row in products],
        "collections_by_payment_mode": [
            dict(row) for row in payment_modes
        ],
        "total_sales": str(sum(
            (_decimal(row["total"]) for row in daily),
            Decimal("0")
        ))
    }


def get_purchase_report(
    db: Session,
    *,
    shop_id: int,
    start_date: date,
    end_date: date
) -> dict:
    start, end = _utc_range(start_date, end_date)
    daily_result = db.execute(
        select(
            func.date(PurchaseParent.purchase_date).label("date"),
            func.count(PurchaseParent.id).label("transaction_count"),
            func.coalesce(func.sum(PurchaseParent.total), 0).label("total")
        )
        .where(
            PurchaseParent.shop_id == shop_id,
            PurchaseParent.cancelled_at.is_(None),
            PurchaseParent.purchase_date >= start,
            PurchaseParent.purchase_date < end
        )
        .group_by(func.date(PurchaseParent.purchase_date))
        .order_by(func.date(PurchaseParent.purchase_date))
    ).mappings().all()
    daily = _daily_rows(daily_result)
    return {
        "start_date": start_date,
        "end_date": end_date,
        "daily": [dict(row) for row in daily],
        "total_purchases": str(sum(
            (_decimal(row["total"]) for row in daily),
            Decimal("0")
        ))
    }


def get_outstanding_report(db: Session, *, shop_id: int) -> dict:
    customer_outstanding, supplier_outstanding = _outstanding_totals(
        db,
        shop_id
    )
    return {
        "customer_outstanding": str(_decimal(customer_outstanding)),
        "supplier_outstanding": str(_decimal(supplier_outstanding))
    }
