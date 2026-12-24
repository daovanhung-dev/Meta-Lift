"""Các câu SQL phục vụ API này."""

SQL_001 = """SELECT * FROM metalift.site_visits WHERE id = :id FOR UPDATE"""

SQL_002 = """
            UPDATE metalift.site_visits SET review_status = :status,
                visit_recognized = :recognized, decided_by = :actor_id,
                decided_at = clock_timestamp(), reason = :reason,
                status = CASE WHEN :recognized AND EXISTS (
                    SELECT 1 FROM metalift.site_conditions sc WHERE sc.site_visit_id = :id
                ) THEN 'COMPLETED'
                    WHEN NOT :recognized THEN 'REJECTED'
                    ELSE 'PENDING_LOCATION_REVIEW' END
            WHERE id = :id
            RETURNING id AS "siteVisitId", review_status AS "reviewStatus",
                visit_recognized AS "visitRecognized", decided_by AS "decidedBy",
                decided_at AS "decidedAt", reason
            """
