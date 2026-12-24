from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.security import (
    hash_password,
    verify_password,
    verify_unknown_user_password
)
from app.models import Shop, User


class DuplicateEmailError(Exception):
    pass


class DuplicateMobileError(Exception):
    pass


def register_shop_owner(
    db: Session,
    *,
    name: str,
    email: str | None,
    mobile_number: str | None,
    password: str,
    shop_name: str,
    shop_address: str | None = None,
    business_category: str | None = None
) -> User:
    normalized_email = email.strip().lower() if email else None
    normalized_mobile = mobile_number.strip() if mobile_number else None
    password_hash = hash_password(password)

    try:
        with db.begin():
            if normalized_email and db.scalar(
                select(User.id).where(User.email == normalized_email)
            ) is not None:
                raise DuplicateEmailError

            if normalized_mobile and db.scalar(
                select(User.id).where(User.mobile_number == normalized_mobile)
            ) is not None:
                raise DuplicateMobileError

            shop = Shop(
                name=shop_name,
                phone=normalized_mobile,
                address=shop_address,
                business_category=business_category
            )
            user = User(
                name=name,
                email=normalized_email,
                mobile_number=normalized_mobile,
                password_hash=password_hash,
                role="owner",
                shop=shop
            )
            db.add(user)
            db.flush()
    except IntegrityError as exc:
        db.rollback()
        if normalized_email and db.scalar(
            select(User.id).where(User.email == normalized_email)
        ) is not None:
            raise DuplicateEmailError from exc
        if normalized_mobile and db.scalar(
            select(User.id).where(User.mobile_number == normalized_mobile)
        ) is not None:
            raise DuplicateMobileError from exc
        raise

    return user


def authenticate_user(
    db: Session,
    *,
    email: str | None,
    mobile_number: str | None,
    password: str
) -> User | None:
    if email:
        user = db.scalar(
            select(User).where(User.email == email.strip().lower())
        )
    else:
        user = db.scalar(
            select(User).where(User.mobile_number == mobile_number.strip())
        )
    if user is None:
        verify_unknown_user_password(password)
        return None
    if not verify_password(password, user.password_hash):
        return None
    return user
