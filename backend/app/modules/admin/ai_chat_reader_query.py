"""Các truy vấn tổng hợp chỉ đọc phục vụ Trợ lý Chat AI của Admin."""

SET_READ_ONLY = "SET LOCAL TRANSACTION READ ONLY"
SET_STATEMENT_TIMEOUT = "SET LOCAL statement_timeout = '3000ms'"

SQL_OVERVIEW = """
SELECT
    (SELECT count(*) FROM metalift.user_accounts WHERE is_active = TRUE AND role = 'ADMIN')
        AS active_admins,
    (SELECT count(*) FROM metalift.user_accounts WHERE is_active = TRUE AND role = 'SALE')
        AS active_sales,
    (SELECT count(*) FROM metalift.user_accounts WHERE is_active = TRUE AND role = 'TECHNICIAN')
        AS active_technicians,
    (SELECT count(*) FROM metalift.user_accounts WHERE is_active = TRUE AND role = 'CUSTOMER')
        AS active_customers,
    (SELECT count(*) FROM metalift.leads) AS total_leads,
    (SELECT count(*) FROM metalift.leads WHERE sale_id IS NULL) AS unassigned_leads,
    (SELECT count(*) FROM metalift.customer_registration_requests WHERE status = 'PENDING')
        AS pending_registrations,
    (SELECT count(*) FROM metalift.contract_creation_requests WHERE status = 'PENDING')
        AS pending_contract_requests,
    (SELECT count(*) FROM metalift.contracts WHERE status = 'SIGNED') AS signed_contracts,
    (SELECT count(*) FROM metalift.projects WHERE stage <> 'COMPLETED') AS active_projects,
    (SELECT count(*) FROM metalift.projects WHERE stage = 'COMPLETED') AS completed_projects,
    (SELECT count(*) FROM metalift.site_visits WHERE review_status = 'PENDING')
        AS pending_location_reviews,
    (SELECT count(*) FROM metalift.schedule_change_requests WHERE status = 'PENDING')
        AS pending_schedule_changes,
    (SELECT count(*) FROM metalift.service_schedules
     WHERE status = 'SCHEDULED' AND scheduled_at < CURRENT_DATE) AS overdue_maintenance,
    (SELECT count(*) FROM metalift.service_schedules
     WHERE status = 'SCHEDULED'
       AND scheduled_at BETWEEN CURRENT_DATE AND CURRENT_DATE + 7) AS upcoming_maintenance_7d,
    (SELECT count(*) FROM metalift.site_workflow_issues
     WHERE status IN ('OPEN', 'IN_PROGRESS')) AS open_issues,
    (SELECT count(*) FROM metalift.site_workflow_issues
     WHERE status IN ('OPEN', 'IN_PROGRESS') AND due_date < CURRENT_DATE) AS overdue_issues,
    (SELECT count(*) FROM metalift.ai_instruction_requests WHERE status = 'WAITING')
        AS waiting_ai_instructions,
    (SELECT count(*) FROM metalift.commercial_quotations WHERE status = 'PENDING_APPROVAL')
        AS pending_quotations
"""

SQL_LEADS_RECENT = """
SELECT l.id AS lead_id, l.full_name, l.age, l.address, l.objective, l.initial_potential,
       l.care_status,
       COALESCE(s.display_name, 'Chưa phân công') AS sale_name,
       to_char(l.created_at AT TIME ZONE 'Asia/Ho_Chi_Minh', 'YYYY-MM-DD HH24:MI') AS created_at
FROM metalift.leads l
LEFT JOIN metalift.user_accounts s ON s.id = l.sale_id
ORDER BY l.created_at DESC
LIMIT 10
"""

SQL_PENDING_REGISTRATIONS = """
SELECT full_name, birth_year, phone, username,
       to_char(created_at AT TIME ZONE 'Asia/Ho_Chi_Minh', 'YYYY-MM-DD HH24:MI') AS created_at
FROM metalift.customer_registration_requests
WHERE status = 'PENDING'
ORDER BY created_at DESC
LIMIT 10
"""

SQL_SALES_PERFORMANCE = """
SELECT s.id AS employee_id,
       s.display_name AS sale_name,
       (SELECT count(*) FROM metalift.leads l WHERE l.sale_id = s.id) AS total_leads,
       (SELECT count(*) FROM metalift.leads l
        WHERE l.sale_id = s.id AND l.care_status = 'CARING') AS caring_leads,
       (SELECT count(*) FROM metalift.contracts c
        WHERE c.sale_id = s.id AND c.status = 'SIGNED') AS signed_contracts,
       (SELECT count(*) FROM metalift.lead_follow_ups f
        WHERE f.sale_id = s.id AND f.status = 'SCHEDULED' AND f.scheduled_at < now())
        AS overdue_follow_ups
FROM metalift.user_accounts s
WHERE s.role = 'SALE' AND s.is_active = TRUE
ORDER BY signed_contracts DESC, total_leads DESC, s.display_name
LIMIT 15
"""

