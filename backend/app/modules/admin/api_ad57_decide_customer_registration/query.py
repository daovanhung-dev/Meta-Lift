"""Các câu SQL cho API Admin duyệt hoặc từ chối yêu cầu tự đăng ký khách hàng."""

LOCK_REGISTRATION = """
SELECT id, full_name, birth_year, phone, username, password_hash, status
FROM metalift.customer_registration_requests
WHERE id = :registration_id
FOR UPDATE
"""

FIND_ACTIVE_SALE = """
SELECT id, display_name, is_active
FROM metalift.user_accounts
WHERE id = :sale_id AND role = 'SALE' AND is_active = TRUE
FOR SHARE
"""

FIND_CONFLICT_USER = """
SELECT id
FROM metalift.user_accounts
WHERE lower(username) = :username OR phone = :phone
LIMIT 1
"""

INSERT_CUSTOMER_ACCOUNT = """
INSERT INTO metalift.user_accounts
    (username, phone, display_name, role, password_hash, is_active, first_login_pending)
VALUES (:username, :phone, :full_name, 'CUSTOMER', :password_hash, TRUE, FALSE)
RETURNING id
"""

INSERT_LEAD_FOR_SALE = """
INSERT INTO metalift.leads
    (sale_id, phone, full_name, age, address, objective, initial_potential, care_status)
VALUES (
    :sale_id,
    :phone,
    :full_name,
    :age,
    'Chưa cập nhật (Khách tự đăng ký)',
    'Khách hàng tự đăng ký qua ứng dụng',
    'UNKNOWN',
    'NEW'
)
RETURNING id
"""

MARK_APPROVED = """
UPDATE metalift.customer_registration_requests
SET status = 'APPROVED',
    assigned_sale_id = :sale_id,
    created_user_id = :account_id,
    created_lead_id = :lead_id,
    decision_reason = :reason,
    decided_by = :actor_id,
    decided_at = clock_timestamp(),
    updated_at = clock_timestamp()
WHERE id = :registration_id
RETURNING id AS "registrationId",
          status,
          assigned_sale_id AS "assignedSaleId",
          created_user_id AS "createdUserId",
          created_lead_id AS "createdLeadId",
          decided_at AS "decidedAt"
"""

MARK_REJECTED = """
UPDATE metalift.customer_registration_requests
SET status = 'REJECTED',
    decision_reason = :reason,
    decided_by = :actor_id,
    decided_at = clock_timestamp(),
    updated_at = clock_timestamp()
WHERE id = :registration_id
RETURNING id AS "registrationId",
          status,
          decision_reason AS "decisionReason",
          decided_at AS "decidedAt"
"""

INSERT_SALE_NOTIFICATION = """
INSERT INTO metalift.sale_notifications
    (recipient_sale_id, kind, message, reference_type, reference_id)
VALUES (
    :sale_id,
    'LEAD_ASSIGNED',
    :message,
    'LEAD',
    :lead_id
)
"""

INSERT_AUDIT = """
INSERT INTO metalift.audit_events
    (actor_id, actor_role, action, entity_type, entity_id, reason, changes)
VALUES (
    :actor_id,
    :actor_role,
    :action,
    'CUSTOMER_REGISTRATION',
    :entity_id,
    :reason,
    CAST(:changes AS jsonb)
)
"""
