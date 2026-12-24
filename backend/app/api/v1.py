"""Router API phiên bản v1."""

from typing import Annotated

from fastapi import APIRouter, Depends, Header, Request, Response
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.responses import ApiResponse, ErrorDetail, error_response
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad01_create_employee.models import CreateEmployeeRequest
from app.modules.admin.api_ad01_create_employee.view import create_employee
from app.modules.admin.workflows import get_global_admin
from app.modules.admin.workflows import router as admin_workflows_router
from app.modules.auth.api_au01_login.models import LoginRequest
from app.modules.auth.api_au01_login.view import login
from app.modules.auth.api_au02_refresh.models import RefreshRequest
from app.modules.auth.api_au02_refresh.view import refresh_tokens

router = APIRouter(prefix="/api/v1")


# Tiếp nhận yêu cầu đăng nhập công khai và chuyển cho View xác thực.
@router.post("/auth/login", tags=["auth"], response_model=ApiResponse)
def login_endpoint(
    payload: LoginRequest,
    request: Request,
    response: Response,
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    result = login(
        payload,
        db,
        request.app.state.settings,
        request.headers.get("x-real-ip", request.client.host if request.client else "unknown"),
    )
    if isinstance(result, JSONResponse):
        result.headers["Cache-Control"] = "no-store"
    else:
        response.headers["Cache-Control"] = "no-store"
    return result


# Tiếp nhận refresh token và cấp một cặp token mới cho phiên thiết bị.
@router.post("/auth/refresh", tags=["auth"], response_model=ApiResponse)
def refresh_endpoint(
    payload: RefreshRequest,
    request: Request,
    response: Response,
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    result = refresh_tokens(payload, db, request.app.state.settings)
    if isinstance(result, JSONResponse):
        result.headers["Cache-Control"] = "no-store"
    else:
        response.headers["Cache-Control"] = "no-store"
    return result


# Tiếp nhận yêu cầu Admin tạo account nhân viên SALE hoặc TECHNICIAN.
@router.post(
    "/admin/employees",
    tags=["admin"],
    response_model=ApiResponse,
    status_code=201,
)
def create_employee_endpoint(
    payload: CreateEmployeeRequest,
    request: Request,
    response: Response,
    db: Annotated[Session, Depends(get_db)],
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    if idempotency_key is None or not _is_valid_idempotency_key(idempotency_key):
        return error_response(
            status_code=400,
            business_code=settings.constants.idempotency_key_required,
            message="Thiếu hoặc sai Idempotency-Key.",
            errors=[
                ErrorDetail(
                    field="Idempotency-Key",
                    code=settings.constants.idempotency_key_required,
                    message="Gửi key duy nhất gồm 1 đến 128 ký tự ASCII hiển thị.",
                )
            ],
            headers={"Cache-Control": "no-store"},
            settings=settings,
        )
    result = create_employee(
        payload,
        db,
        actor_id=principal.user_id,
        actor_role=principal.role,
        idempotency_key=idempotency_key,
        settings=settings,
    )
    if isinstance(result, JSONResponse):
        result.headers["Cache-Control"] = "no-store"
    else:
        response.headers["Cache-Control"] = "no-store"
    return result


# Chỉ chấp nhận Idempotency-Key ASCII hiển thị, không có khoảng trắng điều khiển.
def _is_valid_idempotency_key(value: str) -> bool:
    return 1 <= len(value) <= 128 and all(0x21 <= ord(char) <= 0x7E for char in value)


router.include_router(admin_workflows_router)
