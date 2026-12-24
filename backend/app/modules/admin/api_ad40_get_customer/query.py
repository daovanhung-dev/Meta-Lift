"""Truy vấn hồ sơ khách hàng và các quan hệ nghiệp vụ."""

SQL_DETAIL = """
SELECT cu.id AS "customerId",
       jsonb_build_object('fullName', cu.full_name, 'phone', cu.phone,
                          'age', cu.age, 'address', cu.address) AS profile,
       CASE WHEN account.id IS NULL THEN NULL ELSE
           jsonb_build_object('accountId', account.id, 'status',
               CASE WHEN account.is_active THEN 'ACTIVE' ELSE 'INACTIVE' END)
       END AS account,
       (SELECT count(*) FROM metalift.contracts c WHERE c.customer_id = cu.id) AS "contractCount",
       (SELECT count(*) FROM metalift.projects p WHERE p.customer_id = cu.id) AS "projectCount",
       (SELECT count(*) FROM metalift.project_customer_links pcl WHERE pcl.customer_id = cu.id)
           AS "projectMembershipCount",
       (SELECT jsonb_agg(jsonb_build_object('contractId', c.id, 'status', c.status,
           'projectId', c.project_id, 'createdAt', c.created_at)
           ORDER BY c.created_at DESC, c.id DESC)
        FROM (SELECT * FROM metalift.contracts WHERE customer_id = cu.id
              ORDER BY created_at DESC, id DESC LIMIT 20) c) AS contracts,
       (SELECT jsonb_agg(jsonb_build_object('projectId', p.id, 'stage', p.stage,
           'createdAt', p.created_at) ORDER BY p.created_at DESC, p.id DESC)
        FROM (SELECT * FROM metalift.projects WHERE customer_id = cu.id
              ORDER BY created_at DESC, id DESC LIMIT 20) p) AS projects,
       COALESCE((SELECT jsonb_agg(jsonb_build_object('projectId', pcl.project_id,
           'accountId', pcl.customer_account_id, 'linkedAt', pcl.linked_at)
           ORDER BY pcl.linked_at DESC, pcl.id DESC)
        FROM metalift.project_customer_links pcl WHERE pcl.customer_id = cu.id), '[]'::jsonb)
           AS "projectMemberships",
       (SELECT count(*) FROM metalift.visit_feedback vf
        WHERE vf.customer_id = cu.customer_account_id) AS "feedbackCount",
       (SELECT count(*) FROM metalift.service_schedules ss WHERE ss.customer_id = cu.id)
           AS "maintenanceScheduleCount",
       cu.created_at AS "createdAt", cu.updated_at AS "updatedAt"
FROM metalift.customers cu
LEFT JOIN metalift.user_accounts account ON account.id = cu.customer_account_id
WHERE cu.id = :customer_id
"""
SQL_AUDIT_READ = """
INSERT INTO metalift.audit_events
    (actor_id, actor_role, action, entity_type, entity_id, reason)
VALUES (:actor_id, 'ADMIN', 'CUSTOMER_DETAIL_READ', 'CUSTOMER', :customer_id,
        'Admin accessed customer profile')
"""
