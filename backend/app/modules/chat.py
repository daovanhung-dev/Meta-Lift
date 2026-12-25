"""Trao đổi riêng theo hồ sơ, kiểm tra quyền trên từng lần đọc và ghi."""

from hashlib import sha256
from secrets import token_urlsafe
from typing import Annotated, Any
from uuid import UUID

from fastapi import APIRouter, Depends, Header, HTTPException, Request
from pydantic import BaseModel, ConfigDict, Field
from sqlalchemy.orm import Session

from app.core.database import execute_query, get_db, query_many, query_one
from app.core.responses import ApiResponse, success_response
from app.core.security.authorization import (
    AuthenticatedPrincipal,
    get_active_media_user,
    get_active_sale,
)
from app.modules.sale.shared import _audit_sale

router = APIRouter(prefix="/chat", tags=["chat"])
Database = Annotated[Session, Depends(get_db)]
User = Annotated[AuthenticatedPrincipal, Depends(get_active_media_user)]
Sale = Annotated[AuthenticatedPrincipal, Depends(get_active_sale)]
Invite = Annotated[str, Header(alias="X-Chat-Invite", min_length=32, max_length=100)]


# Giới hạn nội dung và dùng mã gửi ổn định khi thử lại.
class Message(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)
    clientId: UUID
    recipientId: UUID | None = None
    text: str = Field(min_length=1, max_length=4000)


# Chỉ cho Sale phụ trách phát hành hoặc hủy mã khách mời chưa ký.
@router.post("/leads/{lead_id}/invite")
def invite(
    lead_id: UUID, request: Request, db: Database, sale: Sale, revoke: bool = False
) -> ApiResponse:
    args = {"lead": lead_id, "sale": sale.user_id}
    row = query_one(
        db,
        """SELECT id FROM metalift.leads WHERE id=:lead AND sale_id=:sale
        AND NOT EXISTS (SELECT 1 FROM metalift.contracts WHERE lead_id=:lead AND status='SIGNED')
        FOR UPDATE""",
        args,
    )
    if not row:
        raise HTTPException(404)
    code = token_urlsafe(32)
    row = query_one(
        db,
        """INSERT INTO metalift.chat_invites(lead_id,code_hash,expires_at,revoked_at)
        VALUES (:lead,:digest,now()+interval '7 days',CASE WHEN :revoke THEN now() END)
        ON CONFLICT(lead_id) DO UPDATE SET code_hash=excluded.code_hash,
        expires_at=excluded.expires_at,revoked_at=excluded.revoked_at
        RETURNING expires_at AS "expiresAt" """,
        args | {"digest": sha256(code.encode()).hexdigest(), "revoke": revoke},
    )
    _audit_sale(
        db,
        sale.user_id,
        "CHAT_INVITE_REVOKED" if revoke else "CHAT_INVITE_CREATED",
        "LEAD",
        lead_id,
    )
    db.commit()
    return success_response(
        data={"code": None if revoke else code, **(row or {})}, settings=request.app.state.settings
    )


# Xác định người tham gia từ phân công hiện hành, không tin role do client gửi.
def participants(db: Session, lead: UUID) -> list[dict[str, Any]]:
    return query_many(
        db,
        """WITH context AS (
        SELECT l.sale_id, c.id AS customer_id, p.id AS project_id
        FROM metalift.leads l LEFT JOIN metalift.customers c ON c.source_lead_id=l.id
        LEFT JOIN metalift.projects p ON p.customer_id=c.id WHERE l.id=:lead
    ) SELECT a.id, a.role, a.display_name AS "displayName" FROM context x
    JOIN metalift.user_accounts a ON a.is_active AND NOT a.first_login_pending AND (
       a.id=x.sale_id OR (a.role='ADMIN' AND (a.admin_scope='GLOBAL' OR EXISTS
           (SELECT 1 FROM metalift.admin_managed_sales WHERE admin_id=a.id AND sale_id=x.sale_id)))
       OR EXISTS (SELECT 1 FROM metalift.project_customer_links WHERE project_id=x.project_id
            AND customer_account_id=a.id)
       OR EXISTS (SELECT 1 FROM metalift.technical_assignments WHERE project_id=x.project_id
            AND technician_id=a.id AND status='ACTIVE')
       OR EXISTS (SELECT 1 FROM metalift.service_schedules WHERE project_id=x.project_id
            AND technician_id=a.id AND status='SCHEDULED'))
    ORDER BY a.display_name""",
        {"lead": lead},
    )


