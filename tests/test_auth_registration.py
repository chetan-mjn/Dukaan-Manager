from sqlalchemy import func, select

from app.core.security import verify_password
from app.models import Shop, User


def register_payload(**overrides):
    payload = {
        "name": "Shop Owner",
        "email": "owner@example.com",
        "password": "secure-password-123",
        "shop_name": "Corner Shop"
    }
    return {**payload, **overrides}


def test_registration_creates_shop_owner_and_hashes_password(
    auth_client,
    test_db
):
    response = auth_client.post(
        "/api/v1/auth/register",
        json=register_payload()
    )

    assert response.status_code == 201
    body = response.json()
    assert body["name"] == "Shop Owner"
    assert body["email"] == "owner@example.com"
    assert body["role"] == "owner"
    assert "password_hash" not in body

    user = test_db.scalar(select(User).where(User.email == "owner@example.com"))
    shop = test_db.get(Shop, user.shop_id)
    assert shop.name == "Corner Shop"
    assert user.password_hash != "secure-password-123"
    assert verify_password("secure-password-123", user.password_hash)


def test_registration_rejects_duplicate_email_without_creating_shop(
    auth_client,
    test_db
):
    first = auth_client.post(
        "/api/v1/auth/register",
        json=register_payload()
    )
    duplicate = auth_client.post(
        "/api/v1/auth/register",
        json=register_payload(
            email="OWNER@example.com",
            shop_name="Another Shop"
        )
    )

    assert first.status_code == 201
    assert duplicate.status_code == 409
    assert test_db.scalar(select(func.count()).select_from(User)) == 1
    assert test_db.scalar(select(func.count()).select_from(Shop)) == 1


def test_registration_validates_email_and_password(auth_client):
    invalid_email = auth_client.post(
        "/api/v1/auth/register",
        json=register_payload(email="not-an-email")
    )
    short_password = auth_client.post(
        "/api/v1/auth/register",
        json=register_payload(password="short")
    )

    assert invalid_email.status_code == 422
    assert short_password.status_code == 422


def test_mobile_only_registration_and_login(auth_client):
    registration = auth_client.post(
        "/api/v1/auth/register",
        json={
            "name": "Mobile Owner",
            "mobile_number": "+911234567890",
            "password": "secure-password-123",
            "shop_name": "Mobile Shop"
        }
    )
    assert registration.status_code == 201
    assert registration.json()["email"] is None

    login = auth_client.post(
        "/api/v1/auth/login",
        json={
            "mobile_number": "+911234567890",
            "password": "secure-password-123"
        }
    )
    assert login.status_code == 200
