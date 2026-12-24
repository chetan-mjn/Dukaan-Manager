import os
from datetime import date, datetime, timedelta, timezone
from decimal import Decimal
from uuid import uuid4

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, func, select, text
from sqlalchemy.engine import make_url
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session, sessionmaker

from app.database.dependencies import get_db
from app.main import app
from app.models import (
    Product,
    PurchaseChild,
    PurchaseParent,
    SaleChild,
)

pytestmark = pytest.mark.skipif(
    not os.environ.get("POSTGRES_TEST_DATABASE_URL"),
    reason="POSTGRES_TEST_DATABASE_URL is required for PostgreSQL integration tests"
)


@pytest.fixture(scope="session")
def postgres_engine():
    url = make_url(os.environ["POSTGRES_TEST_DATABASE_URL"])
    if (
        url.database != "dukaan_manager_test"
        or url.host not in ("localhost", "127.0.0.1", "::1")
        or url.port != 5432
    ):
        pytest.fail(
            "PostgreSQL integration tests may only use the local "
            "dukaan_manager_test database"
        )

    engine = create_engine(url, pool_pre_ping=True)
    with engine.connect() as connection:
        identity = connection.execute(
            text(
                "SELECT current_database(), inet_server_addr()::text, "
                "inet_server_port()"
            )
        ).one()
        if tuple(identity) != ("dukaan_manager_test", "::1/128", 5432):
            pytest.fail(f"Unexpected PostgreSQL integration target: {identity}")
        revision = connection.execute(
            text("SELECT version_num FROM alembic_version")
        ).scalar_one()
        if revision != "62a362cd739c":
            pytest.fail(f"Unexpected test database revision: {revision}")

    yield engine
    engine.dispose()


@pytest.fixture
def postgres_client(postgres_engine):
    session_factory = sessionmaker(
        bind=postgres_engine,
        class_=Session,
        expire_on_commit=False
    )

    def override_get_db():
        with session_factory() as db:
            yield db

    previous_override = app.dependency_overrides.get(get_db)
    app.dependency_overrides[get_db] = override_get_db
    try:
        with TestClient(app) as client:
            yield client
    finally:
        if previous_override is None:
            app.dependency_overrides.pop(get_db, None)
        else:
            app.dependency_overrides[get_db] = previous_override


def register_owner(client: TestClient) -> tuple[dict, dict[str, str]]:
    unique = uuid4().hex
    registration = client.post(
        "/api/v1/auth/register",
        json={
            "name": "Integration Owner",
            "email": f"owner-{unique}@example.com",
            "password": "postgres-test-password-123",
            "shop_name": f"Integration Shop {unique}"
        }
    )
    assert registration.status_code == 201
    owner = registration.json()

    login = client.post(
        "/api/v1/auth/login",
        json={
            "email": owner["email"],
            "password": "postgres-test-password-123"
        }
    )
    assert login.status_code == 200
    headers = {"Authorization": f"Bearer {login.json()['access_token']}"}

    current_user = client.get("/api/v1/auth/me", headers=headers)
    current_shop = client.get("/api/v1/shops/me", headers=headers)
    assert current_user.status_code == 200
    assert current_shop.status_code == 200
    assert current_shop.json()["id"] == owner["shop_id"]
    return owner, headers


def create_product(
    client: TestClient,
    headers: dict[str, str],
    name: str
) -> dict:
    response = client.post(
        "/api/v1/products",
        headers=headers,
        json={
            "name": name,
            "selling_price": "10.00",
            "purchase_price": "4.00",
            "unit": "piece"
        }
    )
    assert response.status_code == 201
    return response.json()


