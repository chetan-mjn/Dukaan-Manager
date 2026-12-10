import os

os.environ.setdefault(
    "JWT_SECRET_KEY",
    "test-only-signing-secret-for-dukaan-manager-tests"
)

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import Session
from sqlalchemy.pool import StaticPool

from app.database.connection import Base
from app.database.dependencies import get_db
from app.models import Shop, User
from app.main import app


@pytest.fixture
def test_engine():
    engine = create_engine(
        "sqlite+pysqlite://",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool
    )
    Base.metadata.create_all(engine)
    try:
        yield engine
    finally:
        Base.metadata.drop_all(engine)
        engine.dispose()


@pytest.fixture
def auth_client(test_engine):
    def override_get_db():
        with Session(test_engine) as db:
            yield db

    app.dependency_overrides[get_db] = override_get_db
    try:
        with TestClient(app) as client:
            yield client
    finally:
        app.dependency_overrides.pop(get_db, None)


@pytest.fixture
def test_db(test_engine):
    with Session(test_engine) as db:
        yield db


@pytest.fixture
def create_shop_user(test_engine):
    def create(name: str, email: str) -> User:
        with Session(test_engine, expire_on_commit=False) as db:
            shop = Shop(name=f"{name}'s Shop")
            user = User(
                name=name,
                email=email,
                password_hash="unused-test-hash",
                role="owner",
                shop=shop
            )
            db.add(user)
            db.commit()
        return user

    return create