SQL_PROJECTS_RECENT = """
SELECT p.id AS project_id,
       p.owner_full_name, p.owner_address, p.stage, p.owner_service_name,
       w.current_step, w.elevator_type, w.house_type,
       COALESCE(t.display_name, 'Chưa phân công') AS technician_name,
       (SELECT count(*) FROM metalift.site_workflow_issues i
        WHERE i.site_id = w.site_id AND i.status IN ('OPEN', 'IN_PROGRESS')) AS open_issues
FROM metalift.projects p
LEFT JOIN metalift.site_workflows w ON w.project_id = p.id
LEFT JOIN metalift.user_accounts t ON t.id = w.technician_id
ORDER BY p.created_at DESC
LIMIT 10
"""

SQL_SCHEDULES_AND_MAINTENANCE = """
SELECT ss.project_id,
       ss.service_kind,
       to_char(ss.scheduled_at, 'YYYY-MM-DD') AS scheduled_date,
       ss.status,
       p.owner_full_name,
       COALESCE(t.display_name, 'Chưa phân công') AS technician_name,
       (ss.scheduled_at < CURRENT_DATE) AS is_overdue
FROM metalift.service_schedules ss
JOIN metalift.projects p ON p.id = ss.project_id
LEFT JOIN metalift.user_accounts t ON t.id = ss.technician_id
WHERE ss.status = 'SCHEDULED'
ORDER BY ss.scheduled_at ASC
LIMIT 10
"""

SQL_PENDING_LOCATION_REVIEWS = """
SELECT sv.id AS site_visit_id,
       sv.project_id,
       sv.gps_status,
       sv.distance_meters,
       p.owner_full_name,
       COALESCE(t.display_name, 'Chưa rõ') AS technician_name,
       to_char(sv.visited_at AT TIME ZONE 'Asia/Ho_Chi_Minh', 'YYYY-MM-DD HH24:MI') AS visited_at
FROM metalift.site_visits sv
JOIN metalift.projects p ON p.id = sv.project_id
LEFT JOIN metalift.user_accounts t ON t.id = sv.technician_id
WHERE sv.review_status = 'PENDING'
ORDER BY sv.visited_at DESC NULLS LAST
LIMIT 8
"""

SQL_PENDING_CONTRACT_REQUESTS = """
SELECT r.id AS request_id,
       r.customer_name,
       r.customer_address,
       r.service_name,
       COALESCE(s.display_name, 'Chưa rõ') AS sale_name,
       to_char(r.submitted_at AT TIME ZONE 'Asia/Ho_Chi_Minh', 'YYYY-MM-DD HH24:MI')
           AS submitted_at
FROM metalift.contract_creation_requests r
LEFT JOIN metalift.user_accounts s ON s.id = r.sale_id
WHERE r.status = 'PENDING'
ORDER BY r.submitted_at DESC
LIMIT 8
"""

SQL_PENDING_SCHEDULE_CHANGES = """
SELECT r.id AS request_id,
       r.project_id,
       r.requested_action,
       r.requester_role,
       r.reason,
       p.owner_full_name,
       to_char(r.requested_at AT TIME ZONE 'Asia/Ho_Chi_Minh', 'YYYY-MM-DD HH24:MI')
           AS requested_at
FROM metalift.schedule_change_requests r
JOIN metalift.projects p ON p.id = r.project_id
WHERE r.status = 'PENDING'
ORDER BY r.requested_at DESC
LIMIT 8
"""

SQL_OPEN_ISSUES = """
SELECT i.id AS issue_id,
       w.project_id,
       p.owner_full_name,
       i.step_number,
       i.summary,
       i.resolution_owner,
       i.status,
       to_char(i.due_date, 'YYYY-MM-DD') AS due_date,
       (i.due_date IS NOT NULL AND i.due_date < CURRENT_DATE) AS is_overdue
FROM metalift.site_workflow_issues i
LEFT JOIN metalift.site_workflows w ON w.site_id = i.site_id
LEFT JOIN metalift.projects p ON p.id = w.project_id
WHERE i.status IN ('OPEN', 'IN_PROGRESS')
ORDER BY is_overdue DESC, i.due_date ASC NULLS LAST, i.created_at DESC
LIMIT 10
"""

SQL_VISIT_FEEDBACK_SUMMARY = """
SELECT
    count(*) AS total_feedback,
    round(avg(rating)::numeric, 2) AS avg_rating,
    count(*) FILTER (WHERE rating <= 3) AS low_rating_count
FROM metalift.visit_feedback
"""

SQL_RECENT_FEEDBACK = """
SELECT vf.project_id,
       vf.rating,
       vf.comment,
       vf.customer_display_name,
       COALESCE(t.display_name, 'Chưa rõ') AS technician_name,
       to_char(vf.submitted_at AT TIME ZONE 'Asia/Ho_Chi_Minh', 'YYYY-MM-DD') AS submitted_date
FROM metalift.visit_feedback vf
LEFT JOIN metalift.user_accounts t ON t.id = vf.technician_id
ORDER BY vf.submitted_at DESC
LIMIT 6
"""

