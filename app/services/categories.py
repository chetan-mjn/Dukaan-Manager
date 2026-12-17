from sqlalchemy import select
from sqlalchemy.orm import Session

from app.database.transactions import commit_transaction
from app.models import Category, Product


class CategoryNotFoundError(Exception):
    pass


class CategoryInUseError(Exception):
    pass


def create_category(db: Session, *, shop_id: int, name: str) -> Category:
    category = Category(shop_id=shop_id, name=name)
    db.add(category)
    commit_transaction(db)
    return category


def list_categories(
    db: Session,
    *,
    shop_id: int,
    offset: int,
    limit: int
) -> list[Category]:
    statement = (
        select(Category)
        .where(Category.shop_id == shop_id)
        .order_by(Category.id)
        .offset(offset)
        .limit(limit)
    )
    return list(db.scalars(statement))


def get_category(
    db: Session,
    *,
    shop_id: int,
    category_id: int
) -> Category:
    category = db.scalar(
        select(Category).where(
            Category.id == category_id,
            Category.shop_id == shop_id
        )
    )
    if category is None:
        raise CategoryNotFoundError
    return category


def update_category(
    db: Session,
    *,
    shop_id: int,
    category_id: int,
    name: str
) -> Category:
    category = get_category(
        db,
        shop_id=shop_id,
        category_id=category_id
    )
    category.name = name
    commit_transaction(db)
    return category


def delete_category(
    db: Session,
    *,
    shop_id: int,
    category_id: int
) -> None:
    category = get_category(
        db,
        shop_id=shop_id,
        category_id=category_id
    )
    product_id = db.scalar(
        select(Product.id)
        .where(
            Product.shop_id == shop_id,
            Product.category_id == category_id
        )
        .limit(1)
    )
    if product_id is not None:
        raise CategoryInUseError
    db.delete(category)
    commit_transaction(db)
