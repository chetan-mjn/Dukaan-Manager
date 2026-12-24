from decimal import Decimal

import pytest
from sqlalchemy import create_engine, event
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.database.connection import Base
from app.models import (
    Product,
    PurchaseChild,
    PurchaseParent,
    SaleChild,
    SaleParent,
    Shop
)


def test_transaction_foreign_keys_reject_cross_shop_and_orphan_rows():
    engine = create_engine("sqlite+pysqlite://")

    @event.listens_for(engine, "connect")
    def enable_foreign_keys(connection, _record):
        cursor = connection.cursor()
        cursor.execute("PRAGMA foreign_keys=ON")
        cursor.close()

    Base.metadata.create_all(engine)
    try:
        with Session(engine) as db:
            first_shop = Shop(name="First")
            second_shop = Shop(name="Second")
            first_product = Product(
                name="First product",
                selling_price=Decimal("1.00"),
                unit="piece",
                shop=first_shop
            )
            second_product = Product(
                name="Second product",
                selling_price=Decimal("1.00"),
                unit="piece",
                shop=second_shop
            )
            purchase = PurchaseParent(shop=first_shop)
            sale = SaleParent(shop=first_shop)
            db.add_all([
                first_shop,
                second_shop,
                first_product,
                second_product,
                purchase,
                sale
            ])
            db.commit()
            first_shop_id = first_shop.id
            second_shop_id = second_shop.id
            second_product_id = second_product.id
            purchase_id = purchase.id
            sale_id = sale.id

        with Session(engine) as db:
            db.add(
                PurchaseChild(
                    shop_id=first_shop_id,
                    purchase_id=purchase_id,
                    product_id=second_product_id
                )
            )
            with pytest.raises(IntegrityError):
                db.commit()

        with Session(engine) as db:
            db.add(
                SaleChild(
                    shop_id=first_shop_id,
                    sale_id=99999,
                    product_id=None
                )
            )
            with pytest.raises(IntegrityError):
                db.commit()

        with Session(engine) as db:
            db.add(
                PurchaseChild(
                    shop_id=second_shop_id,
                    purchase_id=purchase_id,
                    product_id=None
                )
            )
            with pytest.raises(IntegrityError):
                db.commit()
    finally:
        Base.metadata.drop_all(engine)
        engine.dispose()
