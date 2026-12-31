"""Các câu SQL của API hồ sơ thương mại."""

SELECT_LIFT_PROPOSALS_01 = """SELECT p.id, p.lead_id AS "leadId", p.version, p.status
           FROM metalift.lift_proposals p
           WHERE p.id=:id AND p.sale_id=:sale FOR UPDATE"""

SELECT_COMMERCIAL_QUOTATIONS_02 = """SELECT id FROM metalift.commercial_quotations
           WHERE proposal_id=:id AND status IN ('PENDING_APPROVAL','APPROVED','SENT','ACCEPTED')
           LIMIT 1"""

UPDATE_LIFT_PROPOSALS_03 = """UPDATE metalift.lift_proposals
           SET payload=CAST(:payload AS jsonb), updated_at=clock_timestamp()
           WHERE id=:id
           RETURNING id,version,status,created_at AS "createdAt",updated_at AS "updatedAt" """
