"""Database URL and session lifecycle tests."""

from unittest.mock import Mock

from app.core.config import Settings
from app.core.database import build_database_url, get_db_from_factory


# Đảm bảo URL PostgreSQL không chỉ định driver được chuyển sang psycopg 3.
def test_database_url_explicitly_selects_psycopg_3(settings: Settings) -> None:
    url = build_database_url(settings)

    assert url.drivername == "postgresql+psycopg"


# Đảm bảo Session được dependency đóng sau khi hoàn tất request.
def test_request_session_is_closed_when_dependency_finishes() -> None:
    session = Mock()
    factory = Mock(return_value=session)
    dependency = get_db_from_factory(factory)

    assert next(dependency) is session
    dependency.close()

    session.close.assert_called_once_with()
