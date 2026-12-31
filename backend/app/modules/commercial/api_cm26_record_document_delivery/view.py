"""Điều phối API hồ sơ thương mại."""

import json
from datetime import UTC
from uuid import UUID

from fastapi import HTTPException, Request

from app.core.database import query_one
from app.core.responses import ApiResponse, success_response
from app.modules.commercial.api_cm26_record_document_delivery import query
from app.modules.commercial.models import DocumentDeliveryInput
from app.modules.commercial.shared import DB, Sale


# Ghi nhận kênh gửi và bằng chứng sau khi Sale thực sự chia sẻ tài liệu.
def record_document_delivery(
    document_id: UUID,
    payload: DocumentDeliveryInput,
    principal: Sale,
    db: DB,
    request: Request,
) -> ApiResponse:
    document = query_one(
        db,
        query.SELECT_COMMERCIAL_DOCUMENTS_01,
        {"id": document_id},
    )
    if document is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy tài liệu.")
    sale_id = document["saleId"]
    if sale_id is None:
        sale_id = query_one(
            db,
            query.SELECT_COMMERCIAL_DOCUMENTS_02,
            {"id": document_id},
        )
        sale_id = sale_id["sale_id"] if sale_id else None
    if sale_id != principal.user_id:
        raise HTTPException(status_code=403, detail="Chỉ Sale phụ trách được ghi nhận đã gửi.")
    if document["status"] != "READY":
        raise HTTPException(status_code=409, detail="Cần chờ tài liệu sinh xong trước khi gửi.")
    if payload.evidenceRefs:
        evidence = query_one(
            db,
            query.SELECT_MEDIA_ASSETS_03,
            {"refs": payload.evidenceRefs, "sale": principal.user_id},
        )
        if evidence is None or int(evidence["total"]) != len(payload.evidenceRefs):
            raise HTTPException(status_code=422, detail="Bằng chứng gửi cần thuộc Sale hiện tại.")
    row = query_one(
        db,
        query.INSERT_COMMERCIAL_DOCUMENT_DELIVERIES_04,
        {
            "document": document_id,
            "sale": principal.user_id,
            "channel": payload.channel,
            "reference": payload.externalReference,
            "evidence": json.dumps(payload.evidenceRefs),
            "delivered": payload.deliveredAt.astimezone(UTC),
        },
    )
    db.commit()
    return success_response(data=row, settings=request.app.state.settings)
