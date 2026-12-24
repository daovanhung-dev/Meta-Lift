"""Các câu truy vấn sự kiện timeline dự án."""

SQL_FROM = """
FROM (
  SELECT 'PROJECT_CREATED'::text AS "eventType", p.created_at AS "occurredAt",
         p.id::text || ':PROJECT_CREATED' AS "eventId", p.id AS "projectId",
         NULL::uuid AS "siteId", p.sale_id AS "actorId", sale.display_name AS "actorName",
         'SALE'::text AS "actorRole", p.stage AS summary, 'PROJECT'::text AS "resourceType",
         p.id AS "resourceId"
  FROM metalift.projects p JOIN metalift.user_accounts sale ON sale.id = p.sale_id
  WHERE p.id = :project_id
  UNION ALL
  SELECT 'TECHNICIAN_ASSIGNED', ta.assigned_at, ta.id::text || ':ASSIGNED', ta.project_id,
         NULL::uuid, ta.assigned_by, admin.display_name, admin.role,
         'Technician được phân công', 'TECHNICAL_ASSIGNMENT', ta.id
  FROM metalift.technical_assignments ta
  JOIN metalift.user_accounts admin ON admin.id = ta.assigned_by
  WHERE ta.project_id = :project_id
  UNION ALL
  SELECT 'VISIT_SCHEDULED', vs.created_at, vs.id::text || ':SCHEDULED', vs.project_id,
         vs.site_id, vs.technician_id, tech.display_name, tech.role,
         vs.purpose, 'VISIT_SCHEDULE', vs.id
  FROM metalift.visit_schedules vs
  JOIN metalift.user_accounts tech ON tech.id = vs.technician_id
  WHERE vs.project_id = :project_id
  UNION ALL
  SELECT 'SITE_VISIT_RECORDED', v.visited_at, v.id::text || ':VISIT', v.project_id,
         v.site_id, v.technician_id, tech.display_name, tech.role,
         v.review_status, 'SITE_VISIT', v.id
  FROM metalift.site_visits v
  JOIN metalift.user_accounts tech ON tech.id = v.technician_id
  WHERE v.project_id = :project_id
  UNION ALL
  SELECT 'PROJECT_HANDOVER_SUBMITTED', pr.submitted_at, pr.id::text || ':HANDOVER',
         pr.project_id, NULL::uuid, pr.sale_id, sale.display_name, sale.role,
         pr.status, 'PROJECT_REQUEST', pr.id
  FROM metalift.project_requests pr
  JOIN metalift.user_accounts sale ON sale.id = pr.sale_id
  WHERE pr.project_id = :project_id
  UNION ALL
  SELECT 'CONTRACT_SIGNED', sr.confirmed_at, sr.id::text || ':SIGNED', c.project_id,
         NULL::uuid, sr.confirmed_by, actor.display_name, actor.role,
         c.status, 'CONTRACT', c.id
  FROM metalift.contract_signing_records sr
  JOIN metalift.contracts c ON c.id = sr.contract_id
  JOIN metalift.user_accounts actor ON actor.id = sr.confirmed_by
  WHERE c.project_id = :project_id AND sr.status = 'CONFIRMED'
  UNION ALL
  SELECT 'TECHNICAL_CONTACT_RECORDED', tc.created_at, tc.id::text || ':CONTACT',
         tc.project_id, NULL::uuid, tc.technician_id, tech.display_name, tech.role,
         tc.channel || CASE WHEN tc.connected THEN ' connected' ELSE ' not connected' END,
         'TECHNICAL_CONTACT', tc.id
  FROM metalift.technical_contacts tc
  JOIN metalift.user_accounts tech ON tech.id = tc.technician_id
  WHERE tc.project_id = :project_id
  UNION ALL
  SELECT 'SITE_CONDITION_RECORDED', cv.occurred_at, cv.id::text || ':CONDITION',
         sc.project_id, sc.site_id, cv.actor_id, actor.display_name, actor.role,
         'Phiên bản hiện trạng ' || cv.version_number::text,
         'SITE_CONDITION', sc.id
  FROM metalift.site_condition_versions cv
  JOIN metalift.site_conditions sc ON sc.id = cv.condition_id
  JOIN metalift.user_accounts actor ON actor.id = cv.actor_id
  WHERE sc.project_id = :project_id
  UNION ALL
  SELECT 'CONSTRUCTION_REPORT_CREATED', cr.completed_at, cr.id::text || ':OH',
         cr.project_id, cr.site_id, cr.submitted_by, tech.display_name, tech.role,
         'Báo cáo hoàn thiện OH', 'CONSTRUCTION_REPORT', cr.id
  FROM metalift.construction_reports cr
  JOIN metalift.user_accounts tech ON tech.id = cr.submitted_by
  WHERE cr.project_id = :project_id
  UNION ALL
  SELECT 'INSTALLATION_PROGRESS_RECORDED', update_row.recorded_at,
         update_row.id::text || ':PROGRESS', plan.project_id, NULL::uuid,
         update_row.technician_id, tech.display_name, tech.role,
         update_row.details, 'INSTALLATION_PROGRESS', update_row.id
  FROM metalift.installation_progress_updates update_row
  JOIN metalift.installation_plans plan ON plan.id = update_row.plan_id
  JOIN metalift.user_accounts tech ON tech.id = update_row.technician_id
  WHERE plan.project_id = :project_id
  UNION ALL
  SELECT 'INSTALLATION_MILESTONE_COMPLETED', milestone.completed_at,
         milestone.id::text || ':MILESTONE', plan.project_id, milestone.site_id,
         milestone.completed_by, tech.display_name, tech.role,
         milestone.name, 'INSTALLATION_MILESTONE', milestone.id
  FROM metalift.installation_milestones milestone
  JOIN metalift.installation_plans plan ON plan.id = milestone.plan_id
  JOIN metalift.user_accounts tech ON tech.id = milestone.completed_by
  WHERE plan.project_id = :project_id AND milestone.completed_at IS NOT NULL
  UNION ALL
  SELECT 'INSTALLATION_COMPLETED', plan.completed_at, plan.id::text || ':INSTALLATION',
         plan.project_id, NULL::uuid, plan.completed_by, tech.display_name, tech.role,
         'InstallationPlan completed', 'INSTALLATION_PLAN', plan.id
  FROM metalift.installation_plans plan
  JOIN metalift.user_accounts tech ON tech.id = plan.completed_by
  WHERE plan.project_id = :project_id AND plan.completed_at IS NOT NULL
  UNION ALL
  SELECT 'SERVICE_RECORDED', record.performed_at, record.id::text || ':SERVICE',
         schedule.project_id, schedule.site_id, record.technician_id, tech.display_name,
         tech.role, record.completion_status, 'SERVICE_RECORD', record.id
  FROM metalift.service_records record
  JOIN metalift.service_schedules schedule ON schedule.id = record.schedule_id
  JOIN metalift.user_accounts tech ON tech.id = record.technician_id
  WHERE schedule.project_id = :project_id
) events
WHERE (CAST(:event_type AS TEXT) IS NULL OR events."eventType" = :event_type)
  AND (CAST(:site_id AS UUID) IS NULL OR events."siteId" = :site_id)
  AND (CAST(:actor_id AS UUID) IS NULL OR events."actorId" = :actor_id)
  AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR events."occurredAt" >= :from_at)
  AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR events."occurredAt" < :to_at)
"""

SQL_ROWS = (
    """
SELECT "eventId", "eventType", "occurredAt", "actorId", "actorName", "actorRole",
       "projectId", "siteId", summary, "resourceType", "resourceId"
"""
    + SQL_FROM
    + """
ORDER BY "occurredAt" DESC, "eventId" DESC LIMIT :limit OFFSET :offset
"""
)

SQL_COUNT = "SELECT count(*) AS total " + SQL_FROM
SQL_PROJECT_EXISTS = "SELECT id FROM metalift.projects WHERE id = :project_id"
SQL_SITE_BELONGS = "SELECT id FROM metalift.sites WHERE id = :site_id AND project_id = :project_id"
