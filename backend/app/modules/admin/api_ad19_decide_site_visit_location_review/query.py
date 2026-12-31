"""Các câu SQL phục vụ API này."""

SQL_001 = """
SELECT v.*, latest_check.accuracy_meters AS latest_accuracy_meters
FROM metalift.site_visits v
LEFT JOIN LATERAL (
    SELECT lc.accuracy_meters
    FROM metalift.location_checks lc
    WHERE lc.site_visit_id = v.id
    ORDER BY lc.checked_at DESC, lc.id DESC
    LIMIT 1
) latest_check ON TRUE
WHERE v.id = :id
FOR UPDATE OF v
"""

SQL_002 = """
            UPDATE metalift.site_visits SET review_status = :status,
                visit_recognized = :recognized, decided_by = :actor_id,
                decided_at = clock_timestamp(), reason = :reason,
                status = CASE WHEN :recognized AND EXISTS (
                    SELECT 1 FROM metalift.site_conditions sc WHERE sc.site_visit_id = :id
                ) THEN 'COMPLETED'
                    WHEN :recognized THEN 'IN_PROGRESS'
                    ELSE 'REJECTED' END
            WHERE id = :id
            RETURNING id AS "siteVisitId", review_status AS "reviewStatus",
                visit_recognized AS "visitRecognized", decided_by AS "decidedBy",
                decided_at AS "decidedAt", reason
            """

SQL_003 = """
UPDATE metalift.location_checks
SET review_status = :status, reviewed_at = clock_timestamp(), review_reason = :reason
WHERE id = (
    SELECT id FROM metalift.location_checks
    WHERE site_visit_id = :site_visit_id
    ORDER BY checked_at DESC, id DESC LIMIT 1
)
"""


VIEW__DECIDE_LOCATION_COMMAND_1 = (
    "INSERT INTO metalift.engineer_notifications\n"
    "               (recipient_technician_id, kind, message, "
    "reference_type, reference_id)\n"
    "               VALUES (:technician_id, 'LOCATION_REVIEW',\n"
    "                       'Admin đã xử lý xác minh vị trí buổi công "
    "trình.',\n"
    "                       'SITE_VISIT', :site_visit_id)"
)
