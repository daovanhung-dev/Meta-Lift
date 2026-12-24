"""Các câu SQL phục vụ API này."""

SQL_001 = """
        SELECT v.id AS "siteVisitId", v.project_id AS "projectId", v.site_id AS "siteId",
            jsonb_build_object('technicianId', v.technician_id, 'displayName', tech.display_name)
                AS technician,
            v.gps_status AS "gpsStatus", v.distance_meters AS "distanceMeters",
            v.review_status AS "reviewStatus", v.visited_at AS "visitedAt",
            jsonb_build_object('scheduleId', s.id, 'siteId', s.site_id,
                'projectId', s.project_id, 'technicianId', s.technician_id,
                'scheduledAt', s.scheduled_at, 'purpose', s.purpose, 'status', s.status,
                'replacesScheduleId', s.replaces_schedule_id) AS schedule,
            jsonb_build_object('siteId', site.id, 'address', site.address,
                'latitude', site.latitude, 'longitude', site.longitude) AS site,
            v.technician_confirmed_at AS "technicianConfirmedAt"
        FROM metalift.site_visits v
        JOIN metalift.user_accounts tech ON tech.id = v.technician_id
        JOIN metalift.visit_schedules s ON s.id = v.schedule_id
        JOIN metalift.sites site ON site.id = v.site_id
        WHERE v.id = :id
          AND (v.gps_status = 'MISSING' OR v.distance_meters > :gps_threshold
               OR EXISTS (
                   SELECT 1 FROM metalift.location_checks lc
                   WHERE lc.site_visit_id = v.id
                     AND lc.id = (SELECT lc2.id FROM metalift.location_checks lc2
                                  WHERE lc2.site_visit_id = v.id
                                  ORDER BY lc2.checked_at DESC, lc2.id DESC LIMIT 1)
                     AND lc.accuracy_meters > :gps_threshold
               ))
        """

SQL_002 = """
        SELECT latitude, longitude, captured_at AS "capturedAt",
            accuracy_meters AS "accuracyMeters", checked_at AS "checkedAt",
            distance_meters AS "distanceMeters", gps_unavailable_reason AS "unavailableReason",
            technician_confirmed_unavailable AS "technicianConfirmedUnavailable"
        FROM metalift.location_checks WHERE site_visit_id = :id
        ORDER BY checked_at, id
        """