def test_postgres_authentication_and_shop_retrieval(postgres_client):
    owner, headers = register_owner(postgres_client)
    phone = f"+91{9}{uuid4().int % 10**9:09d}"

    assert postgres_client.get("/api/v1/auth/me", headers=headers).json()[
        "shop_id"
    ] == owner["shop_id"]
    shop = postgres_client.get("/api/v1/shops/me", headers=headers).json()
    assert shop["name"].startswith("Integration Shop ")
    assert postgres_client.get("/api/v1/shops/me").status_code == 401
    update = postgres_client.patch(
        "/api/v1/shops/me",
        headers=headers,
        json={
            "owner_name": "Updated Integration Owner",
            "phone": phone,
            "address": "Test address",
            "business_category": "grocery",
            "gstin": "27ABCDE1234F1Z5"
        }
    )
    assert update.status_code == 200
    assert update.json()["owner_name"] == "Updated Integration Owner"
    assert update.json()["phone"] == phone
    assert update.json()["gstin"] == "27ABCDE1234F1Z5"
    assert postgres_client.get(
        "/api/v1/auth/me",
        headers=headers
    ).json()["mobile_number"] == phone


def test_postgres_category_and_product_crud_is_shop_scoped(
    postgres_client,
    postgres_engine
):
    owner, headers = register_owner(postgres_client)
    other_owner, other_headers = register_owner(postgres_client)

    category_response = postgres_client.post(
        "/api/v1/categories",
        headers=headers,
        json={"name": " Pantry "}
    )
    assert category_response.status_code == 201
    category = category_response.json()
    assert category["shop_id"] == owner["shop_id"]
    assert category["name"] == "Pantry"
    other_category = postgres_client.post(
        "/api/v1/categories",
        headers=other_headers,
        json={"name": "Other Shop Category"}
    ).json()

    cross_shop_product = Product(
        shop_id=owner["shop_id"],
        category_id=other_category["id"],
        name=f"Invalid Category Link {uuid4().hex}",
        selling_price=Decimal("1.00"),
        unit="piece"
    )
    with Session(postgres_engine) as db:
        db.add(cross_shop_product)
        with pytest.raises(IntegrityError):
            db.commit()
        db.rollback()

    updated_category = postgres_client.patch(
        f"/api/v1/categories/{category['id']}",
        headers=headers,
        json={"name": "Dry Goods"}
    )
    assert updated_category.status_code == 200
    assert updated_category.json()["name"] == "Dry Goods"
    assert postgres_client.get(
        f"/api/v1/categories/{category['id']}",
        headers=other_headers
    ).status_code == 404

    product_response = postgres_client.post(
        "/api/v1/products",
        headers=headers,
        json={
            "name": "Rice",
            "category_id": category["id"],
            "barcode": f"PG-{uuid4().hex}",
            "selling_price": "12.50",
            "purchase_price": "8.00",
            "unit": "bag"
        }
    )
    assert product_response.status_code == 201
    product = product_response.json()
    assert product["shop_id"] == owner["shop_id"]
    assert product["category_id"] == category["id"]

    updated_product = postgres_client.patch(
        f"/api/v1/products/{product['id']}",
        headers=headers,
        json={"name": "Brown Rice", "selling_price": "13.25"}
    )
    assert updated_product.status_code == 200
    assert updated_product.json()["name"] == "Brown Rice"
    assert updated_product.json()["selling_price"] == "13.25"
    assert postgres_client.get(
        f"/api/v1/products/{product['id']}",
        headers=other_headers
    ).status_code == 404

    deleted = postgres_client.delete(
        f"/api/v1/products/{product['id']}",
        headers=headers
    )
    assert deleted.status_code == 204
    assert postgres_client.get(
        f"/api/v1/products/{product['id']}?is_active=false",
        headers=headers
    ).status_code == 200
    unassigned = postgres_client.patch(
        f"/api/v1/products/{product['id']}",
        headers=headers,
        json={"category_id": None}
    )
    assert unassigned.status_code == 200
    assert postgres_client.delete(
        f"/api/v1/categories/{category['id']}",
        headers=headers
    ).status_code == 204
    assert other_owner["shop_id"] != owner["shop_id"]


