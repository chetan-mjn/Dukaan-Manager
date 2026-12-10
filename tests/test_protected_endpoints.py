def create_authenticated_owner(client):
    registration = client.post(
        "/api/v1/auth/register",
        json={
            "name": "Shop Owner",
            "email": "owner@example.com",
            "password": "secure-password-123",
            "shop_name": "Corner Shop"
        }
    )
    assert registration.status_code == 201

    login = client.post(
        "/api/v1/auth/login",
        json={
            "email": "owner@example.com",
            "password": "secure-password-123"
        }
    )
    assert login.status_code == 200
    return registration.json(), login.json()["access_token"]


def test_protected_endpoints_require_a_token(auth_client):
    for path in ("/api/v1/auth/me", "/api/v1/shops/me"):
        response = auth_client.get(path)

        assert response.status_code == 401
        assert response.headers["www-authenticate"] == "Bearer"


def test_valid_token_retrieves_current_user_and_own_shop(auth_client):
    registration, token = create_authenticated_owner(auth_client)
    headers = {"Authorization": f"Bearer {token}"}

    current_user = auth_client.get("/api/v1/auth/me", headers=headers)
    current_shop = auth_client.get("/api/v1/shops/me", headers=headers)

    assert current_user.status_code == 200
    assert current_user.json() == registration
    assert "password_hash" not in current_user.json()
    assert current_shop.status_code == 200
    assert current_shop.json()["id"] == registration["shop_id"]
    assert current_shop.json()["name"] == "Corner Shop"


def test_protected_endpoints_reject_invalid_tokens(auth_client):
    response = auth_client.get(
        "/api/v1/auth/me",
        headers={"Authorization": "Bearer not-a-valid-token"}
    )

    assert response.status_code == 401


def test_swagger_and_openapi_include_authentication(auth_client):
    docs_response = auth_client.get("/docs")
    openapi_response = auth_client.get("/openapi.json")

    assert docs_response.status_code == 200
    assert openapi_response.status_code == 200

    schema = openapi_response.json()
    assert "/api/v1/auth/register" in schema["paths"]
    assert "/api/v1/auth/login" in schema["paths"]
    assert "/api/v1/auth/me" in schema["paths"]
    assert "/api/v1/shops/me" in schema["paths"]
    assert "HTTPBearer" in schema["components"]["securitySchemes"]
