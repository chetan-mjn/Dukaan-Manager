import pytest

from app.database.dependencies import get_db


def test_get_db_closes_session_after_request(monkeypatch):
    class FakeSession:
        closed = False

        def close(self):
            self.closed = True

    session = FakeSession()
    monkeypatch.setattr(
        "app.database.dependencies.SessionLocal",
        lambda: session
    )
    db_dependency = get_db()

    assert next(db_dependency) is session
    with pytest.raises(StopIteration):
        next(db_dependency)
    assert session.closed
