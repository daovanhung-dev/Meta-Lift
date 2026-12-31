"""Các câu SQL cho API Admin liệt kê yêu cầu tự đăng ký khách hàng."""

SQL_ROWS = """
SELECT r.id AS "registrationId",
       r.full_name AS "fullName",
       r.birth_year AS "birthYear",
       r.phone,
       r.username,
       r.status,
       r.assigned_sale_id AS "assignedSaleId",
       s.display_name AS "assignedSaleName",
       r.created_user_id AS "createdUserId",
       r.created_lead_id AS "createdLeadId",
       r.decision_reason AS "decisionReason",
       r.decided_by AS "decidedBy",
       r.decided_at AS "decidedAt",
       r.created_at AS "createdAt"
FROM metalift.customer_registration_requests r
LEFT JOIN metalift.user_accounts s ON s.id = r.assigned_sale_id
WHERE (CAST(:status AS text) IS NULL OR r.status = :status)
  AND (
      CAST(:q AS text) IS NULL
      OR r.full_name ILIKE :q
      OR r.phone ILIKE :q
      OR r.username ILIKE :q
  )
ORDER BY CASE WHEN r.status = 'PENDING' THEN 0 ELSE 1 END, r.created_at DESC
LIMIT :limit OFFSET :offset
"""

SQL_COUNT = """
SELECT count(*) AS total
FROM metalift.customer_registration_requests r
WHERE (CAST(:status AS text) IS NULL OR r.status = :status)
  AND (
      CAST(:q AS text) IS NULL
      OR r.full_name ILIKE :q
      OR r.phone ILIKE :q
      OR r.username ILIKE :q
  )
"""
