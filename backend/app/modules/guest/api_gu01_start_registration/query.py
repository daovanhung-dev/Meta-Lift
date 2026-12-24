"""Các câu SQL cho challenge đăng ký Customer."""

SQL_EXPIRE_ACTIVE = """
UPDATE metalift.guest_registration_challenges
SET status = 'EXPIRED', updated_at = clock_timestamp()
WHERE phone = :phone AND status = 'PENDING_VERIFICATION'
  AND expires_at <= clock_timestamp()
RETURNING id
"""

SQL_ACTIVE_CHALLENGE = """
SELECT id, status, expires_at
FROM metalift.guest_registration_challenges
WHERE phone = :phone AND status = 'PENDING_VERIFICATION'
FOR UPDATE
"""

SQL_CREATE_CHALLENGE = """
INSERT INTO metalift.guest_registration_challenges
    (id, full_name, phone, password_hash, code_hash, code_expires_at, expires_at)
VALUES
    (:id, :full_name, :phone, :password_hash, :code_hash,
     clock_timestamp() + make_interval(secs => :code_ttl),
     clock_timestamp() + make_interval(secs => :challenge_ttl))
RETURNING id AS "registrationId", status,
          code_expires_at AS "codeExpiresAt",
          last_code_sent_at + make_interval(secs => :resend_interval) AS "resendAvailableAt"
"""

SQL_CREATE_OUTBOX = """
INSERT INTO metalift.guest_sms_outbox
    (challenge_id, phone_hash, message_kind, payload_nonce, payload_ciphertext)
VALUES (:challenge_id, :phone_hash, 'REGISTRATION', :payload_nonce, :payload_ciphertext)
RETURNING id
"""