SQL_AI_DIRECTIVES = """
SELECT r.id AS request_id,
       r.question,
       r.status,
       f.summary AS finding_summary,
       f.subject_type,
       to_char(r.requested_at AT TIME ZONE 'Asia/Ho_Chi_Minh', 'YYYY-MM-DD HH24:MI')
           AS requested_at
FROM metalift.ai_instruction_requests r
JOIN metalift.ai_review_findings f ON f.id = r.finding_id
WHERE r.status = 'WAITING'
ORDER BY r.requested_at DESC
LIMIT 8
"""

SQL_FINANCE_SUMMARY = """
SELECT
    (SELECT COALESCE(sum(total_amount), 0) FROM metalift.contracts WHERE status = 'SIGNED')
        AS total_signed_amount,
    (SELECT COALESCE(sum(amount), 0) FROM metalift.contract_payment_receipts)
        AS total_recorded_amount,
    (SELECT COALESCE(sum(amount), 0) FROM metalift.contract_payment_receipts
     WHERE confirmed_at IS NOT NULL) AS total_confirmed_amount,
    (SELECT count(*) FROM metalift.contract_payment_receipts WHERE confirmed_at IS NULL)
        AS pending_receipt_count,
    (SELECT count(*) FROM metalift.commercial_quotations WHERE status = 'PENDING_APPROVAL')
        AS pending_quotations
"""

SQL_PENDING_QUOTATIONS = """
SELECT q.id AS quotation_id,
       q.version,
       q.total_amount,
       COALESCE(l.full_name, 'Khách hàng') AS lead_name,
       COALESCE(s.display_name, 'Chưa rõ') AS sale_name,
       to_char(q.submitted_at AT TIME ZONE 'Asia/Ho_Chi_Minh', 'YYYY-MM-DD') AS submitted_date
FROM metalift.commercial_quotations q
LEFT JOIN metalift.leads l ON l.id = q.lead_id
LEFT JOIN metalift.user_accounts s ON s.id = q.sale_id
WHERE q.status = 'PENDING_APPROVAL'
ORDER BY q.submitted_at DESC NULLS LAST
LIMIT 6
"""

SQL_EMPLOYEES_SUMMARY = """
SELECT id AS employee_id, display_name, role, admin_scope, is_active,
       to_char(last_login_at AT TIME ZONE 'Asia/Ho_Chi_Minh', 'YYYY-MM-DD HH24:MI') AS last_login
FROM metalift.user_accounts
WHERE role IN ('ADMIN', 'SALE', 'TECHNICIAN')
ORDER BY role, display_name
LIMIT 20
"""

SQL_SEARCH_LEADS = """
SELECT l.id AS lead_id, l.full_name, l.phone, l.address, l.initial_potential, l.care_status,
       COALESCE(s.display_name, 'Chưa phân công') AS sale_name
FROM metalift.leads l
LEFT JOIN metalift.user_accounts s ON s.id = l.sale_id
WHERE l.full_name ILIKE :pattern
   OR l.phone ILIKE :pattern
   OR COALESCE(l.address, '') ILIKE :pattern
ORDER BY l.updated_at DESC
LIMIT 5
"""

SQL_SEARCH_PROJECTS = """
SELECT p.id AS project_id,
       p.owner_full_name,
       p.owner_phone,
       p.owner_address,
       p.stage,
       w.current_step,
       COALESCE(t.display_name, 'Chưa phân công') AS technician_name
FROM metalift.projects p
LEFT JOIN metalift.site_workflows w ON w.project_id = p.id
LEFT JOIN metalift.user_accounts t ON t.id = w.technician_id
WHERE p.owner_full_name ILIKE :pattern
   OR COALESCE(p.owner_phone, '') ILIKE :pattern
   OR COALESCE(p.owner_address, '') ILIKE :pattern
ORDER BY p.updated_at DESC
LIMIT 5
"""

SQL_SEARCH_EMPLOYEES = """
SELECT id AS employee_id, display_name, role, admin_scope, is_active
FROM metalift.user_accounts
WHERE role IN ('ADMIN', 'SALE', 'TECHNICIAN')
  AND (display_name ILIKE :pattern OR COALESCE(username, '') ILIKE :pattern
       OR COALESCE(phone, '') ILIKE :pattern)
ORDER BY is_active DESC, display_name
LIMIT 5
"""

SQL_LIST_GLOBAL_ADMINS = """
SELECT id
FROM metalift.user_accounts
WHERE role = 'ADMIN' AND admin_scope = 'GLOBAL' AND is_active = TRUE
"""

SQL_INSERT_ADMIN_NOTIFICATION = """
INSERT INTO metalift.admin_notifications
    (recipient_admin_id, kind, message, related_entity_type, related_entity_id)
VALUES (:admin_id, 'AI_CHAT_REPORT', :message, 'AI_CHAT_SESSION', :session_id)
"""

SQL_INSERT_AUDIT = """
INSERT INTO metalift.audit_events
    (actor_id, actor_role, action, entity_type, entity_id, changes)
VALUES (:actor_id, :actor_role, :action, 'AI_CHAT_SESSION', :session_id, CAST(:changes AS jsonb))
"""
