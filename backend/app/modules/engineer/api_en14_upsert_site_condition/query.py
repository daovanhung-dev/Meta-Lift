"""Các câu SQL của API nghiệp vụ kỹ thuật."""

SQL_01 = """SELECT v.id, v.project_id, v.site_id, v.technician_id, v.status,
                      v.review_status, vs.purpose
               FROM metalift.site_visits v JOIN metalift.visit_schedules vs ON vs.id = v.schedule_id
               WHERE v.id = :site_visit_id FOR UPDATE OF v"""

SQL_02 = """SELECT id FROM metalift.site_conditions
               WHERE site_visit_id = :site_visit_id FOR UPDATE"""

SQL_03 = """INSERT INTO metalift.site_conditions
                   (site_visit_id, project_id, site_id, technician_id, measurements,
                    condition_notes)
                   VALUES (:site_visit_id, :project_id, :site_id, :technician_id,
                           CAST(:measurements AS jsonb), :notes)
                   RETURNING id AS "conditionId", recorded_at AS "recordedAt",
                             updated_at AS "updatedAt" """

SQL_04 = """UPDATE metalift.site_conditions
                   SET measurements = CAST(:measurements AS jsonb), condition_notes = :notes,
                       updated_at = clock_timestamp()
                   WHERE id = :condition_id
                   RETURNING id AS "conditionId", recorded_at AS "recordedAt",
                             updated_at AS "updatedAt" """

SQL_05 = """INSERT INTO metalift.site_condition_versions
               (condition_id, version_number, measurements, condition_notes, actor_id)
               SELECT :condition_id, coalesce(max(version_number), 0) + 1,
                      CAST(:measurements AS jsonb), :notes, :actor_id
               FROM metalift.site_condition_versions WHERE condition_id = :condition_id
               RETURNING version_number"""

SQL_06 = """UPDATE metalift.site_visits SET status = :status,
                 visit_recognized = :recognized WHERE id = :site_visit_id"""

SQL_07 = """UPDATE metalift.projects SET stage='CONSTRUCTION_TO_OH'
                   WHERE id=:project AND stage='INITIAL_SURVEY' """