def test_postgres_purchase_totals_mutations_and_shop_isolation(
    postgres_client
):
    owner, headers = register_owner(postgres_client)
    other_owner, other_headers = register_owner(postgres_client)
    rice = create_product(postgres_client, headers, "Rice")
    flour = create_product(postgres_client, headers, "Flour")
    other_product = create_product(postgres_client, other_headers, "Other")

    created = postgres_client.post(
        "/api/v1/purchases",
        headers=headers,
        json={
            "supplier": "Initial Supplier",
            "lines": [
                {"product_id": rice["id"], "purchase_qty": 10, "purchase_rate": 3},
                {"product_id": flour["id"], "purchase_qty": 5, "purchase_rate": 4}
            ]
        }
    )
    assert created.status_code == 201
    purchase = created.json()
    assert purchase["total"] == "50.0000"
    assert [line["purchase_amt"] for line in purchase["children"]] == [
        "30.0000",
        "20.0000"
    ]

    header_update = postgres_client.patch(
        f"/api/v1/purchases/{purchase['id']}",
        headers=headers,
        json={
            "supplier": "Updated Supplier",
            "purchase_date": "2026-12-18T10:00:00"
        }
    )
    assert header_update.status_code == 200
    assert header_update.json()["supplier"] == "Updated Supplier"

    first_line = purchase["children"][0]
    edited = postgres_client.patch(
        f"/api/v1/purchases/{purchase['id']}/lines/{first_line['id']}",
        headers=headers,
        json={"purchase_qty": 4}
    )
    assert edited.status_code == 200
    assert edited.json()["children"][0]["purchase_amt"] == "12.0000"
    assert edited.json()["total"] == "32.0000"

    added = postgres_client.post(
        f"/api/v1/purchases/{purchase['id']}/lines",
        headers=headers,
        json={"product_id": rice["id"], "purchase_qty": 2, "purchase_rate": 5}
    )
    assert added.status_code == 201
    assert added.json()["total"] == "42.0000"

    deleted = postgres_client.delete(
        f"/api/v1/purchases/{purchase['id']}/lines/"
        f"{purchase['children'][1]['id']}",
        headers=headers
    )
    assert deleted.status_code == 200
    assert deleted.json()["total"] == "22.0000"
    assert postgres_client.get(
        f"/api/v1/purchases/{purchase['id']}",
        headers=other_headers
    ).status_code == 404

    before = postgres_client.get(
        "/api/v1/purchases",
        headers=headers
    ).json()["total"]
    invalid = postgres_client.post(
        "/api/v1/purchases",
        headers=headers,
        json={
            "lines": [{
                "product_id": other_product["id"],
                "purchase_qty": 1,
                "purchase_rate": 1
            }]
        }
    )
    assert invalid.status_code == 404
    assert postgres_client.get(
        "/api/v1/purchases",
        headers=headers
    ).json()["total"] == before


