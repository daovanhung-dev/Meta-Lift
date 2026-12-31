"""Các câu SQL của API Sale."""

SQL_01 = """SELECT sr.id AS "recordId", cr.id AS "requestId", c.lead_id AS "leadId",
          l.full_name AS "leadName", c.sale_id AS "saleId",
          sr.planned_date AS "plannedDate", sr.signed_at AS "signedAt",
          sr.confirmed_at AS "confirmedAt", sr.status
          FROM metalift.contract_signing_records sr
          JOIN metalift.contracts c ON c.id = sr.contract_id
          JOIN metalift.contract_creation_requests cr ON cr.id = c.request_id
          JOIN metalift.leads l ON l.id = c.lead_id
          WHERE sr.id = :record_id AND c.sale_id = :sale_id"""

SQL_02 = """SELECT id AS "photoId", signing_record_id AS "recordId",
          media_ref AS "mediaRef", content_type AS "contentType",
          size_bytes AS "sizeBytes", captured_at AS "capturedAt", uploaded_at AS "uploadedAt"
          FROM metalift.contract_signing_evidence WHERE signing_record_id = :record_id
          ORDER BY uploaded_at, id"""
