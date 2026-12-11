"""Argon2id password hashing and verification."""

from argon2 import PasswordHasher
from argon2.exceptions import InvalidHashError, VerificationError, VerifyMismatchError

_password_hasher = PasswordHasher()


def hash_password(password: str) -> str:
    """Hash a plaintext password using the library's Argon2id defaults."""
    if not password:
        raise ValueError("password must not be empty")
    return _password_hasher.hash(password)


def verify_password(password: str, hashed_password: str) -> bool:
    """Verify a password; malformed hashes and mismatches return False."""
    if not isinstance(password, str) or not isinstance(hashed_password, str):
        return False
    try:
        return _password_hasher.verify(hashed_password, password)
    except (InvalidHashError, VerificationError, VerifyMismatchError):
        return False


def needs_password_rehash(hashed_password: str) -> bool:
    """Report whether a stored Argon2id hash should be upgraded."""
    try:
        return _password_hasher.check_needs_rehash(hashed_password)
    except (InvalidHashError, VerificationError):
        return True
