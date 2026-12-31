"""Các câu SQL của API Sale."""

SQL_01 = """SELECT cr.id AS "requestId", cr.lead_id AS "leadId",
          cr.customer_name AS "customerName",
          '********' || right(cr.national_id, 4) AS "nationalIdMasked",
          cr.service_name AS "serviceName", cr.status,
          cr.submitted_at AS "submittedAt", cr.updated_at AS "updatedAt",
          jsonb_build_object('fullName', cr.customer_name, 'age', cr.customer_age,
            'nationalId', cr.national_id, 'address', cr.customer_address,
            'serviceName', cr.service_name) AS customer,
          jsonb_build_object('decision', cr.decision, 'reason', cr.reason,
            'decidedBy', cr.decided_by, 'decidedAt', cr.decided_at) AS decision
          FROM metalift.contract_creation_requests cr
          WHERE cr.id = :request_id AND cr.sale_id = :sale_id"""
