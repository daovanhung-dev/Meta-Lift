"""Truy vấn lịch dịch vụ, reminder và service record."""

SQL_DETAIL = """
SELECT ss.id AS "scheduleId", ss.project_id AS "projectId", ss.site_id AS "siteId",
       ss.customer_id AS "customerId", cu.full_name AS "customerName", cu.phone AS "customerPhone",
       ss.technician_id AS "technicianId", tech.display_name AS "technicianName",
       ss.service_kind AS "serviceType", ss.scheduled_at AS "scheduledAt", ss.status,
       (ss.status = 'SCHEDULED' AND ss.scheduled_at <
        (clock_timestamp() AT TIME ZONE :business_timezone)::date)
          AS "isOverdue",
       ss.completed_at AS "completedAt", ss.next_schedule_id AS "nextScheduleId",
       p.stage AS "projectStage", s.address AS "siteAddress",
       COALESCE((SELECT jsonb_agg(jsonb_build_object(
           'reminderId', r.id, 'recipientId', r.recipient_user_id,
           'plannedAt', r.scheduled_date, 'status', r.status, 'sentAt', r.sent_at,
           'failureCode', r.failure_code) ORDER BY r.scheduled_date, r.id)
           FROM metalift.service_reminder_outbox r WHERE r.schedule_id = ss.id), '[]'::jsonb)
           AS reminders,
       (SELECT jsonb_build_object('serviceRecordId', sr.id, 'performedAt', sr.performed_at,
           'notes', sr.notes, 'checklist', sr.checklist, 'evidenceRefs', sr.evidence_refs,
           'completionStatus', sr.completion_status, 'technicianId', sr.technician_id)
        FROM metalift.service_records sr WHERE sr.schedule_id = ss.id) AS "serviceResult",
       COALESCE((SELECT jsonb_agg(jsonb_build_object('previousStatus', ev.previous_status,
           'newStatus', ev.new_status, 'actorId', ev.actor_id, 'reason', ev.reason,
           'occurredAt', ev.occurred_at) ORDER BY ev.occurred_at DESC, ev.id DESC)
           FROM metalift.service_schedule_events ev WHERE ev.schedule_id = ss.id), '[]'::jsonb)
           AS "statusHistory"
FROM metalift.service_schedules ss
JOIN metalift.projects p ON p.id = ss.project_id
JOIN metalift.sites s ON s.id = ss.site_id AND s.project_id = ss.project_id
JOIN metalift.customers cu ON cu.id = ss.customer_id
LEFT JOIN metalift.user_accounts tech ON tech.id = ss.technician_id
WHERE ss.id = :schedule_id
"""
