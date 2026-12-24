from decimal import Decimal

from sqlalchemy import and_, func, or_, select
from sqlalchemy.orm import Session

from app.database.transactions import commit_transaction
from app.models import (
    Category,
    Product,
    PurchaseChild,
    PurchaseParent,
    SaleChild,
    SaleParent,
    StockMovement
)
from app.services.transaction_common import (
    InsufficientStockError,
    ProductNotFoundError,
    current_stock,
    get_shop_product
)


def _movement_totals(shop_id: int):
    return (
        select(
            StockMovement.product_id.label("product_id"),
            func.sum(StockMovement.quantity_delta).label("balance_stock")
        )
        .where(StockMovement.shop_id == shop_id)
        .group_by(StockMovement.product_id)
        .subquery()
    )


def _quantity(value) -> Decimal:
    return Decimal(value or 0).quantize(Decimal("0.001"))


def list_stock(
    db: Session,
    *,
    shop_id: int,
    offset: int,
    limit: int,
    search: str | None = None,
    category_id: int | None = None,
    is_active: bool | None = None,
    low_stock_only: bool = False
) -> tuple[list[dict], int]:
    filters = [Product.shop_id == shop_id]
    if search and search.strip():
        pattern = f"%{search.strip()}%"
        filters.append(
            or_(
                Product.name.ilike(pattern),
                Product.barcode.ilike(pattern),
                Product.product_code.ilike(pattern)
            )
        )
    if category_id is not None:
        filters.append(Product.category_id == category_id)
    if is_active is not None:
        filters.append(Product.is_active.is_(is_active))

    purchase_totals = (
        select(
            PurchaseChild.product_id.label("product_id"),
            func.coalesce(
                func.sum(PurchaseChild.purchase_qty),
                0
            ).label("total_purchase_qty")
        )
        .join(
            PurchaseParent,
            and_(
                PurchaseParent.id == PurchaseChild.purchase_id,
                PurchaseParent.shop_id == PurchaseChild.shop_id
            )
        )
        .where(
            PurchaseChild.shop_id == shop_id,
            PurchaseChild.product_id.is_not(None),
            PurchaseChild.cancelled_at.is_(None),
            PurchaseParent.cancelled_at.is_(None)
        )
        .group_by(PurchaseChild.product_id)
        .subquery()
    )
    sale_totals = (
        select(
            SaleChild.product_id.label("product_id"),
            func.coalesce(
                func.sum(SaleChild.sale_qty),
                0
            ).label("total_sale_qty")
        )
        .join(
            SaleParent,
            and_(
                SaleParent.id == SaleChild.sale_id,
                SaleParent.shop_id == SaleChild.shop_id
            )
        )
        .where(
            SaleChild.shop_id == shop_id,
            SaleChild.product_id.is_not(None),
            SaleChild.cancelled_at.is_(None),
            SaleParent.cancelled_at.is_(None)
        )
        .group_by(SaleChild.product_id)
        .subquery()
    )
    adjustments = (
        select(
            StockMovement.product_id.label("product_id"),
            func.coalesce(
                func.sum(StockMovement.quantity_delta),
                0
            ).label("adjustment_qty")
        )
        .where(
            StockMovement.shop_id == shop_id,
            StockMovement.movement_type == "adjustment"
        )
        .group_by(StockMovement.product_id)
        .subquery()
    )
    movements = _movement_totals(shop_id)
    balance = func.coalesce(movements.c.balance_stock, 0)
    if low_stock_only:
        filters.append(balance <= Product.minimum_stock_level)
    total = db.scalar(
        select(func.count()).select_from(Product)
        .outerjoin(movements, movements.c.product_id == Product.id)
        .where(*filters)
    ) or 0
    rows = db.execute(
        select(
            Product.id.label("product_id"),
            Product.name.label("product_name"),
            Product.category_id.label("category_id"),
            Category.name.label("category_name"),
            Product.product_code.label("product_code"),
            Product.brand.label("brand"),
            Product.barcode.label("barcode"),
            Product.unit.label("unit"),
            Product.is_active.label("is_active"),
            Product.selling_price.label("selling_price"),
            Product.purchase_price.label("purchase_price"),
            Product.opening_stock.label("opening_stock"),
            Product.minimum_stock_level.label("minimum_stock_level"),
            Product.gst_rate.label("gst_rate"),
            func.coalesce(
                purchase_totals.c.total_purchase_qty,
                0
            ).label("total_purchase_qty"),
            func.coalesce(
                sale_totals.c.total_sale_qty,
                0
            ).label("total_sale_qty"),
            func.coalesce(adjustments.c.adjustment_qty, 0).label(
                "adjustment_qty"
            ),
            balance.label("balance_stock")
        )
        .outerjoin(movements, movements.c.product_id == Product.id)
        .outerjoin(
            purchase_totals,
            purchase_totals.c.product_id == Product.id
        )
        .outerjoin(sale_totals, sale_totals.c.product_id == Product.id)
        .outerjoin(adjustments, adjustments.c.product_id == Product.id)
        .outerjoin(
            Category,
            and_(
                Category.id == Product.category_id,
                Category.shop_id == Product.shop_id
            )
        )
        .where(*filters)
        .order_by(Product.name, Product.id)
        .offset(offset)
        .limit(limit)
    ).mappings()

    items = []
    for row in rows:
        balance_stock = Decimal(row["balance_stock"] or 0)
        min_stock = Decimal(row["minimum_stock_level"] or 0)
        items.append({
            "product_id": row["product_id"],
            "product_name": row["product_name"],
            "category_id": row["category_id"],
            "category_name": row["category_name"],
            "product_code": row["product_code"],
            "brand": row["brand"],
            "barcode": row["barcode"],
            "unit": row["unit"],
            "is_active": row["is_active"],
            "selling_price": row["selling_price"],
            "purchase_price": row["purchase_price"],
            "opening_stock": _quantity(row["opening_stock"]),
            "minimum_stock_level": min_stock,
            "gst_rate": row["gst_rate"],
            "total_purchase_qty": _quantity(row["total_purchase_qty"]),
            "total_sale_qty": _quantity(row["total_sale_qty"]),
            "adjustment_qty": _quantity(row["adjustment_qty"]),
            "balance_stock": _quantity(balance_stock),
            "is_low_stock": balance_stock <= min_stock
        })
    return items, total


