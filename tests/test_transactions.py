from app.core.security import create_access_token
from app.models import PurchaseChild, SaleChild


def auth_headers(user):
    return {"Authorization": f"Bearer {create_access_token(user.id)}"}


def add_product(client, headers, name="Tea"):
    response = client.post(
        "/api/v1/products",
        headers=headers,
        json={
            "name": name,
            "selling_price": "10.00",
            "purchase_price": None,
            "unit": "piece"
        }
    )
    assert response.status_code == 201
    return response.json()


def test_purchase_creation_line_recalculation_delete_and_shop_isolation(
    auth_client,
    test_db,
    create_shop_user
):
    owner = create_shop_user("Shop Owner", "purchase-owner@example.com")
    other_owner = create_shop_user("Other Owner", "purchase-other@example.com")
    headers = auth_headers(owner)
    other_headers = auth_headers(other_owner)
    first_product = add_product(auth_client, headers, "Tea")
    second_product = add_product(auth_client, headers, "Tea")
    other_product = add_product(auth_client, other_headers, "Other Tea")

    created = auth_client.post(
        "/api/v1/purchases",
        headers=headers,
        json={
            "supplier": "Supplier",
            "lines": [
                {
                    "product_id": first_product["id"],
                    "purchase_qty": 10,
                    "purchase_rate": 3
                },
                {
                    "product_id": second_product["id"],
                    "purchase_qty": 5,
                    "purchase_rate": 4
                }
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
    assert [line["product_name"] for line in purchase["children"]] == [
        "Tea",
        "Tea"
    ]

    updated = auth_client.patch(
        (
            f"/api/v1/purchases/{purchase['id']}/lines/"
            f"{purchase['children'][0]['id']}"
        ),
        headers=headers,
        json={"purchase_qty": 4, "purchase_rate": 3}
    )
    assert updated.status_code == 200
    assert updated.json()["children"][0]["purchase_amt"] == "12.0000"
    assert updated.json()["total"] == "32.0000"

    wrong_shop_product = auth_client.patch(
        (
            f"/api/v1/purchases/{purchase['id']}/lines/"
            f"{purchase['children'][0]['id']}"
        ),
        headers=headers,
        json={"product_id": other_product["id"]}
    )
    hidden_purchase = auth_client.get(
        f"/api/v1/purchases/{purchase['id']}",
        headers=other_headers
    )
    assert wrong_shop_product.status_code == 404
    assert hidden_purchase.status_code == 404

    deleted = auth_client.delete(
        (
            f"/api/v1/purchases/{purchase['id']}/lines/"
            f"{purchase['children'][1]['id']}"
        ),
        headers=headers
    )
    assert deleted.status_code == 200
    assert len([
        line for line in deleted.json()["children"]
        if line["cancelled_at"] is None
    ]) == 1
    assert deleted.json()["total"] == "12.0000"

    emptied = auth_client.delete(
        (
            f"/api/v1/purchases/{purchase['id']}/lines/"
            f"{purchase['children'][0]['id']}"
        ),
        headers=headers
    )
    assert emptied.status_code == 200
    assert emptied.json()["children"][0]["cancelled_at"] is not None
    assert emptied.json()["children"][1]["cancelled_at"] is not None
    assert emptied.json()["total"] is None

    invalid_product = auth_client.post(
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
    assert invalid_product.status_code == 404
    assert auth_client.get(
        "/api/v1/purchases",
        headers=headers
    ).json()["total"] == 1
    assert test_db.query(PurchaseChild).count() == 2
    assert all(
        line.cancelled_at is not None
        for line in test_db.query(PurchaseChild).all()
    )


def test_sale_creation_amounts_totals_and_null_optional_fields(
    auth_client,
    test_db,
    create_shop_user
):
    owner = create_shop_user("Shop Owner", "sale-owner@example.com")
    headers = auth_headers(owner)
    first_product = add_product(auth_client, headers, "Bread")
    second_product = add_product(auth_client, headers, "Milk")
    unused_product = add_product(auth_client, headers, "Rice")
    customer = auth_client.post(
        "/api/v1/customers",
        headers=headers,
        json={"name": "Sale Test Customer"}
    ).json()
    purchase = auth_client.post(
        "/api/v1/purchases",
        headers=headers,
        json={
            "lines": [
                {
                    "product_id": first_product["id"],
                    "purchase_qty": 10,
                    "purchase_rate": 3
                },
                {
                    "product_id": second_product["id"],
                    "purchase_qty": 5,
                    "purchase_rate": 4
                }
            ]
        }
    )
    assert purchase.status_code == 201

    created = auth_client.post(
        "/api/v1/sales",
        headers=headers,
        json={
            "customer": "Customer",
            "customer_id": customer["id"],
            "lines": [
                {
                    "product_id": first_product["id"],
                    "sale_qty": 3,
                    "sale_rate": 5
                },
                {
                    "product_id": second_product["id"],
                    "sale_qty": 2,
                    "sale_rate": 7
                }
            ]
        }
    )

    assert created.status_code == 201
    sale = created.json()
    assert sale["total"] == "29.0000"
    assert [line["sale_amt"] for line in sale["children"]] == [
        "15.0000",
        "14.0000"
    ]
    updated = auth_client.patch(
        f"/api/v1/sales/{sale['id']}/lines/{sale['children'][0]['id']}",
        headers=headers,
        json={"sale_qty": 4}
    )
    assert updated.status_code == 200
    assert updated.json()["children"][0]["sale_amt"] == "20.0000"
    assert updated.json()["total"] == "34.0000"

    stock = auth_client.get("/api/v1/stock", headers=headers)
    stock_items = {
        row["product_id"]: row for row in stock.json()["items"]
    }
    assert stock_items[first_product["id"]]["total_sale_qty"] == "4.000"
    assert stock_items[first_product["id"]]["balance_stock"] == "6.000"
    assert stock_items[second_product["id"]]["total_sale_qty"] == "2.000"
    assert stock_items[unused_product["id"]]["total_purchase_qty"] == "0.000"
    assert stock_items[unused_product["id"]]["total_sale_qty"] == "0.000"
    assert stock_items[unused_product["id"]]["balance_stock"] == "0.000"

    emptied_line = auth_client.patch(
        f"/api/v1/sales/{sale['id']}/lines/{sale['children'][1]['id']}",
        headers=headers,
        json={"sale_qty": None, "sale_rate": None}
    )
    assert emptied_line.status_code == 200
    assert emptied_line.json()["children"][1]["sale_amt"] is None
    assert emptied_line.json()["total"] == "20.0000"

    deleted = auth_client.delete(
        f"/api/v1/sales/{sale['id']}/lines/{sale['children'][0]['id']}",
        headers=headers
    )
    assert deleted.status_code == 200
    assert deleted.json()["total"] is None
    assert test_db.query(SaleChild).count() == 2
    assert test_db.query(SaleChild).filter(
        SaleChild.cancelled_at.is_not(None)
    ).count() == 1


def test_stock_aggregates_by_product_id_and_is_shop_scoped(
    auth_client,
    create_shop_user
):
    owner = create_shop_user("Shop Owner", "stock-owner@example.com")
    other_owner = create_shop_user("Other Owner", "stock-other@example.com")
    headers = auth_headers(owner)
    other_headers = auth_headers(other_owner)
    first_product = add_product(auth_client, headers, "Same Name")
    second_product = add_product(auth_client, headers, "Same Name")
    other_product = add_product(auth_client, other_headers, "Other")

    purchase = auth_client.post(
        "/api/v1/purchases",
        headers=headers,
        json={
            "lines": [
                {
                    "product_id": first_product["id"],
                    "purchase_qty": 8,
                    "purchase_rate": 2
                },
                {
                    "product_id": second_product["id"],
                    "purchase_qty": 3,
                    "purchase_rate": 2
                }
            ]
        }
    )
    sale = auth_client.post(
        "/api/v1/sales",
        headers=headers,
        json={
            "lines": [
                {
                    "product_id": first_product["id"],
                    "sale_qty": 2,
                    "sale_rate": 4
                }
            ]
        }
    )
    assert purchase.status_code == 201
    assert sale.status_code == 201

    own_stock = auth_client.get("/api/v1/stock", headers=headers)
    other_stock = auth_client.get("/api/v1/stock", headers=other_headers)
    own_items = {
        row["product_id"]: row for row in own_stock.json()["items"]
    }
    assert own_items[first_product["id"]]["balance_stock"] == "6.000"
    assert own_items[second_product["id"]]["balance_stock"] == "3.000"
    assert len([
        row for row in own_stock.json()["items"]
        if row["product_name"] == "Same Name"
    ]) == 2
    assert all(
        row["product_id"] != other_product["id"]
        for row in own_stock.json()["items"]
    )
    assert [
        row["product_id"] for row in other_stock.json()["items"]
    ] == [other_product["id"]]


def test_transaction_endpoints_require_authentication_and_keep_parent_optional(
    auth_client,
    create_shop_user
):
    unauthenticated = auth_client.get("/api/v1/stock")
    assert unauthenticated.status_code == 401

    owner = create_shop_user("Shop Owner", "optional-owner@example.com")
    headers = auth_headers(owner)
    purchase = auth_client.post("/api/v1/purchases", headers=headers, json={})
    sale = auth_client.post("/api/v1/sales", headers=headers, json={})

    assert purchase.status_code == 201
    assert purchase.json()["supplier"] is None
    assert purchase.json()["purchase_date"] is None
    assert purchase.json()["total"] is None
    assert sale.status_code == 201
    assert sale.json()["customer"] is None
    assert sale.json()["sale_date"] is None
    assert sale.json()["total"] is None
