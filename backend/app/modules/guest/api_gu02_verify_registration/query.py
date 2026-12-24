"""Các câu SQL xác minh challenge và kích hoạt Customer."""

SQL_LOCK_CHALLENGE = """
SELECT id, full_name AS "fullName", phone, password_hash AS "passwordHash",
       code_hash AS "codeHash", status, attempt_count AS "attemptCount",
       code_expires_at > clock_timestamp() AS "codeValid",
       expires_at > clock_timestamp() AS "challengeValid"
FROM metalift.guest_registration_challenges
WHERE id = :registration_id
FOR UPDATE
"""

SQL_INCREMENT_ATTEMPT = """
UPDATE metalift.guest_registration_challenges
SET attempt_count = attempt_count + 1,
    status = CASE WHEN attempt_count + 1 >= :max_attempts THEN 'LOCKED' ELSE status END,
    updated_at = clock_timestamp()
WHERE id = :registration_id AND status = 'PENDING_VERIFICATION'
RETURNING attempt_count AS "attemptCount", status
"""

SQL_EXPIRE_CHALLENGE = """
UPDATE metalift.guest_registration_challenges
SET status = 'EXPIRED', updated_at = clock_timestamp()
WHERE id = :registration_id AND status = 'PENDING_VERIFICATION'
RETURNING id
"""

SQL_ACCOUNT = """
SELECT id, display_name AS "displayName", role, is_active AS "isActive"
FROM metalift.user_accounts
WHERE phone = :phone
FOR UPDATE
"""

SQL_CREATE_CUSTOMER = """
INSERT INTO metalift.user_accounts
    (display_name, role, phone, password_hash, is_active, phone_verified_at)
VALUES (:display_name, 'CUSTOMER', :phone, :password_hash, TRUE, clock_timestamp())
RETURNING id, display_name AS "displayName", role, phone_verified_at AS "phoneVerifiedAt"
"""

SQL_UPDATE_CUSTOMER_PASSWORD = """
UPDATE metalift.user_accounts
SET password_hash = :password_hash,
    phone_verified_at = COALESCE(phone_verified_at, clock_timestamp()),
    updated_at = clock_timestamp()
WHERE id = :account_id AND role = 'CUSTOMER' AND is_active
RETURNING id, display_name AS "displayName", role,
          phone_verified_at AS "phoneVerifiedAt"
"""

SQL_VERIFY_CHALLENGE = """
UPDATE metalift.guest_registration_challenges
SET status = 'VERIFIED', verified_at = clock_timestamp(), updated_at = clock_timestamp()
WHERE id = :registration_id AND status = 'PENDING_VERIFICATION'
RETURNING verified_at AS "verifiedAt"
"""
