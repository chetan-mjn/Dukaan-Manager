from decimal import Decimal

from sqlalchemy import select

from app.core.security import create_access_token
from app.models import Category, Product


def auth_headers(user):
    return {"Authorization": f"Bearer {create_access_token(user.id)}"}


def product_payload(name="Sample Product", **overrides):
    payload = {
        "name": name,
        "barcode": None,
        "selling_price": "12.50",
        "purchase_price": "8.25",
        "unit": "piece"
    }
    return {**payload, **overrides}


def create_category(client, headers, name="Food"):
    response = client.post(
        "/api/v1/categories",
        headers=headers,
        json={"name": name}
    )
    assert response.status_code == 201
    return response.json()


def test_product_crud_uses_decimal_prices_and_deactivates(
    auth_client,
    test_db,
    create_shop_user
):
    owner = create_shop_user("Shop Owner", "owner@example.com")
    headers = auth_headers(owner)
    category = create_category(auth_client, headers)

    created = auth_client.post(
        "/api/v1/products",
        headers=headers,
        json=product_payload(
            name="Rice",
            barcode="rice-001",
            category_id=category["id"],
            shop_id=999
        )
    )

    assert created.status_code == 201
    product = created.json()
    assert product["shop_id"] == owner.shop_id
    assert product["category_id"] == category["id"]
    assert product["selling_price"] == "12.50"
    assert product["purchase_price"] == "8.25"
    assert product["is_active"] is True

    fetched = auth_client.get(
        f"/api/v1/products/{product['id']}",
        headers=headers
    )
    assert fetched.status_code == 200
    assert fetched.json()["id"] == product["id"]

    updated = auth_client.patch(
        f"/api/v1/products/{product['id']}",
        headers=headers,
        json={"selling_price": "13.75", "purchase_price": None}
    )
    assert updated.status_code == 200
    assert updated.json()["selling_price"] == "13.75"
    assert updated.json()["purchase_price"] is None

    deleted = auth_client.delete(
        f"/api/v1/products/{product['id']}",
        headers=headers
    )
    assert deleted.status_code == 204
    hidden_barcode = auth_client.get(
        "/api/v1/products/barcode/rice-001",
        headers=headers
    )
    existing_barcode = auth_client.get(
        "/api/v1/products/barcode/rice-001?include_inactive=true",
        headers=headers
    )
    active_products = auth_client.get(
        "/api/v1/products",
        headers=headers
    )
    inactive_products = auth_client.get(
        "/api/v1/products?is_active=false",
        headers=headers
    )
    assert hidden_barcode.status_code == 404
    assert existing_barcode.status_code == 200
    assert existing_barcode.json()["is_active"] is False
    assert active_products.json()["total"] == 0
    assert inactive_products.json()["total"] == 1
    stored_product = test_db.get(Product, product["id"])
    assert stored_product is not None
    assert stored_product.is_active is False
    assert stored_product.selling_price == Decimal("13.75")


def test_product_search_pagination_and_barcode_lookup(
    auth_client,
    create_shop_user
):
    owner = create_shop_user("Shop Owner", "owner@example.com")
    other_owner = create_shop_user("Other Owner", "other@example.com")
    owner_headers = auth_headers(owner)
    other_headers = auth_headers(other_owner)
    for name, barcode in (
        ("Whole Milk", "milk-001"),
        ("Oat Milk", "milk-002"),
        ("Bread", "bread-001")
    ):
        response = auth_client.post(
            "/api/v1/products",
            headers=owner_headers,
            json=product_payload(name=name, barcode=barcode)
        )
        assert response.status_code == 201

    search = auth_client.get(
        "/api/v1/products?search=milk&offset=0&limit=1",
        headers=owner_headers
    )
    assert search.status_code == 200
    assert search.json()["total"] == 2
    assert len(search.json()["items"]) == 1
    assert search.json()["items"][0]["name"] == "Whole Milk"

    next_page = auth_client.get(
        "/api/v1/products?search=milk&offset=1&limit=1",
        headers=owner_headers
    )
    assert next_page.json()["items"][0]["name"] == "Oat Milk"

    by_barcode = auth_client.get(
        "/api/v1/products/barcode/milk-001",
        headers=owner_headers
    )
    hidden_barcode = auth_client.get(
        "/api/v1/products/barcode/milk-001",
        headers=other_headers
    )
    hidden_inactive_barcode = auth_client.get(
        "/api/v1/products/barcode/milk-001?include_inactive=true",
        headers=other_headers
    )
    assert by_barcode.status_code == 200
    assert by_barcode.json()["name"] == "Whole Milk"
    assert hidden_barcode.status_code == 404
    assert hidden_inactive_barcode.status_code == 404


