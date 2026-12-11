"""Settings validation tests."""

import pytest
from pydantic import ValidationError

from app.core.config import Settings


def _valid_settings(**overrides: object) -> Settings:
    values: dict[str, object] = {
        "_env_file": None,
        "database_url": "postgresql://user:pass@localhost:5432/metalift",
        "jwt_secret_key": "j" * 48,
        "refresh_token_pepper": "p" * 48,
    }
    values.update(overrides)
    return Settings(**values)  # type: ignore[arg-type]


def test_secrets_are_required_and_redacted() -> None:
    settings = _valid_settings()

    assert "j" * 48 not in repr(settings)
    assert "p" * 48 not in repr(settings)


@pytest.mark.parametrize(
    ("field", "value"),
    [
        ("jwt_secret_key", "short"),
        ("refresh_token_pepper", "short"),
        ("database_pool_size", 0),
        ("database_max_overflow", -1),
        ("jwt_access_token_expire_minutes", 0),
        ("database_url", "sqlite:///not-postgres.db"),
    ],
)
def test_invalid_security_and_database_settings_are_rejected(
    field: str,
    value: object,
) -> None:
    with pytest.raises(ValidationError):
        _valid_settings(**{field: value})