def test_postgres_sale_totals_and_stock_aggregation(postgres_client):
    owner, headers = register_owner(postgres_client)
    other_owner, other_headers = register_owner(postgres_client)
    rice = create_product(postgres_client, headers, "Same Name")
    tea = create_product(postgres_client, headers, "Same Name")
    unused = create_product(postgres_client, headers, "Unused")
    other_product = create_product(postgres_client, other_headers, "Other Shop")
    category = postgres_client.post(
        "/api/v1/categories",
        headers=headers,
        json={"name": "Beverages"}
    ).json()
    categorized_tea = postgres_client.patch(
        f"/api/v1/products/{tea['id']}",
        headers=headers,
        json={"category_id": category["id"]}
    )
    assert categorized_tea.status_code == 200
    customer = postgres_client.post(
        "/api/v1/customers",
        headers=headers,
        json={"name": "Integration Customer"}
    ).json()

    purchase = postgres_client.post(
        "/api/v1/purchases",
        headers=headers,
        json={
            "lines": [
                {"product_id": rice["id"], "purchase_qty": 8, "purchase_rate": 2},
                {"product_id": tea["id"], "purchase_qty": 3, "purchase_rate": 2}
            ]
        }
    )
    assert purchase.status_code == 201
    assert purchase.json()["total"] == "22.0000"

    sale = postgres_client.post(
        "/api/v1/sales",
        headers=headers,
        json={
            "customer": "Walk-in",
            "customer_id": customer["id"],
            "lines": [
                {"product_id": rice["id"], "sale_qty": 2, "sale_rate": 5},
                {"product_id": tea["id"], "sale_qty": 1, "sale_rate": 7}
            ]
        }
    )
    assert sale.status_code == 201
    assert sale.json()["total"] == "17.0000"

    updated_header = postgres_client.patch(
        f"/api/v1/sales/{sale.json()['id']}",
        headers=headers,
        json={
            "customer": "Updated Walk-in",
            "sale_date": "2026-12-19T12:30:00"
        }
    )
    assert updated_header.status_code == 200
    assert updated_header.json()["customer"] == "Updated Walk-in"

    edited = postgres_client.patch(
        f"/api/v1/sales/{sale.json()['id']}/lines/"
        f"{sale.json()['children'][0]['id']}",
        headers=headers,
        json={"sale_qty": 3}
    )
    assert edited.status_code == 200
    assert edited.json()["children"][0]["sale_amt"] == "15.0000"
    assert edited.json()["total"] == "22.0000"

    deleted = postgres_client.delete(
        f"/api/v1/sales/{sale.json()['id']}/lines/"
        f"{sale.json()['children'][1]['id']}",
        headers=headers
    )
    assert deleted.status_code == 200
    assert deleted.json()["total"] == "15.0000"

    stock = postgres_client.get("/api/v1/stock", headers=headers)
    assert stock.status_code == 200
    items = {item["product_id"]: item for item in stock.json()["items"]}
    assert items[rice["id"]]["balance_stock"] == "5.000"
    assert items[tea["id"]]["balance_stock"] == "3.000"
    assert items[unused["id"]]["balance_stock"] == "0.000"
    assert items[tea["id"]]["category_name"] == "Beverages"
    assert items[tea["id"]]["unit"] == "piece"
    searched = postgres_client.get(
        "/api/v1/stock",
        headers=headers,
        params={"search": "same name", "is_active": True}
    )
    assert searched.status_code == 200
    assert {
        item["product_id"] for item in searched.json()["items"]
    } == {rice["id"], tea["id"]}
    categorized = postgres_client.get(
        "/api/v1/stock",
        headers=headers,
        params={"category_id": category["id"]}
    )
    assert [
        item["product_id"] for item in categorized.json()["items"]
    ] == [tea["id"]]
    assert other_product["id"] not in items
    assert len([
        item for item in stock.json()["items"]
        if item["product_name"] == "Same Name"
    ]) == 2
    assert postgres_client.get(
        "/api/v1/stock",
        headers=other_headers
    ).json()["items"][0]["product_id"] == other_product["id"]


def test_postgres_constraints_and_rollback_preserve_parent_rows(
    postgres_client,
    postgres_engine
):
    owner, headers = register_owner(postgres_client)
    other_owner, other_headers = register_owner(postgres_client)
    local_product = create_product(postgres_client, headers, "Local")
    foreign_product = create_product(postgres_client, other_headers, "Foreign")
    purchase = postgres_client.post(
        "/api/v1/purchases",
        headers=headers,
        json={}
    )
    assert purchase.status_code == 201

    with Session(postgres_engine) as db:
        initial_children = db.scalar(
            select(func.count()).select_from(PurchaseChild).where(
                PurchaseChild.shop_id == owner["shop_id"]
            )
        )
        db.add(
            PurchaseChild(
                shop_id=owner["shop_id"],
                purchase_id=purchase.json()["id"],
                product_id=foreign_product["id"]
            )
        )
        with pytest.raises(IntegrityError):
            db.commit()
        db.rollback()
        assert db.scalar(
            select(func.count()).select_from(PurchaseChild).where(
                PurchaseChild.shop_id == owner["shop_id"]
            )
        ) == initial_children

        db.add(
            SaleChild(
                shop_id=owner["shop_id"],
                sale_id=2_147_483_647,
                product_id=local_product["id"]
            )
        )
        with pytest.raises(IntegrityError):
            db.commit()
        db.rollback()
        assert db.scalar(
            select(func.count()).select_from(SaleChild).where(
                SaleChild.shop_id == owner["shop_id"]
            )
        ) == 0


