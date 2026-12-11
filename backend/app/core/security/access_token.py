"""HS256 JWT access token creation and validation."""

from collections.abc import Mapping
from datetime import UTC, datetime, timedelta
from typing import Any

import jwt
from jwt import PyJWTError

from app.core.config import Settings, get_settings


# Đại diện lỗi an toàn khi access token không hợp lệ hoặc thiếu claim cần thiết.
class InvalidAccessToken(ValueError):
    """Raised when an access token is missing a required claim or is invalid."""


# Tạo access token đã ký bằng cấu hình và hằng số của ứng dụng.
def create_access_token(
    claims: Mapping[str, Any],
    *,
    expires_delta: timedelta | None = None,
    settings: Settings | None = None,
) -> str:
    """Create an HS256 token with issuer, audience, issue and expiry claims."""
    config = settings or get_settings()
    forbidden = config.constants.jwt_reserved_claims.intersection(claims)
    if forbidden:
        names = ", ".join(sorted(forbidden))
        raise ValueError(f"claims may not override registered fields: {names}")

    issued_at = datetime.now(UTC)
    expiration = issued_at + (
        expires_delta or timedelta(minutes=config.jwt_access_token_expire_minutes)
    )
    payload = {
        **claims,
        "iss": config.jwt_issuer,
        "aud": config.jwt_audience,
        "iat": issued_at,
        "exp": expiration,
    }
    return jwt.encode(
        payload,
        config.jwt_secret_key.get_secret_value(),
        algorithm=config.constants.jwt_algorithm,
    )


# Giải mã và xác thực chữ ký, thuật toán cùng các claim bắt buộc của token.
def decode_access_token(
    token: str,
    *,
    settings: Settings | None = None,
) -> dict[str, Any]:
    """Validate token signature, algorithm, required claims, issuer and audience."""
    config = settings or get_settings()
    try:
        return jwt.decode(
            token,
            config.jwt_secret_key.get_secret_value(),
            algorithms=[config.constants.jwt_algorithm],
            issuer=config.jwt_issuer,
            audience=config.jwt_audience,
            options={"require": ["aud", "exp", "iat", "iss"]},
        )
    except PyJWTError as exc:
        raise InvalidAccessToken("Access token is invalid or expired") from exc
