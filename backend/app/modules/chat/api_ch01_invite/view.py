"""Điều phối API trao đổi theo hồ sơ."""

from hashlib import sha256
from secrets import token_urlsafe
from typing import Annotated
from uuid import UUID

from fastapi import Depends, HTTPException, Request
from sqlalchemy.orm import Session

from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.chat.api_ch01_invite import query
from app.modules.sale.shared import _audit_sale
from app.utils.authorization import (
    AuthenticatedPrincipal,
    get_active_sale,
)

Database = Annotated[Session, Depends(get_db)]
Sale = Annotated[AuthenticatedPrincipal, Depends(get_active_sale)]


# Phát hành hoặc hủy mã mời chat cho Sale phụ trách.
def invite(
    lead_id: UUID, request: Request, db: Database, sale: Sale, revoke: bool = False
) -> ApiResponse:
    args = {"lead": lead_id, "sale": sale.user_id}
    row = query_one(
        db,
        query.LOCK_SALE_LEAD,
        args,
    )
    if not row:
        raise HTTPException(404)
    code = token_urlsafe(32)
    row = query_one(
        db,
        query.UPSERT_GUEST_INVITE,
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