def test_barcode_is_unique_within_shop_and_optional(
    auth_client,
    create_shop_user
):
    owner = create_shop_user("Shop Owner", "owner@example.com")
    other_owner = create_shop_user("Other Owner", "other@example.com")
    owner_headers = auth_headers(owner)
    other_headers = auth_headers(other_owner)

    first = auth_client.post(
        "/api/v1/products",
        headers=owner_headers,
        json=product_payload(name="First", barcode="shared-code")
    )
    duplicate = auth_client.post(
        "/api/v1/products",
        headers=owner_headers,
        json=product_payload(name="Duplicate", barcode="shared-code")
    )
    same_code_other_shop = auth_client.post(
        "/api/v1/products",
        headers=other_headers,
        json=product_payload(name="Other Shop", barcode="shared-code")
    )
    no_barcode_one = auth_client.post(
        "/api/v1/products",
        headers=owner_headers,
        json=product_payload(name="No Barcode One", barcode="")
    )
    no_barcode_two = auth_client.post(
        "/api/v1/products",
        headers=owner_headers,
        json=product_payload(name="No Barcode Two")
    )

    assert first.status_code == 201
    assert duplicate.status_code == 409
    assert same_code_other_shop.status_code == 201
    assert no_barcode_one.status_code == 201
    assert no_barcode_two.status_code == 201
    assert no_barcode_one.json()["barcode"] is None


def test_product_and_category_access_is_shop_scoped(
    auth_client,
    create_shop_user
):
    owner = create_shop_user("Shop Owner", "owner@example.com")
    other_owner = create_shop_user("Other Owner", "other@example.com")
    owner_headers = auth_headers(owner)
    other_headers = auth_headers(other_owner)
    own_category = create_category(auth_client, owner_headers, "Own")
    other_category = create_category(auth_client, other_headers, "Other")
    created = auth_client.post(
        "/api/v1/products",
        headers=owner_headers,
        json=product_payload(category_id=own_category["id"])
    )
    product_id = created.json()["id"]

    other_category_assignment = auth_client.post(
        "/api/v1/products",
        headers=owner_headers,
        json=product_payload(
            name="Invalid Assignment",
            category_id=other_category["id"]
        )
    )
    other_shop_get = auth_client.get(
        f"/api/v1/products/{product_id}",
        headers=other_headers
    )
    other_shop_patch = auth_client.patch(
        f"/api/v1/products/{product_id}",
        headers=other_headers,
        json={"name": "Changed"}
    )
    other_shop_delete = auth_client.delete(
        f"/api/v1/products/{product_id}",
        headers=other_headers
    )
    other_shop_list = auth_client.get(
        "/api/v1/products",
        headers=other_headers
    )
    invalid_category_update = auth_client.patch(
        f"/api/v1/products/{product_id}",
        headers=owner_headers,
        json={"category_id": other_category["id"]}
    )

    assert other_category_assignment.status_code == 404
    assert other_shop_get.status_code == 404
    assert other_shop_patch.status_code == 404
    assert other_shop_delete.status_code == 404
    assert other_shop_list.json()["total"] == 0
    assert invalid_category_update.status_code == 404


def test_product_validation_and_category_delete_safety(
    auth_client,
    test_db,
    create_shop_user
):
    owner = create_shop_user("Shop Owner", "owner@example.com")
    headers = auth_headers(owner)
    category = create_category(auth_client, headers)
    invalid_prices = auth_client.post(
        "/api/v1/products",
        headers=headers,
        json=product_payload(selling_price="-1")
    )
    excess_precision = auth_client.post(
        "/api/v1/products",
        headers=headers,
        json=product_payload(selling_price="1.234")
    )
    empty_patch = auth_client.patch(
        "/api/v1/products/1",
        headers=headers,
        json={}
    )
    product = auth_client.post(
        "/api/v1/products",
        headers=headers,
        json=product_payload(category_id=category["id"])
    )
    linked_category_delete = auth_client.delete(
        f"/api/v1/categories/{category['id']}",
        headers=headers
    )
    unassign = auth_client.patch(
        f"/api/v1/products/{product.json()['id']}",
        headers=headers,
        json={"category_id": None}
    )
    safe_category_delete = auth_client.delete(
        f"/api/v1/categories/{category['id']}",
        headers=headers
    )

    assert invalid_prices.status_code == 422
    assert excess_precision.status_code == 422
    assert empty_patch.status_code == 422
    assert product.status_code == 201
    assert linked_category_delete.status_code == 409
    assert unassign.status_code == 200
    assert safe_category_delete.status_code == 204
    assert test_db.scalar(
        select(Product.id).where(Product.id == product.json()["id"])
    ) is not None
