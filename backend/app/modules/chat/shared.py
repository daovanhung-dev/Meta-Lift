"""Các thành phần dùng chung của nghiệp vụ trao đổi."""

from hashlib import sha256
from typing import Any
from uuid import UUID

from fastapi import HTTPException
from sqlalchemy.orm import Session

from app.core.database import execute_query, query_many, query_one
from app.modules.chat import shared_query as query
from app.modules.chat.models import Message
from app.utils.authorization import AuthenticatedPrincipal


# Xác định người tham gia từ phân công hiện hành, không tin role do client gửi.
def participants(db: Session, lead: UUID) -> list[dict[str, Any]]:
    return query_many(
        db,
        query.LIST_PARTICIPANTS,
        {"lead": lead},
    )


# Kiểm tra mã mời và khóa hồ sơ để tránh ghi đồng thời với lúc liên kết tài khoản.
def guest_context(db: Session, code: str) -> dict[str, Any]:
    row = query_one(
        db,
        query.FIND_GUEST_INVITE,
        {"digest": sha256(code.encode()).hexdigest()},
    )
    if not row:
        raise HTTPException(401)
    return row


# Đánh dấu tin nhắn của đúng cặp người dùng đã được đọc.
def mark_read(db: Session, lead: UUID, actor: UUID | None, peer: UUID | None) -> None:
    execute_query(
        db,
        query.MARK_MESSAGES_READ,
        dict(lead=lead, actor=actor, peer=peer),
    )


# Đọc tin thuộc đúng cặp người dùng trong hồ sơ.
def history(
    db: Session, lead: UUID, actor: UUID | None, peer: UUID | None, before: int | None
) -> list[dict[str, Any]]:
    return query_many(
        db,
        query.LIST_MESSAGE_HISTORY,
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
            query.FIND_ACTIVE_INVITE,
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
        query.INSERT_MESSAGE,
        args,
    )
    if not row:
        old = query_one(
            db,
            query.FIND_RETRIED_MESSAGE,
            args,
        )
        if not old:
            raise HTTPException(409)
        return old
    args["id"] = row["id"]
    execute_query(
        db,
        query.ENQUEUE_SALE_ANALYSIS,
        args,
    )
    execute_query(
        db,
        query.CLOSE_HANDOVER_SUPPORT,
        args,
    )
    return row
