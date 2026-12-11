"""Token and password security primitive tests."""

from datetime import timedelta

import pytest

from app.core.config import Settings
from app.core.security.access_token import (
    InvalidAccessToken,
    create_access_token,
    decode_access_token,
)
from app.core.security.password import hash_password, needs_password_rehash, verify_password
from app.core.security.refresh_token import (
    compare_refresh_token,
    generate_refresh_token,
    hash_refresh_token,
)


# Kiểm tra access token tạo ra có thể xác minh và chứa claim đăng ký.
def test_access_token_round_trip_checks_registered_claims(settings: Settings) -> None:
    token = create_access_token({"sub": "user-123"}, settings=settings)
    payload = decode_access_token(token, settings=settings)

    assert payload["sub"] == "user-123"
    assert payload["iss"] == settings.jwt_issuer
    assert payload["aud"] == settings.jwt_audience
    assert "exp" in payload
    assert "iat" in payload


# Từ chối token bị sửa, sai khóa, sai audience hoặc đã hết hạn.
def test_access_token_rejects_tampering_wrong_audience_and_expiry(
    settings: Settings,
) -> None:
    valid = create_access_token({"sub": "user-123"}, settings=settings)
    tampered_settings = Settings(
        _env_file=None,
        database_url="postgresql://user:pass@localhost:5432/metalift",
        jwt_secret_key="x" * 48,
        jwt_issuer=settings.jwt_issuer,
        jwt_audience=settings.jwt_audience,
        refresh_token_pepper="p" * 48,
    )
    wrong_audience = Settings(
        _env_file=None,
        database_url="postgresql://user:pass@localhost:5432/metalift",
        jwt_secret_key=settings.jwt_secret_key,
        jwt_issuer=settings.jwt_issuer,
        jwt_audience="other-client",
        refresh_token_pepper=settings.refresh_token_pepper,
    )
    expired = create_access_token(
        {"sub": "user-123"},
        expires_delta=timedelta(seconds=-1),
        settings=settings,
    )

    with pytest.raises(InvalidAccessToken):
        decode_access_token(valid[:-1] + ("a" if valid[-1] != "a" else "b"), settings=settings)
    with pytest.raises(InvalidAccessToken):
        decode_access_token(valid, settings=tampered_settings)
    with pytest.raises(InvalidAccessToken):
        decode_access_token(valid, settings=wrong_audience)
    with pytest.raises(InvalidAccessToken):
        decode_access_token(expired, settings=settings)


# Kiểm tra mật khẩu được băm Argon2id và sai lệch trả về kết quả an toàn.
def test_password_hash_is_argon2id_and_verification_is_boolean() -> None:
    hashed = hash_password("correct horse battery staple")

    assert hashed.startswith("$argon2id$")
    assert verify_password("correct horse battery staple", hashed)
    assert not verify_password("wrong password", hashed)
    assert not verify_password("password", "not-a-hash")
    assert not needs_password_rehash(hashed)


# Kiểm tra refresh token ngẫu nhiên và xác minh bằng HMAC peppered hash.
def test_refresh_token_is_random_and_compared_by_peppered_digest(
    settings: Settings,
) -> None:
    first = generate_refresh_token()
    second = generate_refresh_token()
    digest = hash_refresh_token(first, settings=settings)

    assert first != second
    assert len(digest) == 64
    assert compare_refresh_token(first, digest, settings=settings)
    assert not compare_refresh_token(second, digest, settings=settings)
