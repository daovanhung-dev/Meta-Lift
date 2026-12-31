"""Các câu SQL cho API khách hàng tự đăng ký tài khoản."""

FIND_EXISTING_USER = """
SELECT id
FROM metalift.user_accounts
WHERE lower(username) = :username OR phone = :phone
LIMIT 1
"""

FIND_PENDING_REQUEST = """
SELECT id
FROM metalift.customer_registration_requests
WHERE status = 'PENDING' AND (lower(username) = :username OR phone = :phone)
LIMIT 1
"""

INSERT_REGISTRATION_REQUEST = """
INSERT INTO metalift.customer_registration_requests
    (full_name, birth_year, phone, username, password_hash)
VALUES (:full_name, :birth_year, :phone, :username, :password_hash)
RETURNING id AS "registrationId",
          full_name AS "fullName",
          birth_year AS "birthYear",
          phone,
          username,
          status,
          created_at AS "createdAt"
"""

LIST_GLOBAL_ADMINS = """
SELECT id
FROM metalift.user_accounts
WHERE role = 'ADMIN' AND admin_scope = 'GLOBAL' AND is_active = TRUE
"""

INSERT_ADMIN_NOTIFICATION = """
INSERT INTO metalift.admin_notifications
    (recipient_admin_id, kind, message, related_entity_type, related_entity_id)
VALUES (:admin_id, 'CUSTOMER_REGISTRATION', :message, 'CUSTOMER_REGISTRATION', :registration_id)
"""
