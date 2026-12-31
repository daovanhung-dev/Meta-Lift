"""Các câu SQL của API nghiệp vụ kỹ thuật."""

SQL_01 = """SELECT p.id AS "projectId", pcl.customer_account_id AS "customerId"
               FROM metalift.projects p
               JOIN metalift.project_customer_links pcl ON pcl.project_id = p.id
               WHERE p.id = :project_id FOR UPDATE OF p"""

SQL_02 = """SELECT media_ref FROM metalift.media_assets
                   WHERE media_ref = :media_ref AND parent_type = 'PROJECT'
                     AND parent_id = :project_id AND content_type LIKE 'audio/%'"""

SQL_03 = """INSERT INTO metalift.technical_contacts
               (project_id, customer_account_id, technician_id, channel, via_app,
                occurred_at, connected, audio_ref)
               VALUES (:project_id, :customer_id, :technician_id, :channel, :via_app,
                       :occurred_at, :connected, :audio_ref)
               RETURNING id AS "contactId", project_id AS "projectId",
                         customer_account_id AS "customerId", technician_id AS "technicianId",
                         channel, via_app AS "viaApp", occurred_at AS "occurredAt",
                         connected, audio_ref AS "audioRef", created_at AS "createdAt" """

SQL_04 = """UPDATE metalift.handover_supports
                   SET status = 'CLOSED', ended_at = clock_timestamp(),
                       ended_by = :technician_id, closing_contact_id = :contact_id
                   WHERE project_id = :project_id AND status = 'OPEN'"""