# Tìm hồ sơ theo tài khoản và lọc quyền động, kể cả khi đổi kỹ thuật.
@router.get("/threads")
def threads(request: Request, db: Database, user: User) -> ApiResponse:
    rows = query_many(
        db,
        """SELECT l.id AS "leadId",l.full_name AS name,p.id AS "projectId"
        FROM metalift.leads l LEFT JOIN metalift.customers c ON c.source_lead_id=l.id
        LEFT JOIN metalift.projects p ON p.customer_id=c.id
        WHERE l.sale_id IS NOT NULL AND (:admin OR l.sale_id=:actor
        OR EXISTS(SELECT 1 FROM metalift.project_customer_links WHERE project_id=p.id
        AND customer_account_id=:actor)
        OR EXISTS(SELECT 1 FROM metalift.technical_assignments WHERE project_id=p.id
        AND technician_id=:actor AND status='ACTIVE')
        OR EXISTS(SELECT 1 FROM metalift.service_schedules WHERE project_id=p.id
        AND technician_id=:actor AND status='SCHEDULED'))
        ORDER BY l.updated_at DESC LIMIT 100""",
        {"admin": user.role == "ADMIN", "actor": user.user_id},
    )
    result = []
    for row in rows:
        members = participants(db, row["leadId"])
        if not any(m["id"] == user.user_id for m in members):
            continue
        peers = [m for m in members if m["id"] != user.user_id]
        if user.role == "SALE" and not row["projectId"]:
            peers.append({"id": None, "displayName": row["name"], "role": "GUEST"})
        result.append({**row, "peers": peers})
    return success_response(data=result, settings=request.app.state.settings)


# Kiểm tra mã mời và khóa hồ sơ để tránh ghi đồng thời với lúc liên kết tài khoản.
def guest_context(db: Session, code: str) -> dict[str, Any]:
    row = query_one(
        db,
        """SELECT l.id AS lead,l.sale_id AS sale,a.display_name AS name
        FROM metalift.chat_invites i JOIN metalift.leads l ON l.id=i.lead_id
        JOIN metalift.user_accounts a ON a.id=l.sale_id AND a.is_active
        WHERE i.code_hash=:digest AND i.expires_at>now() AND i.revoked_at IS NULL
        FOR UPDATE OF i""",
        {"digest": sha256(code.encode()).hexdigest()},
    )
    if not row:
        raise HTTPException(401)
    return row


# Chỉ đọc tin thuộc đúng cặp người dùng trong hồ sơ.
def history(
    db: Session, lead: UUID, actor: UUID | None, peer: UUID | None, before: int | None
) -> list[dict[str, Any]]:
    execute_query(
        db,
        """UPDATE metalift.chat_messages SET read_at=now()
        WHERE lead_id=:lead AND read_at IS NULL
        AND recipient_id IS NOT DISTINCT FROM CAST(:actor AS uuid)
        AND sender_id IS NOT DISTINCT FROM CAST(:peer AS uuid)""",
        dict(lead=lead, actor=actor, peer=peer),
    )
    db.commit()
    return query_many(
        db,
        """SELECT id,body,created_at AS "createdAt",read_at AS "readAt",
        sender_id IS NOT DISTINCT FROM CAST(:actor AS uuid) AS mine
        FROM metalift.chat_messages WHERE lead_id=:lead
        AND (CAST(:before AS bigint) IS NULL OR id<:before)
        AND ((sender_id IS NOT DISTINCT FROM CAST(:actor AS uuid)
        AND recipient_id IS NOT DISTINCT FROM CAST(:peer AS uuid))
        OR (recipient_id IS NOT DISTINCT FROM CAST(:actor AS uuid)
        AND sender_id IS NOT DISTINCT FROM CAST(:peer AS uuid)))
        ORDER BY id DESC LIMIT 50""",
        dict(lead=lead, actor=actor, peer=peer, before=before),
    )


# Xác nhận cả hai người còn quyền trao đổi.
def authorize(db: Session, lead: UUID, user: AuthenticatedPrincipal, peer: UUID | None) -> None:
    members = participants(db, lead)
    ids = {m["id"] for m in members}
    if user.user_id not in ids or peer == user.user_id or (peer is not None and peer not in ids):
        raise HTTPException(403)
    if peer is None and (
        user.role != "SALE"
        or not query_one(
            db,
            """SELECT lead_id
        FROM metalift.chat_invites WHERE lead_id=:lead AND revoked_at IS NULL
        AND expires_at>now() FOR UPDATE""",
            {"lead": lead},
        )
    ):
        raise HTTPException(403)


