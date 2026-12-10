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


def register_shop_owner(
    db: Session,
    *,
    name: str,
    email: str,
    password: str,
    shop_name: str
) -> User:
    normalized_email = email.strip().lower()
    password_hash = hash_password(password)

    try:
        with db.begin():
            existing_user_id = db.scalar(
                select(User.id).where(User.email == normalized_email)
            )
            if existing_user_id is not None:
                raise DuplicateEmailError

            shop = Shop(name=shop_name)
            user = User(
                name=name,
                email=normalized_email,
                password_hash=password_hash,
                role="owner",
                shop=shop
            )
            db.add(user)
            db.flush()
    except IntegrityError as exc:
        db.rollback()
        existing_user_id = db.scalar(
            select(User.id).where(User.email == normalized_email)
        )
        if existing_user_id is not None:
            raise DuplicateEmailError from exc
        raise

    return user


def authenticate_user(
    db: Session,
    *,
    email: str,
    password: str
) -> User | None:
    normalized_email = email.strip().lower()
    user = db.scalar(select(User).where(User.email == normalized_email))
    if user is None:
        verify_unknown_user_password(password)
        return None
    if not verify_password(password, user.password_hash):
        return None
    return user
