"""Các câu SQL cho nghiệp vụ trao đổi."""

LIST_PARTICIPANTS = """WITH context AS (
        SELECT l.sale_id, c.id AS customer_id, p.id AS project_id
        FROM metalift.leads l LEFT JOIN metalift.customers c ON c.source_lead_id=l.id
        LEFT JOIN metalift.projects p ON p.customer_id=c.id WHERE l.id=:lead
    ) SELECT a.id, a.role, a.display_name AS "displayName" FROM context x
    JOIN metalift.user_accounts a ON a.is_active AND NOT a.first_login_pending AND (
       a.id=x.sale_id OR (a.role='ADMIN' AND (a.admin_scope='GLOBAL' OR EXISTS
           (SELECT 1 FROM metalift.admin_managed_sales WHERE admin_id=a.id AND sale_id=x.sale_id)))
       OR EXISTS (SELECT 1 FROM metalift.project_customer_links WHERE project_id=x.project_id
            AND customer_account_id=a.id)
       OR EXISTS (SELECT 1 FROM metalift.technical_assignments WHERE project_id=x.project_id
            AND technician_id=a.id AND status='ACTIVE')
       OR EXISTS (SELECT 1 FROM metalift.service_schedules WHERE project_id=x.project_id
            AND technician_id=a.id AND status='SCHEDULED'))
    ORDER BY a.display_name"""

FIND_GUEST_INVITE = """SELECT l.id AS lead,l.sale_id AS sale,a.display_name AS name
        FROM metalift.chat_invites i JOIN metalift.leads l ON l.id=i.lead_id
        JOIN metalift.user_accounts a ON a.id=l.sale_id AND a.is_active
        WHERE i.code_hash=:digest AND i.expires_at>now() AND i.revoked_at IS NULL
        FOR UPDATE OF i"""

MARK_MESSAGES_READ = """UPDATE metalift.chat_messages SET read_at=now()
        WHERE lead_id=:lead AND read_at IS NULL
        AND recipient_id IS NOT DISTINCT FROM CAST(:actor AS uuid)
        AND sender_id IS NOT DISTINCT FROM CAST(:peer AS uuid)"""

LIST_MESSAGE_HISTORY = """SELECT id,body,created_at AS "createdAt",read_at AS "readAt",
        sender_id IS NOT DISTINCT FROM CAST(:actor AS uuid) AS mine
        FROM metalift.chat_messages WHERE lead_id=:lead
        AND (CAST(:before AS bigint) IS NULL OR id<:before)
        AND ((sender_id IS NOT DISTINCT FROM CAST(:actor AS uuid)
        AND recipient_id IS NOT DISTINCT FROM CAST(:peer AS uuid))
        OR (recipient_id IS NOT DISTINCT FROM CAST(:actor AS uuid)
        AND sender_id IS NOT DISTINCT FROM CAST(:peer AS uuid)))
        ORDER BY id DESC LIMIT 50"""

FIND_ACTIVE_INVITE = """SELECT lead_id
        FROM metalift.chat_invites WHERE lead_id=:lead AND revoked_at IS NULL
        AND expires_at>now() FOR UPDATE"""

INSERT_MESSAGE = """INSERT INTO metalift.chat_messages
        (lead_id,sender_id,recipient_id,client_id,body)
        VALUES (:lead,:actor,:peer,:client,:body) ON CONFLICT(lead_id,client_id) DO NOTHING
        RETURNING id"""

ENQUEUE_SALE_ANALYSIS = """WITH evidence AS (
       INSERT INTO metalift.lead_communications(lead_id,sale_id,sender_user_id,kind,channel,
           direction,occurred_at,content_text,analysis_status)
       SELECT l.id,l.sale_id,l.sale_id,'MESSAGE','IN_APP_CHAT','OUTBOUND',now(),:body,'QUEUED'
       FROM metalift.leads l WHERE l.id=:lead AND l.sale_id=:actor AND
       (CAST(:peer AS uuid) IS NULL OR EXISTS(SELECT 1 FROM metalift.customers c
          WHERE c.source_lead_id=l.id AND c.customer_account_id=:peer)) RETURNING id
    ), operation AS (
       INSERT INTO metalift.sale_analysis_operations(communication_id)
       SELECT id FROM evidence RETURNING id
    ) INSERT INTO metalift.sale_analysis_outbox(operation_id,payload)
       SELECT id,jsonb_build_object('chatMessageId',CAST(:id AS bigint)) FROM operation"""

CLOSE_HANDOVER_SUPPORT = """WITH contact AS (
       INSERT INTO metalift.technical_contacts(project_id,customer_account_id,technician_id,
         channel,via_app,occurred_at,connected)
       SELECT h.project_id,h.customer_account_id,a.technician_id,'MESSAGE',true,now(),true
       FROM metalift.handover_supports h JOIN metalift.projects p ON p.id=h.project_id
       JOIN metalift.customers c ON c.id=p.customer_id
       JOIN metalift.technical_assignments a ON a.project_id=p.id AND a.status='ACTIVE'
       WHERE c.source_lead_id=:lead AND h.customer_account_id=:actor AND a.technician_id=:peer
       AND h.status='OPEN' AND EXISTS(SELECT 1 FROM metalift.chat_messages
           WHERE lead_id=:lead AND sender_id=:peer AND recipient_id=:actor AND id<:id)
       FOR UPDATE OF h RETURNING id,project_id,technician_id
    ) UPDATE metalift.handover_supports h SET status='CLOSED',ended_at=now(),
       ended_by=c.technician_id,closing_contact_id=c.id FROM contact c
       WHERE h.project_id=c.project_id AND h.status='OPEN'"""

FIND_RETRIED_MESSAGE = """SELECT id FROM metalift.chat_messages
          WHERE lead_id=:lead AND client_id=:client
          AND sender_id IS NOT DISTINCT FROM CAST(:actor AS uuid)
          AND recipient_id IS NOT DISTINCT FROM CAST(:peer AS uuid) AND body=:body"""