# Ghi tin và tín hiệu phân tích trong cùng giao dịch.
def send(
    db: Session, lead: UUID, actor: UUID | None, peer: UUID | None, payload: Message
) -> dict[str, Any]:
    args = dict(lead=lead, actor=actor, peer=peer, client=payload.clientId, body=payload.text)
    row = query_one(
        db,
        """INSERT INTO metalift.chat_messages(lead_id,sender_id,recipient_id,client_id,body)
        VALUES (:lead,:actor,:peer,:client,:body) ON CONFLICT(lead_id,client_id) DO NOTHING
        RETURNING id""",
        args,
    )
    if not row:
        old = query_one(
            db,
            """SELECT id FROM metalift.chat_messages WHERE lead_id=:lead AND client_id=:client
          AND sender_id IS NOT DISTINCT FROM CAST(:actor AS uuid)
          AND recipient_id IS NOT DISTINCT FROM CAST(:peer AS uuid) AND body=:body""",
            args,
        )
        if not old:
            raise HTTPException(409)
        return old
    args["id"] = row["id"]
    execute_query(
        db,
        """WITH evidence AS (
       INSERT INTO metalift.lead_communications(lead_id,sale_id,sender_user_id,kind,channel,
           direction,occurred_at,content_text,analysis_status)
       SELECT l.id,l.sale_id,l.sale_id,'MESSAGE','IN_APP_CHAT','OUTBOUND',now(),:body,'QUEUED'
       FROM metalift.leads l WHERE l.id=:lead AND l.sale_id=:actor AND
       (CAST(:peer AS uuid) IS NULL OR EXISTS(SELECT 1 FROM metalift.customers c
          WHERE c.source_lead_id=l.id AND c.customer_account_id=:peer)) RETURNING id
    ), operation AS (
       INSERT INTO metalift.sale_analysis_operations(communication_id)
       SELECT id FROM evidence RETURNING id
    ) INSERT INTO metalift.sale_analysis_outbox(operation_id,payload)
       SELECT id,jsonb_build_object('chatMessageId',CAST(:id AS bigint)) FROM operation""",
        args,
    )
    execute_query(
        db,
        """WITH contact AS (
       INSERT INTO metalift.technical_contacts(project_id,customer_account_id,technician_id,
         channel,via_app,occurred_at,connected)
       SELECT h.project_id,h.customer_account_id,a.technician_id,'MESSAGE',true,now(),true
       FROM metalift.handover_supports h JOIN metalift.projects p ON p.id=h.project_id
       JOIN metalift.customers c ON c.id=p.customer_id
       JOIN metalift.technical_assignments a ON a.project_id=p.id AND a.status='ACTIVE'
       WHERE c.source_lead_id=:lead AND h.customer_account_id=:actor AND a.technician_id=:peer
       AND h.status='OPEN' AND EXISTS(SELECT 1 FROM metalift.chat_messages
           WHERE lead_id=:lead AND sender_id=:peer AND recipient_id=:actor AND id<:id)
       FOR UPDATE OF h RETURNING id,project_id,technician_id
    ) UPDATE metalift.handover_supports h SET status='CLOSED',ended_at=now(),
       ended_by=c.technician_id,closing_contact_id=c.id FROM contact c
       WHERE h.project_id=c.project_id AND h.status='OPEN'""",
        args,
    )
    db.commit()
    return row


# Đọc lịch sử phân trang của người dùng đã đăng nhập.
@router.get("/leads/{lead_id}/messages")
def messages(
    lead_id: UUID,
    request: Request,
    db: Database,
    user: User,
    peer: UUID | None = None,
    before: int | None = None,
) -> ApiResponse:
    authorize(db, lead_id, user, peer)
    return success_response(
        data=history(db, lead_id, user.user_id, peer, before), settings=request.app.state.settings
    )


# Gửi tin với mã chống trùng thuộc người gửi.
@router.post("/leads/{lead_id}/messages")
def post_message(
    lead_id: UUID, payload: Message, request: Request, db: Database, user: User
) -> ApiResponse:
    authorize(db, lead_id, user, payload.recipientId)
    return success_response(
        data=send(db, lead_id, user.user_id, payload.recipientId, payload),
        settings=request.app.state.settings,
    )


# Đọc tin của khách mời, không cấp quyền truy cập hồ sơ.
@router.get("/guest")
def guest_messages(
    request: Request, db: Database, code: Invite, before: int | None = None
) -> ApiResponse:
    row = guest_context(db, code)
    data = {"name": row["name"], "messages": history(db, row["lead"], None, row["sale"], before)}
    return success_response(data=data, settings=request.app.state.settings)


# Khách mời chỉ được trả lời Sale phụ trách.
@router.post("/guest")
def guest_send(payload: Message, request: Request, db: Database, code: Invite) -> ApiResponse:
    row = guest_context(db, code)
    return success_response(
        data=send(db, row["lead"], None, row["sale"], payload), settings=request.app.state.settings
    )
