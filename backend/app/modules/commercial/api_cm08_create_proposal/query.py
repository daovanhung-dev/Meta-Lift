"""Các câu SQL của API hồ sơ thương mại."""

SELECT_LIFT_PROPOSALS_01 = """SELECT COALESCE(max(version),0)+1 AS version
           FROM metalift.lift_proposals WHERE lead_id=:lead"""

INSERT_LIFT_PROPOSALS_02 = """INSERT INTO metalift.lift_proposals(lead_id,sale_id,version,payload)
           VALUES (:lead,:sale,:version,CAST(:payload AS jsonb))
           RETURNING id,version,status,created_at AS "createdAt" """
