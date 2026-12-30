"""Các câu SQL phục vụ API này."""

SQL_001 = """
        INSERT INTO metalift.audit_events
            (actor_id, actor_role, action, entity_type, entity_id, occurred_at, reason)
        VALUES (:actor_id, 'ADMIN', :action, :entity_type, :entity_id,
            clock_timestamp(), :reason)
        """

SQL_002 = """
        DELETE FROM metalift.api_idempotency
        WHERE actor_id = :actor_id AND expires_at <= clock_timestamp()
        """

SQL_003 = """
        INSERT INTO metalift.api_idempotency
            (actor_id, operation, idempotency_key, request_hash, expires_at)
        VALUES (:actor_id, :operation, :idempotency_key, :request_hash,
            clock_timestamp() + make_interval(hours => :ttl_hours))
        ON CONFLICT (actor_id, operation, idempotency_key) DO UPDATE SET
            request_hash = EXCLUDED.request_hash,
            response_status = NULL, response_data = NULL,
            created_at = clock_timestamp(), expires_at = EXCLUDED.expires_at
        WHERE metalift.api_idempotency.expires_at <= clock_timestamp()
        RETURNING request_hash
        """

SQL_004 = """
        SELECT request_hash, response_status, response_data
        FROM metalift.api_idempotency
        WHERE actor_id = :actor_id AND operation = :operation
            AND idempotency_key = :idempotency_key
        FOR UPDATE
        """

SQL_005 = """
        UPDATE metalift.api_idempotency
        SET response_status = :response_status,
            response_data = CAST(:response_data AS jsonb)
        WHERE actor_id = :actor_id AND operation = :operation
            AND idempotency_key = :idempotency_key AND response_status IS NULL
        RETURNING 1
        """

SQL_008 = """
        SELECT c.id AS "requestId", c.lead_id AS "leadId",
            c.quotation_id AS "quotationId",
            jsonb_build_object('id', q.id, 'version', q.version, 'status', q.status,
                'totalAmount', q.total_amount, 'vatAmount', q.vat_amount,
                'discountAmount', q.discount_amount, 'validUntil', q.valid_until) AS quotation,
            jsonb_build_object('saleId', c.sale_id, 'displayName', a.display_name) AS sale,
            c.customer_name AS "customerName",
            concat('********', right(c.national_id, 4)) AS "nationalIdMasked",
            c.service_name AS "serviceName", c.status,
            c.submitted_at AS "submittedAt",
            jsonb_build_object('fullName', c.customer_name, 'age', c.customer_age,
                'nationalId', c.national_id, 'address', c.customer_address,
                'serviceName', c.service_name) AS customer,
            jsonb_build_object('decision', c.decision, 'reason', c.reason,
                'decidedBy', c.decided_by, 'decidedAt', c.decided_at) AS decision
        FROM metalift.contract_creation_requests c
        JOIN metalift.user_accounts a ON a.id = c.sale_id
        LEFT JOIN metalift.commercial_quotations q ON q.id = c.quotation_id
        WHERE c.id = :request_id
        """

SQL_009 = """
        SELECT id AS "scheduleId", site_id AS "siteId", project_id AS "projectId",
            technician_id AS "technicianId", scheduled_at AS "scheduledAt", purpose,
            status, replaces_schedule_id AS "replacesScheduleId"
        FROM metalift.visit_schedules WHERE id = :schedule_id
        """

SQL_010 = """
        SELECT r.id AS "requestId", r.schedule_id AS "scheduleId",
            r.project_id AS "projectId", r.requested_action AS "requestedAction",
            r.status, r.requested_at AS "requestedAt",
            jsonb_build_object('userId', r.requester_id, 'displayName', a.display_name,
                'role', r.requester_role) AS requester
        FROM metalift.schedule_change_requests r
        JOIN metalift.user_accounts a ON a.id = r.requester_id
        WHERE r.id = :request_id
        """
