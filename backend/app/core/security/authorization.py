"""Các dependency xác thực caller cho endpoint được bảo vệ."""

from dataclasses import dataclass
from typing import Annotated
from uuid import UUID

from fastapi import Depends, Header, Request
from fastapi.responses import JSONResponse
from sqlalchemy.exc import InterfaceError, OperationalError
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_many, query_one
from app.core.responses import error_response
from app.core.security.access_token import InvalidAccessToken, decode_access_token


# Đại diện principal đã được xác thực và còn hoạt động trong database.
@dataclass(frozen=True, slots=True)
class AuthenticatedPrincipal:
    user_id: UUID
    role: str
    admin_scope: str = "GLOBAL"
    managed_sale_ids: tuple[UUID, ...] = ()


# Mang trạng thái HTTP và business code an toàn tới exception handler.
class AuthenticationError(Exception):
    # Lưu lỗi xác thực để handler tạo response envelope thống nhất.
    def __init__(self, status_code: int, business_code: str, message: str) -> None:
        super().__init__(message)
        self.status_code = status_code
        self.business_code = business_code
        self.message = message


# Xác thực Bearer token và yêu cầu account Admin đang hoạt động.
def get_active_admin(
    request: Request,
    db: Annotated[Session, Depends(get_db)],
    authorization: Annotated[str | None, Header(alias="Authorization")] = None,
) -> AuthenticatedPrincipal:
    settings: Settings = request.app.state.settings
    constants = settings.constants
    if authorization is None:
        raise AuthenticationError(
            401,
            constants.authentication_required,
            "Yêu cầu cần access token hợp lệ.",
        )

    scheme, separator, token = authorization.partition(" ")
    if not separator or scheme.lower() != "bearer" or not token.strip():
        raise AuthenticationError(
            401,
            constants.invalid_credentials,
            "Access token không hợp lệ.",
        )

    try:
        claims = decode_access_token(token.strip(), settings=settings)
        user_id = UUID(str(claims["sub"]))
        role = claims.get("role")
        if not isinstance(role, str):
            raise ValueError("role claim is invalid")
    except (InvalidAccessToken, KeyError, TypeError, ValueError):
        raise AuthenticationError(
            401,
            constants.invalid_credentials,
            "Access token không hợp lệ hoặc đã hết hạn.",
        ) from None

    if role != "ADMIN":
        raise AuthenticationError(
            403,
            constants.permission_denied,
            "Tài khoản không có quyền thực hiện thao tác này.",
        )

    try:
        account = query_one(
            db,
            """
            SELECT id, role, is_active, admin_scope
            FROM metalift.user_accounts
            WHERE id = :user_id
            """,
            {"user_id": user_id},
        )
        if (
            account is not None
            and account["is_active"]
            and account["role"] == "ADMIN"
            and account["admin_scope"] == "SALES_MANAGER"
        ):
            managed_sales = query_many(
                db,
                """
                SELECT sale_id
                FROM metalift.admin_managed_sales
                WHERE admin_id = :admin_id
                ORDER BY sale_id
                """,
                {"admin_id": user_id},
            )
        else:
            managed_sales = []
    except (OperationalError, InterfaceError):
        raise AuthenticationError(
            503,
            constants.system_unavailable,
            "Hệ thống tạm thời chưa sẵn sàng.",
        ) from None

    if account is None or not account["is_active"] or account["role"] != "ADMIN":
        raise AuthenticationError(
            401,
            constants.invalid_session,
            "Tài khoản không còn phiên đăng nhập hợp lệ.",
        )
    scope = account["admin_scope"] or "GLOBAL"
    return AuthenticatedPrincipal(
        user_id=user_id,
        role="ADMIN",
        admin_scope=scope,
        managed_sale_ids=tuple(UUID(str(row["sale_id"])) for row in managed_sales),
    )