def test_postgres_cancellation_preserves_history_and_updates_stock(
    postgres_client
):
    owner, headers = register_owner(postgres_client)
    product = create_product(postgres_client, headers, "Cancellation Item")
    customer = postgres_client.post(
        "/api/v1/customers",
        headers=headers,
        json={"name": "Cancellation Customer"}
    ).json()

    purchase = postgres_client.post(
        "/api/v1/purchases",
        headers=headers,
        json={
            "supplier": "Void Purchase",
            "lines": [
                {"product_id": product["id"], "purchase_qty": 10, "purchase_rate": 2}
            ]
        }
    )
    assert purchase.status_code == 201

    sale = postgres_client.post(
        "/api/v1/sales",
        headers=headers,
        json={
            "customer": "Void Sale",
            "customer_id": customer["id"],
            "lines": [
                {"product_id": product["id"], "sale_qty": 4, "sale_rate": 3}
            ]
        }
    )
    assert sale.status_code == 201

    stock = postgres_client.get("/api/v1/stock", headers=headers).json()
    item = next(
        row for row in stock["items"] if row["product_id"] == product["id"]
    )
    assert item["balance_stock"] == "6.000"

    assert postgres_client.post(
        f"/api/v1/purchases/{purchase.json()['id']}/cancel",
        headers=headers,
        json={"reason": "Would make stock negative"}
    ).status_code == 409
    cancelled_sale = postgres_client.post(
        f"/api/v1/sales/{sale.json()['id']}/cancel",
        headers=headers,
        json={}
    )
    assert cancelled_sale.status_code == 200
    assert cancelled_sale.json()["cancelled_at"] is not None
    assert cancelled_sale.json()["cancellation_reason"] is None
    assert postgres_client.post(
        f"/api/v1/sales/{sale.json()['id']}/lines",
        headers=headers,
        json={"product_id": product["id"], "sale_qty": 1, "sale_rate": 3}
    ).status_code == 409
    cancelled_purchase = postgres_client.post(
        f"/api/v1/purchases/{purchase.json()['id']}/cancel",
        headers=headers,
        json={"reason": "Supplier cancelled"}
    )
    assert cancelled_purchase.status_code == 200
    assert cancelled_purchase.json()["cancelled_at"] is not None
    assert cancelled_purchase.json()["cancellation_reason"] == "Supplier cancelled"
    assert cancelled_purchase.json()["total"] == "20.0000"
    assert postgres_client.patch(
        f"/api/v1/purchases/{purchase.json()['id']}",
        headers=headers,
        json={"supplier": "Should fail"}
    ).status_code == 409
    assert postgres_client.post(
        f"/api/v1/purchases/{purchase.json()['id']}/cancel",
        headers=headers,
        json={}
    ).status_code == 409

    stock = postgres_client.get("/api/v1/stock", headers=headers).json()
    item = next(
        row for row in stock["items"] if row["product_id"] == product["id"]
    )
    assert item["total_purchase_qty"] == "0.000"
    assert item["total_sale_qty"] == "0.000"
    assert item["balance_stock"] == "0.000"


