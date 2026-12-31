"""Các câu SQL của API Sale."""

SQL_01 = """FROM metalift.contract_signing_records sr
      JOIN metalift.contracts c ON c.id = sr.contract_id
      JOIN metalift.contract_creation_requests cr ON cr.id = c.request_id
      JOIN metalift.leads l ON l.id = c.lead_id
      WHERE c.sale_id = :sale_id AND (CAST(:lead_id AS UUID) IS NULL OR c.lead_id = :lead_id)
        AND (CAST(:status AS TEXT) IS NULL OR sr.status = :status)
        AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR sr.created_at >= :from_at)
        AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR sr.created_at <= :to_at)"""

SQL_02 = """SELECT sr.id AS "recordId", cr.id AS "requestId", c.lead_id AS "leadId",
          l.full_name AS "leadName",
          sr.planned_date AS "plannedDate", sr.signed_at AS "signedAt",
          sr.confirmed_at AS "confirmedAt", sr.status """

SQL_03 = """ ORDER BY sr.planned_date DESC, sr.id DESC LIMIT :limit OFFSET :offset"""

SQL_04 = """SELECT count(*) AS total """
