"""Các câu SQL của API Sale."""

SQL_01 = """FROM metalift.contract_creation_requests cr WHERE cr.sale_id = :sale_id
      AND cr.status = :status AND (CAST(:lead_id AS UUID) IS NULL OR cr.lead_id = :lead_id)
      AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR cr.submitted_at >= :from_at)
      AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR cr.submitted_at <= :to_at)"""

SQL_02 = """SELECT cr.id AS "requestId", cr.lead_id AS "leadId",
          cr.customer_name AS "customerName", '********' || right(cr.national_id, 4)
          AS "nationalIdMasked", cr.service_name AS "serviceName", cr.status,
          cr.submitted_at AS "submittedAt", cr.updated_at AS "updatedAt" """

SQL_03 = """ ORDER BY cr.submitted_at DESC, cr.id DESC LIMIT :limit OFFSET :offset"""

SQL_04 = """SELECT count(*) AS total """
