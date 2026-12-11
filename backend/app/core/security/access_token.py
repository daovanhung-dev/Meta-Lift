"""HS256 JWT access token creation and validation."""

from collections.abc import Mapping
from datetime import UTC, datetime, timedelta
from typing import Any

import jwt
from jwt import PyJWTError

from app.core.config import Settings, get_settings

JWT_ALGORITHM = "HS256"
_RESERVED_CLAIMS = frozenset({"aud", "exp", "iat", "iss", "nbf"})


class InvalidAccessToken(ValueError):
    """Raised when an access token is missing a required claim or is invalid."""


def create_access_token(
    claims: Mapping[str, Any],
    *,
    expires_delta: timedelta | None = None,
    settings: Settings | None = None,
) -> str:
    """Create an HS256 token with issuer, audience, issue and expiry claims."""
    config = settings or get_settings()
    forbidden = _RESERVED_CLAIMS.intersection(claims)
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
        algorithm=JWT_ALGORITHM,
    )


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
            algorithms=[JWT_ALGORITHM],
            issuer=config.jwt_issuer,
            audience=config.jwt_audience,
            options={"require": ["aud", "exp", "iat", "iss"]},
        )
    except PyJWTError as exc:
        raise InvalidAccessToken("Access token is invalid or expired") from exc
