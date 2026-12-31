"""Các câu SQL của API nghiệp vụ kỹ thuật."""

SQL_01 = """SELECT v.id, v.project_id, v.site_id, v.technician_id, v.status, vs.purpose,
                      v.review_status, s.latitude AS target_latitude,
                      s.longitude AS target_longitude
               FROM metalift.site_visits v
               JOIN metalift.visit_schedules vs ON vs.id = v.schedule_id
               JOIN metalift.sites s ON s.id = v.site_id AND s.project_id = v.project_id
               WHERE v.id = :site_visit_id FOR UPDATE OF v"""

SQL_02 = """INSERT INTO metalift.location_checks
               (site_visit_id, latitude, longitude, captured_at, accuracy_meters,
                gps_unavailable_reason, technician_confirmed_unavailable, distance_meters,
                target_latitude, target_longitude, review_status, reviewed_at)
               VALUES (:site_visit_id, :latitude, :longitude, :captured_at, :accuracy_meters,
                       :unavailable_reason, :technician_confirmed, :distance,
                       :target_latitude, :target_longitude, :review_status,
                       CASE WHEN :accepted THEN clock_timestamp() ELSE NULL END)
               RETURNING id AS "locationCheckId", checked_at AS "checkedAt",
                         captured_at AS "capturedAt", latitude, longitude,
                         accuracy_meters AS "accuracyMeters",
                         technician_confirmed_unavailable AS "technicianConfirmedUnavailable",
                         distance_meters AS "distanceMeters",
                         target_latitude AS "targetLatitude", target_longitude AS "targetLongitude",
                         review_status AS "reviewStatus", reviewed_at AS "reviewedAt" """

SQL_03 = """SELECT id FROM metalift.site_conditions WHERE site_visit_id = :site_visit_id"""

SQL_04 = """UPDATE metalift.site_visits SET gps_status = :gps_status,
                 distance_meters = :distance, review_status = :review_status,
                 technician_confirmed_at = CASE WHEN :confirmed
                     THEN clock_timestamp() ELSE NULL END,
                 visit_recognized = :accepted, status = :status
               WHERE id = :site_visit_id"""

SQL_05 = """INSERT INTO metalift.admin_notifications
                   (recipient_admin_id, kind, message, related_entity_type, related_entity_id)
                   SELECT a.id, 'LOCATION_REVIEW',
                          'Kỹ thuật check-in ngoại lệ vị trí GPS, cần Admin xét duyệt.',
                          'SITE_VISIT', :site_visit_id
                   FROM metalift.user_accounts a
                   WHERE a.role = 'ADMIN' AND a.admin_scope = 'GLOBAL' AND a.is_active"""
