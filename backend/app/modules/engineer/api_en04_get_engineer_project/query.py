"""Truy vấn thông tin tổng hợp và lịch sử gần nhất của Project."""

SQL_PROJECT = """
SELECT p.id AS "projectId",
       coalesce(p.owner_service_name, cu.service_name, p.owner_full_name,
                cu.full_name, p.id::text) AS "projectName",
       p.stage,
       jsonb_build_object('displayName', coalesce(p.owner_full_name, cu.full_name, ''),
                          'phone', coalesce(p.owner_phone, cu.phone, '')) AS owner,
       coalesce(p.owner_address, cu.address, '') AS "ownerAddress",
       p.updated_at AS "updatedAt",
       ta.id AS "assignmentId", ta.technician_id AS "technicianId",
       ta.status AS "assignmentStatus", ta.assigned_at AS "assignedAt"
FROM metalift.projects p
LEFT JOIN metalift.customers cu ON cu.id = p.customer_id
JOIN LATERAL (
    SELECT a.id, a.technician_id, a.status, a.assigned_at
    FROM metalift.technical_assignments a
    WHERE a.project_id = p.id AND a.technician_id = :technician_id
    ORDER BY a.assigned_at DESC, a.id DESC LIMIT 1
) ta ON TRUE
WHERE p.id = :project_id
"""

SQL_SITES = """
SELECT id AS "siteId", address, latitude, longitude,
       location_updated_at AS "locationVerifiedAt"
FROM metalift.sites WHERE project_id = :project_id ORDER BY created_at, id
"""

SQL_HANDOVER = """
SELECT id AS "supportId",
       CASE WHEN status = 'CLOSED' THEN 'COMPLETED' ELSE status END AS status,
       started_at AS "startedAt", ended_at AS "endedAt"
FROM metalift.handover_supports WHERE project_id = :project_id
"""

SQL_CONTACTS = """
SELECT tc.id AS "contactId", tc.customer_account_id AS "customerId",
       tc.technician_id AS "technicianId", tc.channel, tc.via_app AS "viaApp",
       tc.occurred_at AS "occurredAt", tc.connected, tc.audio_ref AS "audioRef",
       tc.created_at AS "createdAt"
FROM metalift.technical_contacts tc
WHERE tc.project_id = :project_id
ORDER BY tc.occurred_at DESC, tc.id DESC LIMIT 5
"""

SQL_VISITS = """
SELECT vs.id AS "scheduleId", vs.site_id AS "siteId", s.address AS "siteAddress",
       vs.scheduled_at AS "scheduledAt", vs.purpose, vs.status
FROM metalift.visit_schedules vs
JOIN metalift.sites s ON s.id = vs.site_id AND s.project_id = vs.project_id
WHERE vs.project_id = :project_id
ORDER BY vs.scheduled_at DESC, vs.id DESC LIMIT 5
"""

SQL_INSTALLATION_PLAN = """
SELECT ip.id AS "installationPlanId", ip.project_id AS "projectId",
       ip.agreed_start AS "agreedStart", ip.agreed_days AS "agreedDays",
       ip.completed_at AS "completedAt",
       (SELECT count(*) FROM metalift.installation_milestones im
        WHERE im.plan_id = ip.id AND im.required AND im.completed_at IS NOT NULL)
         AS "completedMilestoneCount",
       (SELECT count(*) FROM metalift.installation_milestones im
        WHERE im.plan_id = ip.id AND im.required) AS "requiredMilestoneCount"
FROM metalift.installation_plans ip WHERE ip.project_id = :project_id
"""


VIEW_GET_ENGINEER_PROJECT_1 = (
    "SELECT coalesce(p.owner_address, cu.address, '') AS address\n"
    "           FROM metalift.projects p LEFT JOIN metalift.customers cu "
    "ON cu.id = p.customer_id\n"
    "           WHERE p.id = :project_id"
)
