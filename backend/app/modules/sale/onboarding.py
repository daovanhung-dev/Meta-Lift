from typing import Annotated
from uuid import UUID, uuid4

from fastapi import APIRouter, Depends, Header, Request
from fastapi.responses import JSONResponse
from pydantic import BaseModel, ConfigDict, Field
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.database import execute_query, get_db, query_many, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.authorization import (
    AuthenticatedPrincipal,
    get_active_customer,
    get_active_sale,
)
from app.core.security.password import hash_password
from app.modules.admin.shared import _command_complete, get_global_admin
from app.modules.sale.shared import _audit_sale, _begin_command

router = APIRouter(tags=["onboarding"])
Sale = Annotated[AuthenticatedPrincipal, Depends(get_active_sale)]
Customer = Annotated[AuthenticatedPrincipal, Depends(get_active_customer)]
Database = Annotated[Session, Depends(get_db)]
Key = Annotated[str, Header(alias="Idempotency-Key")]


# Nhận thông tin chủ nhà và địa chỉ công trình sau khi ký.
class Owner(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)
    fullName: str = Field(min_length=1, max_length=255)
    address: str = Field(min_length=1, max_length=4000)
    floorCount: int = Field(ge=1, le=100)


# Ràng buộc phản hồi với phiên bản địa chỉ khách đã xem.
class AddressDecision(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)
    revision: int = Field(ge=1)
    confirmed: bool
    note: str = Field(default="", max_length=1000)


# Tạo tài khoản và liên kết hoặc cập nhật địa chỉ đang chờ xác nhận.
@router.post("/sale/projects/{project_id}/owner", response_model=ApiResponse)
def save_owner(
    project_id: UUID, payload: Owner, request: Request, sale: Sale, db: Database, key: Key
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    op = "sale.save_owner"
    _, replay = _begin_command(
        db, settings, sale.user_id, op, key, payload.model_dump() | {"project": str(project_id)}
    )
    if replay is not None:
        return replay
    params = {"project": project_id, "sale": sale.user_id, **payload.model_dump()}
    project = query_one(
        db,
        """SELECT p.customer_id,p.owner_phone,p.address_status,
        p.address_revision,l.customer_account_id FROM metalift.projects p
        LEFT JOIN metalift.project_customer_links l ON l.project_id=p.id
        WHERE p.id=:project AND p.sale_id=:sale AND p.stage='HANDOVER'
        AND EXISTS (SELECT 1 FROM metalift.contracts c
                    WHERE c.project_id=p.id AND c.status='SIGNED')
        FOR UPDATE OF p""",
        params,
    )
    if not project or project["address_status"] not in ("PENDING", "CHANGES_REQUESTED"):
        db.rollback()
        return error_response(
            status_code=409, message="Hồ sơ chưa thể cập nhật.", settings=settings
        )
    params.update(customer=project["customer_id"], phone=project["owner_phone"])
    if project["customer_account_id"] and project["address_status"] == "PENDING":
        db.rollback()
        return error_response(
            status_code=409, message="Đang chờ khách xác nhận địa chỉ.", settings=settings
        )
    username = None
    try:
        if not project["customer_account_id"]:
            username = "ml" + uuid4().hex
            account = query_one(
                db,
                """INSERT INTO metalift.user_accounts
                (username,phone,display_name,role,password_hash,is_active,first_login_pending)
                VALUES (:username,:phone,:fullName,'CUSTOMER',:password,true,true) RETURNING id""",
                params
                | {
                    "username": username,
                    "password": hash_password(settings.constants.customer_initial_password),
                },
            )
            assert account
            params["account"] = account["id"]
            execute_query(
                db,
                """UPDATE metalift.chat_invites SET revoked_at=now()
                WHERE lead_id=(SELECT source_lead_id FROM metalift.customers WHERE id=:customer)""",
                params,
            )
            execute_query(
                db,
                """UPDATE metalift.chat_messages SET
                sender_id=coalesce(sender_id,:account),recipient_id=coalesce(recipient_id,:account)
                WHERE lead_id=(SELECT source_lead_id FROM metalift.customers WHERE id=:customer)
                AND (sender_id IS NULL OR recipient_id IS NULL)""",
                params,
            )
            execute_query(
                db,
                """INSERT INTO metalift.project_customer_links
                (project_id,customer_id,customer_account_id,linked_by,link_source)
                VALUES (:project,:customer,:account,:sale,'SIGNED_CONTRACT')""",
                params,
            )
            execute_query(
                db,
                """UPDATE metalift.customers SET customer_account_id=:account,
                full_name=:fullName, updated_at=now() WHERE id=:customer""",
                params,
            )
        execute_query(
            db,
            """UPDATE metalift.projects SET owner_full_name=:fullName,
            owner_address=:address,address_status='PENDING',address_note=NULL,
            address_revision=address_revision+1 WHERE id=:project""",
            params,
        )
        execute_query(
            db,
            """UPDATE metalift.customers SET address=:address,updated_at=now()
            WHERE id=:customer""",
            params,
        )
        execute_query(
            db,
            """UPDATE metalift.sites SET address=:address,floor_count=:floorCount
            WHERE project_id=:project""",
            params,
        )
        execute_query(
            db,
            """INSERT INTO metalift.sites(project_id,address,floor_count)
            SELECT :project,:address,:floorCount WHERE NOT EXISTS
            (SELECT 1 FROM metalift.sites WHERE project_id=:project)""",
            params,
        )
        _audit_sale(db, sale.user_id, "OWNER_SAVED", "PROJECT", project_id)
        data = {"username": username, "revision": project["address_revision"] + 1}
        _command_complete(db, sale.user_id, op, key, None, settings.constants.success, data, 200)
        db.commit()
        return success_response(data=data, settings=settings)
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409,
            message="Số điện thoại đã có tài khoản. Hãy kiểm tra hồ sơ.",
            settings=settings,
        )


