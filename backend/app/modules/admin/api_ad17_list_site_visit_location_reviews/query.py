"""Các câu SQL phục vụ API này."""

SQL_001 = """FROM metalift.site_visits v
        JOIN metalift.user_accounts tech ON tech.id = v.technician_id
        LEFT JOIN LATERAL (
            SELECT lc.accuracy_meters
            FROM metalift.location_checks lc
            WHERE lc.site_visit_id = v.id
            ORDER BY lc.checked_at DESC, lc.id DESC
            LIMIT 1
        ) latest_check ON TRUE
        WHERE {_arg0}"""

SQL_002 = """
        SELECT v.id AS "siteVisitId", v.project_id AS "projectId", v.site_id AS "siteId",
            jsonb_build_object('technicianId', v.technician_id, 'displayName', tech.display_name)
                AS technician,
            v.gps_status AS "gpsStatus", v.distance_meters AS "distanceMeters",
            v.review_status AS "reviewStatus", v.visited_at AS "visitedAt"
        {_arg0}
        ORDER BY v.visited_at DESC, v.id LIMIT :limit OFFSET :offset
    """

SQL_003 = """SELECT count(*) AS total {_arg0}"""
