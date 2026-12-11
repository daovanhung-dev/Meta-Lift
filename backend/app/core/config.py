"""Validated application settings loaded from environment variables."""

from functools import lru_cache
from typing import Literal

from pydantic import Field, SecretStr, field_validator
from pydantic_settings import BaseSettings, SettingsConfigDict
from sqlalchemy.engine import make_url


class Settings(BaseSettings):
    """Runtime configuration. Secret fields are redacted in model output."""

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    app_name: str = "Meta Lift API"
    app_env: Literal["development", "test", "production"] = "development"
    log_level: Literal["DEBUG", "INFO", "WARNING", "ERROR", "CRITICAL"] = "INFO"

    database_url: SecretStr
    database_pool_size: int = 5
    database_max_overflow: int = 10

    jwt_secret_key: SecretStr
    jwt_issuer: str = "metalift-api"
    jwt_audience: str = "metalift-client"
    jwt_access_token_expire_minutes: int = 15
    refresh_token_pepper: SecretStr

    cors_allowed_origins: list[str] = Field(default_factory=list)

    @field_validator("database_url")
    @classmethod
    def validate_database_url(cls, value: SecretStr) -> SecretStr:
        url = make_url(value.get_secret_value())
        if url.get_backend_name() != "postgresql":
            raise ValueError("DATABASE_URL must use PostgreSQL")
        if url.drivername not in {"postgresql", "postgresql+psycopg"}:
            raise ValueError("DATABASE_URL must use the psycopg 3 driver")
        return value

    @field_validator("jwt_secret_key", "refresh_token_pepper")
    @classmethod
    def validate_secret_strength(cls, value: SecretStr) -> SecretStr:
        if len(value.get_secret_value().encode("utf-8")) < 32:
            raise ValueError("secret must contain at least 32 UTF-8 bytes")
        return value

    @field_validator("database_pool_size")
    @classmethod
    def validate_pool_size(cls, value: int) -> int:
        if value < 1:
            raise ValueError("DATABASE_POOL_SIZE must be at least 1")
        return value

    @field_validator("database_max_overflow")
    @classmethod
    def validate_max_overflow(cls, value: int) -> int:
        if value < 0:
            raise ValueError("DATABASE_MAX_OVERFLOW must be zero or greater")
        return value

    @field_validator("jwt_issuer", "jwt_audience")
    @classmethod
    def validate_nonempty_identifier(cls, value: str) -> str:
        if not value.strip():
            raise ValueError("JWT issuer and audience must not be empty")
        return value

    @field_validator("jwt_access_token_expire_minutes")
    @classmethod
    def validate_token_expiration(cls, value: int) -> int:
        if value < 1:
            raise ValueError("JWT_ACCESS_TOKEN_EXPIRE_MINUTES must be at least 1")
        return value


@lru_cache(maxsize=1)
def get_settings() -> Settings:
    """Return the process-wide validated settings object."""
    return Settings()