# Đọc địa chỉ đang chờ xác nhận từ đúng tài khoản được liên kết.
@router.get("/guest/projects/{project_id}/address", response_model=ApiResponse)
def read_address(
    project_id: UUID, request: Request, guest: Customer, db: Database
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    row = query_one(
        db,
        """SELECT p.owner_address AS address,p.address_status AS status,
        p.address_revision AS revision,p.address_note AS note FROM metalift.projects p
        JOIN metalift.project_customer_links l ON l.project_id=p.id
        WHERE p.id=:id AND l.customer_account_id=:actor""",
        {"id": project_id, "actor": guest.user_id},
    )
    if not row:
        return error_response(status_code=404, settings=settings)
    return success_response(data=row, settings=settings)


# Xác nhận địa chỉ hoặc trả lại cho Sale với lý do.
@router.post("/guest/projects/{project_id}/address", response_model=ApiResponse)
def decide_address(
    project_id: UUID,
    payload: AddressDecision,
    request: Request,
    guest: Customer,
    db: Database,
    key: Key,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    op = "guest.address"
    _, replay = _begin_command(
        db, settings, guest.user_id, op, key, payload.model_dump() | {"project": str(project_id)}
    )
    if replay is not None:
        return replay
    if not payload.confirmed and not payload.note:
        db.rollback()
        return error_response(
            status_code=422, message="Vui lòng nhập địa chỉ cần sửa.", settings=settings
        )
    status = "CONFIRMED" if payload.confirmed else "CHANGES_REQUESTED"
    row = query_one(
        db,
        """UPDATE metalift.projects SET address_status=:status,address_note=:note
        WHERE id=:id AND address_status='PENDING' AND address_revision=:revision
        AND EXISTS (SELECT 1 FROM metalift.project_customer_links
                    WHERE project_id=:id AND customer_account_id=:actor)
        RETURNING sale_id""",
        {"id": project_id, "actor": guest.user_id, "status": status, **payload.model_dump()},
    )
    if not row:
        db.rollback()
        return error_response(
            status_code=409, message="Địa chỉ đã thay đổi. Hãy tải lại.", settings=settings
        )
    execute_query(
        db,
        """INSERT INTO metalift.sale_notifications
        (recipient_sale_id,kind,message,reference_type,reference_id)
        VALUES (:sale,'ADDRESS_CHANGE',:message,'PROJECT',:id)""",
        {
            "sale": row["sale_id"],
            "id": project_id,
            "message": "Khách đã xác nhận địa chỉ."
            if payload.confirmed
            else "Khách yêu cầu sửa địa chỉ.",
        },
    )
    execute_query(
        db,
        """INSERT INTO metalift.audit_events(actor_id,actor_role,action,entity_type,entity_id)
        VALUES (:actor,'CUSTOMER',:action,'PROJECT',:id)""",
        {"actor": guest.user_id, "action": "ADDRESS_" + status, "id": project_id},
    )
    data = {"status": status}
    _command_complete(db, guest.user_id, op, key, None, settings.constants.success, data, 200)
    db.commit()
    return success_response(data=data, settings=settings)


# Liệt kê mẫu đang hoạt động để Admin chọn khi phân công.
@router.get("/admin/installation-templates", response_model=ApiResponse)
def templates(
    request: Request,
    db: Database,
    admin: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
) -> ApiResponse:
    rows = query_many(
        db,
        """SELECT id AS "templateId", shaft_type AS "shaftType", version
        FROM metalift.installation_checklist_templates WHERE status='ACTIVE' ORDER BY shaft_type""",
        {},
    )
    return success_response(data=rows, settings=request.app.state.settings)
