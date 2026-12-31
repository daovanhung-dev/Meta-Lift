"""Các câu SQL cho nghiệp vụ trao đổi."""

LOCK_SALE_LEAD = """SELECT id FROM metalift.leads WHERE id=:lead AND sale_id=:sale
        AND NOT EXISTS (SELECT 1 FROM metalift.contracts WHERE lead_id=:lead AND status='SIGNED')
        FOR UPDATE"""

UPSERT_GUEST_INVITE = """INSERT INTO metalift.chat_invites(lead_id,code_hash,expires_at,revoked_at)
        VALUES (:lead,:digest,now()+interval '7 days',CASE WHEN :revoke THEN now() END)
        ON CONFLICT(lead_id) DO UPDATE SET code_hash=excluded.code_hash,
        expires_at=excluded.expires_at,revoked_at=excluded.revoked_at
        RETURNING expires_at AS "expiresAt" """
