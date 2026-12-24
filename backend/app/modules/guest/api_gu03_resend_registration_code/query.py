"""Các câu SQL giới hạn và tạo lại OTP đăng ký."""

SQL_LOCK_CHALLENGE = """
SELECT id, phone, code_hash AS "codeHash", status,
       expires_at > clock_timestamp() AS "challengeValid",
       last_code_sent_at + make_interval(secs => :resend_interval) <= clock_timestamp()
           AS "resendAvailable",
       resend_count AS "resendCount"
FROM metalift.guest_registration_challenges
WHERE id = :registration_id
FOR UPDATE
"""

SQL_RESEND_COUNT = """
SELECT count(*) AS total
FROM metalift.guest_sms_outbox
WHERE phone_hash = :phone_hash AND message_kind = 'RESEND'
  AND created_at > clock_timestamp() - interval '1 hour'
"""

SQL_SUPERSEDE_OLD_OUTBOX = """
UPDATE metalift.guest_sms_outbox SET status = 'SUPERSEDED'
WHERE challenge_id = :registration_id AND status = 'PENDING'
"""

SQL_UPDATE_CHALLENGE = """
UPDATE metalift.guest_registration_challenges
SET code_hash = :code_hash,
    code_expires_at = LEAST(expires_at,
        clock_timestamp() + make_interval(secs => :code_ttl)),
    last_code_sent_at = clock_timestamp(), resend_count = resend_count + 1,
    updated_at = clock_timestamp()
WHERE id = :registration_id AND status = 'PENDING_VERIFICATION'
  AND expires_at > clock_timestamp()
  AND resend_count < :max_resends
RETURNING id AS "registrationId", status,
          code_expires_at AS "codeExpiresAt",
          last_code_sent_at + make_interval(secs => :resend_interval) AS "resendAvailableAt"
"""

SQL_CREATE_OUTBOX = """
INSERT INTO metalift.guest_sms_outbox
    (challenge_id, phone_hash, message_kind, payload_nonce, payload_ciphertext)
VALUES (:challenge_id, :phone_hash, 'RESEND', :payload_nonce, :payload_ciphertext)
RETURNING id
"""
