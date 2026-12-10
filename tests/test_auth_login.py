def register_owner(client):
    response = client.post(
        "/api/v1/auth/register",
        json={
            "name": "Shop Owner",
            "email": "owner@example.com",
            "password": "secure-password-123",
            "shop_name": "Corner Shop"
        }
    )
    assert response.status_code == 201


def test_login_returns_access_token(auth_client):
    register_owner(auth_client)

    response = auth_client.post(
        "/api/v1/auth/login",
        json={
            "email": "OWNER@example.com",
            "password": "secure-password-123"
        }
    )

    assert response.status_code == 200
    body = response.json()
    assert body["access_token"]
    assert body["token_type"] == "bearer"
    assert body["expires_in"] == 1800


def test_login_rejects_incorrect_password_and_unknown_email(auth_client):
    register_owner(auth_client)

    incorrect_password = auth_client.post(
        "/api/v1/auth/login",
        json={
            "email": "owner@example.com",
            "password": "incorrect-password"
        }
    )
    unknown_email = auth_client.post(
        "/api/v1/auth/login",
        json={
            "email": "unknown@example.com",
            "password": "incorrect-password"
        }
    )

    assert incorrect_password.status_code == 401
    assert unknown_email.status_code == 401
    assert incorrect_password.json() == unknown_email.json()
