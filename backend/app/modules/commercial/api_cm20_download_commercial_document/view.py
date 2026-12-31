"""Điều phối API hồ sơ thương mại."""

from pathlib import Path
from typing import Literal
from uuid import UUID

from fastapi import HTTPException, Request
from fastapi.responses import FileResponse

from app.core.database import query_one
from app.modules.commercial.api_cm20_download_commercial_document import query
from app.modules.commercial.shared import (
    DB,
    Principal,
)


# Tải Word/PDF sau khi xác minh quyền hồ sơ và khóa lưu trữ hợp lệ.
def download_commercial_document(
    document_id: UUID,
    file_format: Literal["docx", "pdf"],
    principal: Principal,
    db: DB,
    request: Request,
) -> FileResponse:
    row = query_one(
        db,
        query.SELECT_COMMERCIAL_DOCUMENTS_01,
        {"id": document_id},
    )
    if row is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy tài liệu.")
    if not (principal.role == "ADMIN" and principal.admin_scope == "GLOBAL") and not (
        principal.role == "SALE" and row["saleId"] == principal.user_id
    ):
        raise HTTPException(status_code=403, detail="Không có quyền tải tài liệu.")
    if row["status"] != "READY":
        raise HTTPException(status_code=409, detail="Tài liệu chưa được sinh xong.")
    storage_key = row["docx_storage_key" if file_format == "docx" else "pdf_storage_key"]
    if not isinstance(storage_key, str) or not storage_key.isalnum():
        raise HTTPException(status_code=404, detail="Không tìm thấy tệp tài liệu.")
    path = (
        Path(request.app.state.settings.media_storage_root)
        / "commercial"
        / f"{storage_key}.{file_format}"
    )
    if not path.is_file():
        raise HTTPException(status_code=404, detail="Tệp tài liệu chưa có trên máy chủ.")
    media_type = (
        "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
        if file_format == "docx"
        else "application/pdf"
    )
    return FileResponse(
        path,
        filename=f"metalift-{str(document_id)[:8]}.{file_format}",
        media_type=media_type,
        headers={"Cache-Control": "private, no-store", "X-Content-Type-Options": "nosniff"},
    )
