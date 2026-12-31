"""Cấu hình ứng dụng đã được kiểm tra và nạp từ môi trường."""

import re
from dataclasses import dataclass
from functools import lru_cache
from typing import ClassVar, Literal

from pydantic import Field, SecretStr, field_validator, model_validator
from pydantic_settings import BaseSettings, SettingsConfigDict
from sqlalchemy.engine import make_url


# Gom các giá trị cố định dùng chung vào một cấu trúc không thể thay đổi.
@dataclass(frozen=True, slots=True)
class SettingsConstants:
    """Chứa các hằng số nền tảng cố định, không lấy giá trị từ môi trường."""

    success: str = "ML-COM-000"
    created: str = "ML-COM-001"
    accepted: str = "ML-COM-002"
    malformed_request: str = "ML-REQ-001"
    required_field_missing: str = "ML-REQ-002"
    invalid_field: str = "ML-REQ-003"
    invalid_query: str = "ML-REQ-004"
    unsupported_media_type: str = "ML-REQ-005"
    payload_too_large: str = "ML-REQ-006"
    idempotency_conflict: str = "ML-REQ-007"
    idempotency_key_required: str = "ML-REQ-009"
    method_not_allowed: str = "ML-REQ-010"
    not_acceptable: str = "ML-REQ-011"
    resource_not_found: str = "ML-RESOURCE-001"
    authentication_required: str = "ML-AUTH-001"
    invalid_credentials: str = "ML-AUTH-002"
    invalid_session: str = "ML-AUTH-003"
    invalid_login: str = "ML-AUTH-006"
    rate_limited: str = "ML-REQ-008"
    login_attempt_limit: int = 5
    login_window_seconds: int = 900
    login_roles: tuple[str, ...] = ("ADMIN", "SALE", "TECHNICIAN", "CUSTOMER")
    permission_denied: str = "ML-AUTH-004"
    web_refresh_cookie_name: str = "__Secure-metalift_web_refresh"
    web_remember_cookie_name: str = "__Secure-metalift_web_remember"
    web_auth_cookie_path: str = "/api/v1/auth/web"
    admin_scope_denied: str = "ML-AUTH-005"
    resource_conflict: str = "ML-RESOURCE-002"
    resource_state_conflict: str = "ML-RESOURCE-003"
    system_error: str = "ML-SYS-001"
    system_unavailable: str = "ML-SYS-002"
    idempotency_ttl_hours: int = 24
    first_login_minutes: int = 5
    guest_password_min_length: int = 12
    business_timezone: str = "Asia/Ho_Chi_Minh"
    client_clock_skew_tolerance_seconds: int = 30
    gps_max_distance_meters: int = 50
    media_max_upload_bytes: int = 10_485_760
    media_max_image_pixels: int = 25_000_000
    sale_lead_created: str = "ML-LEAD-001"
    sale_lead_updated: str = "ML-LEAD-002"
    sale_care_conversation_accepted: str = "ML-CARE-003"
    sale_care_evidence_missing: str = "ML-CARE-101"
    sale_contact_consent_invalid: str = "ML-CONTACT-101"
    contact_created: str = "ML-CONTACT-001"
    sale_signing_scheduled: str = "ML-SIGN-001"
    sale_signing_confirmed: str = "ML-SIGN-002"
    sale_signing_state_conflict: str = "ML-SIGN-101"
    sale_signing_photo_required: str = "ML-SIGN-102"
    sale_signing_photo_invalid: str = "ML-SIGN-103"
    sale_signing_timestamp_invalid: str = "ML-SIGN-104"
    sale_project_linked: str = "ML-PROJECT-001"
    sale_project_request_created: str = "ML-PROJECT-002"
    sale_project_owner_details_required: str = "ML-PROJECT-101"
    sale_project_handover_precondition_failed: str = "ML-PROJECT-102"
    contract_pending_error: str = "ML-CONTRACT-101"
    contract_reason_error: str = "ML-CONTRACT-102"
    assignment_not_found: str = "ML-ASSIGN-101"
    assignment_wrong_role: str = "ML-ASSIGN-102"
    assignment_invalid_request: str = "ML-ASSIGN-103"
    schedule_pending_error: str = "ML-SCHEDULE-101"
    schedule_replacement_required: str = "ML-SCHEDULE-102"
    schedule_invalid_datetime: str = "ML-SCHEDULE-103"
    visit_confirmation_required: str = "ML-VISIT-102"
    visit_reason_required: str = "ML-VISIT-103"
    ai_request_not_found: str = "ML-AI-101"
    ai_request_not_waiting: str = "ML-AI-102"
    ai_instruction_empty: str = "ML-AI-103"
    admin_global_permissions: tuple[str, ...] = (
        "admin:read",
        "sales:read",
        "employees:read",
        "employees:write",
        "leads:read",
        "projects:read",
        "schedules:read",
        "site-visits:read",
        "audit:read",
        "ai:read",
        "project:assign",
    )
    admin_sales_manager_permissions: tuple[str, ...] = (
        "admin:read",
        "sales:read",
        "sales-care-evaluations:read",
        "leads:read",
        "lead-communications:summary-read",
        "lead-follow-ups:read",
    )
    contract_approved: str = "ML-CONTRACT-001"
    contract_rejected: str = "ML-CONTRACT-002"
    contract_changes_requested: str = "ML-CONTRACT-003"
    assignment_created: str = "ML-ASSIGN-001"
    assignment_replaced: str = "ML-ASSIGN-002"
    schedule_created: str = "ML-SCHEDULE-001"
    schedule_rescheduled: str = "ML-SCHEDULE-002"
    schedule_cancelled: str = "ML-SCHEDULE-003"
    schedule_rejected: str = "ML-SCHEDULE-004"
    visit_approved: str = "ML-VISIT-002"
    visit_overridden: str = "ML-VISIT-003"
    visit_rejected: str = "ML-VISIT-004"
    visit_feedback_created: str = "ML-VISIT-005"
    visit_created: str = "ML-VISIT-001"
    construction_condition_created: str = "ML-CONSTRUCTION-001"
    construction_report_created: str = "ML-CONSTRUCTION-002"
    installation_progress_created: str = "ML-INSTALL-001"
    installation_checklist_item_completed: str = "ML-INSTALL-002"
    installation_milestone_completed: str = "ML-INSTALL-003"
    installation_completed: str = "ML-INSTALL-004"
    installation_checklist_not_configured: str = "ML-INSTALL-101"
    installation_checklist_items_incomplete: str = "ML-INSTALL-102"
    installation_milestones_incomplete: str = "ML-INSTALL-103"
    notification_read: str = "ML-NOTIFY-002"
    guest_initial_survey_notification_message: str = (
        "Lịch khảo sát ban đầu đã được lên lịch. Mở ứng dụng để xem chi tiết."
    )
    ai_instruction_created: str = "ML-AI-003"

    jwt_algorithm: str = "HS256"
    jwt_reserved_claims: frozenset[str] = frozenset({"aud", "exp", "iat", "iss", "nbf"})

    trace_id_header: bytes = b"x-trace-id"
    trace_id_pattern: re.Pattern[bytes] = re.compile(rb"[A-Za-z0-9._-]{1,128}\Z")

    http_error_details: tuple[tuple[int, str, str], ...] = (
        (400, "ML-REQ-001", "Request không đúng định dạng."),
        (401, "ML-AUTH-002", "Thông tin xác thực không hợp lệ."),
        (403, "ML-AUTH-004", "Bạn không có quyền thực hiện thao tác này."),
        (404, "ML-RESOURCE-001", "Không tìm thấy tài nguyên."),
        (405, "ML-REQ-010", "HTTP method không được hỗ trợ."),
        (406, "ML-REQ-011", "Định dạng response không được hỗ trợ."),
        (409, "ML-REQ-009", "Yêu cầu xung đột với trạng thái hiện tại."),
        (422, "ML-REQ-003", "Dữ liệu yêu cầu không hợp lệ."),
        (503, "ML-SYS-002", "Hệ thống tạm thời chưa sẵn sàng."),
    )


