from app.core.security import create_access_token
from app.models import Category


def auth_headers(user):
    return {"Authorization": f"Bearer {create_access_token(user.id)}"}


def test_category_crud_is_scoped_to_authenticated_shop(
    auth_client,
    test_db,
    create_shop_user
):
    owner = create_shop_user("Shop Owner", "owner1@example.com")
    other_owner = create_shop_user("Other Owner", "owner2@example.com")
    owner_headers = auth_headers(owner)
    other_headers = auth_headers(other_owner)

    created = auth_client.post(
        "/api/v1/categories",
        headers=owner_headers,
        json={"name": "  Drinks  ", "shop_id": other_owner.shop_id}
    )

    assert created.status_code == 201
    category = created.json()
    assert category["name"] == "Drinks"
    assert category["shop_id"] == owner.shop_id

    listed = auth_client.get("/api/v1/categories", headers=owner_headers)
    hidden_from_other_shop = auth_client.get(
        "/api/v1/categories",
        headers=other_headers
    )
    assert [row["id"] for row in listed.json()] == [category["id"]]
    assert hidden_from_other_shop.json() == []

    updated = auth_client.patch(
        f"/api/v1/categories/{category['id']}",
        headers=owner_headers,
        json={"name": "Cold Drinks"}
    )
    assert updated.status_code == 200
    assert updated.json()["name"] == "Cold Drinks"

    cross_shop_read = auth_client.get(
        f"/api/v1/categories/{category['id']}",
        headers=other_headers
    )
    cross_shop_update = auth_client.patch(
        f"/api/v1/categories/{category['id']}",
        headers=other_headers,
        json={"name": "Stolen"}
    )
    cross_shop_delete = auth_client.delete(
        f"/api/v1/categories/{category['id']}",
        headers=other_headers
    )
    assert cross_shop_read.status_code == 404
    assert cross_shop_update.status_code == 404
    assert cross_shop_delete.status_code == 404

    deleted = auth_client.delete(
        f"/api/v1/categories/{category['id']}",
        headers=owner_headers
    )
    assert deleted.status_code == 204
    assert test_db.get(Category, category["id"]) is None


def test_categories_require_authentication_and_validate_names(
    auth_client,
    create_shop_user
):
    owner = create_shop_user("Shop Owner", "owner@example.com")
    headers = auth_headers(owner)
    unauthenticated = auth_client.get("/api/v1/categories")
    blank_name = auth_client.post(
        "/api/v1/categories",
        headers=headers,
        json={"name": " "}
    )
    missing_name = auth_client.post(
        "/api/v1/categories",
        headers=headers,
        json={}
    )

    assert unauthenticated.status_code == 401
    assert blank_name.status_code == 422
    assert missing_name.status_code == 422


def test_category_list_pagination(auth_client, create_shop_user):
    owner = create_shop_user("Shop Owner", "owner@example.com")
    headers = auth_headers(owner)
    for name in ("Food", "Drinks", "Cleaning"):
        response = auth_client.post(
            "/api/v1/categories",
            headers=headers,
            json={"name": name}
        )
        assert response.status_code == 201

    response = auth_client.get(
        "/api/v1/categories?offset=1&limit=1",
        headers=headers
    )
    assert response.status_code == 200
    assert len(response.json()) == 1
    assert response.json()[0]["name"] == "Drinks"
