"""Settings validation tests."""

from dataclasses import FrozenInstanceError

import pytest
from pydantic import ValidationError

from app.core.config import Settings


# Tạo Settings hợp lệ để từng kiểm thử chỉ cần khai báo giá trị ghi đè.
def _valid_settings(**overrides: object) -> Settings:
    values: dict[str, object] = {
        "_env_file": None,
        "database_url": "postgresql://user:pass@localhost:5432/metalift",
        "jwt_secret_key": "j" * 48,
        "refresh_token_pepper": "p" * 48,
    }
    values.update(overrides)
    return Settings(**values)  # type: ignore[arg-type]


# Xác nhận bí mật không xuất hiện trong biểu diễn Settings.
def test_secrets_are_required_and_redacted() -> None:
    settings = _valid_settings()

    assert "j" * 48 not in repr(settings)
    assert "p" * 48 not in repr(settings)


# Xác nhận constants cố định không thể bị môi trường hay mã gọi ghi đè.
def test_constants_are_fixed_and_immutable(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setenv("CONSTANTS", '{"success": "OVERRIDE"}')
    settings = _valid_settings()

    assert settings.constants.success == "ML-COM-000"
    assert settings.constants is _valid_settings().constants
    with pytest.raises(FrozenInstanceError):
        settings.constants.__setattr__("success", "OVERRIDE")


# Từ chối cấu hình secret, pool, thời hạn token hoặc database không hợp lệ.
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