# Xác thực account active cho các role nghiệp vụ dùng chung luồng token hiện tại.
def _get_active_role(
    request: Request,
    db: Session,
    authorization: str | None,
    expected_role: str,
) -> AuthenticatedPrincipal:
    settings: Settings = request.app.state.settings
    if authorization is None:
        raise AuthenticationError(
            401,
            settings.constants.authentication_required,
            "Yêu cầu cần access token hợp lệ.",
        )
    scheme, separator, token = authorization.partition(" ")
    if not separator or scheme.lower() != "bearer" or not token.strip():
        raise AuthenticationError(
            401,
            settings.constants.invalid_credentials,
            "Access token không hợp lệ.",
        )
    try:
        claims = decode_access_token(token.strip(), settings=settings)
        user_id = UUID(str(claims["sub"]))
        role = claims.get("role")
        if not isinstance(role, str):
            raise ValueError("role claim is invalid")
    except (InvalidAccessToken, KeyError, TypeError, ValueError):
        raise AuthenticationError(
            401,
            settings.constants.invalid_credentials,
            "Access token không hợp lệ hoặc đã hết hạn.",
        ) from None
    if role != expected_role:
        raise AuthenticationError(
            403,
            settings.constants.permission_denied,
            "Tài khoản không có quyền thực hiện thao tác này.",
        )
    try:
        account = query_one(
            db,
            "SELECT id, role, is_active FROM metalift.user_accounts "
            "WHERE id = :user_id AND NOT first_login_pending",
            {"user_id": user_id},
        )
    except (OperationalError, InterfaceError):
        raise AuthenticationError(
            503,
            settings.constants.system_unavailable,
            "Hệ thống tạm thời chưa sẵn sàng.",
        ) from None
    if account is None or not account["is_active"] or account["role"] != expected_role:
        raise AuthenticationError(
            401,
            settings.constants.invalid_session,
            "Tài khoản không còn phiên đăng nhập hợp lệ.",
        )
    return AuthenticatedPrincipal(user_id=user_id, role=expected_role)


# Xác thực account Sale đang active từ token và nguồn account hiện hành.
def get_active_sale(
    request: Request,
    db: Annotated[Session, Depends(get_db)],
    authorization: Annotated[str | None, Header(alias="Authorization")] = None,
) -> AuthenticatedPrincipal:
    return _get_active_role(request, db, authorization, "SALE")


# Xác thực account Technician đang active từ token và nguồn account hiện hành.
def get_active_technician(
    request: Request,
    db: Annotated[Session, Depends(get_db)],
    authorization: Annotated[str | None, Header(alias="Authorization")] = None,
) -> AuthenticatedPrincipal:
    return _get_active_role(request, db, authorization, "TECHNICIAN")


# Xác thực account Customer đang active từ token và nguồn account hiện hành.
def get_active_customer(
    request: Request,
    db: Annotated[Session, Depends(get_db)],
    authorization: Annotated[str | None, Header(alias="Authorization")] = None,
) -> AuthenticatedPrincipal:
    return _get_active_role(request, db, authorization, "CUSTOMER")


# Xác thực mọi role được phép đọc media dùng chung và nạp scope Admin hiện hành.
def get_active_media_user(
    request: Request,
    db: Annotated[Session, Depends(get_db)],
    authorization: Annotated[str | None, Header(alias="Authorization")] = None,
) -> AuthenticatedPrincipal:
    settings: Settings = request.app.state.settings
    if authorization is None:
        raise AuthenticationError(
            401,
            settings.constants.authentication_required,
            "Yêu cầu cần access token hợp lệ.",
        )
    scheme, separator, token = authorization.partition(" ")
    if not separator or scheme.lower() != "bearer" or not token.strip():
        raise AuthenticationError(
            401,
            settings.constants.invalid_credentials,
            "Access token không hợp lệ.",
        )
    try:
        claims = decode_access_token(token.strip(), settings=settings)
        user_id = UUID(str(claims["sub"]))
        role = claims.get("role")
        if not isinstance(role, str) or role not in settings.constants.login_roles:
            raise ValueError("role claim is invalid")
    except (InvalidAccessToken, KeyError, TypeError, ValueError):
        raise AuthenticationError(
            401,
            settings.constants.invalid_credentials,
            "Access token không hợp lệ hoặc đã hết hạn.",
        ) from None
    account = query_one(
        db,
        "SELECT id, role, is_active, admin_scope FROM metalift.user_accounts "
        "WHERE id = :user_id AND NOT first_login_pending",
        {"user_id": user_id},
    )
    if account is None or not account["is_active"] or account["role"] != role:
        raise AuthenticationError(
            401,
            settings.constants.invalid_session,
            "Tài khoản không còn phiên đăng nhập hợp lệ.",
        )
    managed_sales: list[dict[str, object]] = []
    if role == "ADMIN" and account["admin_scope"] == "SALES_MANAGER":
        managed_sales = query_many(
            db,
            "SELECT sale_id FROM metalift.admin_managed_sales WHERE admin_id = :admin_id",
            {"admin_id": user_id},
        )
    return AuthenticatedPrincipal(
        user_id=user_id,
        role=role,
        admin_scope=account["admin_scope"] or "GLOBAL",
        managed_sale_ids=tuple(UUID(str(row["sale_id"])) for row in managed_sales),
    )


# Chuyển lỗi xác thực thành response envelope mà không lộ token.
async def authentication_error_handler(
    request: Request,
    exc: Exception,
) -> JSONResponse:
    settings: Settings = request.app.state.settings
    if not isinstance(exc, AuthenticationError):
        return error_response(settings=settings)
    return error_response(
        status_code=exc.status_code,
        business_code=exc.business_code,
        message=exc.message,
        settings=settings,
    )
