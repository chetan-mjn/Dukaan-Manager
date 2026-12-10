from types import SimpleNamespace

import pytest
from fastapi.testclient import TestClient

from app.database.dependencies import get_db
from app.main import app


class FakeSession:
    def execute(self, statement):
        assert str(statement) == "SELECT 1"
        return SimpleNamespace(scalar_one=lambda: 1)


@pytest.fixture
def client():
    app.dependency_overrides[get_db] = lambda: FakeSession()
    try:
        with TestClient(app) as test_client:
            yield test_client
    finally:
        app.dependency_overrides.pop(get_db, None)


def test_root_endpoint_keeps_existing_response(client):
    response = client.get("/")

    assert response.status_code == 200
    assert response.json() == {"message": "Dukaan Manager API is running!"}


def test_database_check_uses_injected_session(client):
    response = client.get("/db-check")

    assert response.status_code == 200
    assert response.json() == {
        "database": "connected",
        "test_query_result": 1
    }
