from sqlalchemy import func, or_, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.database.transactions import commit_transaction
from app.models import Category, Product, StockMovement
from uuid import uuid4


class ProductNotFoundError(Exception):
    pass


class ProductCategoryNotFoundError(Exception):
    pass


class DuplicateBarcodeError(Exception):
    pass


class DuplicateProductCodeError(Exception):
    pass


def _validate_category(
    db: Session,
    *,
    shop_id: int,
    category_id: int | None
) -> None:
    if category_id is None:
        return
    exists = db.scalar(
        select(Category.id).where(
            Category.id == category_id,
            Category.shop_id == shop_id
        )
    )
    if exists is None:
        raise ProductCategoryNotFoundError


def _get_product(
    db: Session,
    *,
    shop_id: int,
    product_id: int
) -> Product:
    product = db.scalar(
        select(Product).where(
            Product.id == product_id,
            Product.shop_id == shop_id
        )
    )
    if product is None:
        raise ProductNotFoundError
    return product


def _raise_if_duplicate_barcode(
    db: Session,
    *,
    shop_id: int,
    barcode: str | None,
    product_id: int | None = None
) -> None:
    if barcode is None:
        return
    statement = select(Product.id).where(
        Product.shop_id == shop_id,
        Product.barcode == barcode
    )
    if product_id is not None:
        statement = statement.where(Product.id != product_id)
    if db.scalar(statement) is not None:
        raise DuplicateBarcodeError


def _raise_if_duplicate_product_code(
    db: Session,
    *,
    shop_id: int,
    product_code: str | None,
    product_id: int | None = None
) -> None:
    if product_code is None:
        return
    statement = select(Product.id).where(
        Product.shop_id == shop_id,
        Product.product_code == product_code
    )
    if product_id is not None:
        statement = statement.where(Product.id != product_id)
    if db.scalar(statement) is not None:
        raise DuplicateProductCodeError


def _handle_barcode_integrity_error(
    db: Session,
    *,
    shop_id: int,
    barcode: str | None,
    product_id: int | None = None
) -> None:
    db.rollback()
    statement = select(Product.id).where(
        Product.shop_id == shop_id,
        Product.barcode == barcode
    )
    if product_id is not None:
        statement = statement.where(Product.id != product_id)
    if barcode is not None and db.scalar(statement) is not None:
        raise DuplicateBarcodeError


def create_product(
    db: Session,
    *,
    shop_id: int,
    values: dict
) -> Product:
    values = values.copy()
    if not values.get("product_code"):
        values["product_code"] = f"SKU-{uuid4().hex[:12].upper()}"
    _validate_category(
        db,
        shop_id=shop_id,
        category_id=values["category_id"]
    )
    _raise_if_duplicate_barcode(
        db,
        shop_id=shop_id,
        barcode=values["barcode"]
    )
    _raise_if_duplicate_product_code(
        db,
        shop_id=shop_id,
        product_code=values["product_code"]
    )
    product = Product(shop_id=shop_id, **values)
    db.add(product)
    try:
        db.flush()
        if product.opening_stock > 0:
            db.add(StockMovement(
                shop_id=shop_id,
                product_id=product.id,
                quantity_delta=product.opening_stock,
                movement_type="opening",
                reference_type="product",
                reference_id=product.id,
                reason="Opening stock at product registration"
            ))
        commit_transaction(db)
    except IntegrityError as exc:
        try:
            _handle_barcode_integrity_error(
                db,
                shop_id=shop_id,
                barcode=values["barcode"]
            )
        except DuplicateBarcodeError as duplicate:
            raise duplicate from exc
        try:
            _raise_if_duplicate_product_code(
                db,
                shop_id=shop_id,
                product_code=values["product_code"]
            )
        except DuplicateProductCodeError as duplicate:
            raise duplicate from exc
        raise
    return product


def list_products(
    db: Session,
    *,
    shop_id: int,
    offset: int,
    limit: int,
    search: str | None,
    category_id: int | None,
    is_active: bool
) -> tuple[list[Product], int]:
    filters = [
        Product.shop_id == shop_id,
        Product.is_active.is_(is_active)
    ]
    if search:
        pattern = f"%{search.strip()}%"
        filters.append(
            or_(
                Product.name.ilike(pattern),
                Product.product_code.ilike(pattern),
                Product.brand.ilike(pattern),
                Product.barcode.ilike(pattern)
            )
        )
    if category_id is not None:
        filters.append(Product.category_id == category_id)

    total = db.scalar(
        select(func.count()).select_from(Product).where(*filters)
    ) or 0
    products = list(
        db.scalars(
            select(Product)
            .where(*filters)
            .order_by(Product.id)
            .offset(offset)
            .limit(limit)
        )
    )
    return products, total


def get_product(
    db: Session,
    *,
    shop_id: int,
    product_id: int
) -> Product:
    return _get_product(db, shop_id=shop_id, product_id=product_id)


def get_product_by_barcode(
    db: Session,
    *,
    shop_id: int,
    barcode: str,
    include_inactive: bool = False
) -> Product:
    filters = [
        Product.shop_id == shop_id,
        Product.barcode == barcode
    ]
    if not include_inactive:
        filters.append(Product.is_active.is_(True))
    product = db.scalar(
        select(Product).where(*filters)
    )
    if product is None:
        raise ProductNotFoundError
    return product


def update_product(
    db: Session,
    *,
    shop_id: int,
    product_id: int,
    values: dict
) -> Product:
    product = _get_product(
        db,
        shop_id=shop_id,
        product_id=product_id
    )
    if "category_id" in values:
        _validate_category(
            db,
            shop_id=shop_id,
            category_id=values["category_id"]
        )
    barcode = values.get("barcode", product.barcode)
    product_code = values.get("product_code", product.product_code)
    _raise_if_duplicate_barcode(
        db,
        shop_id=shop_id,
        barcode=barcode,
        product_id=product_id
    )
    _raise_if_duplicate_product_code(
        db,
        shop_id=shop_id,
        product_code=product_code,
        product_id=product_id
    )

    for field, value in values.items():
        setattr(product, field, value)
    try:
        commit_transaction(db)
    except IntegrityError as exc:
        try:
            _handle_barcode_integrity_error(
                db,
                shop_id=shop_id,
                barcode=barcode,
                product_id=product_id
            )
        except DuplicateBarcodeError as duplicate:
            raise duplicate from exc
        try:
            _raise_if_duplicate_product_code(
                db,
                shop_id=shop_id,
                product_code=product_code,
                product_id=product_id
            )
        except DuplicateProductCodeError as duplicate:
            raise duplicate from exc
        raise
    return product


def deactivate_product(
    db: Session,
    *,
    shop_id: int,
    product_id: int
) -> None:
    product = _get_product(
        db,
        shop_id=shop_id,
        product_id=product_id
    )
    if product.is_active:
        product.is_active = False
        commit_transaction(db)