def create_stock_adjustment(
    db: Session,
    *,
    shop_id: int,
    product_id: int,
    quantity_delta: Decimal,
    reason: str,
    actor_user_id: int
) -> StockMovement:
    product = get_shop_product(
        db,
        shop_id=shop_id,
        product_id=product_id,
        for_update=True
    )
    if current_stock(db, shop_id=shop_id, product_id=product_id) + quantity_delta < 0:
        raise InsufficientStockError
    movement = StockMovement(
        shop_id=shop_id,
        product_id=product.id,
        quantity_delta=quantity_delta,
        movement_type="adjustment",
        reference_type="product",
        reference_id=product.id,
        reason=reason,
        created_by_user_id=actor_user_id
    )
    db.add(movement)
    commit_transaction(db)
    return movement


def list_stock_movements(
    db: Session,
    *,
    shop_id: int,
    product_id: int,
    offset: int,
    limit: int
) -> tuple[list[dict], int]:
    product = db.scalar(
        select(Product).where(
            Product.id == product_id,
            Product.shop_id == shop_id
        )
    )
    if product is None:
        raise ProductNotFoundError
    total = db.scalar(
        select(func.count()).select_from(StockMovement).where(
            StockMovement.shop_id == shop_id,
            StockMovement.product_id == product_id
        )
    ) or 0
    movements = db.scalars(
        select(StockMovement)
        .where(
            StockMovement.shop_id == shop_id,
            StockMovement.product_id == product_id
        )
        .order_by(StockMovement.created_at.desc(), StockMovement.id.desc())
        .offset(offset)
        .limit(limit)
    )
    return [
        {
            "id": movement.id,
            "shop_id": movement.shop_id,
            "product_id": movement.product_id,
            "product_name": product.name,
            "quantity_delta": movement.quantity_delta,
            "movement_type": movement.movement_type,
            "reference_type": movement.reference_type,
            "reference_id": movement.reference_id,
            "reason": movement.reason,
            "created_by_user_id": movement.created_by_user_id,
            "created_at": movement.created_at
        }
        for movement in movements
    ], total
