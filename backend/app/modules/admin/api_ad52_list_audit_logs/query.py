"""Các câu truy vấn audit log theo bộ lọc đã đăng ký."""

SQL_FROM = """
FROM metalift.audit_events e
WHERE (CAST(:actor_id AS UUID) IS NULL OR e.actor_id = :actor_id)
  AND (CAST(:action AS TEXT) IS NULL OR e.action = :action)
  AND (CAST(:resource_type AS TEXT) IS NULL OR e.entity_type = :resource_type)
  AND (CAST(:resource_id AS UUID) IS NULL OR e.entity_id = :resource_id)
  AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR e.occurred_at >= :from_at)
  AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR e.occurred_at < :to_at)
"""

SQL_ROWS = (
    """
SELECT e.id AS "auditId", e.actor_id AS "actorId", e.actor_role AS "actorRole",
       e.action, e.entity_type AS "resourceType", e.entity_id AS "resourceId",
       e.occurred_at AS "occurredAt", NULL::text AS reason,
       NULL::text AS "traceId", e.changes, NULL::text AS outcome
"""
    + SQL_FROM
    + """
ORDER BY e.occurred_at DESC, e.id DESC LIMIT :limit OFFSET :offset
"""
)

SQL_COUNT = "SELECT count(*) AS total " + SQL_FROM