def test_postgres_accounts_reports_adjustments_and_bill(postgres_client):
    owner, headers = register_owner(postgres_client)
    other_owner, other_headers = register_owner(postgres_client)
    customer = postgres_client.post(
        "/api/v1/customers",
        headers=headers,
        json={"name": "Credit Customer", "credit_limit": "50.00"}
    ).json()
    supplier = postgres_client.post(
        "/api/v1/suppliers",
        headers=headers,
        json={"name": "Primary Supplier"}
    ).json()
    product_response = postgres_client.post(
        "/api/v1/products",
        headers=headers,
        json={
            "name": "Taxable Product",
            "selling_price": "10.00",
            "purchase_price": "4.00",
            "unit": "piece",
            "gst_rate": "18.00",
            "opening_stock": "10.000",
            "minimum_stock_level": "12.000"
        }
    )
    assert product_response.status_code == 201
    product = product_response.json()

    sale = postgres_client.post(
        "/api/v1/sales",
        headers=headers,
        json={
            "customer_id": customer["id"],
            "due_date": (
                datetime.now(timezone.utc) - timedelta(days=2)
            ).isoformat(),
            "lines": [{
                "product_id": product["id"],
                "sale_qty": 2,
                "sale_rate": 10,
                "discount_percent": 10
            }]
        }
    )
    assert sale.status_code == 201
    assert sale.json()["total"] == "21.2400"
    assert sale.json()["children"][0]["discount_amount"] == "2.00"
    assert sale.json()["children"][0]["tax_amount"] == "3.24"
    insufficient = postgres_client.post(
        "/api/v1/sales",
        headers=headers,
        json={
            "customer_id": customer["id"],
            "lines": [{
                "product_id": product["id"],
                "sale_qty": 100,
                "sale_rate": 10
            }]
        }
    )
    assert insufficient.status_code == 409
    payment = postgres_client.post(
        f"/api/v1/customers/{customer['id']}/payments",
        headers=headers,
        json={
            "amount": "5.00",
            "payment_mode": "upi",
            "sale_id": sale.json()["id"]
        }
    )
    assert payment.status_code == 201
    account = postgres_client.get(
        f"/api/v1/customers/{customer['id']}",
        headers=headers
    )
    assert account.json()["outstanding_balance"] == "16.2400"
    assert account.json()["overdue_balance"] == "16.2400"
    assert postgres_client.get(
        f"/api/v1/customers/{customer['id']}/ledger",
        headers=headers
    ).status_code == 200
    assert postgres_client.get(
        f"/api/v1/customers/{customer['id']}",
        headers=other_headers
    ).status_code == 404

    purchase = postgres_client.post(
        "/api/v1/purchases",
        headers=headers,
        json={
            "supplier_id": supplier["id"],
            "amount_paid": "2.00",
            "lines": [{
                "product_id": product["id"],
                "purchase_qty": 3,
                "purchase_rate": 4
            }]
        }
    )
    assert purchase.status_code == 201
    assert purchase.json()["total"] == "14.1600"
    assert postgres_client.get(
        f"/api/v1/suppliers/{supplier['id']}",
        headers=headers
    ).json()["outstanding_balance"] == "12.1600"
    assert postgres_client.get(
        f"/api/v1/suppliers/{supplier['id']}",
        headers=other_headers
    ).status_code == 404
    assert postgres_client.get(
        f"/api/v1/suppliers/{supplier['id']}/ledger",
        headers=headers
    ).status_code == 200

    stock = postgres_client.get(
        "/api/v1/stock",
        headers=headers,
        params={"low_stock_only": True}
    ).json()
    item = next(row for row in stock["items"] if row["product_id"] == product["id"])
    assert item["balance_stock"] == "11.000"
    adjustment = postgres_client.post(
        f"/api/v1/stock/products/{product['id']}/adjustments",
        headers=headers,
        json={"quantity_delta": "-1", "reason": "Damaged stock"}
    )
    assert adjustment.status_code == 201
    assert postgres_client.post(
        f"/api/v1/stock/products/{product['id']}/adjustments",
        headers=headers,
        json={"quantity_delta": "-100", "reason": "Invalid count"}
    ).status_code == 409
    assert postgres_client.get(
        f"/api/v1/stock/products/{product['id']}/movements",
        headers=other_headers
    ).status_code == 404

    dashboard = postgres_client.get("/api/v1/dashboard", headers=headers)
    assert dashboard.status_code == 200
    assert dashboard.json()["low_stock_count"] == 1
    today = date.today().isoformat()
    report = postgres_client.get(
        "/api/v1/reports/sales",
        headers=headers,
        params={"start_date": today, "end_date": today}
    )
    assert report.status_code == 200
    assert report.json()["total_sales"] == "21.2400"
    pdf = postgres_client.get(
        f"/api/v1/sales/{sale.json()['id']}/bill.pdf",
        headers=headers
    )
    assert pdf.status_code == 200
    assert pdf.headers["content-type"] == "application/pdf"
    assert pdf.content.startswith(b"%PDF")
    inactive_product = postgres_client.post(
        "/api/v1/products",
        headers=headers,
        json={
            "name": "Inactive Product",
            "selling_price": "1.00",
            "unit": "piece"
        }
    ).json()
    assert postgres_client.patch(
        f"/api/v1/products/{inactive_product['id']}",
        headers=headers,
        json={"is_active": False}
    ).status_code == 200
    assert postgres_client.post(
        "/api/v1/sales",
        headers=headers,
        json={
            "customer_id": customer["id"],
            "lines": [{
                "product_id": inactive_product["id"],
                "sale_qty": 1,
                "sale_rate": 1
            }]
        }
    ).status_code == 409
