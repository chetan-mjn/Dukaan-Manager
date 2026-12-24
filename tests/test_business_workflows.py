from datetime import date

from app.core.security import create_access_token
from app.models import CustomerPayment, SupplierPayment


def _headers(user):
    return {"Authorization": f"Bearer {create_access_token(user.id)}"}


def _product(client, headers, *, name, opening_stock=0, minimum_stock_level=0):
    response = client.post(
        "/api/v1/products",
        headers=headers,
        json={
            "name": name,
            "selling_price": "10.00",
            "purchase_price": "4.00",
            "unit": "piece",
            "opening_stock": opening_stock,
            "minimum_stock_level": minimum_stock_level
        }
    )
    assert response.status_code == 201
    return response.json()


def test_accounts_payments_dashboard_reports_and_bill(
    auth_client,
    test_db,
    create_shop_user
):
    owner = create_shop_user("Business Owner", "business-owner@example.com")
    headers = _headers(owner)
    customer_response = auth_client.post(
        "/api/v1/customers",
        headers=headers,
        json={"name": "Customer", "credit_limit": "10.00"}
    )
    supplier_response = auth_client.post(
        "/api/v1/suppliers",
        headers=headers,
        json={"name": "Supplier"}
    )
    assert customer_response.status_code == 201
    assert supplier_response.status_code == 201
    customer = customer_response.json()
    supplier = supplier_response.json()
    product = _product(
        auth_client,
        headers,
        name="Stocked Item",
        opening_stock=5,
        minimum_stock_level=6
    )

    sale_response = auth_client.post(
        "/api/v1/sales",
        headers=headers,
        json={
            "customer_id": customer["id"],
            "lines": [{
                "product_id": product["id"],
                "sale_qty": 2,
                "sale_rate": 10
            }]
        }
    )
    assert sale_response.status_code == 201
    sale = sale_response.json()
    assert sale["total"] == "20.0000"
    assert sale["amount_received"] == "0"
    assert sale["balance_due"] == "20.0000"

    payment_response = auth_client.post(
        f"/api/v1/customers/{customer['id']}/payments",
        headers=headers,
        json={
            "sale_id": sale["id"],
            "amount": "5.00",
            "payment_mode": "upi",
            "reference": "UPI-1"
        }
    )
    assert payment_response.status_code == 201
    assert payment_response.json()["amount"] == "5.00"
    assert test_db.query(CustomerPayment).count() == 1
    updated_customer = auth_client.get(
        f"/api/v1/customers/{customer['id']}",
        headers=headers
    ).json()
    assert updated_customer["outstanding_balance"] == "15.0000"
    assert updated_customer["is_over_credit_limit"] is True

    purchase_response = auth_client.post(
        "/api/v1/purchases",
        headers=headers,
        json={
            "supplier_id": supplier["id"],
            "amount_paid": "3.00",
            "payment_mode": "cash",
            "lines": [{
                "product_id": product["id"],
                "purchase_qty": 2,
                "purchase_rate": 4
            }]
        }
    )
    assert purchase_response.status_code == 201
    assert purchase_response.json()["total"] == "8.0000"
    assert test_db.query(SupplierPayment).count() == 1
    updated_supplier = auth_client.get(
        f"/api/v1/suppliers/{supplier['id']}",
        headers=headers
    ).json()
    assert updated_supplier["outstanding_balance"] == "5.0000"

    stock = auth_client.get(
        "/api/v1/stock",
        headers=headers,
        params={"low_stock_only": True}
    ).json()
    item = next(row for row in stock["items"] if row["product_id"] == product["id"])
    assert item["balance_stock"] == "5.000"
    assert item["is_low_stock"] is True
    movements = auth_client.get(
        f"/api/v1/stock/products/{product['id']}/movements",
        headers=headers
    )
    assert movements.status_code == 200
    assert len(movements.json()["items"]) == 3
    adjustment = auth_client.post(
        f"/api/v1/stock/products/{product['id']}/adjustments",
        headers=headers,
        json={"quantity_delta": "-1", "reason": "Damaged item"}
    )
    assert adjustment.status_code == 201
    assert adjustment.json()["movement_type"] == "adjustment"
    rejected_adjustment = auth_client.post(
        f"/api/v1/stock/products/{product['id']}/adjustments",
        headers=headers,
        json={"quantity_delta": "-100", "reason": "Invalid count"}
    )
    assert rejected_adjustment.status_code == 409
    adjusted_stock = auth_client.get(
        "/api/v1/stock",
        headers=headers
    ).json()
    adjusted_item = next(
        row for row in adjusted_stock["items"]
        if row["product_id"] == product["id"]
    )
    assert adjusted_item["balance_stock"] == "4.000"

    dashboard = auth_client.get("/api/v1/dashboard", headers=headers)
    assert dashboard.status_code == 200
    assert dashboard.json()["low_stock_count"] == 1
    report_params = {
        "start_date": date.today().isoformat(),
        "end_date": date.today().isoformat()
    }
    sales_report = auth_client.get(
        "/api/v1/reports/sales",
        headers=headers,
        params=report_params
    )
    assert sales_report.status_code == 200
    assert sales_report.json()["total_sales"] == "20.0000"
    purchases_report = auth_client.get(
        "/api/v1/reports/purchases",
        headers=headers,
        params=report_params
    )
    assert purchases_report.status_code == 200
    assert purchases_report.json()["total_purchases"] == "8.0000"

    bill = auth_client.get(
        f"/api/v1/sales/{sale['id']}/bill.pdf",
        headers=headers
    )
    assert bill.status_code == 200
    assert bill.headers["content-type"] == "application/pdf"
    assert bill.content.startswith(b"%PDF")


def test_customer_and_supplier_records_are_shop_scoped(
    auth_client,
    create_shop_user
):
    owner = create_shop_user("Business Owner", "business-a@example.com")
    other_owner = create_shop_user("Other Owner", "business-b@example.com")
    owner_customer = auth_client.post(
        "/api/v1/customers",
        headers=_headers(owner),
        json={"name": "Private Customer"}
    ).json()
    owner_supplier = auth_client.post(
        "/api/v1/suppliers",
        headers=_headers(owner),
        json={"name": "Private Supplier"}
    ).json()
    assert auth_client.get(
        f"/api/v1/customers/{owner_customer['id']}",
        headers=_headers(other_owner)
    ).status_code == 404
    assert auth_client.get(
        f"/api/v1/suppliers/{owner_supplier['id']}",
        headers=_headers(other_owner)
    ).status_code == 404
