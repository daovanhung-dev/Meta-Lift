"""Các câu SQL cho nghiệp vụ trao đổi."""

LIST_THREADS = """SELECT l.id AS "leadId",l.full_name AS name,p.id AS "projectId"
        FROM metalift.leads l LEFT JOIN metalift.customers c ON c.source_lead_id=l.id
        LEFT JOIN metalift.projects p ON p.customer_id=c.id
        WHERE l.sale_id IS NOT NULL AND (:admin OR l.sale_id=:actor
        OR EXISTS(SELECT 1 FROM metalift.project_customer_links WHERE project_id=p.id
        AND customer_account_id=:actor)
        OR EXISTS(SELECT 1 FROM metalift.technical_assignments WHERE project_id=p.id
        AND technician_id=:actor AND status='ACTIVE')
        OR EXISTS(SELECT 1 FROM metalift.service_schedules WHERE project_id=p.id
        AND technician_id=:actor AND status='SCHEDULED'))
        ORDER BY l.updated_at DESC LIMIT 100"""
