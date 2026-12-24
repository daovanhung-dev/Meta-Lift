"""Truy vấn khách hàng và thống kê quan hệ dự án/dịch vụ."""

SQL_FROM = """
FROM metalift.customers cu
LEFT JOIN metalift.user_accounts account ON account.id = cu.customer_account_id
WHERE (CAST(:q AS TEXT) IS NULL OR cu.full_name ILIKE :q OR cu.phone LIKE :q)
  AND (CAST(:account_status AS TEXT) IS NULL OR
       CASE WHEN account.id IS NULL THEN 'UNLINKED'
            WHEN account.is_active THEN 'ACTIVE' ELSE 'INACTIVE' END = :account_status)
  AND (CAST(:sale_id AS UUID) IS NULL OR EXISTS (
       SELECT 1 FROM metalift.contracts c WHERE c.customer_id = cu.id AND c.sale_id = :sale_id))
"""
SQL_ROWS = (
    """
SELECT cu.id AS "customerId", cu.full_name AS "displayName",
       CASE WHEN length(cu.phone) > 4 THEN left(cu.phone, 3) || '****' || right(cu.phone, 2)
            ELSE '****' END AS "phoneMasked",
       cu.customer_account_id AS "accountId", account.is_active AS "accountActive",
       (SELECT count(*) FROM metalift.projects p WHERE p.customer_id = cu.id) AS "projectCount",
       (SELECT count(*) FROM metalift.projects p
        WHERE p.customer_id = cu.id AND p.stage <> 'COMPLETED') AS "activeProjectCount",
       (SELECT count(*) FROM metalift.contracts c WHERE c.customer_id = cu.id) AS "contractCount",
       cu.created_at AS "createdAt",
       GREATEST(cu.updated_at,
          COALESCE((SELECT max(p.created_at) FROM metalift.projects p
                    WHERE p.customer_id = cu.id), cu.updated_at),
          COALESCE((SELECT max(vf.submitted_at) FROM metalift.visit_feedback vf
                    WHERE vf.customer_id = cu.customer_account_id),
                   cu.updated_at)) AS "lastActivityAt"
"""
    + SQL_FROM
    + """
ORDER BY cu.created_at DESC, cu.id DESC LIMIT :limit OFFSET :offset
"""
)
SQL_COUNT = "SELECT count(*) AS total " + SQL_FROM
