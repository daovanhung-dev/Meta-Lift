"""Opaque refresh token generation and HMAC-SHA256 hashing."""

import hashlib
import hmac
import secrets

from app.core.config import Settings, get_settings


# Tạo refresh token opaque bằng bộ sinh số ngẫu nhiên an toàn.
def generate_refresh_token() -> str:
    """Generate an opaque token from 48 bytes of cryptographic randomness."""
    return secrets.token_urlsafe(48)


# HMAC-hash refresh token bằng pepper trong Settings để lưu trữ an toàn.
def hash_refresh_token(token: str, *, settings: Settings | None = None) -> str:
    """Return an HMAC-SHA256 digest; the raw token must not be stored."""
    if not token:
        raise ValueError("refresh token must not be empty")
    config = settings or get_settings()
    pepper = config.refresh_token_pepper.get_secret_value().encode("utf-8")
    return hmac.new(pepper, token.encode("utf-8"), hashlib.sha256).hexdigest()


# So sánh token đầu vào với hash đã lưu theo cách không phụ thuộc thời gian.
def compare_refresh_token(
    token: str,
    stored_hash: str,
    *,
    settings: Settings | None = None,
) -> bool:
    """Compare a candidate token to its stored digest in constant time."""
    if not stored_hash:
        return False
    return hmac.compare_digest(hash_refresh_token(token, settings=settings), stored_hash)
