"""Truy vấn hợp đồng, bằng chứng và dự án liên quan."""

SQL_FROM = """
FROM metalift.contracts c
JOIN metalift.contract_creation_requests cr ON cr.id = c.request_id
LEFT JOIN metalift.customers cu ON cu.id = c.customer_id
LEFT JOIN metalift.contract_signing_records sr ON sr.contract_id = c.id
WHERE (CAST(:q AS TEXT) IS NULL
       OR coalesce(cu.full_name, cr.customer_name) ILIKE :q OR c.id::text ILIKE :q)
  AND (CAST(:sale_id AS UUID) IS NULL OR c.sale_id = :sale_id)
  AND (CAST(:customer_id AS UUID) IS NULL OR c.customer_id = :customer_id)
  AND (CAST(:status AS TEXT) IS NULL OR c.status = :status)
  AND (CAST(:from_at AS DATE) IS NULL OR sr.signed_at::date >= :from_at)
  AND (CAST(:to_at AS DATE) IS NULL OR sr.signed_at::date < :to_at)
"""
SQL_ROWS = (
    """
SELECT c.id AS "contractId", c.id::text AS "contractCode", c.request_id AS "contractRequestId",
       coalesce(cu.full_name, cr.customer_name) AS "customerName",
       c.customer_id AS "customerId", c.sale_id AS "saleId",
       c.status, sr.planned_date AS "plannedSigningAt", sr.signed_at AS "signedAt",
       sr.confirmed_at AS "signingConfirmedAt",
       (SELECT count(*) FROM metalift.contract_signing_evidence e
        WHERE e.signing_record_id = sr.id) AS "evidenceCount",
       c.project_id AS "projectId", c.created_at AS "createdAt"
"""
    + SQL_FROM
    + """
ORDER BY c.created_at DESC, c.id DESC LIMIT :limit OFFSET :offset
"""
)
SQL_COUNT = "SELECT count(*) AS total " + SQL_FROM
