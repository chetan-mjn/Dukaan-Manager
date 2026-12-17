from app.models import Shop, User


def test_shop_user_relationship_is_bidirectional():
    shop = Shop(name="Corner Shop")
    user = User(
        name="Shop Owner",
        email="owner@example.com",
        password_hash="test-hash"
    )

    user.shop = shop

    assert user in shop.users
    assert user.shop is shop