# Đóng gói cấu hình chạy và cung cấp cùng một đối tượng hằng số bất biến.
class Settings(BaseSettings):
    """Quản lý cấu hình chạy và che các trường bí mật khi hiển thị."""

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    constants: ClassVar[SettingsConstants] = SettingsConstants()

    app_name: str = "Meta Lift API"
    ollama_url: str = "http://127.0.0.1:11434"
    ollama_model: str = "qwen2.5:1.5b"
    ollama_chat_model: str = ""
    app_env: Literal["development", "test", "production"] = "development"
    log_level: Literal["DEBUG", "INFO", "WARNING", "ERROR", "CRITICAL"] = "INFO"

    database_url: SecretStr
    database_pool_size: int = 5
    database_max_overflow: int = 10

    jwt_secret_key: SecretStr
    jwt_issuer: str = "metalift-api"
    jwt_audience: str = "metalift-client"
    jwt_access_token_expire_minutes: int = 15
    refresh_token_expire_days: int = Field(default=30, ge=1)
    refresh_token_pepper: SecretStr

    cors_allowed_origins: list[str] = Field(default_factory=list)
    customer_initial_password: str = Field(default="1234567890", min_length=8, max_length=128)
    media_storage_root: str = ".data/media"
    media_public_base_url: str = "http://127.0.0.1:8000"
    fcm_service_account_json: SecretStr | None = None

    # Kiểm tra URL database chỉ sử dụng PostgreSQL với driver psycopg 3.
    @field_validator("database_url")
    @classmethod
    def validate_database_url(cls, value: SecretStr) -> SecretStr:
        url = make_url(value.get_secret_value())
        if url.get_backend_name() != "postgresql":
            raise ValueError("DATABASE_URL must use PostgreSQL")
        if url.drivername not in {"postgresql", "postgresql+psycopg"}:
            raise ValueError("DATABASE_URL must use the psycopg 3 driver")
        return value

    # Đảm bảo các bí mật ký và băm có độ dài tối thiểu an toàn.
    @field_validator("jwt_secret_key", "refresh_token_pepper")
    @classmethod
    def validate_secret_strength(cls, value: SecretStr) -> SecretStr:
        if len(value.get_secret_value().encode("utf-8")) < 32:
            raise ValueError("secret must contain at least 32 UTF-8 bytes")
        return value

    # Từ chối cấu hình pool không có kết nối khả dụng.
    @field_validator("database_pool_size")
    @classmethod
    def validate_pool_size(cls, value: int) -> int:
        if value < 1:
            raise ValueError("DATABASE_POOL_SIZE must be at least 1")
        return value

    # Từ chối số kết nối tràn âm trong cấu hình pool.
    @field_validator("database_max_overflow")
    @classmethod
    def validate_max_overflow(cls, value: int) -> int:
        if value < 0:
            raise ValueError("DATABASE_MAX_OVERFLOW must be zero or greater")
        return value

    # Bắt buộc issuer và audience là các định danh không rỗng.
    @field_validator("jwt_issuer", "jwt_audience")
    @classmethod
    def validate_nonempty_identifier(cls, value: str) -> str:
        if not value.strip():
            raise ValueError("JWT issuer and audience must not be empty")
        return value

    # Chỉ chấp nhận thời hạn access token tính bằng số phút dương.
    @field_validator("jwt_access_token_expire_minutes")
    @classmethod
    def validate_token_expiration(cls, value: int) -> int:
        if value < 1:
            raise ValueError("JWT_ACCESS_TOKEN_EXPIRE_MINUTES must be at least 1")
        return value

    # Chặn cấu hình production dùng URL media trỏ loopback nội bộ.
    @model_validator(mode="after")
    def validate_production_public_url(self) -> "Settings":
        if self.app_env == "production":
            normalized = self.media_public_base_url.strip().lower()
            if not normalized.startswith("https://") or any(
                host in normalized for host in ("//127.0.0.1", "//localhost", "//0.0.0.0")
            ):
                raise ValueError(
                    "MEDIA_PUBLIC_BASE_URL must be an HTTPS public domain when APP_ENV=production"
                )
        return self


# Trả về cấu hình đã kiểm tra được dùng chung trong tiến trình.
@lru_cache(maxsize=1)
def get_settings() -> Settings:
    """Trả về đối tượng Settings đã kiểm tra dùng chung trong tiến trình."""
    return Settings()
