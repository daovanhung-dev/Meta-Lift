"""Các câu SQL của API nghiệp vụ kỹ thuật."""

SELECT_INSTALLATION_PLANS_01 = """
SELECT ip.id, ip.project_id, ip.completed_at FROM metalift.installation_plans ip
           WHERE ip.id = :plan_id FOR UPDATE"""

INSERT_INSTALLATION_PROGRESS_UPDATES_02 = """
INSERT INTO metalift.installation_progress_updates (plan_id, technician_id, details)
           VALUES (:plan_id, :technician_id, :details)
           RETURNING id AS "progressUpdateId", details, recorded_at AS "recordedAt",
                     technician_id AS "technicianId" """
