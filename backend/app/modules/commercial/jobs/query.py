"""Các câu SQL xử lý hàng đợi tài liệu thương mại."""

CLAIM_QUEUED_DOCUMENT = """WITH candidate AS (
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
           RETURNING d.id,d.document_type AS "documentType",d.snapshot"""

MARK_DOCUMENT_READY = """UPDATE metalift.commercial_documents
           SET status='READY',docx_storage_key=:docx,pdf_storage_key=:pdf,sha256=:sha,
               error_code=NULL,completed_at=clock_timestamp(),processing_started_at=NULL
           WHERE id=:id AND status='PROCESSING'"""

MARK_DOCUMENT_FAILED = """UPDATE metalift.commercial_documents
           SET status='FAILED',error_code=:code,completed_at=clock_timestamp(),
               processing_started_at=NULL
           WHERE id=:id AND status='PROCESSING'"""
