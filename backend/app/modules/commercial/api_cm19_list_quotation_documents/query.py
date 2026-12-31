"""Các câu SQL của API hồ sơ thương mại."""

SELECT_COMMERCIAL_QUOTATIONS_01 = (
    """SELECT sale_id,status FROM metalift.commercial_quotations WHERE id=:id"""
)

SELECT_COMMERCIAL_DOCUMENTS_02 = """SELECT id,document_type AS "documentType",version,status,
                  error_code AS "errorCode",created_at AS "createdAt",
                  completed_at AS "completedAt"
           FROM metalift.commercial_documents
           WHERE parent_type='QUOTATION' AND parent_id=:id ORDER BY version DESC"""
