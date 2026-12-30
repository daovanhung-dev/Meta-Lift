"""Xử lý hàng đợi sinh tài liệu thương mại bền vững."""

import hashlib
import os
from pathlib import Path
from typing import Any
from uuid import UUID, uuid4

from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, query_one
from app.service.commercial_documents import build_docx, build_pdf


# Nhận một công việc đang chờ bằng khóa hàng có thể dùng nhiều worker.
def _claim_document(db: Session) -> dict[str, Any] | None:
    return query_one(
        db,
        """WITH candidate AS (
               SELECT id FROM metalift.commercial_documents
               WHERE status='QUEUED'
                  OR (status='PROCESSING'
                      AND processing_started_at < clock_timestamp() - interval '10 minutes')
               ORDER BY created_at,id
               FOR UPDATE SKIP LOCKED LIMIT 1
           )
           UPDATE metalift.commercial_documents d
           SET status='PROCESSING',error_code=NULL,processing_started_at=clock_timestamp()
           FROM candidate c WHERE d.id=c.id
           RETURNING d.id,d.document_type AS "documentType",d.snapshot""",
        {},
    )


# Ghi tệp tạm rồi đổi tên nguyên tử trong kho tài liệu riêng.
def _write_atomic(path: Path, content: bytes) -> None:
    temporary = path.with_suffix(path.suffix + ".partial")
    with temporary.open("wb") as target:
        target.write(content)
        target.flush()
        os.fsync(target.fileno())
    temporary.replace(path)


# Render một tài liệu, ghi checksum và cập nhật trạng thái trong PostgreSQL.
def _render_claimed_document(db: Session, settings: Settings, row: dict[str, Any]) -> None:
    document_id = UUID(str(row["id"]))
    storage_root = Path(settings.media_storage_root) / "commercial"
    storage_root.mkdir(mode=0o700, parents=True, exist_ok=True)
    os.chmod(storage_root, 0o700)
    docx_bytes = build_docx(row["documentType"], row["snapshot"])
    pdf_bytes = build_pdf(
        row["documentType"],
        row["snapshot"],
        "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
    )
    docx_key = uuid4().hex
    pdf_key = uuid4().hex
    _write_atomic(storage_root / f"{docx_key}.docx", docx_bytes)
    _write_atomic(storage_root / f"{pdf_key}.pdf", pdf_bytes)
    digest = hashlib.sha256(docx_bytes + b"\x00" + pdf_bytes).hexdigest()
    execute_query(
        db,
        """UPDATE metalift.commercial_documents
           SET status='READY',docx_storage_key=:docx,pdf_storage_key=:pdf,sha256=:sha,
               error_code=NULL,completed_at=clock_timestamp(),processing_started_at=NULL
           WHERE id=:id AND status='PROCESSING'""",
        {"id": document_id, "docx": docx_key, "pdf": pdf_key, "sha": digest},
    )
    db.commit()


# Ghi trạng thái lỗi an toàn để Admin có thể thử lại một lần render.
def _fail_document(db: Session, document_id: UUID, error: Exception) -> None:
    execute_query(
        db,
        """UPDATE metalift.commercial_documents
           SET status='FAILED',error_code=:code,completed_at=clock_timestamp(),
               processing_started_at=NULL
           WHERE id=:id AND status='PROCESSING'""",
        {"id": document_id, "code": type(error).__name__[:64]},
    )
    db.commit()


# Xử lý tối đa bốn tài liệu mỗi lượt worker để giữ nhịp các công việc khác.
def process_commercial_documents(db: Session, settings: Settings) -> None:
    for _ in range(4):
        row = _claim_document(db)
        if row is None:
            db.commit()
            return
        db.commit()
        try:
            _render_claimed_document(db, settings, row)
        except Exception as error:
            db.rollback()
            _fail_document(db, UUID(str(row["id"])), error)
