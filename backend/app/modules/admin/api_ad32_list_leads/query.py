"""Các câu truy vấn danh sách lead và insight mới nhất."""

SQL_FROM = """
FROM metalift.leads l
LEFT JOIN LATERAL (
    SELECT ci.potential, ci.analyzed_at
    FROM metalift.customer_insights ci
    WHERE ci.lead_id = l.id
    ORDER BY ci.analyzed_at DESC, ci.id DESC LIMIT 1
) insight ON TRUE
LEFT JOIN metalift.user_accounts sale ON sale.id = l.sale_id
WHERE (CAST(:q AS TEXT) IS NULL OR l.full_name ILIKE :q OR l.phone ILIKE :q)
  AND (CAST(:sale_id AS UUID) IS NULL OR l.sale_id = :sale_id)
  AND (:manager_scope = FALSE OR l.sale_id IS NULL
       OR l.sale_id = ANY(CAST(:managed_sale_ids AS UUID[])))
  AND (CAST(:potential AS TEXT) IS NULL
       OR coalesce(insight.potential, l.initial_potential, 'UNKNOWN') = :potential)
  AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR l.created_at >= :from_at)
  AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR l.created_at < :to_at)
"""

SQL_ROWS = (
    """
SELECT l.id AS "leadId", l.full_name AS "customerName",
       CASE WHEN length(l.phone) > 4 THEN left(l.phone, 3) || '****' || right(l.phone, 2)
            ELSE NULL END AS "phoneMasked",
       l.sale_id AS "saleId", sale.display_name AS "saleDisplayName",
       coalesce(insight.potential, l.initial_potential, 'UNKNOWN') AS potential,
       l.care_status AS "careStatus",
       l.created_at AS "createdAt", l.updated_at AS "updatedAt",
       (SELECT max(c.occurred_at) FROM metalift.lead_communications c WHERE c.lead_id = l.id)
         AS "lastContactAt",
       (SELECT min(f.scheduled_at) FROM metalift.lead_follow_ups f
        WHERE f.lead_id = l.id AND f.status = 'SCHEDULED'
          AND f.scheduled_at >= clock_timestamp()) AS "nextFollowUpAt",
       (SELECT CASE WHEN f.scheduled_at < clock_timestamp() THEN 'OVERDUE' ELSE 'UPCOMING' END
        FROM metalift.lead_follow_ups f
        WHERE f.lead_id = l.id AND f.status = 'SCHEDULED'
        ORDER BY f.scheduled_at, f.id LIMIT 1) AS "followUpState",
       (SELECT ce.score FROM metalift.care_evaluations ce
        WHERE ce.lead_id = l.id ORDER BY ce.evaluated_at DESC, ce.id DESC LIMIT 1)
         AS "latestCareScore"
"""
    + SQL_FROM
    + """
ORDER BY l.created_at DESC, l.id DESC LIMIT :limit OFFSET :offset
"""
)

SQL_COUNT = "SELECT count(*) AS total " + SQL_FROM
