"""Các câu SQL của API hồ sơ thương mại."""

UPDATE_COMMERCIAL_DOCUMENTS_01 = """
UPDATE metalift.commercial_documents SET status='QUEUED',error_code=NULL,
                  completed_at=NULL,processing_started_at=NULL WHERE id=:id AND status='FAILED'
           RETURNING id,status,document_type AS "documentType" """
